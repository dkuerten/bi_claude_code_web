-- =====================================================
-- VIEWS DE EXTRACAO - CADASTROS (DIMENSOES)
-- Fonte: Senior ERP XT - Cadastros Basicos
-- =====================================================

USE [SENIOR_XT]  -- Ajustar nome do banco Senior
GO

-- =====================================================
-- VW_BI_CLIENTES - Cadastro de Clientes
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_CLIENTES', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_CLIENTES;
GO

CREATE VIEW dbo.VW_BI_CLIENTES AS
SELECT
    C.CODEMP                            AS codigo_empresa,
    C.CODCLI                            AS codigo_cliente,
    'C'                                 AS tipo_pessoa,
    C.NOMCLI                            AS razao_social,
    C.APECLI                            AS nome_fantasia,
    C.CGCCPF                            AS cnpj_cpf,
    -- Mascara LGPD: exibe apenas parte do CNPJ/CPF
    CASE
        WHEN LEN(C.CGCCPF) = 14
        THEN '**.***.' + SUBSTRING(C.CGCCPF, 7, 3) + '/****-**'
        WHEN LEN(C.CGCCPF) = 11
        THEN '***.' + SUBSTRING(C.CGCCPF, 4, 3) + '.***-**'
        ELSE C.CGCCPF
    END                                 AS cnpj_cpf_masked,
    C.INSEST                            AS inscricao_estadual,
    CASE
        WHEN C.TIPCLI = 'PR' THEN 'Produtor Rural'
        WHEN C.TIPCLI = 'TD' THEN 'Trading'
        WHEN C.TIPCLI = 'IN' THEN 'Industria'
        WHEN C.TIPCLI = 'EX' THEN 'Exportador'
        ELSE 'Outros'
    END                                 AS tipo_cliente,
    C.ENDCLI                            AS endereco,
    C.CIDCLI                            AS cidade,
    C.SIGUFS                            AS estado,
    C.CEPCLI                            AS cep,
    CASE
        WHEN C.SIGUFS IN ('RS', 'SC', 'PR') THEN 'Sul'
        WHEN C.SIGUFS IN ('SP', 'RJ', 'MG', 'ES') THEN 'Sudeste'
        WHEN C.SIGUFS IN ('MT', 'MS', 'GO', 'DF') THEN 'Centro-Oeste'
        WHEN C.SIGUFS IN ('BA', 'SE', 'AL', 'PE', 'PB', 'RN', 'CE', 'PI', 'MA') THEN 'Nordeste'
        ELSE 'Norte'
    END                                 AS regiao,
    C.CODGRE                            AS grupo_economico,
    C.LIMCRE                            AS limite_credito,
    C.PRAZO                             AS prazo_medio,
    CASE WHEN C.SITCLI = 'A' THEN 1 ELSE 0 END AS flag_ativo,
    C.DATCAD                            AS data_cadastro,
    C.DATALT                            AS data_alteracao_erp

FROM E085CLI C WITH (NOLOCK)
WHERE C.SITCLI <> 'X'                   -- Exclui excluidos
GO

-- =====================================================
-- VW_BI_FORNECEDORES - Cadastro de Fornecedores/Produtores
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_FORNECEDORES', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_FORNECEDORES;
GO

