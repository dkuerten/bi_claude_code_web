-- =====================================================
-- TABELAS DIMENSAO - DATA WAREHOUSE BI CEREALISTA
-- Integracao com Senior ERP XT
-- =====================================================

USE [DW_Cerealista]
GO

-- =====================================================
-- DIM_TEMPO - Dimensao de Tempo/Calendario
-- =====================================================
IF OBJECT_ID('dw.DIM_TEMPO', 'U') IS NOT NULL
    DROP TABLE dw.DIM_TEMPO;
GO

CREATE TABLE dw.DIM_TEMPO (
    sk_data             INT PRIMARY KEY,        -- YYYYMMDD como inteiro
    data                DATE NOT NULL,          -- Data completa
    ano                 INT NOT NULL,           -- Ano (2024, 2025...)
    mes                 INT NOT NULL,           -- Mes (1-12)
    dia                 INT NOT NULL,           -- Dia do mes
    trimestre           INT NOT NULL,           -- Trimestre (1-4)
    semestre            INT NOT NULL,           -- Semestre (1-2)
    semana_ano          INT NOT NULL,           -- Semana do ano
    dia_semana          INT NOT NULL,           -- Dia da semana (1=Dom, 7=Sab)
    nome_dia_semana     VARCHAR(20) NOT NULL,   -- Segunda, Terca...
    nome_mes            VARCHAR(20) NOT NULL,   -- Janeiro, Fevereiro...
    nome_mes_abrev      VARCHAR(3) NOT NULL,    -- Jan, Fev...
    ano_mes             VARCHAR(7) NOT NULL,    -- 2024-01, 2024-02...
    ano_safra           VARCHAR(10) NOT NULL,   -- 2023/24, 2024/25...
    flag_dia_util       BIT NOT NULL,           -- 1=Dia util, 0=Fim de semana/feriado
    flag_feriado        BIT NOT NULL DEFAULT 0, -- 1=Feriado
    descricao_feriado   VARCHAR(100) NULL,      -- Descricao do feriado
    data_criacao        DATETIME DEFAULT GETDATE(),
    data_atualizacao    DATETIME DEFAULT GETDATE()
);
GO

CREATE INDEX IX_DIM_TEMPO_DATA ON dw.DIM_TEMPO(data);
CREATE INDEX IX_DIM_TEMPO_ANO_MES ON dw.DIM_TEMPO(ano, mes);
CREATE INDEX IX_DIM_TEMPO_ANO_SAFRA ON dw.DIM_TEMPO(ano_safra);
GO

-- =====================================================
-- DIM_PESSOA - Clientes e Fornecedores
-- =====================================================
IF OBJECT_ID('dw.DIM_PESSOA', 'U') IS NOT NULL
    DROP TABLE dw.DIM_PESSOA;
GO

CREATE TABLE dw.DIM_PESSOA (
    sk_pessoa           INT IDENTITY(1,1) PRIMARY KEY,
    codigo_erp          VARCHAR(20) NOT NULL,       -- Codigo no Senior XT
    tipo_pessoa         VARCHAR(1) NOT NULL,        -- C=Cliente, F=Fornecedor, A=Ambos
    razao_social        VARCHAR(200) NOT NULL,      -- Razao social
    nome_fantasia       VARCHAR(200) NULL,          -- Nome fantasia
    cnpj_cpf            VARCHAR(18) NOT NULL,       -- CNPJ ou CPF
    cnpj_cpf_masked     VARCHAR(18) NULL,           -- CNPJ/CPF mascarado (LGPD)
    inscricao_estadual  VARCHAR(20) NULL,           -- IE
    tipo_produtor       VARCHAR(20) NULL,           -- Pequeno, Medio, Grande
    endereco            VARCHAR(200) NULL,          -- Endereco completo
    cidade              VARCHAR(100) NULL,          -- Cidade
    estado              VARCHAR(2) NULL,            -- UF
    cep                 VARCHAR(10) NULL,           -- CEP
    regiao              VARCHAR(50) NULL,           -- Regiao geografica
    grupo_economico     VARCHAR(100) NULL,          -- Grupo economico
    classificacao_abc   VARCHAR(1) NULL,            -- A, B ou C por volume/valor
    limite_credito      DECIMAL(15,2) NULL,         -- Limite de credito
    prazo_medio         INT NULL,                   -- Prazo medio de pagamento
    flag_ativo          BIT NOT NULL DEFAULT 1,     -- 1=Ativo, 0=Inativo
    data_cadastro       DATE NULL,                  -- Data de cadastro no ERP
    data_inicio_vigencia DATE NOT NULL,             -- SCD Type 2
    data_fim_vigencia   DATE NULL,                  -- SCD Type 2
    flag_registro_atual BIT NOT NULL DEFAULT 1,     -- SCD Type 2
    data_criacao        DATETIME DEFAULT GETDATE(),
    data_atualizacao    DATETIME DEFAULT GETDATE()
);
GO

