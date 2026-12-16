# Abre o painel. Uso: Rscript painel/abrir.R [porta]
porta <- as.integer(c(commandArgs(TRUE), 4321)[1])
if (!rmarkdown::pandoc_available("2.8")) {
  d <- file.path(Sys.getenv("LOCALAPPDATA"), "Programs/Positron/resources/app/quarto/bin/tools")
  if (dir.exists(d)) { Sys.setenv(RSTUDIO_PANDOC = d); rmarkdown::find_pandoc(cache = FALSE) }
}
rmarkdown::run("painel/index.Rmd", shiny_args = list(port = porta, launch.browser = interactive()))
