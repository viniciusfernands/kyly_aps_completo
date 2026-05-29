"""
Router de sincronização offline — recebe um lote de bipagens e divergências
geradas enquanto o app estava sem conexão e as processa em ordem cronológica.

Fluxo esperado do payload (SyncService do Flutter):
  POST /sync/batch
  {
    "papeleta": "CX06772401",
    "supervisor_codigo": "SUP001",
    "operador_cracha": "OP001",
    "sessao_inicio": "2026-05-27T08:00:00.000",
    "coletas": [
      { "codigo_barras": "2000183-8532-4-0001", "data_hora": "...", "resultado": "valida" }
    ],
    "itens_em_falta": [{ "referencia": "2000245", "cor": "0012", "tamanho": "P" }],
    "divergencias": [{ "motivo": "pecaSuja", "codigo_lido": "...", "dt_registro": "..." }]
  }
"""
from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.orm import Session, joinedload

from ..database import get_db
from ..models import (
    Supervisor, Operador, Sessao, Caixa, ItemCaixa, Peca,
    Coleta, Divergencia,
    StatusCaixaEnum, StatusItemEnum, ResultadoColetaEnum, MotivoDivergenciaEnum,
)

router = APIRouter(prefix="/sync", tags=["sync"])


# ─── Schemas do batch ─────────────────────────────────────────────────────────

class ColetaSync(BaseModel):
    codigo_barras: str
    data_hora: str          # ISO-8601 local
    resultado: str          # "valida" | "duplicada" | "skuInvalida"


class FaltaSync(BaseModel):
    referencia: str
    cor: str
    tamanho: str


class DivergenciaSync(BaseModel):
    motivo: str             # camelCase Flutter: "pecaSuja", etc.
    codigo_lido: Optional[str] = None
    dt_registro: str        # ISO-8601 local


class BatchSyncRequest(BaseModel):
    papeleta: str
    supervisor_codigo: str
    operador_cracha: str
    sessao_inicio: str      # ISO-8601
    coletas: list[ColetaSync] = []
    itens_em_falta: list[FaltaSync] = []
    divergencias: list[DivergenciaSync] = []


class BatchSyncResponse(BaseModel):
    ok: bool
    papeleta: str
    coletas_processadas: int
    faltas_processadas: int
    divergencias_processadas: int
    status_caixa: str
    erros: list[str] = []


# ─── Helpers ──────────────────────────────────────────────────────────────────

def _resultado_map(valor: str) -> ResultadoColetaEnum:
    """Aceita tanto os valores Flutter (valida/skuInvalida/duplicada) quanto
    valores antigos por retrocompatibilidade."""
    _MAP = {
        "valida":      ResultadoColetaEnum.valida,
        "skuInvalida": ResultadoColetaEnum.skuInvalida,
        "duplicada":   ResultadoColetaEnum.duplicada,
        # retrocompat
        "ok":        ResultadoColetaEnum.valida,
        "erro":      ResultadoColetaEnum.skuInvalida,
        "duplicado": ResultadoColetaEnum.duplicada,
        "semSaldo":  ResultadoColetaEnum.duplicada,
    }
    return _MAP.get(valor, ResultadoColetaEnum.skuInvalida)


def _motivo_map(valor: str) -> Optional[MotivoDivergenciaEnum]:
    """Aceita camelCase Flutter e SCREAMING_SNAKE_CASE legado."""
    _MAP = {
        "pecaSuja":        MotivoDivergenciaEnum.pecaSuja,
        "pecaAmassada":    MotivoDivergenciaEnum.pecaAmassada,
        "pecaDescasada":   MotivoDivergenciaEnum.pecaDescasada,
        "pecaSemLeitura":  MotivoDivergenciaEnum.pecaSemLeitura,
        "tagErrada":       MotivoDivergenciaEnum.tagErrada,
        # retrocompat SCREAMING_SNAKE_CASE
        "PECA_SUJA":        MotivoDivergenciaEnum.pecaSuja,
        "PECA_AMASSADA":    MotivoDivergenciaEnum.pecaAmassada,
        "PECA_DESCASADA":   MotivoDivergenciaEnum.pecaDescasada,
        "PECA_SEM_LEITURA": MotivoDivergenciaEnum.pecaSemLeitura,
        "TAG_ERRADA":       MotivoDivergenciaEnum.tagErrada,
    }
    return _MAP.get(valor)


def _encontrar_item_por_peca(
    db: Session,
    caixa: Caixa,
    codigo_barras: str,
) -> Optional[ItemCaixa]:
    """
    Resolve o item da caixa a partir do código de barras de uma peça física.

    Estratégia:
      1. Busca a peça na tabela `pecas` → obtém id_produto
      2. Procura o item da caixa com esse id_produto
      3. Fallback: tenta interpretar o código como SKU (REF-COR-TAM) para
         suportar leituras de testes manuais.
    """
    codigo = codigo_barras.strip().upper()

    # 1. Lookup pela tabela pecas
    peca = db.query(Peca).filter(
        Peca.codigo_barras == codigo
    ).first()

    if peca:
        for item in caixa.itens_caixa:
            if item.id_produto == peca.id_produto:
                return item

    # 2. Fallback SKU: aceita "REF-COR-TAM" ou apenas "REF"
    for item in caixa.itens_caixa:
        p = item.produto
        sku = f"{p.referencia}-{p.cor}-{p.tamanho}".upper()
        if codigo == sku or codigo == p.referencia.upper():
            return item

    return None


def _encontrar_item_por_sku(
    itens: list,
    ref: str,
    cor: str,
    tam: str,
) -> Optional[ItemCaixa]:
    ref, cor, tam = ref.upper(), cor.upper(), tam.upper()
    for item in itens:
        p = item.produto
        if (p.referencia.upper() == ref
                and p.cor.upper() == cor
                and p.tamanho.upper() == tam):
            return item
    return None