CREATE INDEX IX_DIM_PESSOA_CODIGO ON dw.DIM_PESSOA(codigo_erp);
CREATE INDEX IX_DIM_PESSOA_CNPJ ON dw.DIM_PESSOA(cnpj_cpf);
CREATE INDEX IX_DIM_PESSOA_TIPO ON dw.DIM_PESSOA(tipo_pessoa);
CREATE INDEX IX_DIM_PESSOA_CIDADE ON dw.DIM_PESSOA(cidade, estado);
GO

-- =====================================================
-- DIM_PRODUTO - Produtos (Graos e Insumos)
-- =====================================================
IF OBJECT_ID('dw.DIM_PRODUTO', 'U') IS NOT NULL
    DROP TABLE dw.DIM_PRODUTO;
GO

CREATE TABLE dw.DIM_PRODUTO (
    sk_produto              INT IDENTITY(1,1) PRIMARY KEY,
    codigo_erp              VARCHAR(20) NOT NULL,       -- Codigo no Senior XT
    descricao               VARCHAR(200) NOT NULL,      -- Descricao do produto
    descricao_reduzida      VARCHAR(50) NULL,           -- Descricao curta
    tipo_grao               VARCHAR(50) NOT NULL,       -- Soja, Milho, Trigo, Sorgo...
    grupo_produto           VARCHAR(50) NOT NULL,       -- Graos, Insumos, Servicos
    subgrupo_produto        VARCHAR(50) NULL,           -- Subgrupo
    unidade_medida          VARCHAR(10) NOT NULL,       -- KG, SC, TON
    fator_conversao_saca    DECIMAL(10,4) NOT NULL DEFAULT 60, -- Kg por saca
    ncm                     VARCHAR(10) NULL,           -- Codigo NCM
    cest                    VARCHAR(10) NULL,           -- Codigo CEST
    origem                  VARCHAR(1) NULL,            -- Origem fiscal (0-8)
    flag_ativo              BIT NOT NULL DEFAULT 1,     -- 1=Ativo, 0=Inativo
    data_criacao            DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

CREATE INDEX IX_DIM_PRODUTO_CODIGO ON dw.DIM_PRODUTO(codigo_erp);
CREATE INDEX IX_DIM_PRODUTO_TIPO ON dw.DIM_PRODUTO(tipo_grao);
CREATE INDEX IX_DIM_PRODUTO_GRUPO ON dw.DIM_PRODUTO(grupo_produto);
GO

-- =====================================================
-- DIM_SAFRA - Safras Agricolas
-- =====================================================
IF OBJECT_ID('dw.DIM_SAFRA', 'U') IS NOT NULL
    DROP TABLE dw.DIM_SAFRA;
GO

CREATE TABLE dw.DIM_SAFRA (
    sk_safra            INT IDENTITY(1,1) PRIMARY KEY,
    codigo_safra        VARCHAR(10) NOT NULL,       -- 2023/24, 2024/25...
    descricao           VARCHAR(50) NOT NULL,       -- Safra 2023/24
    ano_inicio          INT NOT NULL,               -- Ano de inicio da safra
    ano_fim             INT NOT NULL,               -- Ano de termino da safra
    data_inicio         DATE NOT NULL,              -- Data inicio (jul/set)
    data_fim            DATE NOT NULL,              -- Data fim (jun/ago)
    tipo_safra          VARCHAR(20) NOT NULL,       -- Verao, Safrinha
    flag_safra_atual    BIT NOT NULL DEFAULT 0,     -- 1=Safra atual
    data_criacao        DATETIME DEFAULT GETDATE(),
    data_atualizacao    DATETIME DEFAULT GETDATE()
);
GO

CREATE UNIQUE INDEX IX_DIM_SAFRA_CODIGO ON dw.DIM_SAFRA(codigo_safra, tipo_safra);
GO

-- =====================================================
-- DIM_CENTRO_CUSTO - Centros de Custo
-- =====================================================
IF OBJECT_ID('dw.DIM_CENTRO_CUSTO', 'U') IS NOT NULL
    DROP TABLE dw.DIM_CENTRO_CUSTO;
GO

CREATE TABLE dw.DIM_CENTRO_CUSTO (
    sk_centro_custo     INT IDENTITY(1,1) PRIMARY KEY,
    codigo_erp          VARCHAR(20) NOT NULL,       -- Codigo no Senior XT
    descricao           VARCHAR(200) NOT NULL,      -- Descricao do CC
    tipo                VARCHAR(50) NOT NULL,       -- Operacional, Administrativo, Comercial
    nivel_1             VARCHAR(100) NULL,          -- Agrupamento nivel 1
    nivel_2             VARCHAR(100) NULL,          -- Agrupamento nivel 2
    nivel_3             VARCHAR(100) NULL,          -- Agrupamento nivel 3
    flag_ativo          BIT NOT NULL DEFAULT 1,     -- 1=Ativo
    data_criacao        DATETIME DEFAULT GETDATE(),
    data_atualizacao    DATETIME DEFAULT GETDATE()
);
GO

CREATE INDEX IX_DIM_CENTRO_CUSTO_CODIGO ON dw.DIM_CENTRO_CUSTO(codigo_erp);
CREATE INDEX IX_DIM_CENTRO_CUSTO_TIPO ON dw.DIM_CENTRO_CUSTO(tipo);
GO

-- =====================================================
-- DIM_FILIAL - Filiais e Armazens
-- =====================================================
IF OBJECT_ID('dw.DIM_FILIAL', 'U') IS NOT NULL
    DROP TABLE dw.DIM_FILIAL;
GO

CREATE TABLE dw.DIM_FILIAL (
    sk_filial               INT IDENTITY(1,1) PRIMARY KEY,
    codigo_erp              VARCHAR(10) NOT NULL,       -- Codigo no Senior XT
    razao_social            VARCHAR(200) NOT NULL,      -- Razao social da filial
    nome_fantasia           VARCHAR(200) NULL,          -- Nome fantasia
    cnpj                    VARCHAR(18) NOT NULL,       -- CNPJ da filial
    inscricao_estadual      VARCHAR(20) NULL,           -- IE
    tipo_unidade            VARCHAR(50) NOT NULL,       -- Matriz, Filial, Armazem
    capacidade_armazenagem  DECIMAL(15,2) NULL,         -- Capacidade em sacas
    endereco                VARCHAR(200) NULL,          -- Endereco
    cidade                  VARCHAR(100) NULL,          -- Cidade
    estado                  VARCHAR(2) NULL,            -- UF
    cep                     VARCHAR(10) NULL,           -- CEP
    latitude                DECIMAL(10,7) NULL,         -- Latitude para mapa
    longitude               DECIMAL(10,7) NULL,         -- Longitude para mapa
    flag_ativo              BIT NOT NULL DEFAULT 1,     -- 1=Ativo
    data_criacao            DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

CREATE INDEX IX_DIM_FILIAL_CODIGO ON dw.DIM_FILIAL(codigo_erp);
CREATE INDEX IX_DIM_FILIAL_TIPO ON dw.DIM_FILIAL(tipo_unidade);
GO

-- =====================================================
-- DIM_CONTA_CONTABIL - Plano de Contas
-- =====================================================
IF OBJECT_ID('dw.DIM_CONTA_CONTABIL', 'U') IS NOT NULL
    DROP TABLE dw.DIM_CONTA_CONTABIL;
GO

CREATE TABLE dw.DIM_CONTA_CONTABIL (
    sk_conta                INT IDENTITY(1,1) PRIMARY KEY,
    codigo_conta            VARCHAR(20) NOT NULL,       -- Codigo da conta
    descricao               VARCHAR(200) NOT NULL,      -- Descricao da conta
    tipo_conta              VARCHAR(1) NOT NULL,        -- S=Sintetica, A=Analitica
    natureza                VARCHAR(1) NOT NULL,        -- D=Devedora, C=Credora
    classificacao           VARCHAR(50) NOT NULL,       -- Ativo, Passivo, Receita, Despesa
    nivel                   INT NOT NULL,               -- Nivel hierarquico
    conta_pai               VARCHAR(20) NULL,           -- Codigo da conta pai
    flag_resultado          BIT NOT NULL DEFAULT 0,     -- 1=Conta de resultado
    flag_ativo              BIT NOT NULL DEFAULT 1,     -- 1=Ativo
    data_criacao            DATETIME DEFAULT GETDATE(),
    data_atualizacao        DATETIME DEFAULT GETDATE()
);
GO

CREATE INDEX IX_DIM_CONTA_CODIGO ON dw.DIM_CONTA_CONTABIL(codigo_conta);
CREATE INDEX IX_DIM_CONTA_CLASSIF ON dw.DIM_CONTA_CONTABIL(classificacao);
GO

-- =====================================================
-- DIM_FORMA_PAGAMENTO - Formas de Pagamento
-- =====================================================
IF OBJECT_ID('dw.DIM_FORMA_PAGAMENTO', 'U') IS NOT NULL
    DROP TABLE dw.DIM_FORMA_PAGAMENTO;
GO

CREATE TABLE dw.DIM_FORMA_PAGAMENTO (
    sk_forma_pagamento  INT IDENTITY(1,1) PRIMARY KEY,
    codigo_erp          VARCHAR(10) NOT NULL,       -- Codigo no Senior XT
    descricao           VARCHAR(100) NOT NULL,      -- Descricao
    tipo                VARCHAR(50) NOT NULL,       -- Boleto, Deposito, Cheque, PIX
    prazo_medio         INT NULL,                   -- Prazo medio em dias
    flag_ativo          BIT NOT NULL DEFAULT 1,     -- 1=Ativo
    data_criacao        DATETIME DEFAULT GETDATE(),
    data_atualizacao    DATETIME DEFAULT GETDATE()
);
GO

-- =====================================================
-- Insercao de registro padrao para chaves nulas
-- =====================================================

-- Registro para datas nulas
INSERT INTO dw.DIM_TEMPO (sk_data, data, ano, mes, dia, trimestre, semestre,
    semana_ano, dia_semana, nome_dia_semana, nome_mes, nome_mes_abrev,
    ano_mes, ano_safra, flag_dia_util, flag_feriado)
VALUES (-1, '1900-01-01', 1900, 1, 1, 1, 1, 1, 1, 'N/A', 'N/A', 'N/A',
    'N/A', 'N/A', 0, 0);

-- Registro padrao para pessoa nao identificada
SET IDENTITY_INSERT dw.DIM_PESSOA ON;
INSERT INTO dw.DIM_PESSOA (sk_pessoa, codigo_erp, tipo_pessoa, razao_social,
    cnpj_cpf, flag_ativo, data_inicio_vigencia, flag_registro_atual)
VALUES (-1, 'N/A', 'A', 'NAO IDENTIFICADO', '00000000000000', 1, '1900-01-01', 1);
SET IDENTITY_INSERT dw.DIM_PESSOA OFF;

-- Registro padrao para produto nao identificado
SET IDENTITY_INSERT dw.DIM_PRODUTO ON;
INSERT INTO dw.DIM_PRODUTO (sk_produto, codigo_erp, descricao, tipo_grao,
    grupo_produto, unidade_medida, fator_conversao_saca, flag_ativo)
VALUES (-1, 'N/A', 'NAO IDENTIFICADO', 'N/A', 'N/A', 'KG', 60, 1);
SET IDENTITY_INSERT dw.DIM_PRODUTO OFF;

-- Registro padrao para safra nao identificada
SET IDENTITY_INSERT dw.DIM_SAFRA ON;
INSERT INTO dw.DIM_SAFRA (sk_safra, codigo_safra, descricao, ano_inicio,
    ano_fim, data_inicio, data_fim, tipo_safra, flag_safra_atual)
VALUES (-1, 'N/A', 'NAO IDENTIFICADA', 1900, 1900, '1900-01-01', '1900-12-31', 'N/A', 0);
SET IDENTITY_INSERT dw.DIM_SAFRA OFF;

-- Registro padrao para centro de custo nao identificado
SET IDENTITY_INSERT dw.DIM_CENTRO_CUSTO ON;
INSERT INTO dw.DIM_CENTRO_CUSTO (sk_centro_custo, codigo_erp, descricao, tipo, flag_ativo)
VALUES (-1, 'N/A', 'NAO IDENTIFICADO', 'N/A', 1);
SET IDENTITY_INSERT dw.DIM_CENTRO_CUSTO OFF;

-- Registro padrao para filial nao identificada
SET IDENTITY_INSERT dw.DIM_FILIAL ON;
INSERT INTO dw.DIM_FILIAL (sk_filial, codigo_erp, razao_social, cnpj,
    tipo_unidade, flag_ativo)
VALUES (-1, 'N/A', 'NAO IDENTIFICADA', '00000000000000', 'N/A', 1);
SET IDENTITY_INSERT dw.DIM_FILIAL OFF;

GO

PRINT 'Tabelas dimensao criadas com sucesso.';
GO
