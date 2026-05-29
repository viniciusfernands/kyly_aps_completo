"""
Modelos SQLAlchemy — espelham exatamente as tabelas do Supabase/PostgreSQL.
Nomenclatura idêntica ao schema SQLite do app Flutter (database_helper.dart).
"""
import enum
from sqlalchemy import (
    Boolean, Column, Enum, ForeignKey,
    Integer, String,
)
from sqlalchemy.orm import relationship
from .database import Base


# ─── Enums ────────────────────────────────────────────────────────────────────

class StatusCaixaEnum(str, enum.Enum):
    aguardando = "aguardando"
    emColeta   = "emColeta"
    finalizada = "finalizada"
    parcial    = "parcial"
    multiSalva = "multiSalva"


class StatusItemEnum(str, enum.Enum):
    pendente = "pendente"
    completo = "completo"
    emFalta  = "emFalta"


class ResultadoColetaEnum(str, enum.Enum):
    valida      = "valida"
    skuInvalida = "skuInvalida"
    duplicada   = "duplicada"


class MotivoDivergenciaEnum(str, enum.Enum):
    pecaSuja       = "pecaSuja"
    pecaAmassada   = "pecaAmassada"
    pecaDescasada  = "pecaDescasada"
    pecaSemLeitura = "pecaSemLeitura"
    tagErrada      = "tagErrada"


# ─── Turnos ───────────────────────────────────────────────────────────────────

class Turno(Base):
    __tablename__ = "turnos"

    id          = Column(Integer,    primary_key=True, index=True)
    descricao   = Column(String(50), nullable=False)
    hora_inicio = Column(String(5),  nullable=False)   # "06:00"
    hora_fim    = Column(String(5),  nullable=False)   # "14:00"
    ativo       = Column(Boolean,    nullable=False, default=True)

    supervisores = relationship("Supervisor", back_populates="turno")


# ─── Supervisores ─────────────────────────────────────────────────────────────

class Supervisor(Base):
    __tablename__ = "supervisores"

    id            = Column(Integer,     primary_key=True, index=True)
    id_turno      = Column(Integer,     ForeignKey("turnos.id"), nullable=False)
    codigo_barras = Column(String(10),  unique=True, nullable=False, index=True)
    nome          = Column(String(100), nullable=False)
    ativo         = Column(Boolean,     nullable=False, default=True)

    turno   = relationship("Turno",  back_populates="supervisores")
    sessoes = relationship("Sessao", back_populates="supervisor")


# ─── Operadores ───────────────────────────────────────────────────────────────

class Operador(Base):
    __tablename__ = "operadores"

    id     = Column(Integer,     primary_key=True, index=True)
    cracha = Column(String(10),  unique=True, nullable=False, index=True)
    nome   = Column(String(100), nullable=False)
    ativo  = Column(Boolean,     nullable=False, default=True)

    sessoes = relationship("Sessao", back_populates="operador")


# ─── Sessoes ──────────────────────────────────────────────────────────────────

class Sessao(Base):
    __tablename__ = "sessoes"

    id            = Column(Integer, primary_key=True, index=True)
    id_supervisor = Column(Integer, ForeignKey("supervisores.id"), nullable=False)
    id_operador   = Column(Integer, ForeignKey("operadores.id"),   nullable=False)
    inicio        = Column(String,  nullable=False)   # ISO-8601 TEXT
    fim           = Column(String,  nullable=True)    # ISO-8601 TEXT, null = ativa

    supervisor = relationship("Supervisor", back_populates="sessoes")
    operador   = relationship("Operador",   back_populates="sessoes")
    coletas    = relationship("Coleta",     back_populates="sessao")


# ─── Produtos ─────────────────────────────────────────────────────────────────

class Produto(Base):
    __tablename__ = "produtos"

    id         = Column(Integer,      primary_key=True, index=True)
    referencia = Column(String(20),   nullable=False)
    cor        = Column(String(10),   nullable=False)
    tamanho    = Column(String(10),   nullable=False)
    descricao  = Column(String(200),  nullable=False)

    pecas       = relationship("Peca",      back_populates="produto")
    estoque     = relationship("Estoque",   back_populates="produto")
    itens_caixa = relationship("ItemCaixa", back_populates="produto")


# ─── Pecas ────────────────────────────────────────────────────────────────────

class Peca(Base):
    """Instância física de um produto — cada peça tem código de barras único."""
    __tablename__ = "pecas"

    id             = Column(Integer,    primary_key=True, index=True)
    id_produto     = Column(Integer,    ForeignKey("produtos.id"), nullable=False)
    codigo_barras  = Column(String(50), unique=True, nullable=False, index=True)

    produto = relationship("Produto", back_populates="pecas")


# ─── Enderecos de Estoque ─────────────────────────────────────────────────────

