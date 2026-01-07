-- =====================================================
-- VIEW DE EXTRACAO - VENDAS (NOTAS FISCAIS DE SAIDA)
-- Fonte: Senior ERP XT - Modulo Fiscal/Vendas
-- =====================================================

USE [SENIOR_XT]  -- Ajustar nome do banco Senior
GO

-- =====================================================
-- VW_BI_VENDAS - Notas Fiscais de Saida por Item
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_VENDAS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_VENDAS;
GO

CREATE VIEW dbo.VW_BI_VENDAS AS
SELECT
    -- Identificacao da NF
    NF.CODEMP                           AS codigo_empresa,
    NF.NUMNFV                           AS numero_nf,
    NF.CODSNF                           AS serie_nf,
    INF.SEQIPD                          AS sequencia_item,

    -- Data
    NF.DATEMI                           AS data_emissao,

    -- Cliente
    NF.CODCLI                           AS codigo_cliente,
    C.NOMCLI                            AS nome_cliente,
    C.CGCCPF                            AS cnpj_cpf_cliente,
    C.CIDCLI                            AS cidade_cliente,
    C.SIGUFS                            AS uf_cliente,

    -- Produto
    INF.CODPRO                          AS codigo_produto,
    P.DESPRO                            AS descricao_produto,
    P.CODGRU                            AS grupo_produto,
    G.DESGRU                            AS descricao_grupo,
    P.UNIMED                            AS unidade_medida,

    -- Filial
    NF.CODFIL                           AS codigo_filial,

    -- CFOP e Operacao
    INF.CODCFO                          AS cfop,
    CFO.DESCFO                          AS descricao_cfop,
    CASE
        WHEN INF.CODCFO LIKE '5%' OR INF.CODCFO LIKE '6%' THEN 'Venda'
        WHEN INF.CODCFO LIKE '1%' OR INF.CODCFO LIKE '2%' THEN 'Devolucao'
        ELSE 'Outros'
    END                                 AS tipo_operacao,

    -- Referencias
    NF.NUMPVC                           AS pedido_venda,
    NF.NUMCTR                           AS contrato_venda,
    NF.OBSNFV                           AS observacao,

    -- Quantidades
    INF.QTDFAT                          AS quantidade_faturada,
    INF.QTDFAT                          AS quantidade_kg,
    INF.QTDFAT / ISNULL(NULLIF(P.PESUNI, 0), 60) AS quantidade_sacas,

    -- Valores Unitarios
    INF.PREUNI                          AS valor_unitario,
    INF.PREUNI                          AS valor_unitario_kg,
    INF.PREUNI * ISNULL(NULLIF(P.PESUNI, 0), 60) AS valor_unitario_saca,

    -- Custo
    ISNULL(INF.CUSMED, 0)               AS custo_medio_unitario,
    ISNULL(INF.CUSMED, 0)               AS custo_medio_kg,
    ISNULL(INF.CUSMED, 0) * ISNULL(NULLIF(P.PESUNI, 0), 60) AS custo_medio_saca,

    -- Valores Brutos
    INF.VLRMER                          AS valor_bruto,

    -- Impostos
    INF.BASICM                          AS base_icms,
    INF.VLRICM                          AS valor_icms,
    INF.PERICM                          AS aliquota_icms,
    ISNULL(INF.VLRIST, 0)               AS valor_icms_st,
    ISNULL(INF.VLRIPI, 0)               AS valor_ipi,
    ISNULL(INF.VLRPIS, 0)               AS valor_pis,
    ISNULL(INF.VLRCOF, 0)               AS valor_cofins,
    ISNULL(INF.VLRFUN, 0)               AS valor_funrural,

    ISNULL(INF.VLRICM, 0) +
    ISNULL(INF.VLRIST, 0) +
    ISNULL(INF.VLRIPI, 0) +
    ISNULL(INF.VLRPIS, 0) +
    ISNULL(INF.VLRCOF, 0) +
    ISNULL(INF.VLRFUN, 0)               AS valor_total_impostos,

    -- Despesas
    ISNULL(INF.VLRFRE, 0)               AS valor_frete,
    ISNULL(INF.VLRSEG, 0)               AS valor_seguro,
    ISNULL(INF.VLRODE, 0)               AS valor_outras_despesas,
    ISNULL(INF.VLRDES, 0)               AS valor_desconto,

    -- Valores Liquidos
    INF.VLRMER -
    ISNULL(INF.VLRICM, 0) -
    ISNULL(INF.VLRPIS, 0) -
    ISNULL(INF.VLRCOF, 0) -
    ISNULL(INF.VLRFUN, 0)               AS valor_liquido,

    INF.VLRCTB                          AS valor_contabil,

    -- Custo Total e Margem
    ISNULL(INF.CUSMED, 0) * INF.QTDFAT  AS custo_total,

    (INF.VLRMER - ISNULL(INF.VLRICM, 0) - ISNULL(INF.VLRPIS, 0) -
     ISNULL(INF.VLRCOF, 0) - ISNULL(INF.VLRFUN, 0)) -
    (ISNULL(INF.CUSMED, 0) * INF.QTDFAT) AS margem_bruta,

    CASE WHEN INF.VLRMER > 0
         THEN ((INF.VLRMER - ISNULL(INF.VLRICM, 0) - ISNULL(INF.VLRPIS, 0) -
                ISNULL(INF.VLRCOF, 0) - ISNULL(INF.VLRFUN, 0)) -
               (ISNULL(INF.CUSMED, 0) * INF.QTDFAT)) / INF.VLRMER * 100
         ELSE 0
    END                                 AS margem_bruta_perc,

    -- Safra (campo customizado - ajustar conforme configuracao)
    NF.CODSAF                           AS codigo_safra,

    -- Controle
    NF.DATALT                           AS data_alteracao_erp,
    NF.USUALT                           AS usuario_alteracao

FROM E660NFV NF WITH (NOLOCK)           -- Notas Fiscais de Saida (Cabecalho)
INNER JOIN E660INF INF WITH (NOLOCK)    -- Itens das Notas Fiscais
    ON NF.CODEMP = INF.CODEMP
    AND NF.NUMNFV = INF.NUMNFV
    AND NF.CODSNF = INF.CODSNF
    AND NF.CODFIL = INF.CODFIL

LEFT JOIN E085CLI C WITH (NOLOCK)       -- Clientes
    ON NF.CODCLI = C.CODCLI
    AND NF.CODEMP = C.CODEMP

LEFT JOIN E075PRO P WITH (NOLOCK)       -- Produtos
    ON INF.CODPRO = P.CODPRO
    AND INF.CODEMP = P.CODEMP

LEFT JOIN E012GRU G WITH (NOLOCK)       -- Grupos de Produto
    ON P.CODGRU = G.CODGRU
    AND P.CODEMP = G.CODEMP

LEFT JOIN E007CFO CFO WITH (NOLOCK)     -- CFOPs
    ON INF.CODCFO = CFO.CODCFO

WHERE NF.SITEMI <> 'C'                  -- Exclui notas canceladas
  AND INF.CODCFO LIKE '[56]%'           -- Apenas saidas
GO

-- =====================================================
-- VW_BI_VENDAS_INCREMENTAL - Para carga incremental
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_VENDAS_INCREMENTAL', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_VENDAS_INCREMENTAL;
GO

CREATE VIEW dbo.VW_BI_VENDAS_INCREMENTAL AS
SELECT *
FROM dbo.VW_BI_VENDAS
WHERE data_alteracao_erp >= DATEADD(DAY, -2, GETDATE())
GO

PRINT 'Views de vendas criadas com sucesso.';
GO
