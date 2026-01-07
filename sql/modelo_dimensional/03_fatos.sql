-- =====================================================
-- TABELAS FATO - DATA WAREHOUSE BI CEREALISTA
-- Integracao com Senior ERP XT
-- =====================================================

USE [DW_Cerealista]
GO

-- =====================================================
-- FATO_FINANCEIRO - Titulos a Pagar e Receber
-- Granularidade: Um registro por titulo/parcela
-- =====================================================
IF OBJECT_ID('dw.FATO_FINANCEIRO', 'U') IS NOT NULL
    DROP TABLE dw.FATO_FINANCEIRO;
GO

CREATE TABLE dw.FATO_FINANCEIRO (
    -- Chave primaria
    sk_titulo               BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Chaves naturais do ERP
    codigo_titulo           VARCHAR(20) NOT NULL,       -- Numero do titulo no Senior
    sequencia_parcela       INT NOT NULL DEFAULT 1,     -- Parcela
    codigo_empresa          VARCHAR(10) NOT NULL,       -- Empresa no Senior

    -- Chaves estrangeiras (dimensoes)
    sk_data_emissao         INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_data_vencimento      INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_data_baixa           INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_TEMPO(sk_data),
    sk_data_previsao        INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_TEMPO(sk_data),
    sk_pessoa               INT NOT NULL REFERENCES dw.DIM_PESSOA(sk_pessoa),
    sk_centro_custo         INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_CENTRO_CUSTO(sk_centro_custo),
    sk_filial               INT NOT NULL REFERENCES dw.DIM_FILIAL(sk_filial),
    sk_conta_contabil       INT NULL,
    sk_forma_pagamento      INT NULL,

    -- Atributos degenerados
    tipo_titulo             VARCHAR(1) NOT NULL,        -- P=Pagar, R=Receber
    especie                 VARCHAR(10) NULL,           -- DP, NF, FAT, etc.
    portador                VARCHAR(50) NULL,           -- Banco/Portador
    numero_documento        VARCHAR(50) NULL,           -- Numero NF/Documento origem
    historico               VARCHAR(500) NULL,          -- Historico do titulo

    -- Metricas
    valor_original          DECIMAL(15,2) NOT NULL,     -- Valor original do titulo
    valor_juros             DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_multa             DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_desconto          DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_acrescimo         DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_pago              DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_aberto            DECIMAL(15,2) NOT NULL,     -- Valor em aberto

    -- Indicadores calculados
    dias_atraso             INT NOT NULL DEFAULT 0,     -- Dias de atraso no pagamento
    dias_ate_vencimento     INT NOT NULL DEFAULT 0,     -- Dias ate o vencimento

    -- Status
    status                  VARCHAR(20) NOT NULL,       -- Aberto, Baixado, Parcial, Cancelado
    flag_vencido            BIT NOT NULL DEFAULT 0,     -- 1=Vencido
    flag_baixado            BIT NOT NULL DEFAULT 0,     -- 1=Baixado totalmente

    -- Controle
    data_carga              DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

-- Indices para performance
CREATE INDEX IX_FATO_FIN_DATA_VENC ON dw.FATO_FINANCEIRO(sk_data_vencimento);
CREATE INDEX IX_FATO_FIN_DATA_EMI ON dw.FATO_FINANCEIRO(sk_data_emissao);
CREATE INDEX IX_FATO_FIN_PESSOA ON dw.FATO_FINANCEIRO(sk_pessoa);
CREATE INDEX IX_FATO_FIN_FILIAL ON dw.FATO_FINANCEIRO(sk_filial);
CREATE INDEX IX_FATO_FIN_TIPO ON dw.FATO_FINANCEIRO(tipo_titulo);
CREATE INDEX IX_FATO_FIN_STATUS ON dw.FATO_FINANCEIRO(status);
CREATE INDEX IX_FATO_FIN_CODIGO ON dw.FATO_FINANCEIRO(codigo_titulo, sequencia_parcela, codigo_empresa);
GO

-- =====================================================
-- FATO_VENDAS - Notas Fiscais de Saida
-- Granularidade: Um registro por item de nota fiscal
-- =====================================================
IF OBJECT_ID('dw.FATO_VENDAS', 'U') IS NOT NULL
    DROP TABLE dw.FATO_VENDAS;
GO

CREATE TABLE dw.FATO_VENDAS (
    -- Chave primaria
    sk_venda                BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Chaves naturais do ERP
    numero_nf               VARCHAR(20) NOT NULL,       -- Numero da nota fiscal
    serie_nf                VARCHAR(5) NOT NULL,        -- Serie da NF
    sequencia_item          INT NOT NULL,               -- Sequencia do item
    codigo_empresa          VARCHAR(10) NOT NULL,       -- Empresa no Senior

    -- Chaves estrangeiras (dimensoes)
    sk_data                 INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_cliente              INT NOT NULL REFERENCES dw.DIM_PESSOA(sk_pessoa),
    sk_produto              INT NOT NULL REFERENCES dw.DIM_PRODUTO(sk_produto),
    sk_safra                INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_SAFRA(sk_safra),
    sk_filial               INT NOT NULL REFERENCES dw.DIM_FILIAL(sk_filial),
    sk_centro_custo         INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_CENTRO_CUSTO(sk_centro_custo),

    -- Atributos degenerados
    cfop                    VARCHAR(5) NOT NULL,        -- CFOP da operacao
    tipo_operacao           VARCHAR(50) NULL,           -- Venda, Devolucao, Transferencia
    pedido_origem           VARCHAR(20) NULL,           -- Numero do pedido de venda
    contrato_origem         VARCHAR(20) NULL,           -- Numero do contrato
    observacao              VARCHAR(500) NULL,          -- Observacoes

    -- Quantidades
    quantidade_kg           DECIMAL(15,3) NOT NULL,     -- Quantidade em kg
    quantidade_sacas        DECIMAL(15,3) NOT NULL,     -- Quantidade em sacas (60kg)

    -- Valores unitarios
    valor_unitario_kg       DECIMAL(15,6) NOT NULL,     -- Preco por kg
    valor_unitario_saca     DECIMAL(15,4) NOT NULL,     -- Preco por saca
    custo_medio_kg          DECIMAL(15,6) NOT NULL DEFAULT 0, -- Custo medio por kg
    custo_medio_saca        DECIMAL(15,4) NOT NULL DEFAULT 0, -- Custo medio por saca

    -- Valores totais brutos
    valor_bruto             DECIMAL(15,2) NOT NULL,     -- Valor bruto da venda

    -- Impostos
    base_icms               DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_icms              DECIMAL(15,2) NOT NULL DEFAULT 0,
    aliquota_icms           DECIMAL(5,2) NOT NULL DEFAULT 0,
    valor_icms_st           DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_ipi               DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_pis               DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_cofins            DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_funrural          DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_total_impostos    DECIMAL(15,2) NOT NULL DEFAULT 0,

    -- Despesas
    valor_frete             DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_seguro            DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_outras_despesas   DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_desconto          DECIMAL(15,2) NOT NULL DEFAULT 0,

    -- Valores liquidos
    valor_liquido           DECIMAL(15,2) NOT NULL,     -- Valor liquido
    valor_contabil          DECIMAL(15,2) NOT NULL,     -- Valor total da NF

    -- Custos e Margens
    custo_total             DECIMAL(15,2) NOT NULL DEFAULT 0,
    margem_bruta            DECIMAL(15,2) NOT NULL DEFAULT 0,  -- Valor liquido - Custo
    margem_bruta_perc       DECIMAL(8,4) NOT NULL DEFAULT 0,   -- Margem %
    margem_por_saca         DECIMAL(15,4) NOT NULL DEFAULT 0,  -- Margem / Sacas

    -- Controle
    data_carga              DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

-- Indices para performance
CREATE INDEX IX_FATO_VEN_DATA ON dw.FATO_VENDAS(sk_data);
CREATE INDEX IX_FATO_VEN_CLIENTE ON dw.FATO_VENDAS(sk_cliente);
CREATE INDEX IX_FATO_VEN_PRODUTO ON dw.FATO_VENDAS(sk_produto);
CREATE INDEX IX_FATO_VEN_SAFRA ON dw.FATO_VENDAS(sk_safra);
CREATE INDEX IX_FATO_VEN_FILIAL ON dw.FATO_VENDAS(sk_filial);
CREATE INDEX IX_FATO_VEN_NF ON dw.FATO_VENDAS(numero_nf, serie_nf, codigo_empresa);
GO

-- =====================================================
-- FATO_COMPRAS - Notas Fiscais de Entrada / Romaneios
-- Granularidade: Um registro por item de nota/romaneio
-- =====================================================
IF OBJECT_ID('dw.FATO_COMPRAS', 'U') IS NOT NULL
    DROP TABLE dw.FATO_COMPRAS;
GO

CREATE TABLE dw.FATO_COMPRAS (
    -- Chave primaria
    sk_compra               BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Chaves naturais do ERP
    numero_documento        VARCHAR(20) NOT NULL,       -- Numero NF ou Romaneio
    serie_documento         VARCHAR(5) NULL,            -- Serie
    sequencia_item          INT NOT NULL,               -- Sequencia do item
    codigo_empresa          VARCHAR(10) NOT NULL,       -- Empresa no Senior

    -- Chaves estrangeiras (dimensoes)
    sk_data                 INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_fornecedor           INT NOT NULL REFERENCES dw.DIM_PESSOA(sk_pessoa),
    sk_produto              INT NOT NULL REFERENCES dw.DIM_PRODUTO(sk_produto),
    sk_safra                INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_SAFRA(sk_safra),
    sk_filial               INT NOT NULL REFERENCES dw.DIM_FILIAL(sk_filial),
    sk_centro_custo         INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_CENTRO_CUSTO(sk_centro_custo),

    -- Atributos degenerados
    tipo_documento          VARCHAR(20) NOT NULL,       -- NF, Romaneio, Contrato
    cfop                    VARCHAR(5) NULL,            -- CFOP da operacao
    pedido_origem           VARCHAR(20) NULL,           -- Numero do pedido de compra
    contrato_origem         VARCHAR(20) NULL,           -- Numero do contrato
    placa_veiculo           VARCHAR(10) NULL,           -- Placa do veiculo
    nota_produtor           VARCHAR(20) NULL,           -- Numero da nota do produtor

    -- Quantidades brutas e descontos
    quantidade_bruta_kg     DECIMAL(15,3) NOT NULL,     -- Peso bruto
    percentual_umidade      DECIMAL(5,2) NOT NULL DEFAULT 0, -- % umidade
    percentual_impureza     DECIMAL(5,2) NOT NULL DEFAULT 0, -- % impureza
    percentual_avariados    DECIMAL(5,2) NOT NULL DEFAULT 0, -- % avariados
    desconto_umidade_kg     DECIMAL(15,3) NOT NULL DEFAULT 0, -- Desconto por umidade
    desconto_impureza_kg    DECIMAL(15,3) NOT NULL DEFAULT 0, -- Desconto por impureza
    desconto_avariados_kg   DECIMAL(15,3) NOT NULL DEFAULT 0, -- Desconto por avariados
    quebra_tecnica_kg       DECIMAL(15,3) NOT NULL DEFAULT 0, -- Total de quebra
    quebra_tecnica_perc     DECIMAL(5,2) NOT NULL DEFAULT 0,  -- % quebra tecnica

    -- Quantidades liquidas
    quantidade_liquida_kg   DECIMAL(15,3) NOT NULL,     -- Peso liquido
    quantidade_sacas        DECIMAL(15,3) NOT NULL,     -- Quantidade em sacas

    -- Valores unitarios
    valor_unitario_kg       DECIMAL(15,6) NOT NULL,     -- Preco por kg
    valor_unitario_saca     DECIMAL(15,4) NOT NULL,     -- Preco por saca

    -- Valores totais
    valor_bruto             DECIMAL(15,2) NOT NULL,     -- Valor bruto
    valor_descontos         DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_liquido           DECIMAL(15,2) NOT NULL,     -- Valor liquido pago ao produtor

    -- Impostos retidos
    valor_funrural          DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_senar             DECIMAL(15,2) NOT NULL DEFAULT 0,
    valor_inss              DECIMAL(15,2) NOT NULL DEFAULT 0,

    -- Classificacao do grao
    tipo_classificacao      VARCHAR(20) NULL,           -- Tipo 1, Tipo 2, Avariado
    peneira                 VARCHAR(20) NULL,           -- Classificacao por peneira

    -- Controle
    data_carga              DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

-- Indices para performance
CREATE INDEX IX_FATO_COM_DATA ON dw.FATO_COMPRAS(sk_data);
CREATE INDEX IX_FATO_COM_FORN ON dw.FATO_COMPRAS(sk_fornecedor);
CREATE INDEX IX_FATO_COM_PRODUTO ON dw.FATO_COMPRAS(sk_produto);
CREATE INDEX IX_FATO_COM_SAFRA ON dw.FATO_COMPRAS(sk_safra);
CREATE INDEX IX_FATO_COM_FILIAL ON dw.FATO_COMPRAS(sk_filial);
CREATE INDEX IX_FATO_COM_DOC ON dw.FATO_COMPRAS(numero_documento, codigo_empresa);
GO

-- =====================================================
-- FATO_ESTOQUE - Movimentacoes de Estoque
-- Granularidade: Um registro por movimentacao
-- =====================================================
IF OBJECT_ID('dw.FATO_ESTOQUE', 'U') IS NOT NULL
    DROP TABLE dw.FATO_ESTOQUE;
GO

CREATE TABLE dw.FATO_ESTOQUE (
    -- Chave primaria
    sk_movimento            BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Chaves naturais do ERP
    numero_movimento        VARCHAR(20) NOT NULL,       -- Numero do movimento no Senior
    sequencia               INT NOT NULL,               -- Sequencia
    codigo_empresa          VARCHAR(10) NOT NULL,       -- Empresa no Senior

    -- Chaves estrangeiras (dimensoes)
    sk_data                 INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_produto              INT NOT NULL REFERENCES dw.DIM_PRODUTO(sk_produto),
    sk_safra                INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_SAFRA(sk_safra),
    sk_filial               INT NOT NULL REFERENCES dw.DIM_FILIAL(sk_filial),
    sk_filial_destino       INT NULL REFERENCES dw.DIM_FILIAL(sk_filial), -- Para transferencias
    sk_centro_custo         INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_CENTRO_CUSTO(sk_centro_custo),

    -- Atributos degenerados
    tipo_movimento          VARCHAR(20) NOT NULL,       -- Entrada, Saida, Transferencia, Ajuste
    subtipo_movimento       VARCHAR(50) NULL,           -- Compra, Venda, Perda, Sobra, etc.
    documento_origem        VARCHAR(50) NULL,           -- NF, Romaneio, etc.
    lote                    VARCHAR(50) NULL,           -- Identificacao do lote
    localizacao             VARCHAR(50) NULL,           -- Silo, Armazem, etc.
    classificacao           VARCHAR(20) NULL,           -- Tipo 1, Tipo 2, Avariado
    observacao              VARCHAR(500) NULL,          -- Observacoes

    -- Quantidades
    quantidade_kg           DECIMAL(15,3) NOT NULL,     -- Quantidade movimentada (+ ou -)
    quantidade_sacas        DECIMAL(15,3) NOT NULL,     -- Quantidade em sacas

    -- Valores
    custo_unitario_kg       DECIMAL(15,6) NOT NULL DEFAULT 0, -- Custo medio no momento
    custo_unitario_saca     DECIMAL(15,4) NOT NULL DEFAULT 0, -- Custo medio por saca
    valor_total             DECIMAL(15,2) NOT NULL DEFAULT 0, -- Valor total do movimento

    -- Saldos (para snapshot)
    saldo_anterior_kg       DECIMAL(15,3) NOT NULL DEFAULT 0,
    saldo_apos_kg           DECIMAL(15,3) NOT NULL DEFAULT 0,
    saldo_anterior_sacas    DECIMAL(15,3) NOT NULL DEFAULT 0,
    saldo_apos_sacas        DECIMAL(15,3) NOT NULL DEFAULT 0,

    -- Controle
    data_carga              DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

-- Indices para performance
CREATE INDEX IX_FATO_EST_DATA ON dw.FATO_ESTOQUE(sk_data);
CREATE INDEX IX_FATO_EST_PRODUTO ON dw.FATO_ESTOQUE(sk_produto);
CREATE INDEX IX_FATO_EST_SAFRA ON dw.FATO_ESTOQUE(sk_safra);
CREATE INDEX IX_FATO_EST_FILIAL ON dw.FATO_ESTOQUE(sk_filial);
CREATE INDEX IX_FATO_EST_TIPO ON dw.FATO_ESTOQUE(tipo_movimento);
CREATE INDEX IX_FATO_EST_LOTE ON dw.FATO_ESTOQUE(lote);
GO

-- =====================================================
-- FATO_CONTRATO - Contratos de Compra/Venda Futura
-- Granularidade: Um registro por contrato/posicao
-- =====================================================
IF OBJECT_ID('dw.FATO_CONTRATO', 'U') IS NOT NULL
    DROP TABLE dw.FATO_CONTRATO;
GO

CREATE TABLE dw.FATO_CONTRATO (
    -- Chave primaria
    sk_contrato             BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Chaves naturais do ERP
    numero_contrato         VARCHAR(20) NOT NULL,       -- Numero do contrato no Senior
    codigo_empresa          VARCHAR(10) NOT NULL,       -- Empresa no Senior

    -- Chaves estrangeiras (dimensoes)
    sk_data_contrato        INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_data_vencimento      INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_data_entrega_inicio  INT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_data_entrega_fim     INT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_pessoa               INT NOT NULL REFERENCES dw.DIM_PESSOA(sk_pessoa),
    sk_produto              INT NOT NULL REFERENCES dw.DIM_PRODUTO(sk_produto),
    sk_safra                INT NOT NULL REFERENCES dw.DIM_SAFRA(sk_safra),
    sk_filial               INT NOT NULL REFERENCES dw.DIM_FILIAL(sk_filial),

    -- Atributos degenerados
    tipo_contrato           VARCHAR(1) NOT NULL,        -- C=Compra, V=Venda
    modalidade              VARCHAR(50) NOT NULL,       -- A termo, CPR, Troca
    status_contrato         VARCHAR(20) NOT NULL,       -- Aberto, Parcial, Liquidado, Cancelado
    tipo_preco              VARCHAR(20) NOT NULL,       -- Fixo, A Fixar, Referencia
    referencia_preco        VARCHAR(50) NULL,           -- CBOT, B3, ESALQ
    observacao              VARCHAR(500) NULL,

    -- Quantidades contratadas
    quantidade_kg           DECIMAL(15,3) NOT NULL,     -- Quantidade contratada
    quantidade_sacas        DECIMAL(15,3) NOT NULL,     -- Quantidade em sacas

    -- Quantidades entregues/recebidas
    quantidade_entregue_kg  DECIMAL(15,3) NOT NULL DEFAULT 0,
    quantidade_entregue_sc  DECIMAL(15,3) NOT NULL DEFAULT 0,
    quantidade_saldo_kg     DECIMAL(15,3) NOT NULL,     -- Saldo a entregar/receber
    quantidade_saldo_sc     DECIMAL(15,3) NOT NULL,

    -- Valores
    valor_unitario_kg       DECIMAL(15,6) NULL,         -- Preco por kg (se fixado)
    valor_unitario_saca     DECIMAL(15,4) NULL,         -- Preco por saca (se fixado)
    valor_total_contrato    DECIMAL(15,2) NULL,         -- Valor total do contrato
    valor_realizado         DECIMAL(15,2) NOT NULL DEFAULT 0, -- Valor ja realizado
    valor_saldo             DECIMAL(15,2) NULL,         -- Valor saldo

    -- Premium/Desconto
    premio_desconto_saca    DECIMAL(15,4) NULL,         -- Premio ou desconto por saca

    -- Percentuais de execucao
    perc_execucao           DECIMAL(5,2) NOT NULL DEFAULT 0, -- % executado

    -- Controle
    data_carga              DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

-- Indices para performance
CREATE INDEX IX_FATO_CTR_DATA ON dw.FATO_CONTRATO(sk_data_contrato);
CREATE INDEX IX_FATO_CTR_VENC ON dw.FATO_CONTRATO(sk_data_vencimento);
CREATE INDEX IX_FATO_CTR_PESSOA ON dw.FATO_CONTRATO(sk_pessoa);
CREATE INDEX IX_FATO_CTR_PRODUTO ON dw.FATO_CONTRATO(sk_produto);
CREATE INDEX IX_FATO_CTR_SAFRA ON dw.FATO_CONTRATO(sk_safra);
CREATE INDEX IX_FATO_CTR_TIPO ON dw.FATO_CONTRATO(tipo_contrato);
CREATE INDEX IX_FATO_CTR_STATUS ON dw.FATO_CONTRATO(status_contrato);
CREATE INDEX IX_FATO_CTR_NUMERO ON dw.FATO_CONTRATO(numero_contrato, codigo_empresa);
GO

-- =====================================================
-- FATO_SALDO_ESTOQUE - Snapshot Diario de Estoque
-- Granularidade: Um registro por produto/filial/dia
-- =====================================================
IF OBJECT_ID('dw.FATO_SALDO_ESTOQUE', 'U') IS NOT NULL
    DROP TABLE dw.FATO_SALDO_ESTOQUE;
GO

CREATE TABLE dw.FATO_SALDO_ESTOQUE (
    -- Chave primaria composta
    sk_data                 INT NOT NULL REFERENCES dw.DIM_TEMPO(sk_data),
    sk_produto              INT NOT NULL REFERENCES dw.DIM_PRODUTO(sk_produto),
    sk_filial               INT NOT NULL REFERENCES dw.DIM_FILIAL(sk_filial),
    sk_safra                INT NOT NULL DEFAULT -1 REFERENCES dw.DIM_SAFRA(sk_safra),

    -- Quantidades
    saldo_kg                DECIMAL(15,3) NOT NULL,     -- Saldo em kg
    saldo_sacas             DECIMAL(15,3) NOT NULL,     -- Saldo em sacas

    -- Valores
    custo_medio_kg          DECIMAL(15,6) NOT NULL,     -- Custo medio por kg
    custo_medio_saca        DECIMAL(15,4) NOT NULL,     -- Custo medio por saca
    valor_estoque           DECIMAL(15,2) NOT NULL,     -- Valor total do estoque

    -- Indicadores
    dias_estoque            INT NULL,                   -- Dias de estoque (consumo medio)
    giro_periodo            DECIMAL(8,4) NULL,          -- Giro no periodo

    -- Controle
    data_carga              DATETIME DEFAULT GETDATE(),

    PRIMARY KEY (sk_data, sk_produto, sk_filial, sk_safra)
);
GO

-- Indices para performance
CREATE INDEX IX_FATO_SALDO_DATA ON dw.FATO_SALDO_ESTOQUE(sk_data);
CREATE INDEX IX_FATO_SALDO_PRODUTO ON dw.FATO_SALDO_ESTOQUE(sk_produto);
CREATE INDEX IX_FATO_SALDO_FILIAL ON dw.FATO_SALDO_ESTOQUE(sk_filial);
GO

PRINT 'Tabelas fato criadas com sucesso.';
GO
