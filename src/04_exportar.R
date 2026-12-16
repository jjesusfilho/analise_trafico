# Exporta dados agregados para o artefato e dados sem identificação para o painel Shiny
suppressMessages({library(dplyr); library(tidyr); library(jsonlite)})
r <- readRDS("data/processed/resultados.rds"); z <- readRDS("data/processed/robustez.rds"); m <- readRDS("painel/modelo_logistico.rds")
b <- readRDS("data/processed/base.rds")
saveRDS(b |> select(desfecho, maconha, cocaina, crack, outra, coc, g_maconha, g_coc, fracionada:capital) |> slice_sample(prop=1), "painel/base_painel.rds")
saveRDS(list(metr=r$metr, rocs=r$rocs, perm=r$perm, n=r$n, cv=r$cv, lim=r$lim, escores=r$escores, media=z$media), "painel/resultados.rds")
js <- list(n=as.list(r$n), coef=as.list(m$coef), V=unname(m$V), media=as.list(z$media), or=r$inf$m3 |> select(termo,or,li,ls,p), ame=r$ame,
  curvas=r$curvas, faixa=z$desc$faixa, anot=z$desc$anot, cv=r$cv, lim=r$lim, metr=r$metr |> select(-limiar), esc=list(y=r$escores$y, log=signif(r$escores$log,4), lgb=signif(r$escores$lgb,4)),
  perm=r$perm, blocos=r$blocos, contr=z$contr, informado=z$informado, falta=z$falta, delong=r$delong)
writeLines(toJSON(js, dataframe="columns", auto_unbox=TRUE, digits=5), "data/processed/artefato.json", useBytes=TRUE); cat(file.size("data/processed/artefato.json"),"\n"); options(width=150); print(as.data.frame(r$blocos)); print(as.data.frame(r$perm)); print(r$lim); print(r$metr |> filter(metrica %in% c("auc","ap")))
