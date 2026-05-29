-- ============================================================
--  Kyly Picking — Schema inicial
--  Rodar no SQL Editor do Supabase (projeto keqvoekvfemfpeztjsqu)
-- ============================================================

-- Enums
CREATE TYPE status_caixa AS ENUM ('aguardando','emColeta','finalizada','parcial','multiSalva');
CREATE TYPE status_item   AS ENUM ('pendente','completo','emFalta');

-- Turnos
CREATE TABLE turnos (
    id          SERIAL PRIMARY KEY,
    nome        VARCHAR(50)  NOT NULL,
    hora_inicio VARCHAR(5)   NOT NULL,
    hora_fim    VARCHAR(5)   NOT NULL
);

-- Supervisores
CREATE TABLE supervisores (
    id       SERIAL PRIMARY KEY,
    codigo   VARCHAR(10)  NOT NULL UNIQUE,
    nome     VARCHAR(100) NOT NULL,
    id_turno INTEGER      NOT NULL REFERENCES turnos(id)
);

-- Operadores
CREATE TABLE operadores (
    id     SERIAL PRIMARY KEY,
    cracha VARCHAR(10)  NOT NULL UNIQUE,
    nome   VARCHAR(100) NOT NULL
);

-- Sessões
CREATE TABLE sessoes (
    id            SERIAL PRIMARY KEY,
    id_supervisor INTEGER   NOT NULL REFERENCES supervisores(id),
    id_operador   INTEGER   NOT NULL REFERENCES operadores(id),
    dt_inicio     TIMESTAMP NOT NULL DEFAULT NOW(),
    dt_fim        TIMESTAMP,
    ativa         BOOLEAN   NOT NULL DEFAULT TRUE
);

-- Produtos
CREATE TABLE produtos (
    id         SERIAL PRIMARY KEY,
    referencia VARCHAR(20)  NOT NULL,
    cor        VARCHAR(10)  NOT NULL,
    tamanho    VARCHAR(10)  NOT NULL,
    descricao  VARCHAR(200) NOT NULL,
    ean        VARCHAR(20)
);

-- Endereços de Estoque
CREATE TABLE enderecos_estoque (
    id       SERIAL PRIMARY KEY,
    corredor VARCHAR(5) NOT NULL,
    modulo   VARCHAR(5) NOT NULL,
    nivel    VARCHAR(5) NOT NULL,
    lado     VARCHAR(2) NOT NULL
);

-- Estoque
CREATE TABLE estoque (
    id          SERIAL PRIMARY KEY,
    id_produto  INTEGER NOT NULL REFERENCES produtos(id),
    id_endereco INTEGER NOT NULL REFERENCES enderecos_estoque(id),
    quantidade  INTEGER NOT NULL DEFAULT 0
);

-- Pedidos
CREATE TABLE pedidos (
    id            SERIAL PRIMARY KEY,
    numero_pedido VARCHAR(20)  NOT NULL UNIQUE,
    cliente       VARCHAR(100) NOT NULL,
    dt_pedido     TIMESTAMP    NOT NULL
);

-- Caixas
CREATE TABLE caixas (
    id        SERIAL PRIMARY KEY,
    papeleta  VARCHAR(20)  NOT NULL UNIQUE,
    id_pedido INTEGER      NOT NULL REFERENCES pedidos(id),
    status    status_caixa NOT NULL DEFAULT 'aguardando'
);

-- Itens da Caixa
CREATE TABLE itens_caixa (
    id            SERIAL PRIMARY KEY,
    id_caixa      INTEGER     NOT NULL REFERENCES caixas(id),
    id_produto    INTEGER     NOT NULL REFERENCES produtos(id),
    id_endereco   INTEGER     NOT NULL REFERENCES enderecos_estoque(id),
    qtd_planejada INTEGER     NOT NULL,
    qtd_coletada  INTEGER     NOT NULL DEFAULT 0,
    status        status_item NOT NULL DEFAULT 'pendente'
);

-- Coletas
CREATE TABLE coletas (
    id            SERIAL PRIMARY KEY,
    id_item_caixa INTEGER     NOT NULL REFERENCES itens_caixa(id),
    id_sessao     INTEGER     NOT NULL REFERENCES sessoes(id),
    dt_coleta     TIMESTAMP   NOT NULL DEFAULT NOW(),
    codigo_lido   VARCHAR(50) NOT NULL
);

-- ============================================================
--  Seed — dados de teste (mesmos do SQLite local do app)
-- ============================================================

INSERT INTO turnos (nome, hora_inicio, hora_fim) VALUES
    ('1º Turno', '06:00', '14:00'),
    ('2º Turno', '14:00', '22:00'),
    ('3º Turno', '22:00', '06:00');

INSERT INTO supervisores (codigo, nome, id_turno) VALUES
    ('SUP001', 'Carlos Supervisor', 1),
    ('SUP002', 'Ana Supervisora',   2),
    ('SUP003', 'Roberto Supervisor',3);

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

INSERT INTO enderecos_estoque (corredor, modulo, nivel, lado) VALUES
    ('C','37','09','6B'),
    ('A','01','02','1B'),
    ('B','02','03','2A'),
    ('C','03','05','3A'),
    ('A','01','01','1A'),
    ('B','02','04','2B'),
    ('D','04','08','1B'),
    ('D','04','07','1A');

INSERT INTO pedidos (numero_pedido, cliente, dt_pedido) VALUES
    ('PED-2024-0001', 'Riachuelo SP',  NOW()),
    ('PED-2024-0002', 'C&A Curitiba',  NOW());

INSERT INTO caixas (papeleta, id_pedido, status) VALUES
    ('CX06772401', 1, 'aguardando'),
    ('CX06772402', 1, 'aguardando'),
    ('CX06772499', 2, 'aguardando'),
    ('CX06772500', 2, 'aguardando');

-- CX06772401 — 5 SKUs, 12 peças
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (1,1,1,2),  -- 2000183-8532-4  × 2
    (1,2,1,2),  -- 2000183-8532-6  × 2
    (1,4,2,3),  -- 2000245-0012-P  × 3
    (1,5,3,3),  -- 2000245-0012-M  × 3
    (1,7,4,2);  -- 2000310-1200-10 × 2

-- CX06772402 — 3 SKUs, 9 peças
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (2,3,5,4),  -- 2000183-8532-8  × 4
    (2,6,6,2),  -- 2000245-0034-G  × 2
    (2,9,7,3);  -- 2000412-5500-2  × 3

-- CX06772499 — 2 SKUs (testar parcial)
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (3,8,8,3),  -- 2000310-1200-12 × 3
    (3,10,5,4); -- 2000412-5500-3  × 4

-- CX06772500 — 2 SKUs (testar multi-andar)
INSERT INTO itens_caixa (id_caixa, id_produto, id_endereco, qtd_planejada) VALUES
    (4,1,1,5),  -- 2000183-8532-4  × 5
    (4,6,6,3);  -- 2000245-0034-G  × 3
