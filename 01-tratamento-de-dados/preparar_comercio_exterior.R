# ============================================================================
# Preparação da base de comércio exterior
#
# Objetivo: unir os dados municipais de exportação e importação de 2015 a 2025 às
#           tabelas de município, produto e país
# Entrada:  EXP_AAAA_MUN.csv, IMP_AAAA_MUN.csv, UF_MUN.csv, NCM_SH.csv e PAIS.csv
#           (Comex Stat/MDIC)
# Saída:    comex_municipios.rds, usado pelas análises e pelo dashboard
# ============================================================================

source("comum/config.R")
carregar_pacotes("readr", "dplyr")

anos <- 2015:2025
ARQUIVO_COMEX <- caminho_resultados("comex_municipios.rds")

# Tabelas auxiliares ---------------------------------------------------------

cod_mun <- read.csv(caminho_dados("UF_MUN.csv"), sep = ";", dec = ",",
                    fileEncoding = "latin1") %>%
  select(CO_MUN_GEO, NO_MUN_MIN)

cod_pais <- read.csv(caminho_dados("PAIS.csv"), sep = ";", dec = ",",
                     fileEncoding = "latin1") %>%
  select(CO_PAIS, NO_PAIS)

# Os CSVs municipais trazem o SH4 sem zero à esquerda, então ele é removido aqui
cod_sh <- read_delim(caminho_dados("NCM_SH.csv"), delim = ";", quote = "\"",
                     locale = locale(encoding = "ISO-8859-1"),
                     show_col_types = FALSE) %>%
  mutate(CO_SH4 = sub("^0+", "", as.character(CO_SH4))) %>%
  select(CO_SH4, NO_SH4_POR, CO_SH2, NO_SH2_POR) %>%
  distinct(CO_SH4, .keep_all = TRUE)

# Leitura e junção das bases -----------------------------------------------------------

# Lê todos os anos de um fluxo e acrescenta os nomes e a região.
#   prefixo: "EXP" (exportação) ou "IMP" (importação)
ler_comex <- function(prefixo) {
  arquivos <- caminho_dados(sprintf("%s_%d_MUN.csv", prefixo, anos))
  existe <- file.exists(arquivos)
  if (!any(existe)) stop("Nenhum arquivo ", prefixo, "_AAAA_MUN.csv em ", DIR_DADOS)
  if (!all(existe)) {
    warning("Arquivos não encontrados: ",
            paste(basename(arquivos[!existe]), collapse = ", "), call. = FALSE)
  }

  lapply(arquivos[existe], read.csv, sep = ";", dec = ",") %>%
    lapply(function(d) mutate(d, VL_FOB = as.numeric(VL_FOB), SH4 = as.character(SH4))) %>%
    bind_rows() %>%
    left_join(cod_mun, by = c("CO_MUN" = "CO_MUN_GEO")) %>%
    left_join(cod_sh, by = c("SH4" = "CO_SH4")) %>%
    left_join(cod_pais, by = "CO_PAIS") %>%
    mutate(REGIAO = case_when(
      SG_UF_MUN %in% c("AC", "AP", "AM", "PA", "RO", "RR", "TO") ~ "Norte",
      SG_UF_MUN %in% c("AL", "BA", "CE", "MA", "PB", "PE", "PI", "RN", "SE") ~ "Nordeste",
      SG_UF_MUN %in% c("DF", "GO", "MT", "MS") ~ "Centro-Oeste",
      SG_UF_MUN %in% c("ES", "MG", "RJ", "SP") ~ "Sudeste",
      SG_UF_MUN %in% c("PR", "RS", "SC") ~ "Sul",
      TRUE ~ "Não identificado"
    ))
}

# Execução -------------------------------------------------------------------

dados_comex <- list(exp = ler_comex("EXP"), imp = ler_comex("IMP"))

dir.create(dirname(ARQUIVO_COMEX), showWarnings = FALSE, recursive = TRUE)
saveRDS(dados_comex, ARQUIVO_COMEX)
cat("Dados salvos em:", ARQUIVO_COMEX, "\n")
