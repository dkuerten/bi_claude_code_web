-- =====================================================
-- VIEW DE EXTRACAO - COMPRAS (NOTAS FISCAIS DE ENTRADA)
-- Fonte: Senior ERP XT - Modulo Fiscal/Compras
-- =====================================================

USE [SENIOR_XT]  -- Ajustar nome do banco Senior
GO

-- =====================================================
-- VW_BI_COMPRAS - Notas Fiscais de Entrada por Item
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_COMPRAS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_COMPRAS;
GO

CREATE VIEW dbo.VW_BI_COMPRAS AS
SELECT
    -- Identificacao da NF
    NF.CODEMP                           AS codigo_empresa,
    NF.NUMNFE                           AS numero_nf,
    NF.CODSNF                           AS serie_nf,
    INE.SEQIPD                          AS sequencia_item,
    'NF'                                AS tipo_documento,

    -- Data
    NF.DATENT                           AS data_entrada,
    NF.DATEMI                           AS data_emissao_nf,

    -- Fornecedor (Produtor Rural)
    NF.CODFOR                           AS codigo_fornecedor,
    F.NOMFOR                            AS nome_fornecedor,
    F.CGCCPF                            AS cnpj_cpf_fornecedor,
    F.CIDFOR                            AS cidade_fornecedor,
    F.SIGUFS                            AS uf_fornecedor,
    F.TIPFOR                            AS tipo_fornecedor,

    -- Produto
    INE.CODPRO                          AS codigo_produto,
    P.DESPRO                            AS descricao_produto,
    P.CODGRU                            AS grupo_produto,
    G.DESGRU                            AS descricao_grupo,
    P.UNIMED                            AS unidade_medida,

    -- Filial / Armazem
    NF.CODFIL                           AS codigo_filial,

    -- CFOP
    INE.CODCFO                          AS cfop,
    CFO.DESCFO                          AS descricao_cfop,

    -- Referencias
    NF.NUMPCC                           AS pedido_compra,
    NF.NUMCTR                           AS contrato_compra,
    NF.NUMNFP                           AS nota_produtor,
    NF.OBSNFE                           AS observacao,

    -- Quantidades Brutas
    ISNULL(INE.QTDPEB, INE.QTDENT)      AS quantidade_bruta_kg,

    -- Descontos por Classificacao (campos customizados - ajustar)
    ISNULL(INE.PERUMI, 0)               AS percentual_umidade,
    ISNULL(INE.PERIMP, 0)               AS percentual_impureza,
    ISNULL(INE.PERAVAR, 0)              AS percentual_avariados,

    -- Descontos em KG
    ISNULL(INE.QTDPEB, INE.QTDENT) *
        ISNULL(INE.PERUMI, 0) / 100     AS desconto_umidade_kg,
    ISNULL(INE.QTDPEB, INE.QTDENT) *
        ISNULL(INE.PERIMP, 0) / 100     AS desconto_impureza_kg,
    ISNULL(INE.QTDPEB, INE.QTDENT) *
        ISNULL(INE.PERAVAR, 0) / 100    AS desconto_avariados_kg,

    -- Quebra Tecnica Total
    ISNULL(INE.QTDPEB, INE.QTDENT) - INE.QTDENT AS quebra_tecnica_kg,
    CASE WHEN ISNULL(INE.QTDPEB, INE.QTDENT) > 0
         THEN (ISNULL(INE.QTDPEB, INE.QTDENT) - INE.QTDENT) /
              ISNULL(INE.QTDPEB, INE.QTDENT) * 100
         ELSE 0
    END                                 AS quebra_tecnica_perc,

    -- Quantidades Liquidas
    INE.QTDENT                          AS quantidade_liquida_kg,
    INE.QTDENT / ISNULL(NULLIF(P.PESUNI, 0), 60) AS quantidade_sacas,

    -- Valores Unitarios
    INE.PREUNI                          AS valor_unitario_kg,
    INE.PREUNI * ISNULL(NULLIF(P.PESUNI, 0), 60) AS valor_unitario_saca,

    -- Valores Totais
    INE.VLRMER                          AS valor_bruto,
    ISNULL(INE.VLRDES, 0)               AS valor_descontos,
    INE.VLRMER - ISNULL(INE.VLRDES, 0)  AS valor_liquido,

    -- Impostos Retidos
    ISNULL(INE.VLRFUN, 0)               AS valor_funrural,
    ISNULL(INE.VLRSEN, 0)               AS valor_senar,
    ISNULL(INE.VLRINS, 0)               AS valor_inss,

    -- Classificacao do Grao (campos customizados - ajustar)
    INE.TIPCLASSIF                      AS tipo_classificacao,
    INE.CODPEN                          AS peneira,

    -- Safra (campo customizado - ajustar)
    NF.CODSAF                           AS codigo_safra,

    -- Transporte
    NF.CODTRA                           AS codigo_transportadora,
    NF.PLAVEI                           AS placa_veiculo,

    -- Controle
    NF.DATALT                           AS data_alteracao_erp,
    NF.USUALT                           AS usuario_alteracao

FROM E660NFE NF WITH (NOLOCK)           -- Notas Fiscais de Entrada (Cabecalho)
INNER JOIN E660INE INE WITH (NOLOCK)    -- Itens das Notas Fiscais
    ON NF.CODEMP = INE.CODEMP
    AND NF.NUMNFE = INE.NUMNFE
    AND NF.CODSNF = INE.CODSNF
    AND NF.CODFIL = INE.CODFIL

