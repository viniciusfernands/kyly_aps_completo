"""
seed_pecas.py — Popula a tabela `pecas` com instâncias físicas de cada produto.

O app Flutter gera códigos de barras no formato:
    {referencia}-{cor}-{tamanho}-{NNNN}
    Ex: 2000183-8532-4-0001

Este script lê todos os produtos do banco, e para cada produto cria N peças
(onde N = max(qtd_planejada) em todos os itens_caixa + uma margem de segurança),
garantindo que qualquer bipagem vinda do app seja resolvida corretamente.

Uso:
    cd backend_app_picking
    python seed_pecas.py
    python seed_pecas.py --limpar   # apaga pecas existentes e recria
"""
import sys
import os
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from dotenv import load_dotenv
load_dotenv()

from sqlalchemy import func
from app.database import SessionLocal
from app.models import Produto, ItemCaixa, Peca


PECAS_POR_PRODUTO_MINIMO = 10   # no mínimo 10 peças por produto


def _barcode(produto: Produto, seq: int) -> str:
    """Monta o código de barras no mesmo formato que o Flutter app usa."""
    return f"{produto.referencia}-{produto.cor}-{produto.tamanho}-{seq:04d}"


def limpar(db):
    n = db.query(func.count(Peca.id)).scalar() or 0
    db.query(Peca).delete(synchronize_session=False)
    db.commit()
    print(f"  OK {n} pecas removidas.")


def seed(db):
    produtos = db.query(Produto).order_by(Produto.id).all()
    if not produtos:
        print("  ERR Nenhum produto encontrado. Rode a migration 003 primeiro.")
        sys.exit(1)

    # Para cada produto, determina quantas peças são necessárias
    # (soma de qtd_planejada em todos os itens_caixa)
    demanda: dict[int, int] = defaultdict(int)
    itens = db.query(ItemCaixa).all()
    for item in itens:
        demanda[item.id_produto] += item.qtd_planejada

    # Verifica quais barcodes já existem (para não duplicar)
    existentes: set[str] = {
        p.codigo_barras
        for p in db.query(Peca.codigo_barras).all()
    }

    total_inseridas = 0
    for prod in produtos:
        n_necessarias = max(demanda.get(prod.id, 0), PECAS_POR_PRODUTO_MINIMO)
        # Adiciona margem de +5 para bipagens de teste além do planejado
        n_necessarias += 5

        seq = 1
        inseridas = 0
        while inseridas < n_necessarias:
            codigo = _barcode(prod, seq)
            seq += 1
            if codigo in existentes:
                continue
            db.add(Peca(id_produto=prod.id, codigo_barras=codigo))
            existentes.add(codigo)
            inseridas += 1
            total_inseridas += 1

    db.commit()

    # Resumo por produto
    print(f"\n  {'Referencia':<12} {'Cor':<8} {'Tam':<6} {'Pecas':>6}")
    print(f"  {'-'*36}")
    contagem = (
        db.query(Produto.referencia, Produto.cor, Produto.tamanho,
                 func.count(Peca.id).label("n"))
        .join(Peca, Peca.id_produto == Produto.id)
        .group_by(Produto.id, Produto.referencia, Produto.cor, Produto.tamanho)
        .order_by(Produto.id)
        .all()
    )
    for ref, cor, tam, n in contagem:
        print(f"  {ref:<12} {cor:<8} {tam:<6} {n:>6}")
    print(f"  {'-'*36}")
    print(f"  {'TOTAL':<26} {total_inseridas:>6}\n")

    print(f"  OK {total_inseridas} peças inseridas na tabela `pecas`.")
    print(f"  O app Flutter agora resolve barcodes no formato REF-COR-TAM-NNNN.")


def main():
    limpar_flag = "--limpar" in sys.argv or "--reset" in sys.argv

    print(f"\n{'='*44}")
    print(f"  Kyly Picking - Seed de Pecas Fisicas")
    print(f"{'='*44}\n")

    db = SessionLocal()
    try:
        if limpar_flag:
            print("[1/2] Limpando pecas existentes...")
            limpar(db)
        else:
            n_atual = db.query(func.count(Peca.id)).scalar() or 0
            if n_atual > 0:
                print(f"  (!) Já existem {n_atual} peças. Use --limpar para recriar.")
                print(f"      Inserindo apenas as que faltam...\n")

        print("[2/2] Inserindo peças físicas...")
        seed(db)

    except Exception as exc:
        db.rollback()
        print(f"\n  ERR {exc}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
    finally:
        db.close()


if __name__ == "__main__":
    main()
