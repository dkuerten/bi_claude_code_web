-- =====================================================
-- VIEW DE EXTRACAO - ESTOQUE E MOVIMENTACOES
-- Fonte: Senior ERP XT - Modulo Estoque
-- =====================================================

USE [SENIOR_XT]  -- Ajustar nome do banco Senior
GO

-- =====================================================
-- VW_BI_MOVIMENTOS_ESTOQUE - Movimentacoes de Estoque
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_MOVIMENTOS_ESTOQUE', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_MOVIMENTOS_ESTOQUE;
GO

CREATE VIEW dbo.VW_BI_MOVIMENTOS_ESTOQUE AS
SELECT
    -- Identificacao do Movimento
    M.CODEMP                            AS codigo_empresa,
    M.NUMMOV                            AS numero_movimento,
    M.SEQMOV                            AS sequencia,

    -- Data
    M.DATMOV                            AS data_movimento,

    -- Produto
    M.CODPRO                            AS codigo_produto,
    P.DESPRO                            AS descricao_produto,
    P.CODGRU                            AS grupo_produto,
    G.DESGRU                            AS descricao_grupo,

    -- Filial / Deposito
    M.CODFIL                            AS codigo_filial,
    M.CODDEP                            AS codigo_deposito,
    D.DESDEP                            AS descricao_deposito,

    -- Filial Destino (para transferencias)
    M.CODFLD                            AS codigo_filial_destino,
    M.CODDPD                            AS codigo_deposito_destino,

    -- Tipo de Movimento
    M.CODTNS                            AS codigo_transacao,
    T.DESTNS                            AS descricao_transacao,
    CASE
        WHEN M.CODTNS IN ('ENT', '110', '111') THEN 'Entrada'
        WHEN M.CODTNS IN ('SAI', '210', '211') THEN 'Saida'
        WHEN M.CODTNS IN ('TRF', '310', '311') THEN 'Transferencia'
        WHEN M.CODTNS IN ('AJU', '410', '411') THEN 'Ajuste'
        ELSE 'Outros'
    END                                 AS tipo_movimento,

    CASE
        WHEN M.CODTNS IN ('110', '1102') THEN 'Compra'
        WHEN M.CODTNS IN ('210', '5102') THEN 'Venda'
        WHEN M.CODTNS IN ('115') THEN 'Devolucao Cliente'
        WHEN M.CODTNS IN ('215') THEN 'Devolucao Fornecedor'
        WHEN M.CODTNS IN ('310') THEN 'Transferencia Saida'
        WHEN M.CODTNS IN ('311') THEN 'Transferencia Entrada'
        WHEN M.CODTNS IN ('410') THEN 'Ajuste Positivo'
        WHEN M.CODTNS IN ('411') THEN 'Ajuste Negativo'
        WHEN M.CODTNS IN ('420') THEN 'Perda'
        WHEN M.CODTNS IN ('421') THEN 'Sobra'
        ELSE T.DESTNS
    END                                 AS subtipo_movimento,

    -- Documento Origem
    M.TIPDOC                            AS tipo_documento_origem,
    M.NUMDOC                            AS numero_documento_origem,

    -- Lote e Classificacao
    M.CODLOT                            AS lote,
    M.CODLOC                            AS localizacao,
    M.CODCLA                            AS classificacao,

    -- Quantidades (positivo = entrada, negativo = saida)
    CASE
        WHEN M.CODTNS IN ('ENT', '110', '111', '115', '311', '410', '421')
        THEN M.QTDMOV
        ELSE -M.QTDMOV
    END                                 AS quantidade_kg,

    CASE
        WHEN M.CODTNS IN ('ENT', '110', '111', '115', '311', '410', '421')
        THEN M.QTDMOV / ISNULL(NULLIF(P.PESUNI, 0), 60)
        ELSE -M.QTDMOV / ISNULL(NULLIF(P.PESUNI, 0), 60)
    END                                 AS quantidade_sacas,

    -- Valores
    M.CUSMED                            AS custo_unitario_kg,
    M.CUSMED * ISNULL(NULLIF(P.PESUNI, 0), 60) AS custo_unitario_saca,
    M.CUSMED * M.QTDMOV                 AS valor_total,

    -- Saldos
    M.SLDANT                            AS saldo_anterior_kg,
    M.SLDANT + CASE
        WHEN M.CODTNS IN ('ENT', '110', '111', '115', '311', '410', '421')
        THEN M.QTDMOV
        ELSE -M.QTDMOV
    END                                 AS saldo_apos_kg,

    -- Safra
    M.CODSAF                            AS codigo_safra,

    -- Centro de Custo
    M.CODCCU                            AS codigo_centro_custo,

    -- Observacoes
    M.OBSMOV                            AS observacao,

    -- Controle
    M.DATALT                            AS data_alteracao_erp,
    M.USUALT                            AS usuario_alteracao

