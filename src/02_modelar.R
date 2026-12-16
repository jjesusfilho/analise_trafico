# Modelos inferenciais e preditivos. Uso: Rscript src/02_modelar.R
suppressMessages({library(dplyr); library(purrr); library(tidyr); library(sandwich); library(lmtest)
  library(lightgbm); library(pROC); library(logistf)})
set.seed(506)
base <- readRDS("data/processed/base.rds"); d <- readRDS("data/processed/analitica.rds")
droga <- c("maconha","lq_maconha","ni_maconha","cocaina","crack","lq_coc","ni_coc","outra")
circ  <- c("fracionada","dinheiro","petrechos","local","denuncia","flagrante","capital")
proc  <- c("pedido","policiais","antecedentes")
todas <- c(droga, circ, proc); vaz <- c("v_antec_ni","v_preso","v_preso_ni","v_tema506")
fml <- function(v, y = "trafico") reformulate(v, y)

## ---- Inferência ----
tab <- function(m, dd) { V <- vcovCL(m, cluster = dd$comarca, type = "HC1"); b <- coef(m); se <- sqrt(diag(V))
  tibble(termo = names(b), b, se, or = exp(b), li = exp(b-1.96*se), ls = exp(b+1.96*se), p = 2*pnorm(-abs(b/se))) }
m1 <- glm(fml(droga), binomial, d); m2 <- glm(fml(c(droga,circ)), binomial, d); m3 <- glm(fml(todas), binomial, d)
inf <- list(m1 = tab(m1,d), m2 = tab(m2,d), m3 = tab(m3,d))
fi <- logistf(fml(todas), d, control = logistf.control(maxit = 500), plcontrol = logistpl.control(maxit = 2000))
firth <- tibble(termo = names(coef(fi)), or = exp(coef(fi)), li = exp(fi$ci.lower), ls = exp(fi$ci.upper), p = fi$prob)
wald <- function(m, L) { V <- vcovCL(m, cluster = d$comarca, type = "HC1"); e <- sum(L*coef(m)); s <- sqrt(c(t(L)%*%V%*%L)); c(dif = e, p = 2*pnorm(-abs(e/s))) }
L <- setNames(rep(0,length(coef(m3))), names(coef(m3))); L["lq_coc"] <- 1; L["lq_maconha"] <- -1; h3 <- wald(m3, L)
# Efeito marginal médio (pontos percentuais): liga/desliga cada variável binária; x10 nas quantidades
ame <- map_dfr(todas, function(v) { a <- b <- d
  if (v == "lq_maconha") { s <- d$maconha==1 & d$ni_maconha==0; b[[v]] <- b[[v]]+1 } else if (v == "lq_coc") { s <- d$coc==1 & d$ni_coc==0; b[[v]] <- b[[v]]+1 }
  else { s <- rep(TRUE,nrow(d)); a[[v]] <- 0; b[[v]] <- 1 }
  tibble(termo = v, ame = 100*mean((predict(m3,b,type="response")-predict(m3,a,type="response"))[s])) })
# Contraste secundário: condenação x absolvição (sem 'policiais', que não é anotada na absolvição, nem 'antecedentes')
ab <- base |> filter(desfecho %in% c("Condenação por tráfico","Absolvição"), maconha+coc+outra > 0) |> mutate(trafico = as.integer(desfecho != "Absolvição"))
ma <- glm(fml(setdiff(todas, c("policiais","antecedentes"))), binomial, ab); inf$absolv <- tab(ma, ab)
# Curvas: probabilidade de tráfico por quantidade, demais variáveis como observadas
curva <- function(v, pres, ref, gs) map_dfr(gs, function(g) { n <- d
  for (z in c("maconha","cocaina","crack","outra","ni_maconha","ni_coc","lq_maconha","lq_coc")) n[[z]] <- 0
  n[[pres]] <- 1; n[[v]] <- log10(g/ref); X <- model.matrix(fml(todas), n); p <- plogis(drop(X%*%coef(m3)))
  G <- colMeans(p*(1-p)*X); s <- sqrt(c(t(G)%*%vcovCL(m3,cluster=d$comarca,type="HC1")%*%G)); m <- mean(p); lg <- qlogis(m); sl <- s/(m*(1-m))
  tibble(g, p = m, li = plogis(lg-1.96*sl), ls = plogis(lg+1.96*sl)) })
gs <- 10^seq(0,3.3,length.out=34)
curvas <- bind_rows(Maconha = curva("lq_maconha","maconha",40,gs), `Cocaína` = curva("lq_coc","cocaina",10,gs), Crack = curva("lq_coc","crack",10,gs), .id="droga")

