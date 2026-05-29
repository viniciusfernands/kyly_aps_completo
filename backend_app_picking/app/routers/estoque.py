from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session, joinedload

from ..database import get_db
from ..models import Estoque, EnderecoEstoque
from ..schemas import EstoqueAlternativoOut, EnderecoOut

router = APIRouter(prefix="/estoque", tags=["estoque"])


@router.get("/alternativos/{id_produto}", response_model=list[EstoqueAlternativoOut])
def get_enderecos_alternativos(
    id_produto: int,
    id_endereco_excluir: int = Query(..., description="Endereço primário do item — será excluído da lista"),
    db: Session = Depends(get_db),
):
    """
    Retorna todos os endereços com estoque disponível para o produto,
    excluindo o endereço já atribuído ao item da caixa.
    Ordenado por quantidade decrescente.
    """
    registros = (
        db.query(Estoque)
        .options(joinedload(Estoque.endereco))
        .filter(
            Estoque.id_produto == id_produto,
            Estoque.id_endereco != id_endereco_excluir,
            Estoque.quantidade > 0,
        )
        .order_by(Estoque.quantidade.desc())
        .all()
    )

    return [
        EstoqueAlternativoOut(
            endereco=EnderecoOut.model_validate(r.endereco),
            quantidade=r.quantidade,
        )
        for r in registros
    ]
