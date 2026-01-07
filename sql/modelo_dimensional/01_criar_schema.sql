-- =====================================================
-- SCHEMA PARA DATA WAREHOUSE - BI CEREALISTA
-- Integracao com Senior ERP XT
-- =====================================================

-- Criar schema dedicado para o Data Warehouse
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'dw')
BEGIN
    EXEC('CREATE SCHEMA dw');
END
GO

-- Criar schema para staging (area de preparo)
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'stg')
BEGIN
    EXEC('CREATE SCHEMA stg');
END
GO

PRINT 'Schemas dw e stg criados com sucesso.';
GO
