# CLAUDE.md

Orientações para o Claude Code neste repositório.

## Sobre o projeto

**analise_trafico**: projeto de análise de dados de tráfico.
- O projeto busca verificar se a quantidade da droga e o tipo aumentam a chance de condenação por tráfico ou por porte.

## Etapas- 
- Coleta: usar pacote tjsp
- Estruturação: Usar instrucao que serão anexadas no momento apropriado.
- Análise
- Relatório com quarto.md

## Ferramentas

-  Usar R e Python
- Usar o pacote tjsp:  https://github.com/jjesusfilho/tjsp
- Usar o quarto.md para geração do relatório em pdf e word.
- Usar as regras da ABNT para formatação do relatório
- Buscar no google acadêmico a bibliografia para fundamentar a análise


## Análise

Considere a base @data\raw\esmat_ii\julgados.rds. Nós realizar uma análise descritiva, preditiva e inferencial dessa base. Para a análise preditiva e inferencial, iremos usar regressão logística e boosting (ligthgbm). Considere que a base é desbalanceada. Use base de treino e teste, sempre que possível. Faça validação cruzada. Vamos gerar as métricas de desempenho do modelo. Quero também que você gere uma breve explicação das métricas. Desenhe também uma curva ROC. Eu gostaria que você gerasse um artefato. Esse artefato deve ter essas métricas e explicações didáticas sobre como interpretar os resultados e a participação de cada variável no desfecho processual. Além disso, gostaria que você gerasse um painel interativo. Leve em conta, para gerar o painel, o aplicativo que eu criei aqui: https://direito.consudata.com.br/shiny/stf. Considere a imagem que eu colei aqui neste chat. Além disso, quero que use quarto qmd para gerar o relatório em Word e pdf. Sobre  a formatação e estética do relatório, considere o exemplo que eu coloque aqui: @relatorio_varas_empresariais.pdf