CREATE VIEW dbo.VW_BI_FORNECEDORES AS
SELECT
    F.CODEMP                            AS codigo_empresa,
    F.CODFOR                            AS codigo_fornecedor,
    'F'                                 AS tipo_pessoa,
    F.NOMFOR                            AS razao_social,
    F.APEFOR                            AS nome_fantasia,
    F.CGCCPF                            AS cnpj_cpf,
    CASE
        WHEN LEN(F.CGCCPF) = 14
        THEN '**.***.' + SUBSTRING(F.CGCCPF, 7, 3) + '/****-**'
        WHEN LEN(F.CGCCPF) = 11
        THEN '***.' + SUBSTRING(F.CGCCPF, 4, 3) + '.***-**'
        ELSE F.CGCCPF
    END                                 AS cnpj_cpf_masked,
    F.INSEST                            AS inscricao_estadual,
    CASE
        WHEN F.TIPFOR = 'PP' THEN 'Pequeno'
        WHEN F.TIPFOR = 'MP' THEN 'Medio'
        WHEN F.TIPFOR = 'GP' THEN 'Grande'
        ELSE 'Nao Classificado'
    END                                 AS tipo_produtor,
    F.ENDFOR                            AS endereco,
    F.CIDFOR                            AS cidade,
    F.SIGUFS                            AS estado,
    F.CEPFOR                            AS cep,
    CASE
        WHEN F.SIGUFS IN ('RS', 'SC', 'PR') THEN 'Sul'
        WHEN F.SIGUFS IN ('SP', 'RJ', 'MG', 'ES') THEN 'Sudeste'
        WHEN F.SIGUFS IN ('MT', 'MS', 'GO', 'DF') THEN 'Centro-Oeste'
        WHEN F.SIGUFS IN ('BA', 'SE', 'AL', 'PE', 'PB', 'RN', 'CE', 'PI', 'MA') THEN 'Nordeste'
        ELSE 'Norte'
    END                                 AS regiao,
    F.CODGRE                            AS grupo_economico,
    CASE WHEN F.SITFOR = 'A' THEN 1 ELSE 0 END AS flag_ativo,
    F.DATCAD                            AS data_cadastro,
    F.DATALT                            AS data_alteracao_erp

FROM E095FOR F WITH (NOLOCK)
WHERE F.SITFOR <> 'X'
GO

-- =====================================================
-- VW_BI_PRODUTOS - Cadastro de Produtos
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_PRODUTOS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_PRODUTOS;
GO

CREATE VIEW dbo.VW_BI_PRODUTOS AS
SELECT
    P.CODEMP                            AS codigo_empresa,
    P.CODPRO                            AS codigo_produto,
    P.DESPRO                            AS descricao,
    P.DESRED                            AS descricao_reduzida,
    CASE
        WHEN P.CODGRU IN ('SOJ', 'SOJA') THEN 'Soja'
        WHEN P.CODGRU IN ('MIL', 'MILHO') THEN 'Milho'
        WHEN P.CODGRU IN ('TRI', 'TRIGO') THEN 'Trigo'
        WHEN P.CODGRU IN ('SOR', 'SORGO') THEN 'Sorgo'
        WHEN P.CODGRU IN ('ARR', 'ARROZ') THEN 'Arroz'
        WHEN P.CODGRU IN ('FEI', 'FEIJAO') THEN 'Feijao'
        ELSE 'Outros'
    END                                 AS tipo_grao,
    P.CODGRU                            AS grupo_produto,
    G.DESGRU                            AS descricao_grupo,
    P.CODSGP                            AS subgrupo_produto,
    P.UNIMED                            AS unidade_medida,
    ISNULL(P.PESUNI, 60)                AS fator_conversao_saca,
    P.CODNBM                            AS ncm,
    P.CODCES                            AS cest,
    P.ORIPRP                            AS origem,
    CASE WHEN P.SITPRO = 'A' THEN 1 ELSE 0 END AS flag_ativo,
    P.DATALT                            AS data_alteracao_erp

FROM E075PRO P WITH (NOLOCK)

LEFT JOIN E012GRU G WITH (NOLOCK)
    ON P.CODGRU = G.CODGRU
    AND P.CODEMP = G.CODEMP

WHERE P.SITPRO <> 'X'
  AND P.CODGRU IN ('SOJ', 'SOJA', 'MIL', 'MILHO', 'TRI', 'TRIGO',
                   'SOR', 'SORGO', 'ARR', 'ARROZ', 'FEI', 'FEIJAO')
GO

-- =====================================================
-- VW_BI_FILIAIS - Cadastro de Filiais/Unidades
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_FILIAIS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_FILIAIS;
GO

