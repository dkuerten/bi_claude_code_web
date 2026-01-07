# Especificacao de Dashboards - BI Cerealista

Este documento detalha as especificacoes tecnicas para implementacao dos dashboards no Power BI.

---

## 1. Dashboard CEO / Diretoria

**Objetivo:** Visao executiva consolidada para tomada de decisao estrategica

**Frequencia de Atualizacao:** Diaria (6h)

**Filtros Globais:**
- Periodo (Data)
- Safra
- Filial
- Produto (Tipo de Grao)

### 1.1 KPIs Principais (Cards)

| KPI | Medida DAX | Meta | Cor |
|-----|------------|------|-----|
| Faturamento Bruto | `SUM(FATO_VENDAS[valor_bruto])` | R$ 833k/mes | Azul |
| Margem Bruta % | `DIVIDE([Margem Bruta], [Faturamento Liquido])` | > 8% | Verde/Vermelho |
| Posicao de Caixa | `[Receber Aberto] - [Pagar Aberto 7 dias]` | > R$ 200k | Verde/Amarelo/Vermelho |
| Estoque Valorizado | `SUM(FATO_SALDO_ESTOQUE[valor_estoque])` | Informativo | Cinza |
| Ciclo Financeiro | `[PMR] + [PME] - [PMP]` | < 45 dias | Verde/Vermelho |

### 1.2 Graficos

#### Evolucao Faturamento x Margem (12 meses)
- **Tipo:** Grafico de linhas e colunas combinado
- **Eixo X:** Mes/Ano
- **Eixo Y Primario:** Faturamento (barras)
- **Eixo Y Secundario:** Margem % (linha)
- **Medidas:**
  ```dax
  Faturamento = SUM(FATO_VENDAS[valor_bruto])
  Margem % = DIVIDE([Margem Bruta], [Faturamento Liquido], 0)
  ```

#### Resultado por Safra
- **Tipo:** Grafico de barras horizontal
- **Eixo Y:** Safra
- **Eixo X:** Margem Bruta
- **Cores:** Condicional (positivo = verde, negativo = vermelho)

#### Resultado por Produto
- **Tipo:** Grafico de barras
- **Eixo X:** Tipo de Grao
- **Eixo Y:** Margem Bruta
- **Ordenacao:** Decrescente por margem

#### Top 10 Clientes por Margem
- **Tipo:** Tabela
- **Colunas:** Cliente, Volume (sc), Faturamento, Margem, Margem %
- **Ordenacao:** Decrescente por Margem Bruta

### 1.3 Alertas Visuais

| Alerta | Condicao | Acao Visual |
|--------|----------|-------------|
| Margem Baixa | Margem % < 5% | Icone vermelho + highlight |
| Caixa Negativo | Posicao Caixa < 0 | Card vermelho |
| Contratos Vencendo | Vencimento < 7 dias | Badge com quantidade |
| Estoque Baixo | Estoque < 10% capacidade | Icone amarelo |

---

## 2. Dashboard Financeiro

**Objetivo:** Gestao detalhada de fluxo de caixa, recebimentos e pagamentos

**Frequencia de Atualizacao:** Diaria (6h)

### 2.1 KPIs Principais

| KPI | Medida DAX | Visualizacao |
|-----|------------|--------------|
| Saldo em Caixa | Valor da tesouraria | Card grande |
| A Receber Total | `CALCULATE(SUM(FATO_FINANCEIRO[valor_aberto]), FATO_FINANCEIRO[tipo_titulo] = "R")` | Card |
| A Pagar Total | `CALCULATE(SUM(FATO_FINANCEIRO[valor_aberto]), FATO_FINANCEIRO[tipo_titulo] = "P")` | Card |
| Inadimplencia % | `DIVIDE([A Receber Vencido], [A Receber Total])` | Gauge |
| PMR | `AVERAGEX(FATO_FINANCEIRO, [dias_ate_vencimento])` | Card |
| PMP | Similar ao PMR para pagamentos | Card |

### 2.2 Fluxo de Caixa Projetado

- **Tipo:** Grafico de area empilhada ou waterfall
- **Eixo X:** Dias (proximos 90 dias)
- **Series:** Saldo Acumulado
- **Linhas de referencia:** Saldo minimo desejado

```dax
Fluxo Projetado =
VAR SaldoInicial = [Saldo Atual]
VAR Recebimentos = CALCULATE(
    SUM(FATO_FINANCEIRO[valor_aberto]),
    FATO_FINANCEIRO[tipo_titulo] = "R",
    FATO_FINANCEIRO[sk_data_vencimento] <= [Data Analise]
)
VAR Pagamentos = CALCULATE(
    SUM(FATO_FINANCEIRO[valor_aberto]),
    FATO_FINANCEIRO[tipo_titulo] = "P",
    FATO_FINANCEIRO[sk_data_vencimento] <= [Data Analise]
)
RETURN SaldoInicial + Recebimentos - Pagamentos
```

### 2.3 Aging de Recebiveis

