-- ============================================================
--  Kyly Picking — Migration 003: alinhamento total com Flutter
--  Recria todas as tabelas e enums para espelhar exatamente
--  o schema SQLite do app (database_helper.dart v4).
--
--  ATENÇÃO: destrói e recria todos os dados de dev.
--           Executar no SQL Editor do Supabase.
-- ============================================================

-- ── 1. Remover tabelas na ordem inversa de dependência ───────────────────────
DROP TABLE IF EXISTS divergencias   CASCADE;
DROP TABLE IF EXISTS coletas        CASCADE;
DROP TABLE IF EXISTS itens_caixa    CASCADE;
DROP TABLE IF EXISTS caixas         CASCADE;
DROP TABLE IF EXISTS pedidos        CASCADE;
DROP TABLE IF EXISTS estoque        CASCADE;
DROP TABLE IF EXISTS pecas          CASCADE;
DROP TABLE IF EXISTS enderecos_estoque CASCADE;
DROP TABLE IF EXISTS produtos       CASCADE;
DROP TABLE IF EXISTS sessoes        CASCADE;
DROP TABLE IF EXISTS operadores     CASCADE;
DROP TABLE IF EXISTS supervisores   CASCADE;
DROP TABLE IF EXISTS turnos         CASCADE;

-- ── 2. Remover enums antigos ──────────────────────────────────────────────────
DROP TYPE IF EXISTS status_caixa        CASCADE;
DROP TYPE IF EXISTS status_item         CASCADE;
DROP TYPE IF EXISTS resultado_coleta    CASCADE;
DROP TYPE IF EXISTS motivo_divergencia  CASCADE;

-- ── 3. Recriar enums alinhados ao Flutter ────────────────────────────────────
CREATE TYPE status_caixa AS ENUM (
    'aguardando', 'emColeta', 'finalizada', 'parcial', 'multiSalva'
);

CREATE TYPE status_item AS ENUM (
    'pendente', 'completo', 'emFalta'
);

-- ResultadoColeta: valida / skuInvalida / duplicada  (sem "ok", "erro")
CREATE TYPE resultado_coleta AS ENUM (
    'valida', 'skuInvalida', 'duplicada'
);

-- MotivoDivergencia: camelCase (não SCREAMING_SNAKE_CASE)
CREATE TYPE motivo_divergencia AS ENUM (
    'pecaSuja', 'pecaAmassada', 'pecaDescasada', 'pecaSemLeitura', 'tagErrada'
);

-- ── 4. Recriar tabelas ────────────────────────────────────────────────────────

CREATE TABLE turnos (
    id          SERIAL      PRIMARY KEY,
    descricao   VARCHAR(50) NOT NULL,          -- era "nome"
    hora_inicio VARCHAR(5)  NOT NULL,
    hora_fim    VARCHAR(5)  NOT NULL,
    ativo       BOOLEAN     NOT NULL DEFAULT TRUE
);

CREATE TABLE supervisores (
    id            SERIAL      PRIMARY KEY,
    id_turno      INTEGER     NOT NULL REFERENCES turnos(id),
    codigo_barras VARCHAR(10) NOT NULL UNIQUE,  -- era "codigo"
    nome          VARCHAR(100) NOT NULL,
    ativo         BOOLEAN     NOT NULL DEFAULT TRUE
);

CREATE TABLE operadores (
    id     SERIAL       PRIMARY KEY,
    cracha VARCHAR(10)  NOT NULL UNIQUE,
    nome   VARCHAR(100) NOT NULL,
    ativo  BOOLEAN      NOT NULL DEFAULT TRUE
);

-- Sessao: sem campo "ativa"; inicio/fim são TEXT ISO-8601 (como no SQLite)
CREATE TABLE sessoes (
    id            SERIAL  PRIMARY KEY,
    id_supervisor INTEGER NOT NULL REFERENCES supervisores(id),
    id_operador   INTEGER NOT NULL REFERENCES operadores(id),
    inicio        TEXT    NOT NULL,
    fim           TEXT                          -- NULL = sessão ativa
);

CREATE TABLE produtos (
    id         SERIAL        PRIMARY KEY,
    referencia VARCHAR(20)   NOT NULL,
    cor        VARCHAR(10)   NOT NULL,
    tamanho    VARCHAR(10)   NOT NULL,
    descricao  VARCHAR(200)  NOT NULL
    -- campo "ean" removido
);

-- Tabela de peças físicas (nova — alinhada com Flutter v4)
CREATE TABLE pecas (
    id            SERIAL      PRIMARY KEY,
    id_produto    INTEGER     NOT NULL REFERENCES produtos(id) ON DELETE RESTRICT,
    codigo_barras VARCHAR(50) NOT NULL UNIQUE
);
CREATE INDEX idx_pecas_codigo ON pecas(codigo_barras);

