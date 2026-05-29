"""
Entry point Vercel — também serve para rodar localmente com uvicorn.
"""
import sys
import os

# Garante que o pacote 'app' seja encontrado tanto no Vercel quanto localmente
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import auth, caixas, coleta, divergencias, estoque, sync, dashboard

app = FastAPI(
    title="Kyly Picking API",
    description="Backend do app de picking do Grupo Kyly.",
    version="0.3.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(caixas.router)
app.include_router(coleta.router)
app.include_router(divergencias.router)
app.include_router(estoque.router)
app.include_router(sync.router)
app.include_router(dashboard.router)


@app.get("/", tags=["health"])
def health():
    return {"status": "ok", "app": "Kyly Picking API"}