## ---- Predição: evento = desclassificação (classe rara) ----
d$porte <- 1L - d$trafico
gr <- d |> distinct(processo, .keep_all = TRUE) |> select(processo, porte)
estrat <- function(g, k) { f <- integer(nrow(g)); for (c in 0:1) { i <- which(g$porte==c); f[i] <- sample(rep_len(1:k, length(i))) }; setNames(f, g$processo) }
te <- estrat(gr, 4) == 1; teste <- te[d$processo]; tr <- d[!teste,]; ts <- d[teste,]
nl <- c("maconha","cocaina","crack","outra",circ,proc); Xl <- function(x, extra=NULL) as.matrix(cbind(x[c(nl,extra)], g_maconha = x$g_maconha, g_coc = x$g_coc))
ajlog <- function(x, v, peso) { f <- fml(v,"porte"); environment(f) <- environment(); w <- if (peso) ifelse(x$porte==1, sum(x$porte==0)/sum(x$porte==1), 1) else rep(1,nrow(x)); suppressWarnings(glm(f, binomial, x, weights = w)) }
pb <- list(objective="binary", verbosity=-1, num_threads=6, seed=506, deterministic=TRUE, bagging_freq=1, min_gain_to_split=0)
ajlgb <- function(x, p, n, extra=NULL) lgb.train(c(pb, p), lgb.Dataset(Xl(x,extra), label=x$porte), nrounds=n, verbose=-1)
ap <- function(y, s) { o <- order(-s); y <- y[o]; sum(cumsum(y)/seq_along(y)*y)/sum(y) }
# Ajuste de hiperparâmetros: validação cruzada de 5 partes só no treino
fk <- estrat(distinct(tr, processo, .keep_all=TRUE) |> select(processo,porte), 5)[tr$processo]
grade <- expand_grid(learning_rate=.03, num_leaves=c(4,8,16), min_data_in_leaf=c(10,25,50), feature_fraction=.7, bagging_fraction=.8, lambda_l2=c(1,10), peso=c(FALSE,TRUE))
idx <- map(1:5, ~ which(fk==.x))
res <- pmap_dfr(grade, function(...) { p <- list(...); pes <- p$peso; p$peso <- NULL; if (pes) p$scale_pos_weight <- sum(tr$porte==0)/sum(tr$porte==1)
  cv <- lgb.cv(c(pb,p,metric="auc"), lgb.Dataset(Xl(tr),label=tr$porte), nrounds=500, folds=idx, early_stopping_rounds=50, verbose=-1)
  tibble(..., n=cv$best_iter, auc=cv$best_score) })
mel <- function(pes) { r <- res |> filter(peso==pes) |> slice_max(auc, n=1, with_ties=FALSE); p <- as.list(r[c("learning_rate","num_leaves","min_data_in_leaf","feature_fraction","bagging_fraction","lambda_l2")]); if (pes) p$scale_pos_weight <- sum(tr$porte==0)/sum(tr$porte==1); list(p=p,n=max(r$n,20),auc=r$auc) }
h0 <- mel(FALSE); h1 <- mel(TRUE); print(res |> arrange(-auc) |> head(8))
ajustes <- list(
  "Logística" = function(x) { m <- ajlog(x,todas,FALSE); \(z) predict(m,z,type="response") },
  "Logística com pesos" = function(x) { m <- ajlog(x,todas,TRUE); \(z) predict(m,z,type="response") },
  "LightGBM" = function(x) { m <- ajlgb(x,h0$p,h0$n); \(z) predict(m,Xl(z)) },
  "LightGBM com pesos" = function(x) { m <- ajlgb(x,h1$p,h1$n); \(z) predict(m,Xl(z)) })
# CV repetida (5 partes x 10 repetições) no treino; guarda predições fora da amostra
oof <- map_dfr(1:10, function(r) { f <- estrat(distinct(tr,processo,.keep_all=TRUE)|>select(processo,porte),5)[tr$processo]
  map_dfr(1:5, \(k) imap_dfr(ajustes, \(a,n) tibble(rep=r, parte=k, modelo=n, i=which(f==k), y=tr$porte[f==k], s=a(tr[f!=k,])(tr[f==k,])))) })
cv <- oof |> group_by(modelo,rep,parte) |> summarise(auc=as.numeric(auc(y,s,quiet=TRUE,direction="<")), ap=ap(y,s), .groups="drop") |>
  group_by(modelo) |> summarise(across(c(auc,ap), list(m=mean,dp=sd)))
