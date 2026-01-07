-- =====================================================
-- ETL - CARGA DE DIMENSOES
-- Data Warehouse BI Cerealista
-- =====================================================

USE [DW_Cerealista]
GO

-- =====================================================
-- PROCEDURE: sp_carga_dim_tempo
-- Gera calendario para N anos
-- =====================================================
IF OBJECT_ID('dw.sp_carga_dim_tempo', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_dim_tempo;
GO

CREATE PROCEDURE dw.sp_carga_dim_tempo
    @ano_inicio INT = 2020,
    @ano_fim INT = 2030
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @data DATE = DATEFROMPARTS(@ano_inicio, 1, 1);
    DECLARE @data_fim DATE = DATEFROMPARTS(@ano_fim, 12, 31);

    -- Limpa dados existentes (exceto registro -1)
    DELETE FROM dw.DIM_TEMPO WHERE sk_data > 0;

    -- Gera calendario
    WHILE @data <= @data_fim
    BEGIN
        INSERT INTO dw.DIM_TEMPO (
            sk_data, data, ano, mes, dia, trimestre, semestre,
            semana_ano, dia_semana, nome_dia_semana, nome_mes,
            nome_mes_abrev, ano_mes, ano_safra, flag_dia_util, flag_feriado
        )
        SELECT
            CONVERT(INT, FORMAT(@data, 'yyyyMMdd')),
            @data,
            YEAR(@data),
            MONTH(@data),
            DAY(@data),
            DATEPART(QUARTER, @data),
            CASE WHEN MONTH(@data) <= 6 THEN 1 ELSE 2 END,
            DATEPART(WEEK, @data),
            DATEPART(WEEKDAY, @data),
            CASE DATEPART(WEEKDAY, @data)
                WHEN 1 THEN 'Domingo'
                WHEN 2 THEN 'Segunda-feira'
                WHEN 3 THEN 'Terca-feira'
                WHEN 4 THEN 'Quarta-feira'
                WHEN 5 THEN 'Quinta-feira'
                WHEN 6 THEN 'Sexta-feira'
                WHEN 7 THEN 'Sabado'
            END,
            CASE MONTH(@data)
                WHEN 1 THEN 'Janeiro'
                WHEN 2 THEN 'Fevereiro'
                WHEN 3 THEN 'Marco'
                WHEN 4 THEN 'Abril'
                WHEN 5 THEN 'Maio'
                WHEN 6 THEN 'Junho'
                WHEN 7 THEN 'Julho'
                WHEN 8 THEN 'Agosto'
                WHEN 9 THEN 'Setembro'
                WHEN 10 THEN 'Outubro'
                WHEN 11 THEN 'Novembro'
                WHEN 12 THEN 'Dezembro'
            END,
            CASE MONTH(@data)
                WHEN 1 THEN 'Jan'
                WHEN 2 THEN 'Fev'
                WHEN 3 THEN 'Mar'
                WHEN 4 THEN 'Abr'
                WHEN 5 THEN 'Mai'
                WHEN 6 THEN 'Jun'
                WHEN 7 THEN 'Jul'
                WHEN 8 THEN 'Ago'
                WHEN 9 THEN 'Set'
                WHEN 10 THEN 'Out'
                WHEN 11 THEN 'Nov'
                WHEN 12 THEN 'Dez'
            END,
            FORMAT(@data, 'yyyy-MM'),
            -- Ano safra: Jul a Jun do ano seguinte
            CASE
                WHEN MONTH(@data) >= 7
                THEN CAST(YEAR(@data) AS VARCHAR) + '/' + RIGHT(CAST(YEAR(@data) + 1 AS VARCHAR), 2)
                ELSE CAST(YEAR(@data) - 1 AS VARCHAR) + '/' + RIGHT(CAST(YEAR(@data) AS VARCHAR), 2)
            END,
            -- Dia util (simplificado - sem feriados)
            CASE WHEN DATEPART(WEEKDAY, @data) IN (1, 7) THEN 0 ELSE 1 END,
            0;

        SET @data = DATEADD(DAY, 1, @data);
    END

    PRINT 'Dimensao tempo carregada com sucesso.';
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_dim_pessoa
-- Carrega clientes e fornecedores do Senior XT
-- =====================================================
IF OBJECT_ID('dw.sp_carga_dim_pessoa', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_dim_pessoa;
GO

CREATE PROCEDURE dw.sp_carga_dim_pessoa
AS
BEGIN
    SET NOCOUNT ON;

    -- Staging: Unifica clientes e fornecedores
    IF OBJECT_ID('tempdb..#stg_pessoa') IS NOT NULL
        DROP TABLE #stg_pessoa;

    SELECT
        codigo_empresa,
        codigo_cliente AS codigo_erp,
        tipo_pessoa,
        razao_social,
        nome_fantasia,
        cnpj_cpf,
        cnpj_cpf_masked,
        inscricao_estadual,
        tipo_cliente AS tipo_produtor,
        endereco,
        cidade,
        estado,
        cep,
        regiao,
        grupo_economico,
        limite_credito,
        prazo_medio,
        flag_ativo,
        data_cadastro,
        data_alteracao_erp
    INTO #stg_pessoa
    FROM [SENIOR_XT].dbo.VW_BI_CLIENTES

    UNION ALL

    SELECT
        codigo_empresa,
        codigo_fornecedor AS codigo_erp,
        tipo_pessoa,
        razao_social,
        nome_fantasia,
        cnpj_cpf,
        cnpj_cpf_masked,
        inscricao_estadual,
        tipo_produtor,
        endereco,
        cidade,
        estado,
        cep,
        regiao,
        grupo_economico,
        NULL AS limite_credito,
        NULL AS prazo_medio,
        flag_ativo,
        data_cadastro,
        data_alteracao_erp
    FROM [SENIOR_XT].dbo.VW_BI_FORNECEDORES;

    -- Merge: Insere novos e atualiza existentes
    MERGE dw.DIM_PESSOA AS target
    USING (
        SELECT DISTINCT
            codigo_erp,
            tipo_pessoa,
            razao_social,
            nome_fantasia,
            cnpj_cpf,
            cnpj_cpf_masked,
            inscricao_estadual,
            tipo_produtor,
            endereco,
            cidade,
            estado,
            cep,
            regiao,
            grupo_economico,
            limite_credito,
            prazo_medio,
            flag_ativo,
            data_cadastro
        FROM #stg_pessoa
    ) AS source
    ON target.codigo_erp = source.codigo_erp
       AND target.flag_registro_atual = 1
    WHEN MATCHED AND (
        target.razao_social <> source.razao_social OR
        target.cidade <> source.cidade OR
        target.estado <> source.estado OR
        target.flag_ativo <> source.flag_ativo
    ) THEN
        UPDATE SET
            target.razao_social = source.razao_social,
            target.nome_fantasia = source.nome_fantasia,
            target.tipo_produtor = source.tipo_produtor,
            target.cidade = source.cidade,
            target.estado = source.estado,
            target.regiao = source.regiao,
            target.limite_credito = source.limite_credito,
            target.prazo_medio = source.prazo_medio,
            target.flag_ativo = source.flag_ativo,
            target.data_atualizacao = GETDATE()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (codigo_erp, tipo_pessoa, razao_social, nome_fantasia,
                cnpj_cpf, cnpj_cpf_masked, inscricao_estadual, tipo_produtor,
                endereco, cidade, estado, cep, regiao, grupo_economico,
                limite_credito, prazo_medio, flag_ativo, data_cadastro,
                data_inicio_vigencia, flag_registro_atual)
        VALUES (source.codigo_erp, source.tipo_pessoa, source.razao_social,
                source.nome_fantasia, source.cnpj_cpf, source.cnpj_cpf_masked,
                source.inscricao_estadual, source.tipo_produtor, source.endereco,
                source.cidade, source.estado, source.cep, source.regiao,
                source.grupo_economico, source.limite_credito, source.prazo_medio,
                source.flag_ativo, source.data_cadastro, GETDATE(), 1);

    DROP TABLE #stg_pessoa;

    PRINT 'Dimensao pessoa carregada com sucesso.';
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_dim_produto
-- =====================================================
IF OBJECT_ID('dw.sp_carga_dim_produto', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_dim_produto;
GO

CREATE PROCEDURE dw.sp_carga_dim_produto
AS
BEGIN
    SET NOCOUNT ON;

    MERGE dw.DIM_PRODUTO AS target
    USING (
        SELECT DISTINCT
            codigo_produto AS codigo_erp,
            descricao,
            descricao_reduzida,
            tipo_grao,
            descricao_grupo AS grupo_produto,
            subgrupo_produto,
            unidade_medida,
            fator_conversao_saca,
            ncm,
            cest,
            origem,
            flag_ativo
        FROM [SENIOR_XT].dbo.VW_BI_PRODUTOS
    ) AS source
    ON target.codigo_erp = source.codigo_erp
    WHEN MATCHED THEN
        UPDATE SET
            target.descricao = source.descricao,
            target.tipo_grao = source.tipo_grao,
            target.grupo_produto = source.grupo_produto,
            target.ncm = source.ncm,
            target.flag_ativo = source.flag_ativo,
            target.data_atualizacao = GETDATE()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (codigo_erp, descricao, descricao_reduzida, tipo_grao,
                grupo_produto, subgrupo_produto, unidade_medida,
                fator_conversao_saca, ncm, cest, origem, flag_ativo)
        VALUES (source.codigo_erp, source.descricao, source.descricao_reduzida,
                source.tipo_grao, source.grupo_produto, source.subgrupo_produto,
                source.unidade_medida, source.fator_conversao_saca, source.ncm,
                source.cest, source.origem, source.flag_ativo);

    PRINT 'Dimensao produto carregada com sucesso.';
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_dim_filial
-- =====================================================
IF OBJECT_ID('dw.sp_carga_dim_filial', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_dim_filial;
GO

CREATE PROCEDURE dw.sp_carga_dim_filial
AS
BEGIN
    SET NOCOUNT ON;

    MERGE dw.DIM_FILIAL AS target
    USING (
        SELECT DISTINCT
            codigo_filial AS codigo_erp,
            razao_social,
            nome_fantasia,
            cnpj,
            inscricao_estadual,
            tipo_unidade,
            capacidade_armazenagem,
            endereco,
            cidade,
            estado,
            cep,
            latitude,
            longitude,
            flag_ativo
        FROM [SENIOR_XT].dbo.VW_BI_FILIAIS
    ) AS source
    ON target.codigo_erp = source.codigo_erp
    WHEN MATCHED THEN
        UPDATE SET
            target.razao_social = source.razao_social,
            target.nome_fantasia = source.nome_fantasia,
            target.capacidade_armazenagem = source.capacidade_armazenagem,
            target.flag_ativo = source.flag_ativo,
            target.data_atualizacao = GETDATE()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (codigo_erp, razao_social, nome_fantasia, cnpj,
                inscricao_estadual, tipo_unidade, capacidade_armazenagem,
                endereco, cidade, estado, cep, latitude, longitude, flag_ativo)
        VALUES (source.codigo_erp, source.razao_social, source.nome_fantasia,
                source.cnpj, source.inscricao_estadual, source.tipo_unidade,
                source.capacidade_armazenagem, source.endereco, source.cidade,
                source.estado, source.cep, source.latitude, source.longitude,
                source.flag_ativo);

    PRINT 'Dimensao filial carregada com sucesso.';
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_dim_safra
-- =====================================================
IF OBJECT_ID('dw.sp_carga_dim_safra', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_dim_safra;
GO

CREATE PROCEDURE dw.sp_carga_dim_safra
AS
BEGIN
    SET NOCOUNT ON;

    MERGE dw.DIM_SAFRA AS target
    USING (
        SELECT DISTINCT
            codigo_safra,
            descricao,
            ano_inicio,
            ano_fim,
            data_inicio,
            data_fim,
            tipo_safra,
            flag_safra_atual
        FROM [SENIOR_XT].dbo.VW_BI_SAFRAS
    ) AS source
    ON target.codigo_safra = source.codigo_safra
       AND target.tipo_safra = source.tipo_safra
    WHEN MATCHED THEN
        UPDATE SET
            target.descricao = source.descricao,
            target.flag_safra_atual = source.flag_safra_atual,
            target.data_atualizacao = GETDATE()
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (codigo_safra, descricao, ano_inicio, ano_fim,
                data_inicio, data_fim, tipo_safra, flag_safra_atual)
        VALUES (source.codigo_safra, source.descricao, source.ano_inicio,
                source.ano_fim, source.data_inicio, source.data_fim,
                source.tipo_safra, source.flag_safra_atual);

    PRINT 'Dimensao safra carregada com sucesso.';
END
GO

-- =====================================================
-- PROCEDURE: sp_carga_todas_dimensoes
-- Executa carga de todas as dimensoes
-- =====================================================
IF OBJECT_ID('dw.sp_carga_todas_dimensoes', 'P') IS NOT NULL
    DROP PROCEDURE dw.sp_carga_todas_dimensoes;
GO

CREATE PROCEDURE dw.sp_carga_todas_dimensoes
AS
BEGIN
    SET NOCOUNT ON;

    PRINT '========================================';
    PRINT 'INICIO CARGA DE DIMENSOES: ' + CONVERT(VARCHAR, GETDATE(), 120);
    PRINT '========================================';

    BEGIN TRY
        EXEC dw.sp_carga_dim_tempo @ano_inicio = 2020, @ano_fim = 2030;
        EXEC dw.sp_carga_dim_pessoa;
        EXEC dw.sp_carga_dim_produto;
        EXEC dw.sp_carga_dim_filial;
        EXEC dw.sp_carga_dim_safra;

        PRINT '========================================';
        PRINT 'CARGA DE DIMENSOES CONCLUIDA COM SUCESSO';
        PRINT 'FIM: ' + CONVERT(VARCHAR, GETDATE(), 120);
        PRINT '========================================';
    END TRY
    BEGIN CATCH
        PRINT 'ERRO NA CARGA DE DIMENSOES:';
        PRINT ERROR_MESSAGE();
        THROW;
    END CATCH
END
GO

PRINT 'Procedures de carga de dimensoes criadas com sucesso.';
GO
