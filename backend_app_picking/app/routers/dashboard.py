"""
Router de dashboard — endpoints que alimentam o painel ao vivo.
Todos os filtros de "hoje" usam LIKE 'YYYY-MM-DD%' sobre os campos TEXT ISO-8601.
"""
from collections import defaultdict
from datetime import date, datetime
from fastapi import APIRouter, Depends
from fastapi.responses import HTMLResponse
from sqlalchemy import func
from sqlalchemy.orm import Session
import os

from ..database import get_db
from ..models import (
    Operador, Sessao, Caixa, Coleta, Divergencia,
    ResultadoColetaEnum, StatusCaixaEnum,
)

router = APIRouter(prefix="/dashboard", tags=["dashboard"])


def _hoje() -> str:
    return date.today().isoformat()


# ─── HTML ─────────────────────────────────────────────────────────────────────

@router.get("", response_class=HTMLResponse, include_in_schema=False)
@router.get("/", response_class=HTMLResponse, include_in_schema=False)
def dashboard_html():
    """Serve o painel HTML diretamente da rota /dashboard."""
    html_path = os.path.join(
        os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
        "dashboard.html",
    )
    with open(html_path, encoding="utf-8") as f:
        return f.read()


# ─── KPIs ─────────────────────────────────────────────────────────────────────

@router.get("/resumo")
def resumo(db: Session = Depends(get_db)):
    hoje = _hoje()

    pecas_coletadas = db.query(func.count(Coleta.id)).filter(
        Coleta.resultado == ResultadoColetaEnum.valida,
        Coleta.data_hora.like(f"{hoje}%"),
    ).scalar() or 0

    total_bipes = db.query(func.count(Coleta.id)).filter(
        Coleta.data_hora.like(f"{hoje}%"),
    ).scalar() or 0

    bipes_erro = db.query(func.count(Coleta.id)).filter(
        Coleta.resultado != ResultadoColetaEnum.valida,
        Coleta.data_hora.like(f"{hoje}%"),
    ).scalar() or 0

    taxa_acerto = round(pecas_coletadas / total_bipes * 100, 1) if total_bipes > 0 else 0.0

    caixas_finalizadas = db.query(func.count(Caixa.id)).filter(
        Caixa.status == StatusCaixaEnum.finalizada,
    ).scalar() or 0

    caixas_parciais = db.query(func.count(Caixa.id)).filter(
        Caixa.status == StatusCaixaEnum.parcial,
    ).scalar() or 0

    caixas_em_coleta = db.query(func.count(Caixa.id)).filter(
        Caixa.status == StatusCaixaEnum.emColeta,
    ).scalar() or 0

    divergencias_hoje = db.query(func.count(Divergencia.id)).filter(
        Divergencia.dt_registro.like(f"{hoje}%"),
    ).scalar() or 0

    operadores_ativos = db.query(
        func.count(func.distinct(Sessao.id_operador))
    ).filter(
        Sessao.inicio.like(f"{hoje}%"),
    ).scalar() or 0

    return {
        "data": hoje,
        "pecas_coletadas": pecas_coletadas,
        "total_bipes": total_bipes,
        "bipes_erro": bipes_erro,
        "taxa_acerto": taxa_acerto,
        "caixas_finalizadas": caixas_finalizadas,
        "caixas_parciais": caixas_parciais,
        "caixas_em_coleta": caixas_em_coleta,
        "divergencias_hoje": divergencias_hoje,
        "operadores_ativos": operadores_ativos,
    }


# ─── Status das Caixas ────────────────────────────────────────────────────────

@router.get("/caixas-status")
def caixas_status(db: Session = Depends(get_db)):
    rows = db.query(Caixa.status, func.count(Caixa.id)).group_by(Caixa.status).all()
    mapa = {s: 0 for s in ["aguardando", "emColeta", "finalizada", "parcial", "multiSalva"]}
    for status, count in rows:
        mapa[status.value] = count
    return [{"status": k, "count": v} for k, v in mapa.items()]


# ─── Produtividade por Operador ───────────────────────────────────────────────

@router.get("/produtividade")
def produtividade(db: Session = Depends(get_db)):
    hoje = _hoje()
    rows = (
        db.query(Operador.nome, func.count(Coleta.id).label("pecas"))
        .join(Sessao, Sessao.id_operador == Operador.id)
        .join(Coleta, Coleta.id_sessao == Sessao.id)
        .filter(
            Coleta.resultado == ResultadoColetaEnum.valida,
            Coleta.data_hora.like(f"{hoje}%"),
        )
        .group_by(Operador.id, Operador.nome)
        .order_by(func.count(Coleta.id).desc())
        .all()
    )
    return [{"operador": nome.split()[0], "pecas": pecas} for nome, pecas in rows]


# ─── Timeline (coletas por hora) ──────────────────────────────────────────────

@router.get("/timeline")
def timeline(db: Session = Depends(get_db)):
    hoje = _hoje()
    rows = db.query(Coleta.data_hora, Coleta.resultado).filter(
        Coleta.data_hora.like(f"{hoje}%"),
    ).all()

    validas: dict[int, int] = defaultdict(int)
    erros:   dict[int, int] = defaultdict(int)

    for data_hora, resultado in rows:
        try:
            hora = int(data_hora[11:13])
        except (ValueError, IndexError):
            continue
        if resultado == ResultadoColetaEnum.valida:
            validas[hora] += 1
        else:
            erros[hora] += 1

    hora_atual = datetime.now().hour
    inicio = min(list(validas.keys()) + list(erros.keys()) + [6])
    horas = list(range(inicio, max(hora_atual + 1, inicio + 1)))

    return [
        {
            "hora": f"{h:02d}:00",
            "validas": validas.get(h, 0),
            "erros": erros.get(h, 0),
        }
        for h in horas
    ]


# ─── Divergências por Motivo ──────────────────────────────────────────────────

@router.get("/divergencias")
def divergencias(db: Session = Depends(get_db)):
    hoje = _hoje()
    rows = (
        db.query(Divergencia.motivo, func.count(Divergencia.id))
        .filter(Divergencia.dt_registro.like(f"{hoje}%"))
        .group_by(Divergencia.motivo)
        .all()
    )
    return [{"motivo": m.value, "count": c} for m, c in rows]  # enum ASCII, label no frontend


# ─── Últimas Coletas ──────────────────────────────────────────────────────────

@router.get("/ultimas-coletas")
def ultimas_coletas(db: Session = Depends(get_db)):
    rows = (
        db.query(Coleta, Operador.nome)
        .join(Sessao,   Coleta.id_sessao    == Sessao.id)
        .join(Operador, Sessao.id_operador  == Operador.id)
        .order_by(Coleta.data_hora.desc())
        .limit(14)
        .all()
    )
    return [
        {
            "hora":      col.data_hora[11:19] if len(col.data_hora) >= 19 else col.data_hora,
            "operador":  nome.split()[0],
            "codigo":    col.codigo_barras_peca[-14:] if len(col.codigo_barras_peca) > 14 else col.codigo_barras_peca,
            "resultado": col.resultado.value,   # enum ASCII: valida | skuInvalida | duplicada
            "valida":    col.resultado == ResultadoColetaEnum.valida,
        }
        for col, nome in rows
    ]
