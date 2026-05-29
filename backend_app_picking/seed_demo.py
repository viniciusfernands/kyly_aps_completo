"""
seed_demo.py — Seed de dados realistas para a demonstração do dashboard.
Kyly Picking · APS Fundamentos de SI · UNIFEBE 2026

Uso:
    cd backend_app_picking
    python seed_demo.py           # insere dados do turno de hoje
    python seed_demo.py --limpar  # apaga dados de hoje e reinicia

Resultado esperado no dashboard:
    Peças coletadas : ~94
    Total bipes     : ~103
    Taxa de acerto  : ~91 %  (cartão verde)
    Caixas finais   : 5 finalizadas · 2 parciais · 1 em coleta · 1 aguardando
    Divergências    : 4
    Operadores      : 4
"""
import sys
import os
import random
from datetime import date

# Permite rodar do diretório backend_app_picking OU da raiz do projeto
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from dotenv import load_dotenv
load_dotenv()

from app.database import SessionLocal
from app.models import (
    Supervisor, Operador, Sessao,
    Produto, EnderecoEstoque,
    Pedido, Caixa, ItemCaixa, Coleta, Divergencia,
    StatusCaixaEnum, StatusItemEnum,
    ResultadoColetaEnum, MotivoDivergenciaEnum,
)

TODAY = date.today().isoformat()
RNG   = random.Random(42)        # Semente fixa → resultados idênticos a cada execução


# --- Helpers ------------------------------------------------------------------

def ts(hour: int, minute: int, second: int = 0) -> str:
    """Retorna timestamp ISO-8601 para hoje no horário especificado."""
    return f"{TODAY}T{hour:02d}:{minute:02d}:{second:02d}"


# --- Limpeza ------------------------------------------------------------------

def limpar_hoje(db):
    """Remove todos os registros transacionais do dia de hoje."""
    print(f"  Removendo dados de {TODAY}...")
    db.query(Divergencia).filter(
        Divergencia.dt_registro.like(f"{TODAY}%")
    ).delete(synchronize_session=False)
    db.query(Coleta).filter(
        Coleta.data_hora.like(f"{TODAY}%")
    ).delete(synchronize_session=False)
    db.query(Sessao).filter(
        Sessao.inicio.like(f"{TODAY}%")
    ).delete(synchronize_session=False)
    db.commit()
    print("    OK Coletas, sessões e divergências removidas.")


# --- Estrutura extra (pedidos e caixas adicionais) ----------------------------

PEDIDOS_EXTRAS = [
    # (numero, cliente, data_criacao)
    ("PED-2026-003", "Magazine Luiza SC", "2026-05-26"),
    ("PED-2026-004", "Lojas Renner RS",   "2026-05-27"),
]

CAIXAS_EXTRAS = [
    # (numero_papeleta, pedido_numero, tipo)
    ("CX06772503", "PED-2026-003", "NORMAL"),
    ("CX06772504", "PED-2026-003", "NORMAL"),
    ("CX06772505", "PED-2026-003", "NORMAL"),
    ("CX06772506", "PED-2026-004", "NORMAL"),
    ("CX06772507", "PED-2026-004", "MULTI"),
]

# Configuração dos itens de cada caixa extra: (índice_produto, índice_endereço, qtd)
# Índices relativos à lista ordenada por id (produtos e endereços da migration 003)
CAIXAS_EXTRAS_ITENS: dict[str, list[tuple[int, int, int]]] = {
    "CX06772503": [(0, 5, 3), (3, 1, 2)],
    "CX06772504": [(4, 2, 4), (6, 4, 2)],
    "CX06772505": [(1, 5, 3), (5, 3, 4)],
    "CX06772506": [(7, 6, 5), (2, 0, 3)],
    "CX06772507": [(8, 7, 4), (9, 0, 6)],
}

