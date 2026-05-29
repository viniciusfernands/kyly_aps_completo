"""
Schemas Pydantic — contratos de request/response da API.
Nomenclatura idêntica aos models Flutter (models.dart).
"""
from typing import Optional
from pydantic import BaseModel
from .models import StatusCaixaEnum, StatusItemEnum, ResultadoColetaEnum, MotivoDivergenciaEnum


# ─── Turno ────────────────────────────────────────────────────────────────────

class TurnoOut(BaseModel):
    id: int
    descricao: str        # era "nome"
    hora_inicio: str
    hora_fim: str

    model_config = {"from_attributes": True}


# ─── Supervisor ───────────────────────────────────────────────────────────────

class SupervisorOut(BaseModel):
    id: int
    codigo_barras: str    # era "codigo"
    nome: str
    turno: TurnoOut

    model_config = {"from_attributes": True}


# ─── Operador ─────────────────────────────────────────────────────────────────

class OperadorOut(BaseModel):
    id: int
    cracha: str
    nome: str

    model_config = {"from_attributes": True}


# ─── Sessao ───────────────────────────────────────────────────────────────────

class SessaoOut(BaseModel):
    id: int
    id_supervisor: int
    id_operador: int
    inicio: str           # era "dt_inicio" (TIMESTAMP) — agora TEXT ISO-8601

    model_config = {"from_attributes": True}


# ─── Auth ─────────────────────────────────────────────────────────────────────

class AuthSupervisorRequest(BaseModel):
    codigo: str           # valor do campo codigo_barras do supervisor

class AuthSupervisorResponse(BaseModel):
    supervisor: SupervisorOut

class AuthOperadorRequest(BaseModel):
    cracha: str
    id_supervisor: int

class AuthOperadorResponse(BaseModel):
    operador: OperadorOut
    sessao: SessaoOut


# ─── Produto ──────────────────────────────────────────────────────────────────

class ProdutoOut(BaseModel):
    id: int
    referencia: str
    cor: str
    tamanho: str
    descricao: str
    # campo "ean" removido

    model_config = {"from_attributes": True}


# ─── Peca ─────────────────────────────────────────────────────────────────────

class PecaOut(BaseModel):
    id: int
    id_produto: int
    codigo_barras: str

    model_config = {"from_attributes": True}


# ─── Endereço ─────────────────────────────────────────────────────────────────

class EnderecoOut(BaseModel):
    id: int
    codigo: str           # ex: "C37.09.6B"
    corredor: str
    secao: str
    posicao_nivel: str

    model_config = {"from_attributes": True}


# ─── Item da Caixa ────────────────────────────────────────────────────────────

class ItemCaixaOut(BaseModel):
    id: int
    qtd_planejada: int
    qtd_coletada: int
    status: StatusItemEnum
    produto: ProdutoOut
    endereco: EnderecoOut

    model_config = {"from_attributes": True}


# ─── Pedido ───────────────────────────────────────────────────────────────────

class PedidoOut(BaseModel):
    id: int
    numero: str           # era "numero_pedido"
    cliente: str
    data_criacao: str     # era "dt_pedido" (TIMESTAMP)
    status: str

    model_config = {"from_attributes": True}


# ─── Caixa ────────────────────────────────────────────────────────────────────

class CaixaOut(BaseModel):
    id: int
    numero_papeleta: str  # era "papeleta"
    tipo: str
    status: StatusCaixaEnum
    pedido: PedidoOut
    itens: list[ItemCaixaOut]

    model_config = {"from_attributes": True}


# ─── Coleta / Bipagem ─────────────────────────────────────────────────────────

class BipagemRequest(BaseModel):
    codigo_barras: str
    id_caixa: int
    id_sessao: int

class BipagemResponse(BaseModel):
    resultado: ResultadoColetaEnum
    mensagem: str
    item: Optional[ItemCaixaOut] = None
    caixa_finalizada: bool = False


# ─── Marcar em falta ──────────────────────────────────────────────────────────

class FaltaRequest(BaseModel):
    id_item_caixa: int
    id_sessao: int

class FaltaResponse(BaseModel):
    ok: bool
    item: ItemCaixaOut
    caixa_finalizada: bool = False


# ─── Salvar como Multi ────────────────────────────────────────────────────────

class MultiRequest(BaseModel):
    id_caixa: int
    id_sessao: int

class MultiResponse(BaseModel):
    ok: bool
    status_caixa: StatusCaixaEnum


# ─── Finalizar ────────────────────────────────────────────────────────────────

class FinalizarRequest(BaseModel):
    id_caixa: int
    id_sessao: int

class FinalizarResponse(BaseModel):
    ok: bool
    status_caixa: StatusCaixaEnum
    total_planejado: int
    total_coletado: int


# ─── Encerrar sessão ──────────────────────────────────────────────────────────

class EncerrarSessaoResponse(BaseModel):
    ok: bool
    fim: str              # era "dt_fim" (datetime) — agora TEXT ISO-8601


# ─── Divergencias ─────────────────────────────────────────────────────────────

class DivergenciaRequest(BaseModel):
    id_sessao: int
    id_produto: Optional[int] = None
    codigo_lido: Optional[str] = None
    motivo: MotivoDivergenciaEnum

class DivergenciaResponse(BaseModel):
    id: int
    id_sessao: int
    motivo: MotivoDivergenciaEnum
    dt_registro: str      # TEXT ISO-8601

    model_config = {"from_attributes": True}


# ─── Estoque alternativo ──────────────────────────────────────────────────────

class EstoqueAlternativoOut(BaseModel):
    endereco: EnderecoOut
    quantidade: int

    model_config = {"from_attributes": True}
