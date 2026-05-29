"""
Router de coleta — toda a lógica de bipagem em tempo real, falta, multi e
finalização. Espelha o PickingProvider do app Flutter.

Nota: o fluxo principal do app é offline-first via POST /sync/batch.
Este router existe para integração direta (modo online) e testes.
"""
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload

from ..database import get_db
from ..models import (
    Caixa, ItemCaixa, Coleta, Peca,
    StatusCaixaEnum, StatusItemEnum, ResultadoColetaEnum,
)
from ..schemas import (
    BipagemRequest,  BipagemResponse,
    FaltaRequest,    FaltaResponse,
    MultiRequest,    MultiResponse,
    FinalizarRequest, FinalizarResponse,
    ItemCaixaOut,
)

router = APIRouter(prefix="/coleta", tags=["coleta"])


# ─── Helpers ──────────────────────────────────────────────────────────────────

def _carregar_caixa(id_caixa: int, db: Session) -> Caixa:
    caixa = (
        db.query(Caixa)
        .options(
            joinedload(Caixa.itens_caixa).joinedload(ItemCaixa.produto),
            joinedload(Caixa.itens_caixa).joinedload(ItemCaixa.endereco),
        )
        .filter(Caixa.id == id_caixa)
        .first()
    )
    if not caixa:
        raise HTTPException(status_code=404, detail="Caixa não encontrada.")
    return caixa


def _encontrar_item(db: Session, caixa: Caixa, codigo_barras: str) -> ItemCaixa | None:
    """
    Resolve o item da caixa a partir do código de barras:
      1. Lookup pela tabela pecas (código único por peça física)
      2. Fallback: match direto por SKU "REF-COR-TAM" ou só "REF"
    """
    codigo = codigo_barras.strip().upper()

    # 1. Lookup pela tabela pecas
    peca = db.query(Peca).filter(Peca.codigo_barras == codigo).first()
    if peca:
        for item in caixa.itens_caixa:
            if item.id_produto == peca.id_produto:
                return item

    # 2. Fallback SKU
    for item in caixa.itens_caixa:
        p = item.produto
        sku = f"{p.referencia}-{p.cor}-{p.tamanho}".upper()
        if codigo == sku or codigo == p.referencia.upper():
            return item

    return None


def _todos_resolvidos(itens: list[ItemCaixa]) -> bool:
    return all(
        i.status in (StatusItemEnum.completo, StatusItemEnum.emFalta)
        for i in itens
    )


def _status_final(itens: list[ItemCaixa]) -> StatusCaixaEnum:
    tem_falta = any(i.status == StatusItemEnum.emFalta for i in itens)
    return StatusCaixaEnum.parcial if tem_falta else StatusCaixaEnum.finalizada


def _item_para_schema(item: ItemCaixa) -> ItemCaixaOut:
    return ItemCaixaOut.model_validate(item)


# ─── POST /coleta/bipar ───────────────────────────────────────────────────────

@router.post("/bipar", response_model=BipagemResponse)
def registrar_bipagem(body: BipagemRequest, db: Session = Depends(get_db)):
    caixa = _carregar_caixa(body.id_caixa, db)
    item = _encontrar_item(db, caixa, body.codigo_barras)

    # SKU não pertence a esta caixa
    if not item:
        return BipagemResponse(
            resultado=ResultadoColetaEnum.skuInvalida,
            mensagem="Código não pertence a esta caixa.",
        )

    agora = datetime.now(timezone.utc).isoformat()

    # Peça já completamente coletada → duplicada
    if item.qtd_coletada >= item.qtd_planejada:
        db.add(Coleta(
            id_item_caixa=item.id,
            id_sessao=body.id_sessao,
            id_produto=item.id_produto,
            codigo_barras_peca=body.codigo_barras,
            data_hora=agora,
            resultado=ResultadoColetaEnum.duplicada,
        ))
        db.commit()
        return BipagemResponse(
            resultado=ResultadoColetaEnum.duplicada,
            mensagem="Esta peça já foi totalmente coletada.",
            item=_item_para_schema(item),
        )

    # Coleta válida
    coleta = Coleta(
        id_item_caixa=item.id,
        id_sessao=body.id_sessao,
        id_produto=item.id_produto,
        codigo_barras_peca=body.codigo_barras,
        data_hora=agora,
        resultado=ResultadoColetaEnum.valida,
    )
    db.add(coleta)

    item.qtd_coletada += 1
    if item.qtd_coletada >= item.qtd_planejada:
        item.status = StatusItemEnum.completo

    # Caixa em coleta?
    if caixa.status == StatusCaixaEnum.aguardando:
        caixa.status = StatusCaixaEnum.emColeta
        caixa.data_inicio = agora

    caixa_finalizada = False
    if _todos_resolvidos(caixa.itens_caixa):
        caixa.status = _status_final(caixa.itens_caixa)
        caixa.data_fim = agora
        caixa_finalizada = True

    db.commit()
    db.refresh(item)

    return BipagemResponse(
        resultado=ResultadoColetaEnum.valida,
        mensagem="Bipagem registrada.",
        item=_item_para_schema(item),
        caixa_finalizada=caixa_finalizada,
    )


# ─── POST /coleta/falta ───────────────────────────────────────────────────────

@router.post("/falta", response_model=FaltaResponse)
def marcar_falta(body: FaltaRequest, db: Session = Depends(get_db)):
    item = (
        db.query(ItemCaixa)
        .options(joinedload(ItemCaixa.produto), joinedload(ItemCaixa.endereco))
        .filter(ItemCaixa.id == body.id_item_caixa)
        .first()
    )
    if not item:
        raise HTTPException(status_code=404, detail="Item não encontrado.")

    item.status = StatusItemEnum.emFalta
    db.commit()

    caixa = _carregar_caixa(item.id_caixa, db)
    caixa_finalizada = False
    if _todos_resolvidos(caixa.itens_caixa):
        caixa.status = _status_final(caixa.itens_caixa)
        caixa.data_fim = datetime.now(timezone.utc).isoformat()
        caixa_finalizada = True
        db.commit()

    db.refresh(item)
    return FaltaResponse(
        ok=True,
        item=_item_para_schema(item),
        caixa_finalizada=caixa_finalizada,
    )


# ─── POST /coleta/multi ───────────────────────────────────────────────────────

@router.post("/multi", response_model=MultiResponse)
def salvar_multi(body: MultiRequest, db: Session = Depends(get_db)):
    caixa = db.query(Caixa).filter(Caixa.id == body.id_caixa).first()
    if not caixa:
        raise HTTPException(status_code=404, detail="Caixa não encontrada.")

    caixa.status = StatusCaixaEnum.multiSalva
    db.commit()
    db.refresh(caixa)

    return MultiResponse(ok=True, status_caixa=caixa.status)


# ─── POST /coleta/finalizar ───────────────────────────────────────────────────

@router.post("/finalizar", response_model=FinalizarResponse)
def finalizar_coleta(body: FinalizarRequest, db: Session = Depends(get_db)):
    caixa = _carregar_caixa(body.id_caixa, db)

    total_planejado = sum(i.qtd_planejada for i in caixa.itens_caixa)
    total_coletado  = sum(i.qtd_coletada  for i in caixa.itens_caixa)

    caixa.status  = _status_final(caixa.itens_caixa)
    caixa.data_fim = datetime.now(timezone.utc).isoformat()
    db.commit()
    db.refresh(caixa)

    return FinalizarResponse(
        ok=True,
        status_caixa=caixa.status,
        total_planejado=total_planejado,
        total_coletado=total_coletado,
    )