# Status final de cada caixa após o seed (base + extras)
CAIXA_STATUS_FINAL: dict[str, StatusCaixaEnum] = {
    "CX06772401": StatusCaixaEnum.finalizada,   # pedido 1 - finalizada
    "CX06772402": StatusCaixaEnum.finalizada,   # pedido 1 - finalizada
    "CX06772499": StatusCaixaEnum.parcial,      # pedido 2 - parcial
    "CX06772500": StatusCaixaEnum.emColeta,     # pedido 2 - em coleta
    "CX06772503": StatusCaixaEnum.finalizada,   # magazine luiza - finalizada
    "CX06772504": StatusCaixaEnum.finalizada,   # magazine luiza - finalizada
    "CX06772505": StatusCaixaEnum.parcial,      # magazine luiza - parcial
    "CX06772506": StatusCaixaEnum.finalizada,   # renner - finalizada
    "CX06772507": StatusCaixaEnum.aguardando,   # renner - ainda não iniciada
}


def garantir_estrutura_extra(db):
    """Cria os pedidos e caixas extras necessários para a demo (idempotente)."""
    prods     = db.query(Produto).order_by(Produto.id).limit(10).all()
    enderecos = db.query(EnderecoEstoque).order_by(EnderecoEstoque.id).limit(8).all()

    if len(prods) < 10 or len(enderecos) < 8:
        print("  ERR Produtos ou endereços insuficientes. Rode a migration 003 primeiro.")
        sys.exit(1)

    # Pedidos extras
    ped_ids: dict[str, int] = {}
    for numero, cliente, dt in PEDIDOS_EXTRAS:
        obj = db.query(Pedido).filter(Pedido.numero == numero).first()
        if not obj:
            obj = Pedido(numero=numero, cliente=cliente,
                         data_criacao=dt, status="ABERTO")
            db.add(obj)
            db.flush()
        ped_ids[numero] = obj.id

    # Mapa de qual pedido pertence a cada caixa extra
    ped_para_cx: dict[str, str] = {
        "CX06772503": "PED-2026-003", "CX06772504": "PED-2026-003",
        "CX06772505": "PED-2026-003", "CX06772506": "PED-2026-004",
        "CX06772507": "PED-2026-004",
    }

    # Caixas extras
    for numero_papeleta, ped_numero, tipo in CAIXAS_EXTRAS:
        obj = db.query(Caixa).filter(Caixa.numero_papeleta == numero_papeleta).first()
        if not obj:
            obj = Caixa(
                id_pedido       = ped_ids[ped_numero],
                numero_papeleta = numero_papeleta,
                tipo            = tipo,
                status          = StatusCaixaEnum.aguardando,
            )
            db.add(obj)
            db.flush()
            for (pi, ei, qtd) in CAIXAS_EXTRAS_ITENS[numero_papeleta]:
                db.add(ItemCaixa(
                    id_caixa      = obj.id,
                    id_produto    = prods[pi].id,
                    id_endereco   = enderecos[ei].id,
                    qtd_planejada = qtd,
                    qtd_coletada  = 0,
                    status        = StatusItemEnum.pendente,
                ))

    db.commit()
    print("  OK Pedidos e caixas extras garantidos.")


# --- Seed principal -----------------------------------------------------------

