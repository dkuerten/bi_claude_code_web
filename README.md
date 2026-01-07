# BI Cerealista - Business Intelligence para Trading de Graos

Projeto de Business Intelligence para empresa cerealista com integracao ao Senior ERP XT.

## Visao Geral

Este projeto implementa uma solucao completa de BI para gestao de uma empresa cerealista/trading de graos, incluindo:

- **Modelo Dimensional** (Star Schema) otimizado para analises
- **Views de Extracao** do Senior ERP XT
- **ETL** para carga do Data Warehouse
- **Dashboards** estrategicos e operacionais

## Estrutura do Projeto

```
bi_claude_code_web/
├── docs/
│   └── PLANO_ESTRATEGICO_BI.md    # Plano completo do projeto
├── sql/
│   ├── modelo_dimensional/
│   │   ├── 01_criar_schema.sql    # Schemas dw e stg
│   │   ├── 02_dimensoes.sql       # Tabelas de dimensao
│   │   └── 03_fatos.sql           # Tabelas fato
│   ├── views_extracao/
│   │   ├── 01_vw_titulos.sql      # Titulos a pagar/receber
│   │   ├── 02_vw_vendas.sql       # Notas fiscais de saida
│   │   ├── 03_vw_compras.sql      # Notas fiscais de entrada
│   │   ├── 04_vw_estoque.sql      # Movimentacoes de estoque
│   │   └── 05_vw_cadastros.sql    # Cadastros (dimensoes)
│   └── etl/
│       ├── 01_carga_dimensoes.sql # Procedures para dimensoes
│       └── 02_carga_fatos.sql     # Procedures para fatos
├── dashboards/
│   └── especificacao_dashboards.md # Especificacoes Power BI
└── config/
    └── (configuracoes futuras)
```

## Modelo de Dados

### Tabelas Fato

| Tabela | Granularidade | Descricao |
|--------|---------------|-----------|
| FATO_FINANCEIRO | Titulo/Parcela | Contas a pagar e receber |
| FATO_VENDAS | Item NF Saida | Faturamento e margem |
| FATO_COMPRAS | Item NF Entrada | Compras de graos |
| FATO_ESTOQUE | Movimento | Movimentacoes de estoque |
| FATO_CONTRATO | Contrato | Contratos futuros |
| FATO_SALDO_ESTOQUE | Produto/Filial/Dia | Snapshot diario |

### Tabelas Dimensao

| Tabela | Descricao |
|--------|-----------|
| DIM_TEMPO | Calendario com atributos de safra |
| DIM_PESSOA | Clientes e fornecedores |
| DIM_PRODUTO | Graos e produtos |
| DIM_SAFRA | Safras agricolas |
| DIM_FILIAL | Filiais e armazens |
| DIM_CENTRO_CUSTO | Centros de custo |

## Dashboards

1. **Dashboard CEO** - Visao executiva consolidada
2. **Dashboard Financeiro** - Fluxo de caixa e aging
3. **Dashboard Compras** - Analise de fornecedores e qualidade
4. **Dashboard Vendas** - Faturamento e margem por cliente
5. **Dashboard Estoque** - Posicao e valorização

## Pre-requisitos

- SQL Server 2016+
- Senior ERP XT
- Power BI Pro (5+ licencas)

## Instalacao

### 1. Criar banco de dados
```sql
CREATE DATABASE DW_Cerealista;
```

### 2. Executar scripts na ordem
```bash
# 1. Criar schemas
sql/modelo_dimensional/01_criar_schema.sql

# 2. Criar dimensoes
sql/modelo_dimensional/02_dimensoes.sql

# 3. Criar fatos
sql/modelo_dimensional/03_fatos.sql

# 4. Criar views no banco Senior
sql/views_extracao/*.sql

# 5. Criar procedures ETL
sql/etl/*.sql
```

### 3. Executar carga inicial
```sql
EXEC dw.sp_carga_completa_dw @tipo_carga = 'FULL';
```

### 4. Agendar cargas incrementais
```sql
-- Agendar no SQL Server Agent para 6h diariamente
EXEC dw.sp_carga_completa_dw @tipo_carga = 'INCREMENTAL';
```

## KPIs Principais

| KPI | Meta |
|-----|------|
| Margem Bruta por Saca | > R$ 3,00 |
| Ciclo Financeiro | < 45 dias |
| Giro de Estoque | > 6x/ano |
| Quebra Tecnica | < 1,5% |
| EBITDA / Faturamento | > 5% |

## Investimento Estimado

| Item | Valor |
|------|-------|
| Fase 1 (MVP) | R$ 43.000 |
| Fase 2 (Expansao) | R$ 40.000 |
| **Total Ano 1** | **R$ 83.000** |

**ROI Projetado:** 200% a 400%

## Roadmap

- [x] Fase 1: MVP (90 dias) - Financeiro + Estoque + CEO
- [ ] Fase 2: Expansao (90 dias) - Vendas + Compras + DW separado
- [ ] Fase 3: Maturidade - Integracao mercado + Preditivo

## Documentacao

- [Plano Estrategico Completo](docs/PLANO_ESTRATEGICO_BI.md)
- [Especificacao de Dashboards](dashboards/especificacao_dashboards.md)

## Licenca

Projeto interno - Todos os direitos reservados.

---

*Desenvolvido com base em melhores praticas de BI para o agronegocio brasileiro.*