- **Tipo:** Grafico de barras empilhadas
- **Categorias:** A Vencer, Vencido 1-30 dias, 31-60 dias, 61-90 dias, > 90 dias
- **Valor:** Valor em aberto
- **Cores:** Verde (a vencer) -> Vermelho (muito vencido)

### 2.4 Top Devedores

- **Tipo:** Tabela com formatacao condicional
- **Colunas:** Cliente, Valor Total, Valor Vencido, Dias Maior Atraso
- **Barras de dados:** Em Valor Vencido

---

## 3. Dashboard de Compras

**Objetivo:** Analise de aquisicoes, fornecedores e qualidade de graos

### 3.1 KPIs Principais

| KPI | Medida DAX |
|-----|------------|
| Volume Comprado (sc) | `SUM(FATO_COMPRAS[quantidade_sacas])` |
| Preco Medio Compra | `DIVIDE(SUM(FATO_COMPRAS[valor_liquido]), SUM(FATO_COMPRAS[quantidade_sacas]))` |
| Quebra Tecnica Media | `AVERAGE(FATO_COMPRAS[quebra_tecnica_perc])` |
| Contratos Pendentes | Saldo de contratos a receber |

### 3.2 Compras por Regiao

- **Tipo:** Mapa geografico
- **Localizacao:** Estado do fornecedor
- **Tamanho bolha:** Volume comprado
- **Cor:** Preco medio (menor = verde, maior = vermelho)

### 3.3 Analise de Qualidade

- **Tipo:** Grafico de dispersao
- **Eixo X:** % Umidade
- **Eixo Y:** % Impureza
- **Tamanho:** Volume
- **Detalhe:** Fornecedor

### 3.4 Top 10 Produtores

- **Tipo:** Tabela
- **Colunas:** Produtor, Cidade/UF, Volume (sc), Valor, Quebra Media %
- **Ordenacao:** Volume decrescente

### 3.5 Evolucao de Precos

- **Tipo:** Grafico de linhas
- **Eixo X:** Data
- **Linhas:** Preco pago vs. Referencia mercado (CBOT/B3)
- **Destaque:** Diferencial (spread)

---

## 4. Dashboard de Vendas

**Objetivo:** Analise de faturamento, clientes e rentabilidade

### 4.1 KPIs Principais

| KPI | Medida DAX |
|-----|------------|
| Faturamento Liquido | `SUM(FATO_VENDAS[valor_liquido])` |
| Volume Vendido (sc) | `SUM(FATO_VENDAS[quantidade_sacas])` |
| Margem Media/Saca | `AVERAGE(FATO_VENDAS[margem_por_saca])` |
| Ticket Medio | `DIVIDE([Faturamento], [Qtd Vendas])` |

### 4.2 Vendas por Cliente (Pareto)

- **Tipo:** Grafico de Pareto (barras + linha acumulada)
- **Eixo X:** Cliente
- **Barras:** Faturamento
- **Linha:** % Acumulado
- **Limite visual:** 80% do faturamento

### 4.3 Margem por Cliente

- **Tipo:** Grafico de barras horizontal
- **Eixo Y:** Cliente
- **Eixo X:** Margem Bruta
- **Cores:** Condicional (negativo = vermelho)
- **Ordenacao:** Margem decrescente

### 4.4 Mix de Produtos

- **Tipo:** Grafico de rosca
- **Fatias:** Tipo de grao
- **Valor:** Volume vendido
- **Legenda:** Com valores e %

### 4.5 Concentracao de Clientes

```dax
Concentracao Top 5 =
VAR Top5 = TOPN(5, ALL(DIM_PESSOA[razao_social]), [Faturamento], DESC)
VAR FatTop5 = CALCULATE([Faturamento], Top5)
VAR FatTotal = CALCULATE([Faturamento], ALL(DIM_PESSOA))
RETURN DIVIDE(FatTop5, FatTotal, 0)
```

---

## 5. Dashboard de Estoque

**Objetivo:** Gestao de inventario, posicoes e custos de armazenagem

### 5.1 KPIs Principais

| KPI | Medida DAX |
|-----|------------|
| Estoque Total (sc) | `SUM(FATO_SALDO_ESTOQUE[saldo_sacas])` |
| Estoque Valorizado | `SUM(FATO_SALDO_ESTOQUE[valor_estoque])` |
| Giro de Estoque | `DIVIDE([CMV 12 meses], [Estoque Medio])` |
| Dias de Estoque | `DIVIDE([Estoque Atual], [Consumo Medio Dia])` |

### 5.2 Posicao por Produto

- **Tipo:** Treemap
- **Hierarquia:** Tipo Grao > Classificacao
- **Tamanho:** Volume
- **Cor:** Valor (mais escuro = maior valor)

### 5.3 Posicao por Armazem

- **Tipo:** Grafico de barras empilhadas
- **Eixo X:** Filial/Armazem
- **Barras:** Volume por produto
- **Linha secundaria:** % Capacidade utilizada

### 5.4 Evolucao de Estoque

- **Tipo:** Grafico de area
- **Eixo X:** Data
- **Area:** Saldo em sacas
- **Linhas de referencia:** Estoque minimo, maximo

