# Planejamento: analise_trafico

> Última atualização: 2026-12-14

## 1. Objetivo e pergunta de pesquisa

**Pergunta:** a **quantidade** e o **tipo** de droga apreendida aumentam a chance de condenação por **tráfico** (art. 33 da Lei 11.343/2006) em vez de **porte para consumo pessoal** (art. 28)?

**Hipóteses**

- **H1**: quanto maior a quantidade apreendida, maior a probabilidade de condenação por tráfico.
- **H2**: o tipo de droga (ex.: cocaína/crack em comparação com maconha) altera essa probabilidade, mesmo com a quantidade controlada.
- **H3**: o efeito da quantidade varia conforme o tipo de droga (interação quantidade × tipo).

**Contexto jurídico**

- O art. 28, §2º, da Lei 11.343/2006 manda o juiz considerar natureza e quantidade da substância, local, condições da ação, circunstâncias sociais e pessoais, conduta e antecedentes. Não há critério objetivo de quantidade.
- STF, RE 635.659 (2024): presunção de uso para até 40 g de maconha ou 6 plantas fêmeas. Esse marco permite comparar o período anterior e o posterior.

## 2. Etapas

As etapas seguem o CLAUDE.md (Coleta → Estruturação → Análise → Relatório), mais duas etapas de preparação.

### E0: Configuração do ambiente

- [ ] Criar a estrutura `data/raw/`, `data/processed/`, `notebooks/`, `src/` e `reports/`
- [ ] Python: `.venv/` + `requirements.txt` (pandas, pyarrow, statsmodels, matplotlib/seaborn, python-dotenv)
- [ ] R: `renv` + pacotes `tjsp`, `tidyverse`, `arrow`, `dotenv`
- [ ] Credenciais do e-SAJ no `.env` (lidas com `Sys.getenv`), nunca no código
- [ ] Conferir se `.gitignore` cobre `data/`, `.env` e as saídas geradas

**Entregável:** ambiente reproduzível.

### E1: Revisão bibliográfica

- [ ] Buscar no Google Acadêmico. Termos sugeridos:
  - "Lei de Drogas" quantidade condenação tráfico
  - distinção tráfico uso "art. 28" critérios
  - jurimetria TJSP drogas sentenças
  - RE 635.659 maconha 40 gramas
- [ ] Registrar as referências em `reports/referencias.bib`
- [ ] Usar o estilo ABNT (CSL `associacao-brasileira-de-normas-tecnicas.csl`)
- [ ] Fichamento curto dos principais trabalhos (método, base de dados, achados)

**Entregável:** `reports/referencias.bib` + fichamentos.

### E2: Coleta (R, pacote `tjsp`)

- [ ] Definir o recorte: instância (sentenças de 1º grau via CJPG e/ou acórdãos via CJSG), período e comarcas
- [ ] Baixar com `tjsp_baixar_cjpg()` / `tjsp_baixar_cjsg()`, filtrando por assunto:
  - Tráfico de Drogas e Condutas Afins
  - Posse de Drogas para Consumo Pessoal
- [ ] Ler com `tjsp_ler_cjpg()` / `tjsp_ler_cjsg()`
- [ ] Script: `src/coleta.R`. Saída: `data/raw/` (somente leitura depois de baixado)
- [ ] Registrar a data da coleta e os parâmetros usados

**Entregável:** decisões brutas em `data/raw/` + script reproduzível.

### E3: Estruturação

> **A definir:** as instruções serão anexadas no momento apropriado (ver CLAUDE.md).

Variáveis-alvo de referência:

| Variável | Descrição |
|---|---|
| `desfecho` | condenação art. 33 / desclassificação para art. 28 / absolvição |
| `tipo_droga` | maconha, cocaína, crack, outras (pode haver mais de uma) |
| `quantidade_g` | quantidade apreendida, em gramas |
| controles | reincidência, flagrante, apreensão de dinheiro ou balança, comarca, ano |

**Entregável:** `data/processed/base_analitica.parquet` + dicionário de dados.

### E4: Análise exploratória

- [ ] `notebooks/01_exploratoria.qmd`
- [ ] Distribuição de `quantidade_g` por tipo de droga e desfecho (escala log)
- [ ] Proporção de condenações por tráfico por faixa de quantidade e tipo
- [ ] Gráficos com título e eixos em português e com unidade (ex.: "Quantidade apreendida (g)")

### E5: Modelagem

- [ ] Regressão logística: `tráfico (1) × porte (0) ~ log(quantidade_g) * tipo_droga + controles`
- [ ] Efeitos fixos de comarca e ano; erros-padrão agrupados por comarca
- [ ] Probabilidades preditas por faixa de quantidade e tipo (gráfico)
- [ ] Robustez:
  - modelo multinomial incluindo absolvição
  - comparação antes e depois do RE 635.659
  - exclusão de casos com várias drogas

**Entregável:** tabelas e figuras em `reports/figuras/`.

### E6: Relatório (Quarto)

- [ ] `reports/relatorio.qmd`, renderizado em **PDF** e **DOCX**
- [ ] Formatação ABNT: margens de 3 cm (superior/esquerda) e 2 cm (inferior/direita), fonte de 12 pt, espaçamento de 1,5, citações autor-data
- [ ] Estrutura: Introdução · Referencial teórico · Metodologia · Resultados · Discussão · Conclusão · Referências

**Entregável:** `reports/relatorio.pdf` e `reports/relatorio.docx`.

## 3. Cronograma (estimativa editável)

| Etapa | Sem. 1 | Sem. 2 | Sem. 3 | Sem. 4 | Sem. 5 | Sem. 6 | Sem. 7 | Sem. 8 |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| E0 Ambiente | ■ | | | | | | | |
| E1 Bibliografia | ■ | ■ | ■ | | | | | |
| E2 Coleta | | ■ | ■ | | | | | |
| E3 Estruturação | | | ■ | ■ | ■ | | | |
| E4 Exploratória | | | | | ■ | ■ | | |
| E5 Modelagem | | | | | | ■ | ■ | |
| E6 Relatório | | | | | | | ■ | ■ |

Início previsto: 2026-12-14.

## 4. Riscos e limitações

| Risco | Mitigação |
|---|---|
| Limites de consulta, captcha ou instabilidade do e-SAJ | Coleta em lotes, com pausas e retomada a partir do ponto em que parou |
| Texto não padronizado (quantidade sem unidade, porções, "tijolos") | Regras de conversão documentadas; validação manual por amostragem |
| Várias drogas no mesmo caso | Variável de quantidade por droga + indicador de múltiplas drogas |
| Viés de seleção (só casos que chegaram a julgamento) | Explicitar a limitação no relatório |
| Dados pessoais nas decisões | Anonimização; nenhum dado bruto no git |

## 5. Checklist geral

- [ ] E0: Ambiente configurado
- [ ] E1: Bibliografia levantada
- [ ] E2: Dados coletados
- [ ] E3: Base estruturada (aguarda instruções)
- [ ] E4: Análise exploratória concluída
- [ ] E5: Modelos estimados
- [ ] E6: Relatório em PDF e DOCX