# Limiar: maximiza a acurácia balanceada nas predições fora da amostra (treino)
lim <- oof |> group_by(modelo,i) |> summarise(y=first(y),s=mean(s),.groups="drop") |> group_by(modelo) |>
  group_modify(\(x,k) { t <- sort(unique(x$s)); b <- map_dbl(t, \(u) (mean(x$s[x$y==1]>=u)+mean(x$s[x$y==0]<u))/2); tibble(limiar=t[which.max(b)]) })
met <- function(y,s,u) { p <- s>=u; tp <- sum(p&y==1); fp <- sum(p&y==0); fn <- sum(!p&y==1); tn <- sum(!p&y==0); se <- tp/(tp+fn); es <- tn/(tn+fp); pr <- if (tp+fp) tp/(tp+fp) else NA
  mcc <- (tp*tn-fp*fn)/sqrt(prod(as.numeric(c(tp+fp,tp+fn,tn+fp,tn+fn))))
  c(auc=as.numeric(auc(y,s,quiet=TRUE,direction="<")), ap=ap(y,s), acuracia=(tp+tn)/length(y), balanceada=(se+es)/2, sensibilidade=se, especificidade=es, precisao=pr, f1=if (tp) 2*pr*se/(pr+se) else 0, mcc=mcc, brier=mean((s-y)^2), tp=tp,fp=fp,fn=fn,tn=tn) }
pt <- imap(ajustes, \(a,n) as.numeric(a(tr)(ts)))
metr <- imap_dfr(pt, \(s,n) { u <- lim$limiar[lim$modelo==n]; m <- met(ts$porte,s,u)
  bt <- replicate(2000, { i <- c(sample(which(ts$porte==1),replace=TRUE),sample(which(ts$porte==0),replace=TRUE)); met(ts$porte[i],s[i],u)[1:10] })
  q <- apply(bt,1,quantile,c(.025,.975),na.rm=TRUE); tibble(modelo=n, limiar=u, metrica=names(m), v=m, li=c(q[1,],rep(NA,4)), ls=c(q[2,],rep(NA,4))) })
rocs <- imap_dfr(pt, \(s,n) { r <- roc(ts$porte,s,quiet=TRUE,direction="<"); tibble(modelo=n, fpr=1-r$specificities, tpr=r$sensitivities, limiar=r$thresholds) })
prs <- imap_dfr(pt, \(s,n) { o <- order(-s); y <- ts$porte[o]; tibble(modelo=n, recall=cumsum(y)/sum(y), precisao=cumsum(y)/seq_along(y)) })
delong <- roc.test(roc(ts$porte,pt[["Logística"]],quiet=TRUE), roc(ts$porte,pt[["LightGBM"]],quiet=TRUE), paired=TRUE)$p.value
met50 <- imap_dfr(pt, \(s,n) tibble(modelo=n, metrica=names(met(ts$porte,s,.5)), v=met(ts$porte,s,.5)))
# Calibração por quintos de risco, fora da amostra
calib <- oof |> filter(modelo %in% c("Logística","LightGBM")) |> group_by(modelo,i) |> summarise(y=first(y),s=mean(s),.groups="drop") |> group_by(modelo) |> mutate(q=ntile(s,5)) |> group_by(modelo,q) |> summarise(previsto=mean(s),observado=mean(y),n=n(),.groups="drop")
# Comparação de blocos e vazamento: AUC em CV repetida, base analítica inteira
blocos <- list("Só droga (tipo e quantidade)"=droga, "+ circunstâncias"=c(droga,circ), "+ processo (modelo completo)"=todas, "Completo sem flagrante e antecedentes"=setdiff(todas,c("flagrante","antecedentes")), "Completo + variáveis contaminadas"=c(todas,vaz))
blo <- map_dfr(1:10, function(r) { f <- estrat(gr,5)[d$processo]; map_dfr(1:5, \(k) imap_dfr(blocos, \(v,n) { a <- d[f!=k,]; b <- d[f==k,]
  ex <- setdiff(v,c(droga,nl)); cols <- c(intersect(v,nl),ex); X <- \(z) as.matrix(cbind(z[cols],g_maconha=z$g_maconha,g_coc=z$g_coc))
  g <- lgb.train(c(pb,h0$p), lgb.Dataset(X(a),label=a$porte), nrounds=h0$n, verbose=-1)
  tibble(bloco=n, logistica=as.numeric(auc(b$porte,predict(ajlog(a,v,FALSE),b),quiet=TRUE,direction="<")), lightgbm=as.numeric(auc(b$porte,predict(g,X(b)),quiet=TRUE,direction="<"))) })) }) |>
  group_by(bloco) |> summarise(across(everything(), list(m=mean,dp=sd))) |> slice(match(names(blocos),bloco))
