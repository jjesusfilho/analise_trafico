# Robustez e contrastes entre drogas. Uso: Rscript src/03_robustez.R
suppressMessages({library(dplyr); library(purrr); library(sandwich)})
d <- readRDS("data/processed/analitica.rds"); b <- readRDS("data/processed/base.rds"); v <- readRDS("painel/modelo_logistico.rds")$vars
or <- function(m, dd, t) { s <- sqrt(diag(vcovCL(m, cluster=dd$comarca, type="HC1")))[t]; c <- coef(m)[t]; tibble(termo=t, or=exp(c), li=exp(c-1.96*s), ls=exp(c+1.96*s), p=2*pnorm(-abs(c/s))) }
q <- c("lq_maconha","lq_coc")
aj <- function(vars, dd) { vars <- vars[map_lgl(vars, \(z) n_distinct(dd[[z]])>1)]; m <- glm(reformulate(vars,"trafico"),binomial,dd); bind_cols(n=nrow(dd), porte=sum(dd$trafico==0), or(m,dd,intersect(q,vars))) }
sem <- setdiff(v, c("flagrante","antecedentes"))
rob <- bind_rows(.id="cenario",
  "Modelo completo"=aj(v,d),
  "Sem flagrante e antecedentes"=aj(sem,d),
  "Só casos com flagrante e antecedentes informados"=aj(v, d |> semi_join(readRDS("data/raw/esmat_ii/julgados.rds") |> filter(flagrante!="Não informado", reincidencia_antecedentes!="Não informado"), by="cd_doc")),
  "Só casos com quantidade informada"=aj(v, filter(d, ni_maconha==0, ni_coc==0)),
  "Um tipo de droga por processo"=aj(setdiff(v,"outra"), filter(d, maconha+coc==1, outra==0, !(cocaina==1&crack==1))),
  "Sem quantidades acima do percentil 99"=aj(v, filter(d, is.na(g_maconha)|g_maconha<=quantile(g_maconha,.99,na.rm=TRUE), is.na(g_coc)|g_coc<=quantile(g_coc,.99,na.rm=TRUE))))
# Mesma quantidade, drogas diferentes: razão de chances contra a maconha
m <- glm(reformulate(v,"trafico"),binomial,d); V <- vcovCL(m,cluster=d$comarca,type="HC1")
contr <- map_dfr(c(5,10,40,100,500), \(g) map_dfr(c("cocaina","crack"), \(k) { L <- setNames(numeric(length(coef(m))),names(coef(m))); L[k] <- 1; L["lq_coc"] <- log10(g/10); L["maconha"] <- -1; L["lq_maconha"] <- -log10(g/40)
  e <- sum(L*coef(m)); s <- sqrt(c(t(L)%*%V%*%L)); tibble(g, droga=k, or=exp(e), li=exp(e-1.96*s), ls=exp(e+1.96*s), p=2*pnorm(-abs(e/s))) }))
desc <- list(
  anot = count(b,desfecho),
  faixa = bind_rows(d |> filter(!is.na(g_maconha),coc==0,outra==0) |> transmute(droga="Só maconha",g=g_maconha,trafico), d |> filter(!is.na(g_coc),maconha==0,outra==0) |> transmute(droga="Só cocaína ou crack",g=g_coc,trafico)) |>
    mutate(faixa=cut(g,c(0,5,10,40,100,1000,Inf),labels=c("até 5 g","5 a 10 g","10 a 40 g","40 a 100 g","100 g a 1 kg","mais de 1 kg"))) |> group_by(droga,faixa) |> summarise(n=n(),porte=sum(trafico==0),trafico=mean(trafico),.groups="drop"),
  ate40 = b |> filter(maconha_ate_40g) |> count(desfecho))
x <- list(rob=rob, contr=contr, desc=desc, media=colMeans(d[v])); saveRDS(x,"data/processed/robustez.rds"); options(width=160); print(as.data.frame(rob)); print(as.data.frame(contr)); print(desc); print(round(x$media,3))
