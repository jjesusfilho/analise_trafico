# Prepara a base analítica. Uso: Rscript src/01_preparar.R
suppressMessages({library(dplyr); library(readr)})
bruta <- readRDS("data/raw/esmat_ii/julgados.rds")
sim <- function(x) as.integer(!is.na(x) & (x == TRUE | x == "Sim"))
base <- bruta |>
  filter(situacao_llm == "anotado") |>
  transmute(
    cd_doc, processo, comarca,
    desfecho = as.character(desfecho),
    maconha = sim(droga_maconha), cocaina = sim(droga_cocaina), crack = sim(droga_crack),
    outra = sim(droga_outra), droga_ni = sim(droga_nao_informada),
    coc = as.integer(cocaina | crack),
    g_maconha = if_else(maconha == 1, gramas_maconha, NA),
    g_coc = if_else(coc == 1, gramas_cocaina_crack, NA),
    # Quantidade em log10, centrada em 40 g (maconha, Tema 506) e 10 g (cocaína/crack).
    # Assim, o coeficiente da droga vale para quem tem exatamente essa quantidade.
    # Quantidade não informada: valor de referência + indicador próprio.
    ni_maconha = as.integer(maconha == 1 & is.na(g_maconha)),
    ni_coc = as.integer(coc == 1 & is.na(g_coc)),
    lq_maconha = if_else(is.na(g_maconha), 0, log10(pmax(g_maconha, .1) / 40)),
    lq_coc = if_else(is.na(g_coc), 0, log10(pmax(g_coc, .1) / 10)),
    fracionada = sim(indicio_fracionada), dinheiro = sim(indicio_dinheiro),
    petrechos = sim(indicio_petrechos), local = sim(indicio_local), denuncia = sim(indicio_denuncia),
    flagrante = sim(flagrante), pedido = sim(pedido_desclassificacao),
    policiais = sim(autoria_so_policiais), antecedentes = sim(reincidencia_antecedentes),
    capital = as.integer(toupper(comarca) == "SÃO PAULO"),
    so_maconha, maconha_ate_40g,
    # Só para medir o vazamento de informação (não entram nos modelos)
    v_antec_ni = as.integer(reincidencia_antecedentes == "Não informado"),
    v_preso = as.integer(preso_na_sentenca == "Sim"),
    v_preso_ni = as.integer(preso_na_sentenca == "Não informado"),
    v_tema506 = sim(tema_506))
# Contraste principal: condenação por tráfico (1) x desclassificação para porte (0),
# com ao menos uma droga identificada.
analitica <- base |>
  filter(desfecho %in% c("Condenação por tráfico", "Desclassificação para o art. 28"),
         maconha + coc + outra > 0) |>
  mutate(trafico = as.integer(desfecho == "Condenação por tráfico"))
write_rds(base, "data/processed/base.rds"); write_rds(analitica, "data/processed/analitica.rds")
cat("anotadas", nrow(base), "| analítica", nrow(analitica), "| porte", sum(analitica$trafico == 0), "\n")
