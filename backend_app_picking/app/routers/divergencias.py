from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Divergencia, Sessao, Produto
from ..schemas import DivergenciaRequest, DivergenciaResponse

router = APIRouter(prefix="/divergencias", tags=["divergencias"])


@router.post("", response_model=DivergenciaResponse, status_code=201)
def registrar_divergencia(body: DivergenciaRequest, db: Session = Depends(get_db)):
    if not db.query(Sessao).filter(Sessao.id == body.id_sessao).first():
        raise HTTPException(status_code=404, detail="Sessão não encontrada.")

    if body.id_produto and not db.query(Produto).filter(Produto.id == body.id_produto).first():
        raise HTTPException(status_code=404, detail="Produto não encontrado.")

    div = Divergencia(
        id_sessao=body.id_sessao,
        id_produto=body.id_produto,
        codigo_lido=body.codigo_lido,
        motivo=body.motivo,
        dt_registro=datetime.now(timezone.utc).isoformat(),  # TEXT ISO-8601
    )
    db.add(div)
    db.commit()
    db.refresh(div)
    return div