def _todos_resolvidos(itens: list) -> bool:
    return all(
        i.status in (StatusItemEnum.completo, StatusItemEnum.emFalta)
        for i in itens
    )


def _status_final(itens: list) -> StatusCaixaEnum:
    tem_falta = any(i.status == StatusItemEnum.emFalta for i in itens)
    return StatusCaixaEnum.parcial if tem_falta else StatusCaixaEnum.finalizada


# ─── POST /sync/batch ─────────────────────────────────────────────────────────

@router.post("/batch", response_model=BatchSyncResponse)
def sync_batch(body: BatchSyncRequest, db: Session = Depends(get_db)):
    erros: list[str] = []

    # 1. Validar supervisor
    supervisor = db.query(Supervisor).filter(
        Supervisor.codigo_barras == body.supervisor_codigo.strip().upper()
    ).first()
    if not supervisor:
        raise HTTPException(
            status_code=404,
            detail=f"Supervisor '{body.supervisor_codigo}' não encontrado.",
        )

    # 2. Validar operador
    operador = db.query(Operador).filter(
        Operador.cracha == body.operador_cracha.strip().upper()
    ).first()
    if not operador:
        raise HTTPException(
            status_code=404,
            detail=f"Operador '{body.operador_cracha}' não encontrado.",
        )

    # 3. Criar sessão de auditoria (encerrada imediatamente)
    sessao = Sessao(
        id_supervisor=supervisor.id,
        id_operador=operador.id,
        inicio=body.sessao_inicio,
        fim=datetime.now(timezone.utc).isoformat(),
    )
    db.add(sessao)
    db.flush()  # garante sessao.id antes de usá-lo

    # 4. Carregar caixa com itens + produtos + endereços
    caixa = (
        db.query(Caixa)
        .options(
            joinedload(Caixa.itens_caixa).joinedload(ItemCaixa.produto),
            joinedload(Caixa.itens_caixa).joinedload(ItemCaixa.endereco),
        )
        .filter(Caixa.numero_papeleta == body.papeleta.strip().upper())
        .first()
    )
    if not caixa:
        db.rollback()
        raise HTTPException(
            status_code=404,
            detail=f"Caixa '{body.papeleta}' não encontrada.",
        )

    # Garante que a caixa está em coleta
    if caixa.status == StatusCaixaEnum.aguardando:
        caixa.status = StatusCaixaEnum.emColeta
        if not caixa.data_inicio:
            caixa.data_inicio = body.sessao_inicio

    # 5. Processar coletas em ordem cronológica
    coletas_processadas = 0
    for col in sorted(body.coletas, key=lambda c: c.data_hora):
        resultado = _resultado_map(col.resultado)
        item = _encontrar_item_por_peca(db, caixa, col.codigo_barras)

        if not item:
            erros.append(f"SKU não encontrada na caixa: {col.codigo_barras}")
            # Registra como skuInvalida mesmo sem item (usa o primeiro item)
            if caixa.itens_caixa:
                primeiro = caixa.itens_caixa[0]
                db.add(Coleta(
                    id_item_caixa=primeiro.id,
                    id_sessao=sessao.id,
                    id_produto=primeiro.id_produto,
                    codigo_barras_peca=col.codigo_barras,
                    data_hora=col.data_hora,
                    resultado=ResultadoColetaEnum.skuInvalida,
                ))
            continue

        db.add(Coleta(
            id_item_caixa=item.id,
            id_sessao=sessao.id,
            id_produto=item.id_produto,
            codigo_barras_peca=col.codigo_barras,
            data_hora=col.data_hora,
            resultado=resultado,
        ))

        # Só incrementa se coleta válida e item ainda não completo
        if resultado == ResultadoColetaEnum.valida and item.qtd_coletada < item.qtd_planejada:
            item.qtd_coletada += 1
            if item.qtd_coletada >= item.qtd_planejada:
                item.status = StatusItemEnum.completo

        coletas_processadas += 1

    # 6. Processar itens em falta
    faltas_processadas = 0
    for falta in body.itens_em_falta:
        item = _encontrar_item_por_sku(
            caixa.itens_caixa, falta.referencia, falta.cor, falta.tamanho
        )
        if not item:
            erros.append(
                f"Item em falta não encontrado: "
                f"{falta.referencia}-{falta.cor}-{falta.tamanho}"
            )
            continue
        if item.status == StatusItemEnum.pendente:
            item.status = StatusItemEnum.emFalta
            faltas_processadas += 1

    # 7. Processar divergências
    divergencias_processadas = 0
    for div in body.divergencias:
        motivo = _motivo_map(div.motivo)
        if not motivo:
            erros.append(f"Motivo de divergência desconhecido: {div.motivo}")
            continue
        db.add(Divergencia(
            id_sessao=sessao.id,
            codigo_lido=div.codigo_lido,
            motivo=motivo,
            dt_registro=div.dt_registro,
        ))
        divergencias_processadas += 1

    # 8. Finalizar caixa se todos os itens foram resolvidos
    if _todos_resolvidos(caixa.itens_caixa) and caixa.status == StatusCaixaEnum.emColeta:
        caixa.status = _status_final(caixa.itens_caixa)
        caixa.data_fim = datetime.now(timezone.utc).isoformat()

    db.commit()

    return BatchSyncResponse(
        ok=True,
        papeleta=body.papeleta,
        coletas_processadas=coletas_processadas,
        faltas_processadas=faltas_processadas,
        divergencias_processadas=divergencias_processadas,
        status_caixa=caixa.status.value,
        erros=erros,
    )
