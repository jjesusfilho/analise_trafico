# Junta os dados exportados ao modelo HTML do artefato. Uso: Rscript src/05_artefato.R
h <- readLines("reports/artefato/modelo.html", encoding = "UTF-8")
j <- paste(readLines("data/processed/artefato.json", encoding = "UTF-8"), collapse = "")
i <- grep("{const D=/*DADOS*/;", h, fixed = TRUE)
h[i] <- paste0("{const D=", j, ";")
writeLines(h, "reports/artefato/index.html", useBytes = TRUE)