-- Endereços: estrutura alinhada ao Flutter (codigo + corredor/secao/posicao_nivel)
CREATE TABLE enderecos_estoque (
    id            SERIAL      PRIMARY KEY,
    codigo        VARCHAR(20) NOT NULL UNIQUE,  -- ex: "C37.09.6B"
    corredor      VARCHAR(5)  NOT NULL,
    secao         VARCHAR(5)  NOT NULL,
    posicao_nivel VARCHAR(5)  NOT NULL
);

CREATE TABLE estoque (
    id          SERIAL  PRIMARY KEY,
    id_produto  INTEGER NOT NULL REFERENCES produtos(id),
    id_endereco INTEGER NOT NULL REFERENCES enderecos_estoque(id),
    quantidade  INTEGER NOT NULL DEFAULT 0
);

-- Pedidos: numero (era numero_pedido) / data_criacao (era dt_pedido) / status
CREATE TABLE pedidos (
    id           SERIAL       PRIMARY KEY,
    numero       VARCHAR(20)  NOT NULL UNIQUE,
    cliente      VARCHAR(100) NOT NULL,
    data_criacao TEXT         NOT NULL,
    status       VARCHAR(10)  NOT NULL DEFAULT 'ABERTO'
);

-- Caixas: numero_papeleta (era papeleta) / tipo / data_inicio / data_fim (TEXT)
CREATE TABLE caixas (
    id              SERIAL       PRIMARY KEY,
    id_pedido       INTEGER      NOT NULL REFERENCES pedidos(id),
    numero_papeleta VARCHAR(20)  NOT NULL UNIQUE,
    tipo            VARCHAR(10)  NOT NULL DEFAULT 'NORMAL',
    status          status_caixa NOT NULL DEFAULT 'aguardando',
    data_inicio     TEXT,
    data_fim        TEXT
);

CREATE TABLE itens_caixa (
    id            SERIAL      PRIMARY KEY,
    id_caixa      INTEGER     NOT NULL REFERENCES caixas(id),
    id_produto    INTEGER     NOT NULL REFERENCES produtos(id),
    id_endereco   INTEGER     NOT NULL REFERENCES enderecos_estoque(id),
    qtd_planejada INTEGER     NOT NULL,
    qtd_coletada  INTEGER     NOT NULL DEFAULT 0,
    status        status_item NOT NULL DEFAULT 'pendente'
);

-- Coletas: codigo_barras_peca (era codigo_lido) / data_hora (era dt_coleta)
--          + id_produto adicionado para rastreabilidade direta
CREATE TABLE coletas (
    id                 SERIAL          PRIMARY KEY,
    id_item_caixa      INTEGER         NOT NULL REFERENCES itens_caixa(id),
    id_sessao          INTEGER         NOT NULL REFERENCES sessoes(id),
    id_produto         INTEGER         NOT NULL REFERENCES produtos(id),
    codigo_barras_peca VARCHAR(50)     NOT NULL,
    data_hora          TEXT            NOT NULL,
    resultado          resultado_coleta NOT NULL DEFAULT 'valida'
);

CREATE TABLE divergencias (
    id          SERIAL             PRIMARY KEY,
    id_sessao   INTEGER            NOT NULL REFERENCES sessoes(id),
    id_produto  INTEGER                     REFERENCES produtos(id),
    codigo_lido VARCHAR(50),
    motivo      motivo_divergencia NOT NULL,
    dt_registro TEXT               NOT NULL
);

-- ── 5. Índices de performance ─────────────────────────────────────────────────
CREATE INDEX idx_itens_caixa_status  ON itens_caixa(id_caixa, status);
CREATE INDEX idx_coletas_item        ON coletas(id_item_caixa);
CREATE INDEX idx_coletas_resultado   ON coletas(codigo_barras_peca, resultado);
CREATE INDEX idx_sessoes_operador    ON sessoes(id_operador) WHERE fim IS NULL;

-- ── 6. Seed — mesmos dados de dev do SQLite local ─────────────────────────────

INSERT INTO turnos (descricao, hora_inicio, hora_fim) VALUES
    ('1º Turno', '06:00', '14:00'),
    ('2º Turno', '14:00', '22:00'),
    ('3º Turno', '22:00', '06:00');

INSERT INTO supervisores (id_turno, codigo_barras, nome) VALUES
    (1, 'SUP001', 'Carlos Supervisor'),
    (2, 'SUP002', 'Ana Supervisora'),
    (3, 'SUP003', 'Roberto Supervisor');

