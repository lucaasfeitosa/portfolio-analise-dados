# ============================================================================
# Configuração comum aos scripts em R
#
# Os scripts devem ser executados com portfolio-analise-dados.Rproj aberto,
# para que a pasta de trabalho seja a raiz do repositório.
# ============================================================================

# Pasta onde estão os CSVs do Comex Stat. O padrão é a pasta Downloads.
# Para usar outra, defina DIR_DADOS no arquivo .Renviron.
DIR_DADOS <- Sys.getenv("DIR_DADOS")
if (!nzchar(DIR_DADOS)) {
  casa <- Sys.getenv("USERPROFILE", unset = path.expand("~"))
  DIR_DADOS <- file.path(casa, "Downloads")
}
DIR_DADOS <- normalizePath(DIR_DADOS, winslash = "/", mustWork = FALSE)

# Pasta dos arquivos gerados
DIR_RESULTADOS <- file.path(DIR_DADOS, "resultados-comex")

caminho_dados      <- function(...) file.path(DIR_DADOS, ...)
caminho_resultados <- function(...) file.path(DIR_RESULTADOS, ...)

# Instala os pacotes ausentes e carrega todos os informados.
# Exemplo: carregar_pacotes("dplyr", "tidyr")
carregar_pacotes <- function(...) {
  pacotes <- c(...)
  faltando <- pacotes[!vapply(pacotes, requireNamespace, logical(1), quietly = TRUE)]
  if (length(faltando) > 0) install.packages(faltando)
  for (p in pacotes) suppressPackageStartupMessages(library(p, character.only = TRUE))
  invisible(pacotes)
}
