# Coleta de sentenças de 1º grau (CJPG/TJSP) sobre tráfico e porte de drogas
#
# Parâmetros extraídos da busca registrada em esaj.tjsp.jus.br.har
# (cjpg/pesquisar.do): 13 assuntos selecionados, período de
# 01/11/2026 a 30/11/2026, sem pesquisa livre, classe, vara ou magistrado.
#
# Uso (na raiz do projeto):  Rscript src/coleta.R
#
# Autenticação: o CJPG mostra menos decisões a usuários anônimos.
# Defina LOGINADV e PASSWORDADV no .env para autenticar.

library(tjsp)

# ---- Variáveis de ambiente (.env) ------------------------------------------
if (file.exists(".env")) readRenviron(".env")

# ---- Parâmetros da busca (do HAR) ------------------------------------------
params <- list(
  servico  = "cjpg",
  livre    = "",
  assunto  = c(3607, 5885, 6317, 6318, 3608,
               5894, 5895, 5896, 5897, 5898, 5899, 5900, 5901),
  inicio   = "01/11/2026",
  fim      = "30/11/2026"
)

dir_html <- file.path("data", "raw", "cjpg", "html")
dir.create(dir_html, recursive = TRUE, showWarnings = FALSE)

# ---- Autenticação (opcional) -----------------------------------------------
if (nzchar(Sys.getenv("LOGINADV")) && nzchar(Sys.getenv("PASSWORDADV"))) {
  tjsp_autenticar()
} else {
  message("LOGINADV/PASSWORDADV ausentes: coleta anônima (resultados podem ser parciais).")
}

# ---- Download ---------------------------------------------------------------
inicio_coleta <- Sys.time()

faltaram <- tjsp_baixar_cjpg(
  livre     = params$livre,
  assunto   = params$assunto,
  inicio    = params$inicio,
  fim       = params$fim,
  diretorio = dir_html
)

# ---- Leitura ----------------------------------------------------------------
arquivos <- list.files(dir_html, pattern = "\\.html$", full.names = TRUE)
cjpg <- tjsp_ler_cjpg(arquivos = arquivos)
cjpg <- dplyr::distinct(cjpg)

saveRDS(cjpg, file.path("data", "raw", "cjpg", "cjpg.rds"))

# ---- Registro da coleta -----------------------------------------------------
registro <- c(
  params,
  list(
    data_coleta     = format(inicio_coleta, "%Y-%m-%d %H:%M:%S %Z"),
    autenticado     = nzchar(Sys.getenv("LOGINADV")),
    paginas_html    = length(arquivos),
    decisoes        = nrow(cjpg),
    paginas_falhas  = if (length(faltaram)) faltaram else integer(0),
    versao_tjsp     = as.character(packageVersion("tjsp"))
  )
)
jsonlite::write_json(registro, file.path("data", "raw", "cjpg", "registro_coleta.json"),
                     auto_unbox = TRUE, pretty = TRUE)

message(nrow(cjpg), " decisões salvas em data/raw/cjpg/cjpg.rds")