# Participação das variáveis: permutação (teste em CV) e SHAP do LightGBM (modelo final, sinal a favor de tráfico)
grp <- list("Quantidade de maconha"=c("lq_maconha","ni_maconha","g_maconha"),"Quantidade de cocaína/crack"=c("lq_coc","ni_coc","g_coc"),"Tipo de droga"=c("maconha","cocaina","crack","outra"),
 "Droga fracionada"="fracionada","Dinheiro"="dinheiro","Petrechos"="petrechos","Local conhecido"="local","Denúncia prévia"="denuncia","Flagrante"="flagrante","Capital"="capital","Pedido de desclassificação"="pedido","Prova só de policiais"="policiais","Reincidência ou antecedentes"="antecedentes")
perm <- map_dfr(1:10, function(r) { f <- estrat(gr,5)[d$processo]; map_dfr(1:5, \(k) { a <- d[f!=k,]; b <- d[f==k,]; A <- list(`Logística`=ajustes[[1]](a), LightGBM=ajustes[[3]](a))
  imap_dfr(A, \(g,n) { b0 <- as.numeric(auc(b$porte,g(b),quiet=TRUE,direction="<")); imap_dfr(grp, \(v,nome) { z <- b; z[v] <- b[sample(nrow(b)),v]; tibble(modelo=n, variavel=nome, queda=b0-as.numeric(auc(b$porte,g(z),quiet=TRUE,direction="<"))) }) }) }) }) |>
  group_by(modelo,variavel) |> summarise(dp=sd(queda), queda=mean(queda), .groups="drop")
fin <- ajlgb(d,h0$p,h0$n); sh <- -predict(fin, Xl(d), type="contrib"); colnames(sh) <- c(colnames(Xl(d)),"base")
shap <- as_tibble(sh) |> mutate(i=row_number()) |> pivot_longer(-c(i,base),names_to="v",values_to="shap")
shapi <- shap |> group_by(v) |> summarise(imp=mean(abs(shap))) |> arrange(-imp)
shapq <- bind_rows(tibble(droga="Maconha",g=d$g_maconha,shap=sh[,"g_maconha"]),tibble(droga="Cocaína e crack",g=d$g_coc,shap=sh[,"g_coc"])) |> filter(!is.na(g))
saida <- list(escores=tibble(y=ts$porte, log=pt[["Logística"]], lgb=pt[["LightGBM"]]), inf=inf, firth=firth, h3=h3, ame=ame, curvas=curvas, n=c(analitica=nrow(d),porte=sum(d$porte),treino=nrow(tr),treino_porte=sum(tr$porte),teste=nrow(ts),teste_porte=sum(ts$porte),absolv=sum(ab$trafico==0),n_ab=nrow(ab)), grade=res, h0=h0, h1=h1, cv=cv, lim=lim, metr=metr, met50=met50, rocs=rocs, prs=prs, delong=delong, calib=calib, blocos=blo, perm=perm, shapi=shapi, shapq=shapq,
  aic=c(AIC(m1),AIC(m2),AIC(m3)), lr=anova(m1,m2,m3,test="Chisq"), vif=car::vif(m3))
saveRDS(saida,"data/processed/resultados.rds")
saveRDS(list(coef=coef(m3), V=vcovCL(m3,cluster=d$comarca,type="HC1"), vars=todas, lgb=lgb.model.dt.tree(fin) |> nrow()), "painel/modelo_logistico.rds"); lgb.save(fin,"painel/modelo_lightgbm.txt")
options(width=170,pillar.sigfig=3); print(saida$n)
for (k in names(inf)) {cat("\n",k,"\n"); print(as.data.frame(inf[[k]] |> mutate(across(where(is.numeric),\(x) round(x,3)))))}
cat("\nfirth\n"); print(as.data.frame(firth |> mutate(across(where(is.numeric),\(x) round(x,3))))); print(h3); print(as.data.frame(ame)); print(saida$lr); print(saida$vif)
print(cv); print(lim); print(as.data.frame(metr |> select(modelo,metrica,v) |> pivot_wider(names_from=modelo,values_from=v))); print(metr |> filter(metrica%in%c("auc","ap"))); print(as.data.frame(met50|>pivot_wider(names_from=modelo,values_from=v))); cat("DeLong",delong,"\n")
print(as.data.frame(blo)); print(calib); print(as.data.frame(perm |> select(-dp) |> pivot_wider(names_from=modelo,values_from=queda) |> arrange(-LightGBM))); print(shapi,n=20); print(curvas |> filter(row_number()%%6==1),n=30)
