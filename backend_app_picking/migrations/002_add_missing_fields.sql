-- ============================================================
--  Kyly Picking — Migration 002: campos faltantes + divergencias
-- ============================================================

-- 1. Adicionar datas de início e fim na tabela caixas
ALTER TABLE caixas
    ADD COLUMN IF NOT EXISTS dt_inicio TIMESTAMP,
    ADD COLUMN IF NOT EXISTS dt_fim    TIMESTAMP;

-- 2. Criar enum resultado_coleta e adicionar coluna em coletas
DO $$ BEGIN
    CREATE TYPE resultado_coleta AS ENUM ('ok', 'duplicado', 'erro');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

ALTER TABLE coletas
    ADD COLUMN IF NOT EXISTS resultado resultado_coleta NOT NULL DEFAULT 'ok';

-- 3. Criar enum motivo_divergencia
DO $$ BEGIN
    CREATE TYPE motivo_divergencia AS ENUM (
        'PECA_SUJA',
        'PECA_AMASSADA',
        'PECA_DESCASADA',
        'PECA_SEM_LEITURA',
        'TAG_ERRADA'
    );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- 4. Criar tabela divergencias (peças com defeito → cestinhos)
CREATE TABLE IF NOT EXISTS divergencias (
    id          SERIAL          PRIMARY KEY,
    id_sessao   INTEGER         NOT NULL REFERENCES sessoes(id),
    id_produto  INTEGER                  REFERENCES produtos(id),
    codigo_lido VARCHAR(50),
    motivo      motivo_divergencia NOT NULL,
    dt_registro TIMESTAMP       NOT NULL DEFAULT NOW()
);

-- 5. Ativar ean como campo indexado em produtos (já existia, apenas indexar)
CREATE INDEX IF NOT EXISTS idx_produtos_ean ON produtos(ean) WHERE ean IS NOT NULL;

-- 6. Índices de performance para queries de picking
CREATE INDEX IF NOT EXISTS idx_itens_caixa_status   ON itens_caixa(id_caixa, status);
CREATE INDEX IF NOT EXISTS idx_coletas_item         ON coletas(id_item_caixa);
CREATE INDEX IF NOT EXISTS idx_sessoes_ativa        ON sessoes(ativa) WHERE ativa = TRUE;