FROM E210MOV M WITH (NOLOCK)            -- Movimentos de Estoque

LEFT JOIN E075PRO P WITH (NOLOCK)       -- Produtos
    ON M.CODPRO = P.CODPRO
    AND M.CODEMP = P.CODEMP

LEFT JOIN E012GRU G WITH (NOLOCK)       -- Grupos de Produto
    ON P.CODGRU = G.CODGRU
    AND P.CODEMP = G.CODEMP

LEFT JOIN E200DEP D WITH (NOLOCK)       -- Depositos
    ON M.CODDEP = D.CODDEP
    AND M.CODEMP = D.CODEMP
    AND M.CODFIL = D.CODFIL

LEFT JOIN E200TNS T WITH (NOLOCK)       -- Transacoes de Estoque
    ON M.CODTNS = T.CODTNS
    AND M.CODEMP = T.CODEMP

WHERE M.SITMOV <> 'C'                   -- Exclui movimentos cancelados
GO

-- =====================================================
-- VW_BI_SALDO_ESTOQUE - Saldo Atual de Estoque
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_SALDO_ESTOQUE', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_SALDO_ESTOQUE;
GO

CREATE VIEW dbo.VW_BI_SALDO_ESTOQUE AS
SELECT
    S.CODEMP                            AS codigo_empresa,
    S.CODFIL                            AS codigo_filial,
    S.CODDEP                            AS codigo_deposito,
    D.DESDEP                            AS descricao_deposito,

    S.CODPRO                            AS codigo_produto,
    P.DESPRO                            AS descricao_produto,
    P.CODGRU                            AS grupo_produto,
    G.DESGRU                            AS descricao_grupo,

    S.CODLOT                            AS lote,
    S.CODSAF                            AS codigo_safra,

    S.QTDEST                            AS saldo_kg,
    S.QTDEST / ISNULL(NULLIF(P.PESUNI, 0), 60) AS saldo_sacas,

    S.CUSMED                            AS custo_medio_kg,
    S.CUSMED * ISNULL(NULLIF(P.PESUNI, 0), 60) AS custo_medio_saca,

    S.QTDEST * S.CUSMED                 AS valor_estoque,

    S.DATULT                            AS data_ultimo_movimento,

    GETDATE()                           AS data_consulta

FROM E205SAL S WITH (NOLOCK)            -- Saldos de Estoque

LEFT JOIN E075PRO P WITH (NOLOCK)
    ON S.CODPRO = P.CODPRO
    AND S.CODEMP = P.CODEMP

LEFT JOIN E012GRU G WITH (NOLOCK)
    ON P.CODGRU = G.CODGRU
    AND P.CODEMP = G.CODEMP

LEFT JOIN E200DEP D WITH (NOLOCK)
    ON S.CODDEP = D.CODDEP
    AND S.CODEMP = D.CODEMP
    AND S.CODFIL = D.CODFIL

WHERE S.QTDEST <> 0                     -- Apenas produtos com saldo
GO

-- =====================================================
-- VW_BI_MOVIMENTOS_ESTOQUE_INCREMENTAL
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_MOVIMENTOS_ESTOQUE_INCREMENTAL', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_MOVIMENTOS_ESTOQUE_INCREMENTAL;
GO

CREATE VIEW dbo.VW_BI_MOVIMENTOS_ESTOQUE_INCREMENTAL AS
SELECT *
FROM dbo.VW_BI_MOVIMENTOS_ESTOQUE
WHERE data_alteracao_erp >= DATEADD(DAY, -2, GETDATE())
GO

PRINT 'Views de estoque criadas com sucesso.';
GO
