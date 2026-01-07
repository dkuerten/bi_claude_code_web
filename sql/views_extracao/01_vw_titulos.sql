-- =====================================================
-- VIEW DE EXTRACAO - TITULOS A PAGAR E RECEBER
-- Fonte: Senior ERP XT - Modulo Financeiro
-- =====================================================

USE [SENIOR_XT]  -- Ajustar nome do banco Senior
GO

-- =====================================================
-- VW_BI_TITULOS - Titulos a Pagar e Receber
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_TITULOS', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_TITULOS;
GO

CREATE VIEW dbo.VW_BI_TITULOS AS
SELECT
    -- Identificacao do titulo
    T.CODEMP                            AS codigo_empresa,
    T.CODTPT                            AS tipo_titulo,         -- TPA=Pagar, TPR=Receber
    T.NUMNFV                            AS numero_titulo,
    T.CODSNF                            AS sequencia_parcela,
    CASE WHEN T.CODTPT LIKE 'TPA%' THEN 'P' ELSE 'R' END AS tipo_pagar_receber,

    -- Datas
    T.DATEMI                            AS data_emissao,
    T.DATVCT                            AS data_vencimento,
    B.DATPGT                            AS data_baixa,
    T.DATPRV                            AS data_previsao,

    -- Pessoa (Cliente/Fornecedor)
    T.CODCLI                            AS codigo_pessoa,
    P.NOMCLI                            AS nome_pessoa,
    P.CGCCPF                            AS cnpj_cpf,

    -- Filial e Centro de Custo
    T.CODFIL                            AS codigo_filial,
    T.CODCCU                            AS codigo_centro_custo,

    -- Valores
    T.VLRORI                            AS valor_original,
    ISNULL(B.VLRJUR, 0)                 AS valor_juros,
    ISNULL(B.VLRMUL, 0)                 AS valor_multa,
    ISNULL(B.VLRDES, 0)                 AS valor_desconto,
    ISNULL(B.VLRACR, 0)                 AS valor_acrescimo,
    ISNULL(B.VLRBAI, 0)                 AS valor_pago,
    T.VLRORI - ISNULL(B.VLRBAI, 0)      AS valor_aberto,

    -- Atributos
    T.CODSPE                            AS especie,
    T.CODPOR                            AS codigo_portador,
    POR.DESPOR                          AS portador,
    T.OBSFIN                            AS historico,
    T.NUMDUQ                            AS numero_documento,

    -- Status calculado
    CASE
        WHEN T.STAFIN = 'L' THEN 'Cancelado'
        WHEN ISNULL(B.VLRBAI, 0) >= T.VLRORI THEN 'Baixado'
        WHEN ISNULL(B.VLRBAI, 0) > 0 THEN 'Parcial'
        ELSE 'Aberto'
    END                                 AS status,

    -- Indicadores
    CASE WHEN T.DATVCT < GETDATE() AND ISNULL(B.VLRBAI, 0) < T.VLRORI
         THEN DATEDIFF(DAY, T.DATVCT, GETDATE())
         ELSE 0
    END                                 AS dias_atraso,

    CASE WHEN T.DATVCT >= GETDATE()
         THEN DATEDIFF(DAY, GETDATE(), T.DATVCT)
         ELSE 0
    END                                 AS dias_ate_vencimento,

    -- Controle de atualizacao
    T.DATALT                            AS data_alteracao_erp,
    T.USUALT                            AS usuario_alteracao

FROM E301TIT T WITH (NOLOCK)            -- Titulos
LEFT JOIN (
    -- Agrupa baixas por titulo
    SELECT
        CODEMP, CODTPT, NUMNFV, CODSNF,
        MAX(DATPGT) AS DATPGT,
        SUM(VLRJUR) AS VLRJUR,
        SUM(VLRMUL) AS VLRMUL,
        SUM(VLRDES) AS VLRDES,
        SUM(VLRACR) AS VLRACR,
        SUM(VLRBAI) AS VLRBAI
    FROM E301BAI WITH (NOLOCK)
    GROUP BY CODEMP, CODTPT, NUMNFV, CODSNF
) B ON T.CODEMP = B.CODEMP
    AND T.CODTPT = B.CODTPT
    AND T.NUMNFV = B.NUMNFV
    AND T.CODSNF = B.CODSNF

LEFT JOIN E085CLI P WITH (NOLOCK)       -- Clientes/Fornecedores
    ON T.CODCLI = P.CODCLI
    AND T.CODEMP = P.CODEMP

LEFT JOIN E028POR POR WITH (NOLOCK)     -- Portadores
    ON T.CODPOR = POR.CODPOR
    AND T.CODEMP = POR.CODEMP

WHERE T.STAFIN <> 'X'                   -- Exclui registros excluidos
GO

-- =====================================================
-- VW_BI_TITULOS_INCREMENTAL - Para carga incremental
-- =====================================================
IF OBJECT_ID('dbo.VW_BI_TITULOS_INCREMENTAL', 'V') IS NOT NULL
    DROP VIEW dbo.VW_BI_TITULOS_INCREMENTAL;
GO

CREATE VIEW dbo.VW_BI_TITULOS_INCREMENTAL AS
SELECT *
FROM dbo.VW_BI_TITULOS
WHERE data_alteracao_erp >= DATEADD(DAY, -2, GETDATE())  -- Ultimos 2 dias
GO

PRINT 'Views de titulos criadas com sucesso.';
GO