LEFT JOIN E095FOR F WITH (NOLOCK)       -- Fornecedores
    ON NF.CODFOR = F.CODFOR
    AND NF.CODEMP = F.CODEMP

LEFT JOIN E075PRO P WITH (NOLOCK)       -- Produtos
    ON INE.CODPRO = P.CODPRO
    AND INE.CODEMP = P.CODEMP

LEFT JOIN E012GRU G WITH (NOLOCK)       -- Grupos de Produto
    ON P.CODGRU = G.CODGRU
    AND P.CODEMP = G.CODEMP

LEFT JOIN E007CFO CFO WITH (NOLOCK)     -- CFOPs
    ON INE.CODCFO = CFO.CODCFO

WHERE NF.SITENT <> 'C'                  -- Exclui notas canceladas
  AND INE.CODCFO LIKE '[12]%'           -- Apenas entradas
GO

-- =====================================================
-- VW_BI_ROMANEIOS - Romaneios de Entrada de Graos
-- (Se houver tabela especifica de romaneios)
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_ROMANEIOS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_ROMANEIOS;
GO

CREATE VIEW dbo.VW_BI_ROMANEIOS AS
SELECT
    R.CODEMP                            AS codigo_empresa,
    R.NUMROM                            AS numero_romaneio,
    1                                   AS sequencia_item,
    'ROMANEIO'                          AS tipo_documento,

    R.DATROM                            AS data_entrada,
    R.DATROM                            AS data_emissao_nf,

    R.CODFOR                            AS codigo_fornecedor,
    F.NOMFOR                            AS nome_fornecedor,
    F.CGCCPF                            AS cnpj_cpf_fornecedor,
    F.CIDFOR                            AS cidade_fornecedor,
    F.SIGUFS                            AS uf_fornecedor,
    F.TIPFOR                            AS tipo_fornecedor,

    R.CODPRO                            AS codigo_produto,
    P.DESPRO                            AS descricao_produto,
    P.CODGRU                            AS grupo_produto,
    G.DESGRU                            AS descricao_grupo,
    P.UNIMED                            AS unidade_medida,

    R.CODFIL                            AS codigo_filial,

    '1102'                              AS cfop,
    'Compra de Mercadoria'              AS descricao_cfop,

    R.NUMPCC                            AS pedido_compra,
    R.NUMCTR                            AS contrato_compra,
    R.NUMNFP                            AS nota_produtor,
    R.OBSROM                            AS observacao,

    R.PESBRU                            AS quantidade_bruta_kg,

    R.PERUMI                            AS percentual_umidade,
    R.PERIMP                            AS percentual_impureza,
    ISNULL(R.PERAVAR, 0)                AS percentual_avariados,

    R.PESBRU * ISNULL(R.PERUMI, 0) / 100  AS desconto_umidade_kg,
    R.PESBRU * ISNULL(R.PERIMP, 0) / 100  AS desconto_impureza_kg,
    R.PESBRU * ISNULL(R.PERAVAR, 0) / 100 AS desconto_avariados_kg,

    R.PESBRU - R.PESLIQ                 AS quebra_tecnica_kg,
    CASE WHEN R.PESBRU > 0
         THEN (R.PESBRU - R.PESLIQ) / R.PESBRU * 100
         ELSE 0
    END                                 AS quebra_tecnica_perc,

    R.PESLIQ                            AS quantidade_liquida_kg,
    R.PESLIQ / ISNULL(NULLIF(P.PESUNI, 0), 60) AS quantidade_sacas,

    R.PREUNI                            AS valor_unitario_kg,
    R.PREUNI * ISNULL(NULLIF(P.PESUNI, 0), 60) AS valor_unitario_saca,

    R.VLRBRU                            AS valor_bruto,
    ISNULL(R.VLRDES, 0)                 AS valor_descontos,
    R.VLRLIQ                            AS valor_liquido,

    ISNULL(R.VLRFUN, 0)                 AS valor_funrural,
    ISNULL(R.VLRSEN, 0)                 AS valor_senar,
    ISNULL(R.VLRINS, 0)                 AS valor_inss,

    R.TIPCLASSIF                        AS tipo_classificacao,
    R.CODPEN                            AS peneira,

    R.CODSAF                            AS codigo_safra,

    R.CODTRA                            AS codigo_transportadora,
    R.PLAVEI                            AS placa_veiculo,

    R.DATALT                            AS data_alteracao_erp,
    R.USUALT                            AS usuario_alteracao

FROM E120ROM R WITH (NOLOCK)            -- Romaneios (ajustar nome da tabela)

LEFT JOIN E095FOR F WITH (NOLOCK)
    ON R.CODFOR = F.CODFOR
    AND R.CODEMP = F.CODEMP

LEFT JOIN E075PRO P WITH (NOLOCK)
    ON R.CODPRO = P.CODPRO
    AND R.CODEMP = P.CODEMP

LEFT JOIN E012GRU G WITH (NOLOCK)
    ON P.CODGRU = G.CODGRU
    AND P.CODEMP = G.CODEMP

WHERE R.SITROM <> 'C'                   -- Exclui romaneios cancelados
GO

-- =====================================================
-- VW_BI_COMPRAS_INCREMENTAL
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_COMPRAS_INCREMENTAL', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_COMPRAS_INCREMENTAL;
GO

CREATE VIEW dbo.VW_BI_COMPRAS_INCREMENTAL AS
SELECT *
FROM dbo.VW_BI_COMPRAS
WHERE data_alteracao_erp >= DATEADD(DAY, -2, GETDATE())
GO

PRINT 'Views de compras criadas com sucesso.';
GO