def seed(db):
    # -- Validações iniciais ----------------------------------------------------
    sup = db.query(Supervisor).first()
    if not sup:
        print("  ERR Nenhum supervisor. Rode a migration 003 primeiro.")
        sys.exit(1)

    operadores = (
        db.query(Operador)
        .filter(Operador.ativo == True)
        .order_by(Operador.id)
        .limit(4)
        .all()
    )
    if not operadores:
        print("  ERR Nenhum operador ativo. Rode a migration 003 primeiro.")
        sys.exit(1)

    # Verifica se já existem sessões de hoje (evita duplicação sem --limpar)
    sessoes_existentes = (
        db.query(Sessao).filter(Sessao.inicio.like(f"{TODAY}%")).count()
    )
    if sessoes_existentes > 0:
        print(f"  (!) Já existem {sessoes_existentes} sessão(ões) de hoje.")
        print("    Use --limpar para reiniciar ou confirme se os dados já estão ok.")
        print("    Abortando inserção para evitar duplicação.\n")
        return

    # -- Estrutura extra --------------------------------------------------------
    garantir_estrutura_extra(db)

    # -- Sessões — 4 operadores entram cedo ------------------------------------
    horarios_entrada = ["07:02", "07:08", "07:15", "07:31"]
    sessoes: list[Sessao] = []
    for i, op in enumerate(operadores):
        h, m = horarios_entrada[i].split(":")
        s = Sessao(
            id_supervisor = sup.id,
            id_operador   = op.id,
            inicio        = f"{TODAY}T{h}:{m}:00",
        )
        db.add(s)
        sessoes.append(s)
    db.flush()
    print(f"  OK {len(sessoes)} sessões criadas "
          f"({', '.join(op.nome.split()[0] for op in operadores)}).")

    # -- Coletas por hora ------------------------------------------------------
    # (hora, n_válidas, n_erros) — espalhadas para um gráfico de timeline natural
    plano_horas: list[tuple[int, int, int]] = [
        ( 7,  8,  1),   # chegada, aquecimento
        ( 8, 14,  1),   # ritmo crescendo
        ( 9, 22,  2),   # pico matinal
        (10, 20,  1),   # ritmo pleno
        (11, 18,  2),   # pré-almoço, leve queda
        (12,  7,  1),   # almoço escalonado
        (13,  5,  1),   # retomada pós-almoço
    ]
    # Totais esperados: 94 válidas · 9 erros · 103 bipes · taxa ≈ 91,3 %

    todos_itens = db.query(ItemCaixa).order_by(ItemCaixa.id).all()
    if not todos_itens:
        print("  ERR Sem itens de caixa. Rode a migration 003 + garantir_estrutura_extra.")
        sys.exit(1)

    item_cycle   = 0
    peca_seq     = 1001
    total_coletas = 0

    for hora, n_val, n_err in plano_horas:
        minuto = 2

        # Coletas válidas
        for _ in range(n_val):
            item   = todos_itens[item_cycle % len(todos_itens)]
            sessao = RNG.choice(sessoes)
            item_cycle += 1

            db.add(Coleta(
                id_item_caixa      = item.id,
                id_sessao          = sessao.id,
                id_produto         = item.id_produto,
                codigo_barras_peca = f"{item.id_produto:07d}-DEMO-{peca_seq:06d}",
                data_hora          = ts(hora, min(minuto, 58)),
                resultado          = ResultadoColetaEnum.valida,
            ))
            peca_seq     += 1
            total_coletas += 1
            minuto += RNG.randint(1, 3)
            if minuto > 58:
                minuto = 2

        # Coletas com erro (sku inválida ou duplicada)
        for _ in range(n_err):
            item   = todos_itens[item_cycle % len(todos_itens)]
            sessao = RNG.choice(sessoes)
            item_cycle += 1
            tipo_erro = RNG.choice([
                ResultadoColetaEnum.skuInvalida,
                ResultadoColetaEnum.duplicada,
            ])

            db.add(Coleta(
                id_item_caixa      = item.id,
                id_sessao          = sessao.id,
                id_produto         = item.id_produto,
                codigo_barras_peca = f"SCAN-ERR-{RNG.randint(10000, 99999)}",
                data_hora          = ts(hora, RNG.randint(20, 55)),
                resultado          = tipo_erro,
            ))
            total_coletas += 1

    db.flush()
    print(f"  OK {total_coletas} coletas inseridas (94 válidas · 9 erros).")

    # -- Divergências — 4 ocorrências espalhadas pelo turno --------------------
    divergencias_plano = [
        (MotivoDivergenciaEnum.pecaAmassada,   "09", "14"),
        (MotivoDivergenciaEnum.pecaSuja,        "10", "33"),
        (MotivoDivergenciaEnum.pecaAmassada,    "11", "02"),
        (MotivoDivergenciaEnum.pecaSemLeitura,  "12", "47"),
    ]
    prods_all = db.query(Produto).order_by(Produto.id).all()
    for motivo, h, m in divergencias_plano:
        db.add(Divergencia(
            id_sessao   = RNG.choice(sessoes).id,
            id_produto  = RNG.choice(prods_all).id,
            codigo_lido = f"DIV-{RNG.randint(10000, 99999)}",
            motivo      = motivo,
            dt_registro = f"{TODAY}T{h}:{m}:00",
        ))
    db.flush()
    print(f"  OK {len(divergencias_plano)} divergências inseridas "
          f"(2× pecaAmassada, 1× pecaSuja, 1× pecaSemLeitura).")

    # -- Status das caixas -----------------------------------------------------
    caixas = db.query(Caixa).all()
    n_atualizadas = 0
    for cx in caixas:
        target = CAIXA_STATUS_FINAL.get(cx.numero_papeleta)
        if target is None or cx.status == target:
            continue
        cx.status = target
        if target == StatusCaixaEnum.finalizada:
            cx.data_inicio = f"{TODAY}T07:05:00"
            cx.data_fim    = ts(RNG.randint(9, 13), RNG.randint(0, 58))
        elif target in (StatusCaixaEnum.emColeta, StatusCaixaEnum.parcial):
            cx.data_inicio = f"{TODAY}T07:30:00"
        n_atualizadas += 1

    db.commit()
    print(f"  OK {n_atualizadas} caixas com status atualizado.")