INSERT INTO operadores (cracha, nome) VALUES
    ('OP001', 'Lucas Silva'),
    ('OP002', 'Maria Souza'),
    ('OP003', 'João Santos'),
    ('OP004', 'Ana Lima');

INSERT INTO produtos (referencia, cor, tamanho, descricao) VALUES
    ('2000183','8532','4',  'Vestido Floral Infantil'),
    ('2000183','8532','6',  'Vestido Floral Infantil'),
    ('2000183','8532','8',  'Vestido Floral Infantil'),
    ('2000245','0012','P',  'Camiseta Básica Feminina'),
    ('2000245','0012','M',  'Camiseta Básica Feminina'),
    ('2000245','0034','G',  'Camiseta Básica Feminina'),
    ('2000310','1200','10', 'Calça Jeans Infantil'),
    ('2000310','1200','12', 'Calça Jeans Infantil'),
    ('2000412','5500','2',  'Body Bebê Manga Curta'),
    ('2000412','5500','3',  'Body Bebê Manga Curta');

-- Peças físicas (código único por peça, mesmo formato do seed Flutter)
-- Produto 1: 2000183-8532-4 (10 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 1, '2000183-8532-4-' || LPAD(n::text,4,'0') FROM generate_series(1,10) n;
-- Produto 2: 2000183-8532-6 (5 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 2, '2000183-8532-6-' || LPAD(n::text,4,'0') FROM generate_series(1,5) n;
-- Produto 3: 2000183-8532-8 (6 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 3, '2000183-8532-8-' || LPAD(n::text,4,'0') FROM generate_series(1,6) n;
-- Produto 4: 2000245-0012-P (5 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 4, '2000245-0012-P-' || LPAD(n::text,4,'0') FROM generate_series(1,5) n;
-- Produto 5: 2000245-0012-M (5 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 5, '2000245-0012-M-' || LPAD(n::text,4,'0') FROM generate_series(1,5) n;
-- Produto 6: 2000245-0034-G (8 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 6, '2000245-0034-G-' || LPAD(n::text,4,'0') FROM generate_series(1,8) n;
-- Produto 7: 2000310-1200-10 (4 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 7, '2000310-1200-10-' || LPAD(n::text,4,'0') FROM generate_series(1,4) n;
-- Produto 8: 2000310-1200-12 (5 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 8, '2000310-1200-12-' || LPAD(n::text,4,'0') FROM generate_series(1,5) n;
-- Produto 9: 2000412-5500-2 (5 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 9, '2000412-5500-2-' || LPAD(n::text,4,'0') FROM generate_series(1,5) n;
-- Produto 10: 2000412-5500-3 (6 peças)
INSERT INTO pecas (id_produto, codigo_barras)
SELECT 10, '2000412-5500-3-' || LPAD(n::text,4,'0') FROM generate_series(1,6) n;

INSERT INTO enderecos_estoque (codigo, corredor, secao, posicao_nivel) VALUES
    ('A01.01.1A', 'A01', '01', '1A'),
    ('A01.02.1B', 'A01', '02', '1B'),
    ('B02.03.2A', 'B02', '03', '2A'),
    ('B02.04.2B', 'B02', '04', '2B'),
    ('C03.05.3A', 'C03', '05', '3A'),
    ('C37.09.6B', 'C37', '09', '6B'),
    ('D04.07.1A', 'D04', '07', '1A'),
    ('D04.08.1B', 'D04', '08', '1B');

INSERT INTO estoque (id_produto, id_endereco, quantidade) VALUES
    (1,6,15),(2,6,10),(3,1,8),(4,2,20),(5,3,18),
    (6,4,12),(7,5,25),(8,7,14),(9,8,30),(10,1,22);

INSERT INTO pedidos (numero, cliente, data_criacao, status) VALUES
    ('PED-2026-001', 'Riachuelo SP', '2026-05-21', 'ABERTO'),
    ('PED-2026-002', 'C&A Curitiba',  '2026-05-21', 'ABERTO');

INSERT INTO caixas (id_pedido, numero_papeleta, tipo, status) VALUES
    (1, 'CX06772401', 'NORMAL', 'aguardando'),
    (1, 'CX06772402', 'NORMAL', 'aguardando'),
    (2, 'CX06772499', 'NORMAL', 'aguardando'),
    (2, 'CX06772500', 'MULTI',  'aguardando');

-- CX06772401 — 5 SKUs
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (1,1,6,2),(1,2,6,2),(1,4,2,3),(1,5,3,3),(1,7,5,2);

-- CX06772402 — 3 SKUs
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (2,3,1,4),(2,6,4,2),(2,9,8,3);

-- CX06772499 — 2 SKUs
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (3,8,7,3),(3,10,1,4);

-- CX06772500 — 2 SKUs (multi)
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (4,1,6,5),(4,6,4,3);
