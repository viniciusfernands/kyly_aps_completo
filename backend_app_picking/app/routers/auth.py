from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Supervisor, Operador, Sessao
from ..schemas import (
    AuthSupervisorRequest, AuthSupervisorResponse,
    AuthOperadorRequest,   AuthOperadorResponse,
    EncerrarSessaoResponse,
)

router = APIRouter(prefix="/auth", tags=["auth"])


# POST /auth/supervisor
@router.post("/supervisor", response_model=AuthSupervisorResponse)
def login_supervisor(body: AuthSupervisorRequest, db: Session = Depends(get_db)):
    supervisor = (
        db.query(Supervisor)
        .filter(Supervisor.codigo_barras == body.codigo.upper())
        .first()
    )
    if not supervisor:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Supervisor não encontrado.",
        )
    return AuthSupervisorResponse(supervisor=supervisor)


# POST /auth/operador
@router.post("/operador", response_model=AuthOperadorResponse)
def login_operador(body: AuthOperadorRequest, db: Session = Depends(get_db)):
    operador = (
        db.query(Operador)
        .filter(Operador.cracha == body.cracha.upper())
        .first()
    )
    if not operador:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Operador não encontrado.",
        )

    # Encerra sessão anterior aberta (fim IS NULL) se houver
    sessao_anterior = (
        db.query(Sessao)
        .filter(Sessao.id_operador == operador.id, Sessao.fim.is_(None))
        .first()
    )
    if sessao_anterior:
        sessao_anterior.fim = datetime.now(timezone.utc).isoformat()
        db.commit()

    # Cria nova sessão com campo "inicio" TEXT ISO-8601
    sessao = Sessao(
        id_supervisor=body.id_supervisor,
        id_operador=operador.id,
        inicio=datetime.now(timezone.utc).isoformat(),
    )
    db.add(sessao)
    db.commit()
    db.refresh(sessao)

    return AuthOperadorResponse(operador=operador, sessao=sessao)


# DELETE /auth/sessao/{id}
@router.delete("/sessao/{id_sessao}", response_model=EncerrarSessaoResponse)
def encerrar_sessao(id_sessao: int, db: Session = Depends(get_db)):
    sessao = db.query(Sessao).filter(Sessao.id == id_sessao).first()
    if not sessao:
        raise HTTPException(status_code=404, detail="Sessão não encontrada.")

    fim = datetime.now(timezone.utc).isoformat()
    sessao.fim = fim
    db.commit()

    return EncerrarSessaoResponse(ok=True, fim=fim)