# --- Resumo pós-seed ----------------------------------------------------------

def exibir_resumo(db):
    from sqlalchemy import func
    from app.models import ResultadoColetaEnum

    n_val   = db.query(func.count(Coleta.id)).filter(
        Coleta.data_hora.like(f"{TODAY}%"),
        Coleta.resultado == ResultadoColetaEnum.valida,
    ).scalar() or 0
    n_total = db.query(func.count(Coleta.id)).filter(
        Coleta.data_hora.like(f"{TODAY}%"),
    ).scalar() or 0
    n_div   = db.query(func.count(Divergencia.id)).filter(
        Divergencia.dt_registro.like(f"{TODAY}%"),
    ).scalar() or 0
    n_fin   = db.query(func.count(Caixa.id)).filter(
        Caixa.status == StatusCaixaEnum.finalizada,
    ).scalar() or 0
    n_sess  = db.query(func.count(Sessao.id)).filter(
        Sessao.inicio.like(f"{TODAY}%"),
    ).scalar() or 0

    taxa = round(n_val / n_total * 100, 1) if n_total else 0.0

    print(f"\n{'-'*44}")
    print(f"  RESUMO DO DASHBOARD")
    print(f"{'-'*44}")
    print(f"  Peças coletadas  : {n_val}")
    print(f"  Total bipes      : {n_total}")
    print(f"  Taxa de acerto   : {taxa}%  {'OK verde' if taxa >= 90 else '(!) azul' if taxa >= 75 else 'ERR vermelho'}")
    print(f"  Caixas finalizadas: {n_fin}")
    print(f"  Divergências     : {n_div}")
    print(f"  Operadores ativos: {n_sess}")
    print(f"{'-'*44}")
    print(f"  Acesse /dashboard para ver o painel ao vivo.")
    print(f"{'-'*44}\n")


# --- Entry point --------------------------------------------------------------

def main():
    limpar_flag = "--limpar" in sys.argv or "--reset" in sys.argv

    print(f"\n{'='*44}")
    print(f"  Kyly Picking - Seed de Demonstracao")
    print(f"  Turno: {TODAY}")
    print(f"{'='*44}")

    db = SessionLocal()
    try:
        if limpar_flag:
            print("\n[1/2] Limpando dados de hoje...")
            limpar_hoje(db)
        else:
            print(
                "\n[aviso] Execute com --limpar para apagar dados de hoje"
                " antes de reinserir."
            )

        print("\n[2/2] Inserindo dados de demonstração...")
        seed(db)

        exibir_resumo(db)

    except Exception as exc:
        db.rollback()
        print(f"\n  ERR Erro: {exc}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
    finally:
        db.close()


if __name__ == "__main__":
    main()