CREATE VIEW dbo.VW_BI_FILIAIS AS
SELECT
    F.CODEMP                            AS codigo_empresa,
    F.CODFIL                            AS codigo_filial,
    F.RAZSOC                            AS razao_social,
    F.NOMFAN                            AS nome_fantasia,
    F.CGCCPF                            AS cnpj,
    F.INSEST                            AS inscricao_estadual,
    CASE
        WHEN F.TIPFIL = 'M' THEN 'Matriz'
        WHEN F.TIPFIL = 'F' THEN 'Filial'
        WHEN F.TIPFIL = 'A' THEN 'Armazem'
        ELSE 'Outros'
    END                                 AS tipo_unidade,
    F.CAPARM                            AS capacidade_armazenagem,
    F.ENDFIL                            AS endereco,
    F.CIDFIL                            AS cidade,
    F.ESTFIL                            AS estado,
    F.CEPFIL                            AS cep,
    F.LATFIL                            AS latitude,
    F.LONFIL                            AS longitude,
    CASE WHEN F.SITFIL = 'A' THEN 1 ELSE 0 END AS flag_ativo,
    F.DATALT                            AS data_alteracao_erp

FROM E070FIL F WITH (NOLOCK)
WHERE F.SITFIL <> 'X'
GO

-- =====================================================
-- VW_BI_CENTROS_CUSTO - Cadastro de Centros de Custo
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_CENTROS_CUSTO', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_CENTROS_CUSTO;
GO

CREATE VIEW dbo.VW_BI_CENTROS_CUSTO AS
SELECT
    C.CODEMP                            AS codigo_empresa,
    C.CODCCU                            AS codigo_centro_custo,
    C.DESCCU                            AS descricao,
    CASE
        WHEN C.CODCCU LIKE '1%' THEN 'Operacional'
        WHEN C.CODCCU LIKE '2%' THEN 'Comercial'
        WHEN C.CODCCU LIKE '3%' THEN 'Administrativo'
        WHEN C.CODCCU LIKE '4%' THEN 'Financeiro'
        ELSE 'Outros'
    END                                 AS tipo,
    LEFT(C.CODCCU, 2)                   AS nivel_1,
    LEFT(C.CODCCU, 4)                   AS nivel_2,
    LEFT(C.CODCCU, 6)                   AS nivel_3,
    CASE WHEN C.SITCCU = 'A' THEN 1 ELSE 0 END AS flag_ativo,
    C.DATALT                            AS data_alteracao_erp

FROM E044CCU C WITH (NOLOCK)
WHERE C.SITCCU <> 'X'
GO

-- =====================================================
-- VW_BI_SAFRAS - Cadastro de Safras
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_SAFRAS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_SAFRAS;
GO

CREATE VIEW dbo.VW_BI_SAFRAS AS
SELECT
    S.CODEMP                            AS codigo_empresa,
    S.CODSAF                            AS codigo_safra,
    S.DESSAF                            AS descricao,
    S.ANOINI                            AS ano_inicio,
    S.ANOFIM                            AS ano_fim,
    S.DATINI                            AS data_inicio,
    S.DATFIM                            AS data_fim,
    CASE
        WHEN S.TIPSAF = 'V' THEN 'Verao'
        WHEN S.TIPSAF = 'S' THEN 'Safrinha'
        WHEN S.TIPSAF = 'I' THEN 'Inverno'
        ELSE 'Outros'
    END                                 AS tipo_safra,
    CASE WHEN GETDATE() BETWEEN S.DATINI AND S.DATFIM
         THEN 1 ELSE 0
    END                                 AS flag_safra_atual,
    S.DATALT                            AS data_alteracao_erp

FROM E200SAF S WITH (NOLOCK)            -- Tabela de safras (ajustar se necessario)
WHERE S.SITSAF <> 'X'
GO

PRINT 'Views de cadastros criadas com sucesso.';
GO