class EnderecoEstoque(Base):
    __tablename__ = "enderecos_estoque"

    id            = Column(Integer,    primary_key=True, index=True)
    codigo        = Column(String(20), unique=True, nullable=False)
    corredor      = Column(String(5),  nullable=False)
    secao         = Column(String(5),  nullable=False)
    posicao_nivel = Column(String(5),  nullable=False)

    estoque     = relationship("Estoque",   back_populates="endereco")
    itens_caixa = relationship("ItemCaixa", back_populates="endereco")


# ─── Estoque ──────────────────────────────────────────────────────────────────

class Estoque(Base):
    __tablename__ = "estoque"

    id          = Column(Integer, primary_key=True, index=True)
    id_produto  = Column(Integer, ForeignKey("produtos.id"),          nullable=False)
    id_endereco = Column(Integer, ForeignKey("enderecos_estoque.id"), nullable=False)
    quantidade  = Column(Integer, nullable=False, default=0)

    produto  = relationship("Produto",        back_populates="estoque")
    endereco = relationship("EnderecoEstoque", back_populates="estoque")


# ─── Pedidos ──────────────────────────────────────────────────────────────────

class Pedido(Base):
    __tablename__ = "pedidos"

    id           = Column(Integer,     primary_key=True, index=True)
    numero       = Column(String(20),  unique=True, nullable=False, index=True)
    cliente      = Column(String(100), nullable=False)
    data_criacao = Column(String,      nullable=False)   # ISO-8601 / date TEXT
    status       = Column(String(10),  nullable=False, default="ABERTO")

    caixas = relationship("Caixa", back_populates="pedido")


# ─── Caixas ───────────────────────────────────────────────────────────────────

class Caixa(Base):
    __tablename__ = "caixas"

    id              = Column(Integer,    primary_key=True, index=True)
    id_pedido       = Column(Integer,    ForeignKey("pedidos.id"), nullable=False)
    numero_papeleta = Column(String(20), unique=True, nullable=False, index=True)
    tipo            = Column(String(10), nullable=False, default="NORMAL")
    status          = Column(
        Enum(StatusCaixaEnum, name="status_caixa"),
        nullable=False,
        default=StatusCaixaEnum.aguardando,
    )
    data_inicio = Column(String, nullable=True)   # ISO-8601 TEXT
    data_fim    = Column(String, nullable=True)   # ISO-8601 TEXT

    pedido      = relationship("Pedido",    back_populates="caixas")
    itens_caixa = relationship("ItemCaixa", back_populates="caixa")


# ─── Itens da Caixa ───────────────────────────────────────────────────────────

class ItemCaixa(Base):
    __tablename__ = "itens_caixa"

    id            = Column(Integer, primary_key=True, index=True)
    id_caixa      = Column(Integer, ForeignKey("caixas.id"),             nullable=False)
    id_produto    = Column(Integer, ForeignKey("produtos.id"),            nullable=False)
    id_endereco   = Column(Integer, ForeignKey("enderecos_estoque.id"),   nullable=False)
    qtd_planejada = Column(Integer, nullable=False)
    qtd_coletada  = Column(Integer, nullable=False, default=0)
    status        = Column(
        Enum(StatusItemEnum, name="status_item"),
        nullable=False,
        default=StatusItemEnum.pendente,
    )

    caixa    = relationship("Caixa",          back_populates="itens_caixa")
    produto  = relationship("Produto",         back_populates="itens_caixa")
    endereco = relationship("EnderecoEstoque", back_populates="itens_caixa")
    coletas  = relationship("Coleta",          back_populates="item_caixa")


# ─── Coletas ──────────────────────────────────────────────────────────────────

class Coleta(Base):
    __tablename__ = "coletas"

    id                 = Column(Integer,    primary_key=True, index=True)
    id_item_caixa      = Column(Integer,    ForeignKey("itens_caixa.id"), nullable=False)
    id_sessao          = Column(Integer,    ForeignKey("sessoes.id"),     nullable=False)
    id_produto         = Column(Integer,    ForeignKey("produtos.id"),    nullable=False)
    codigo_barras_peca = Column(String(50), nullable=False)
    data_hora          = Column(String,     nullable=False)   # ISO-8601 TEXT
    resultado          = Column(
        Enum(ResultadoColetaEnum, name="resultado_coleta"),
        nullable=False,
        default=ResultadoColetaEnum.valida,
    )

    item_caixa = relationship("ItemCaixa", back_populates="coletas")
    sessao     = relationship("Sessao",    back_populates="coletas")


# ─── Divergencias ─────────────────────────────────────────────────────────────

class Divergencia(Base):
    __tablename__ = "divergencias"

    id          = Column(Integer,    primary_key=True, index=True)
    id_sessao   = Column(Integer,    ForeignKey("sessoes.id"),  nullable=False)
    id_produto  = Column(Integer,    ForeignKey("produtos.id"), nullable=True)
    codigo_lido = Column(String(50), nullable=True)
    motivo      = Column(
        Enum(MotivoDivergenciaEnum, name="motivo_divergencia"),
        nullable=False,
    )
    dt_registro = Column(String, nullable=False)   # ISO-8601 TEXT

    sessao  = relationship("Sessao",  backref="divergencias")
    produto = relationship("Produto", backref="divergencias")