### 5.5 Custo Medio por Produto

- **Tipo:** Tabela
- **Colunas:** Produto, Saldo (sc), Custo Medio, Valor Total, Variacao %
- **Formatacao:** Setas para variacao

---

## 6. Medidas DAX Comuns

```dax
// =====================================================
// MEDIDAS FINANCEIRAS
// =====================================================

A Receber Aberto =
CALCULATE(
    SUM(FATO_FINANCEIRO[valor_aberto]),
    FATO_FINANCEIRO[tipo_titulo] = "R",
    FATO_FINANCEIRO[status] IN {"Aberto", "Parcial"}
)

A Pagar Aberto =
CALCULATE(
    SUM(FATO_FINANCEIRO[valor_aberto]),
    FATO_FINANCEIRO[tipo_titulo] = "P",
    FATO_FINANCEIRO[status] IN {"Aberto", "Parcial"}
)

A Receber Vencido =
CALCULATE(
    [A Receber Aberto],
    FATO_FINANCEIRO[flag_vencido] = TRUE
)

Inadimplencia % = DIVIDE([A Receber Vencido], [A Receber Aberto], 0)

// =====================================================
// MEDIDAS DE VENDAS
// =====================================================

Faturamento Bruto = SUM(FATO_VENDAS[valor_bruto])

Faturamento Liquido = SUM(FATO_VENDAS[valor_liquido])

Custo Total Vendas = SUM(FATO_VENDAS[custo_total])

Margem Bruta = [Faturamento Liquido] - [Custo Total Vendas]

Margem Bruta % = DIVIDE([Margem Bruta], [Faturamento Liquido], 0)

Volume Vendido Sacas = SUM(FATO_VENDAS[quantidade_sacas])

Margem por Saca = DIVIDE([Margem Bruta], [Volume Vendido Sacas], 0)

// =====================================================
// MEDIDAS DE COMPRAS
// =====================================================

Volume Comprado Sacas = SUM(FATO_COMPRAS[quantidade_sacas])

Valor Total Compras = SUM(FATO_COMPRAS[valor_liquido])

Preco Medio Compra = DIVIDE([Valor Total Compras], [Volume Comprado Sacas], 0)

Quebra Tecnica Media = AVERAGE(FATO_COMPRAS[quebra_tecnica_perc])

// =====================================================
// MEDIDAS DE ESTOQUE
// =====================================================

Estoque Atual Sacas =
CALCULATE(
    SUM(FATO_SALDO_ESTOQUE[saldo_sacas]),
    LASTDATE(FATO_SALDO_ESTOQUE[sk_data])
)

Estoque Valorizado =
CALCULATE(
    SUM(FATO_SALDO_ESTOQUE[valor_estoque]),
    LASTDATE(FATO_SALDO_ESTOQUE[sk_data])
)

Giro de Estoque =
VAR CMV12M = CALCULATE([Custo Total Vendas], DATESINPERIOD(DIM_TEMPO[data], MAX(DIM_TEMPO[data]), -12, MONTH))
VAR EstoqueMedio = AVERAGEX(
    DATESINPERIOD(DIM_TEMPO[data], MAX(DIM_TEMPO[data]), -12, MONTH),
    [Estoque Valorizado]
)
RETURN DIVIDE(CMV12M, EstoqueMedio, 0)

// =====================================================
// MEDIDAS DE CICLO FINANCEIRO
// =====================================================

PMR =
AVERAGEX(
    FILTER(FATO_FINANCEIRO, FATO_FINANCEIRO[tipo_titulo] = "R"),
    FATO_FINANCEIRO[dias_ate_vencimento]
)

PMP =
AVERAGEX(
    FILTER(FATO_FINANCEIRO, FATO_FINANCEIRO[tipo_titulo] = "P"),
    FATO_FINANCEIRO[dias_ate_vencimento]
)

PME = DIVIDE(365, [Giro de Estoque], 0)

Ciclo Financeiro = [PMR] + [PME] - [PMP]
```

---

## 7. Configuracoes de Seguranca (RLS)

### Row Level Security

```dax
// Filtro por Filial para usuarios restritos
[codigo_filial] = LOOKUPVALUE(
    USUARIO_FILIAL[codigo_filial],
    USUARIO_FILIAL[email], USERPRINCIPALNAME()
)

// Filtro por Cliente para vendedores
[codigo_cliente] IN
    SELECTCOLUMNS(
        FILTER(
            VENDEDOR_CLIENTE,
            VENDEDOR_CLIENTE[email] = USERPRINCIPALNAME()
        ),
        "cliente", VENDEDOR_CLIENTE[codigo_cliente]
    )
```

---

## 8. Agendamento de Atualizacao

| Dataset | Frequencia | Horario | Tipo |
|---------|------------|---------|------|
| Financeiro | Diaria | 06:00 | Incremental |
| Vendas | Diaria | 06:30 | Incremental |
| Compras | Diaria | 07:00 | Incremental |
| Estoque | 2x/dia | 12:00, 18:00 | Full |
| Dimensoes | Diaria | 05:00 | Full |
