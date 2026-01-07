-- =====================================================
-- ETL - CARGA DE TABELAS FATO
-- Data Warehouse BI Cerealista
-- =====================================================

USE [DW_Cerealista]
GO

-- =====================================================
-- FUNCAO: fn_get_sk_data
-- Retorna surrogate key para uma data
-- =====================================================
IF OBJECT_ID('dw.fn_get_sk_data', 'FN') IS NOT NULL
    DROP FUNCTION dw.fn_get_sk_data;
GO

CREATE FUNCTION dw.fn_get_sk_data(@data DATE)
RETURNS INT
AS
BEGIN
    RETURN ISNULL(
        CONVERT(INT, FORMAT(@data, 'yyyyMMdd')),
        -1
    );
END
GO

-- =====================================================
-- FUNCAO: fn_get_sk_pessoa
-- Retorna surrogate key para pessoa
-- =====================================================
IF OBJECT_ID('dw.fn_get_sk_pessoa', 'FN') IS NOT NULL
    DROP FUNCTION dw.fn_get_sk_pessoa;
GO

CREATE FUNCTION dw.fn_get_sk_pessoa(@codigo_erp VARCHAR(20))
RETURNS INT
AS
BEGIN
    DECLARE @sk INT;
    SELECT @sk = sk_pessoa
    FROM dw.DIM_PESSOA
    WHERE codigo_erp = @codigo_erp
      AND flag_registro_atual = 1;
    RETURN ISNULL(@sk, -1);
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_fato_financeiro
-- Carrega titulos a pagar e receber
-- =====================================================
IF OBJECT_ID('dw.sp_carga_fato_financeiro', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_fato_financeiro;
GO

CREATE PROCEDURE dw.sp_carga_fato_financeiro
    @incremental BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    PRINT 'Iniciando carga FATO_FINANCEIRO...';

    -- Se carga full, limpa tabela
    IF @incremental = 0
    BEGIN
        TRUNCATE TABLE dw.FATO_FINANCEIRO;
        PRINT 'Tabela truncada para carga full.';
    END

    -- Staging com dados do Senior
    IF OBJECT_ID('tempdb..#stg_titulos') IS NOT NULL
        DROP TABLE #stg_titulos;

    SELECT *
    INTO #stg_titulos
    FROM [SENIOR_XT].dbo.VW_BI_TITULOS
    WHERE (@incremental = 0)
       OR (data_alteracao_erp >= DATEADD(DAY, -2, GETDATE()));

    -- Remove registros que serao atualizados
    IF @incremental = 1
    BEGIN
        DELETE f
        FROM dw.FATO_FINANCEIRO f
        INNER JOIN #stg_titulos s
            ON f.codigo_titulo = s.numero_titulo
            AND f.sequencia_parcela = s.sequencia_parcela
            AND f.codigo_empresa = s.codigo_empresa;
    END

    -- Insere dados
    INSERT INTO dw.FATO_FINANCEIRO (
        codigo_titulo, sequencia_parcela, codigo_empresa,
        sk_data_emissao, sk_data_vencimento, sk_data_baixa, sk_data_previsao,
        sk_pessoa, sk_centro_custo, sk_filial,
        tipo_titulo, especie, portador, numero_documento, historico,
        valor_original, valor_juros, valor_multa, valor_desconto,
        valor_acrescimo, valor_pago, valor_aberto,
        dias_atraso, dias_ate_vencimento, status, flag_vencido, flag_baixado
    )
    SELECT
        s.numero_titulo,
        s.sequencia_parcela,
        s.codigo_empresa,
        dw.fn_get_sk_data(s.data_emissao),
        dw.fn_get_sk_data(s.data_vencimento),
        dw.fn_get_sk_data(s.data_baixa),
        dw.fn_get_sk_data(s.data_previsao),
        dw.fn_get_sk_pessoa(s.codigo_pessoa),
        ISNULL((SELECT sk_centro_custo FROM dw.DIM_CENTRO_CUSTO WHERE codigo_erp = s.codigo_centro_custo), -1),
        ISNULL((SELECT sk_filial FROM dw.DIM_FILIAL WHERE codigo_erp = s.codigo_filial), -1),
        s.tipo_pagar_receber,
        s.especie,
        s.portador,
        s.numero_documento,
        s.historico,
        s.valor_original,
        s.valor_juros,
        s.valor_multa,
        s.valor_desconto,
        s.valor_acrescimo,
        s.valor_pago,
        s.valor_aberto,
        s.dias_atraso,
        s.dias_ate_vencimento,
        s.status,
        CASE WHEN s.dias_atraso > 0 THEN 1 ELSE 0 END,
        CASE WHEN s.status = 'Baixado' THEN 1 ELSE 0 END
    FROM #stg_titulos s;

    DROP TABLE #stg_titulos;

    PRINT 'Carga FATO_FINANCEIRO concluida. Registros: ' +
          CAST(@@ROWCOUNT AS VARCHAR);
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_fato_vendas
-- Carrega notas fiscais de saida
-- =====================================================
IF OBJECT_ID('dw.sp_carga_fato_vendas', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_fato_vendas;
GO

CREATE PROCEDURE dw.sp_carga_fato_vendas
    @incremental BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    PRINT 'Iniciando carga FATO_VENDAS...';

    IF @incremental = 0
    BEGIN
        TRUNCATE TABLE dw.FATO_VENDAS;
    END

    -- Staging
    IF OBJECT_ID('tempdb..#stg_vendas') IS NOT NULL
        DROP TABLE #stg_vendas;

    SELECT *
    INTO #stg_vendas
    FROM [SENIOR_XT].dbo.VW_BI_VENDAS
    WHERE (@incremental = 0)
       OR (data_alteracao_erp >= DATEADD(DAY, -2, GETDATE()));

    -- Remove registros que serao atualizados
    IF @incremental = 1
    BEGIN
        DELETE f
        FROM dw.FATO_VENDAS f
        INNER JOIN #stg_vendas s
            ON f.numero_nf = s.numero_nf
            AND f.serie_nf = s.serie_nf
            AND f.sequencia_item = s.sequencia_item
            AND f.codigo_empresa = s.codigo_empresa;
    END

    -- Insere dados
    INSERT INTO dw.FATO_VENDAS (
        numero_nf, serie_nf, sequencia_item, codigo_empresa,
        sk_data, sk_cliente, sk_produto, sk_safra, sk_filial, sk_centro_custo,
        cfop, tipo_operacao, pedido_origem, contrato_origem, observacao,
        quantidade_kg, quantidade_sacas,
        valor_unitario_kg, valor_unitario_saca, custo_medio_kg, custo_medio_saca,
        valor_bruto,
        base_icms, valor_icms, aliquota_icms, valor_icms_st, valor_ipi,
        valor_pis, valor_cofins, valor_funrural, valor_total_impostos,
        valor_frete, valor_seguro, valor_outras_despesas, valor_desconto,
        valor_liquido, valor_contabil,
        custo_total, margem_bruta, margem_bruta_perc, margem_por_saca
    )
    SELECT
        s.numero_nf,
        s.serie_nf,
        s.sequencia_item,
        s.codigo_empresa,
        dw.fn_get_sk_data(s.data_emissao),
        dw.fn_get_sk_pessoa(s.codigo_cliente),
        ISNULL((SELECT sk_produto FROM dw.DIM_PRODUTO WHERE codigo_erp = s.codigo_produto), -1),
        ISNULL((SELECT sk_safra FROM dw.DIM_SAFRA WHERE codigo_safra = s.codigo_safra), -1),
        ISNULL((SELECT sk_filial FROM dw.DIM_FILIAL WHERE codigo_erp = s.codigo_filial), -1),
        -1, -- centro de custo
        s.cfop,
        s.tipo_operacao,
        s.pedido_venda,
        s.contrato_venda,
        s.observacao,
        s.quantidade_kg,
        s.quantidade_sacas,
        s.valor_unitario_kg,
        s.valor_unitario_saca,
        s.custo_medio_kg,
        s.custo_medio_saca,
        s.valor_bruto,
        s.base_icms,
        s.valor_icms,
        s.aliquota_icms,
        s.valor_icms_st,
        s.valor_ipi,
        s.valor_pis,
        s.valor_cofins,
        s.valor_funrural,
        s.valor_total_impostos,
        s.valor_frete,
        s.valor_seguro,
        s.valor_outras_despesas,
        s.valor_desconto,
        s.valor_liquido,
        s.valor_contabil,
        s.custo_total,
        s.margem_bruta,
        s.margem_bruta_perc,
        CASE WHEN s.quantidade_sacas > 0
             THEN s.margem_bruta / s.quantidade_sacas
             ELSE 0
        END
    FROM #stg_vendas s;

    DROP TABLE #stg_vendas;

    PRINT 'Carga FATO_VENDAS concluida. Registros: ' + CAST(@@ROWCOUNT AS VARCHAR);
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_fato_compras
-- Carrega notas fiscais de entrada / romaneios
-- =====================================================
IF OBJECT_ID('dw.sp_carga_fato_compras', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_fato_compras;
GO

CREATE PROCEDURE dw.sp_carga_fato_compras
    @incremental BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    PRINT 'Iniciando carga FATO_COMPRAS...';

    IF @incremental = 0
    BEGIN
        TRUNCATE TABLE dw.FATO_COMPRAS;
    END

    -- Staging
    IF OBJECT_ID('tempdb..#stg_compras') IS NOT NULL
        DROP TABLE #stg_compras;

    SELECT *
    INTO #stg_compras
    FROM [SENIOR_XT].dbo.VW_BI_COMPRAS
    WHERE (@incremental = 0)
       OR (data_alteracao_erp >= DATEADD(DAY, -2, GETDATE()));

    -- Remove registros que serao atualizados
    IF @incremental = 1
    BEGIN
        DELETE f
        FROM dw.FATO_COMPRAS f
        INNER JOIN #stg_compras s
            ON f.numero_documento = s.numero_nf
            AND f.sequencia_item = s.sequencia_item
            AND f.codigo_empresa = s.codigo_empresa;
    END

    -- Insere dados
    INSERT INTO dw.FATO_COMPRAS (
        numero_documento, serie_documento, sequencia_item, codigo_empresa,
        sk_data, sk_fornecedor, sk_produto, sk_safra, sk_filial, sk_centro_custo,
        tipo_documento, cfop, pedido_origem, contrato_origem, placa_veiculo, nota_produtor,
        quantidade_bruta_kg, percentual_umidade, percentual_impureza, percentual_avariados,
        desconto_umidade_kg, desconto_impureza_kg, desconto_avariados_kg,
        quebra_tecnica_kg, quebra_tecnica_perc,
        quantidade_liquida_kg, quantidade_sacas,
        valor_unitario_kg, valor_unitario_saca,
        valor_bruto, valor_descontos, valor_liquido,
        valor_funrural, valor_senar, valor_inss,
        tipo_classificacao, peneira
    )
    SELECT
        s.numero_nf,
        s.serie_nf,
        s.sequencia_item,
        s.codigo_empresa,
        dw.fn_get_sk_data(s.data_entrada),
        dw.fn_get_sk_pessoa(s.codigo_fornecedor),
        ISNULL((SELECT sk_produto FROM dw.DIM_PRODUTO WHERE codigo_erp = s.codigo_produto), -1),
        ISNULL((SELECT sk_safra FROM dw.DIM_SAFRA WHERE codigo_safra = s.codigo_safra), -1),
        ISNULL((SELECT sk_filial FROM dw.DIM_FILIAL WHERE codigo_erp = s.codigo_filial), -1),
        -1,
        s.tipo_documento,
        s.cfop,
        s.pedido_compra,
        s.contrato_compra,
        s.placa_veiculo,
        s.nota_produtor,
        s.quantidade_bruta_kg,
        s.percentual_umidade,
        s.percentual_impureza,
        s.percentual_avariados,
        s.desconto_umidade_kg,
        s.desconto_impureza_kg,
        s.desconto_avariados_kg,
        s.quebra_tecnica_kg,
        s.quebra_tecnica_perc,
        s.quantidade_liquida_kg,
        s.quantidade_sacas,
        s.valor_unitario_kg,
        s.valor_unitario_saca,
        s.valor_bruto,
        s.valor_descontos,
        s.valor_liquido,
        s.valor_funrural,
        s.valor_senar,
        s.valor_inss,
        s.tipo_classificacao,
        s.peneira
    FROM #stg_compras s;

    DROP TABLE #stg_compras;

    PRINT 'Carga FATO_COMPRAS concluida. Registros: ' + CAST(@@ROWCOUNT AS VARCHAR);
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_fato_estoque
-- Carrega movimentacoes de estoque
-- =====================================================
IF OBJECT_ID('dw.sp_carga_fato_estoque', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_fato_estoque;
GO

CREATE PROCEDURE dw.sp_carga_fato_estoque
    @incremental BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    PRINT 'Iniciando carga FATO_ESTOQUE...';

    IF @incremental = 0
    BEGIN
        TRUNCATE TABLE dw.FATO_ESTOQUE;
    END

    -- Staging
    IF OBJECT_ID('tempdb..#stg_estoque') IS NOT NULL
        DROP TABLE #stg_estoque;

    SELECT *
    INTO #stg_estoque
    FROM [SENIOR_XT].dbo.VW_BI_MOVIMENTOS_ESTOQUE
    WHERE (@incremental = 0)
       OR (data_alteracao_erp >= DATEADD(DAY, -2, GETDATE()));

    -- Remove registros que serao atualizados
    IF @incremental = 1
    BEGIN
        DELETE f
        FROM dw.FATO_ESTOQUE f
        INNER JOIN #stg_estoque s
            ON f.numero_movimento = s.numero_movimento
            AND f.sequencia = s.sequencia
            AND f.codigo_empresa = s.codigo_empresa;
    END

    -- Insere dados
    INSERT INTO dw.FATO_ESTOQUE (
        numero_movimento, sequencia, codigo_empresa,
        sk_data, sk_produto, sk_safra, sk_filial, sk_filial_destino, sk_centro_custo,
        tipo_movimento, subtipo_movimento, documento_origem,
        lote, localizacao, classificacao, observacao,
        quantidade_kg, quantidade_sacas,
        custo_unitario_kg, custo_unitario_saca, valor_total,
        saldo_anterior_kg, saldo_apos_kg, saldo_anterior_sacas, saldo_apos_sacas
    )
    SELECT
        s.numero_movimento,
        s.sequencia,
        s.codigo_empresa,
        dw.fn_get_sk_data(s.data_movimento),
        ISNULL((SELECT sk_produto FROM dw.DIM_PRODUTO WHERE codigo_erp = s.codigo_produto), -1),
        ISNULL((SELECT sk_safra FROM dw.DIM_SAFRA WHERE codigo_safra = s.codigo_safra), -1),
        ISNULL((SELECT sk_filial FROM dw.DIM_FILIAL WHERE codigo_erp = s.codigo_filial), -1),
        ISNULL((SELECT sk_filial FROM dw.DIM_FILIAL WHERE codigo_erp = s.codigo_filial_destino), NULL),
        ISNULL((SELECT sk_centro_custo FROM dw.DIM_CENTRO_CUSTO WHERE codigo_erp = s.codigo_centro_custo), -1),
        s.tipo_movimento,
        s.subtipo_movimento,
        s.numero_documento_origem,
        s.lote,
        s.localizacao,
        s.classificacao,
        s.observacao,
        s.quantidade_kg,
        s.quantidade_sacas,
        s.custo_unitario_kg,
        s.custo_unitario_saca,
        s.valor_total,
        s.saldo_anterior_kg,
        s.saldo_apos_kg,
        s.saldo_anterior_kg / 60,
        s.saldo_apos_kg / 60
    FROM #stg_estoque s;

    DROP TABLE #stg_estoque;

    PRINT 'Carga FATO_ESTOQUE concluida. Registros: ' + CAST(@@ROWCOUNT AS VARCHAR);
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_fato_saldo_estoque
-- Gera snapshot diario de saldos
-- =====================================================
IF OBJECT_ID('dw.sp_carga_fato_saldo_estoque', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_fato_saldo_estoque;
GO

CREATE PROCEDURE dw.sp_carga_fato_saldo_estoque
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @sk_data INT = dw.fn_get_sk_data(CAST(GETDATE() AS DATE));

    PRINT 'Gerando snapshot de saldo de estoque para data: ' + CAST(@sk_data AS VARCHAR);

    -- Remove snapshot do dia se existir
    DELETE FROM dw.FATO_SALDO_ESTOQUE WHERE sk_data = @sk_data;

    -- Insere snapshot atual
    INSERT INTO dw.FATO_SALDO_ESTOQUE (
        sk_data, sk_produto, sk_filial, sk_safra,
        saldo_kg, saldo_sacas,
        custo_medio_kg, custo_medio_saca, valor_estoque
    )
    SELECT
        @sk_data,
        ISNULL((SELECT sk_produto FROM dw.DIM_PRODUTO WHERE codigo_erp = s.codigo_produto), -1),
        ISNULL((SELECT sk_filial FROM dw.DIM_FILIAL WHERE codigo_erp = s.codigo_filial), -1),
        ISNULL((SELECT sk_safra FROM dw.DIM_SAFRA WHERE codigo_safra = s.codigo_safra), -1),
        s.saldo_kg,
        s.saldo_sacas,
        s.custo_medio_kg,
        s.custo_medio_saca,
        s.valor_estoque
    FROM [SENIOR_XT].dbo.VW_BI_SALDO_ESTOQUE s;

    PRINT 'Snapshot de estoque gerado. Registros: ' + CAST(@@ROWCOUNT AS VARCHAR);
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_completa_dw
-- Executa carga completa do Data Warehouse
-- =====================================================
IF OBJECT_ID('dw.sp_carga_completa_dw', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_completa_dw;
GO

CREATE PROCEDURE dw.sp_carga_completa_dw
    @tipo_carga VARCHAR(10) = 'INCREMENTAL'  -- FULL ou INCREMENTAL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @incremental BIT = CASE WHEN @tipo_carga = 'FULL' THEN 0 ELSE 1 END;

    PRINT '================================================================';
    PRINT 'INICIO CARGA ' + @tipo_carga + ' DO DATA WAREHOUSE';
    PRINT 'Data/Hora: ' + CONVERT(VARCHAR, GETDATE(), 120);
    PRINT '================================================================';

    BEGIN TRY
        -- 1. Carga de Dimensoes
        PRINT '';
        PRINT '>>> ETAPA 1: Carga de Dimensoes';
        EXEC dw.sp_carga_todas_dimensoes;

        -- 2. Carga de Fatos
        PRINT '';
        PRINT '>>> ETAPA 2: Carga de Fatos';
        EXEC dw.sp_carga_fato_financeiro @incremental = @incremental;
        EXEC dw.sp_carga_fato_vendas @incremental = @incremental;
        EXEC dw.sp_carga_fato_compras @incremental = @incremental;
        EXEC dw.sp_carga_fato_estoque @incremental = @incremental;

        -- 3. Snapshot de Estoque
        PRINT '';
        PRINT '>>> ETAPA 3: Snapshot de Estoque';
        EXEC dw.sp_carga_fato_saldo_estoque;

        PRINT '';
        PRINT '================================================================';
        PRINT 'CARGA DO DATA WAREHOUSE CONCLUIDA COM SUCESSO';
        PRINT 'Data/Hora: ' + CONVERT(VARCHAR, GETDATE(), 120);
        PRINT '================================================================';

    END TRY
    BEGIN CATCH
        PRINT '';
        PRINT '================================================================';
        PRINT 'ERRO NA CARGA DO DATA WAREHOUSE';
        PRINT 'Mensagem: ' + ERROR_MESSAGE();
        PRINT 'Linha: ' + CAST(ERROR_LINE() AS VARCHAR);
        PRINT '================================================================';
        THROW;
    END CATCH
END
GO

PRINT 'Procedures de carga de fatos criadas com sucesso.';
GO
