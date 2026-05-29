from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload

from ..database import get_db
from ..models import Caixa, ItemCaixa
from ..schemas import CaixaOut, ItemCaixaOut

router = APIRouter(prefix="/caixas", tags=["caixas"])


# GET /caixas/{numero_papeleta}
@router.get("/{numero_papeleta}", response_model=CaixaOut)
def get_caixa(numero_papeleta: str, db: Session = Depends(get_db)):
    caixa = (
        db.query(Caixa)
        .options(
            joinedload(Caixa.pedido),
            joinedload(Caixa.itens_caixa).joinedload(ItemCaixa.produto),
            joinedload(Caixa.itens_caixa).joinedload(ItemCaixa.endereco),
        )
        .filter(Caixa.numero_papeleta == numero_papeleta.upper())
        .first()
    )

    if not caixa:
        raise HTTPException(status_code=404, detail="Caixa não encontrada.")

    return CaixaOut(
        id=caixa.id,
        numero_papeleta=caixa.numero_papeleta,
        tipo=caixa.tipo,
        status=caixa.status,
        pedido=caixa.pedido,
        itens=caixa.itens_caixa,
    )
