# ============================================================================
# Etapa 1: classificação dos acordos por dicionário de palavras
#
# Objetivo: separar os acordos por tema a partir do radical das palavras. Um acordo
#           entra em todos os temas em que aparece ao menos um termo
# Entrada:  um arquivo .txt por acordo, na pasta DIR_ACORDOS
# Saída:    pastas Cluster_<tema> e temas_dicionario.xlsx
# ============================================================================

pacotes <- c("SnowballC", "stringr", "dplyr", "tidyr", "writexl")
faltando <- pacotes[!vapply(pacotes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltando) > 0) install.packages(faltando)
invisible(lapply(pacotes, library, character.only = TRUE))

# Pasta com um .txt por acordo
DIR_ACORDOS <- Sys.getenv("DIR_ACORDOS", unset = "dados/acordos")

dicionarios <- list(
  agricultura   = c("planta", "vegetais", "semente", "grão", "fruta", "agricultura"),
  ciencia       = c("ciência", "pesquisa", "intelectual", "científico"),
  cultura       = c("cultura", "filme", "televisão", "audiovisual", "exibição", "áudio", "documentário", "arte"),
  defesa        = c("defesa", "militar", "armas", "armamento"),
  educacao      = c("educação", "aluno", "professor", "universidade", "escola", "ensino"),
  energia       = c("energia", "bioenergia", "álcool", "petróleo", "combustível", "biocombustível", "diesel", "biodiesel"),
  meio_ambiente = c("ambiente", "sustentabilidade", "biológico", "biologia", "biodiversidade")
)
radicais <- lapply(dicionarios, wordStem, language = "portuguese")

# Lê o texto completo de um acordo em uma única string.
ler_acordo <- function(arquivo) {
  paste(readLines(arquivo, encoding = "UTF-8", warn = FALSE), collapse = " ")
}

# Indica, para cada tema, se o acordo contém algum radical do dicionário.
classificar <- function(arquivo) {
  palavras <- str_extract_all(str_to_lower(ler_acordo(arquivo)), "[[:alpha:]]+")[[1]]
  encontrados <- unique(wordStem(palavras, language = "portuguese"))
  vapply(radicais, function(r) any(r %in% encontrados), logical(1))
}

arquivos <- list.files(DIR_ACORDOS, pattern = "\\.txt$", full.names = TRUE)
if (length(arquivos) == 0) stop("Nenhum .txt encontrado em ", DIR_ACORDOS)

resultado <- as.data.frame(t(vapply(arquivos, classificar, logical(length(radicais)))))
rownames(resultado) <- NULL

# Copia cada acordo para a pasta dos seus temas (ou para "outros")
for (i in seq_along(arquivos)) {
  temas <- names(resultado)[unlist(resultado[i, ])]
  if (length(temas) == 0) temas <- "outros"
  for (tema in temas) {
    pasta <- file.path(DIR_ACORDOS, paste0("Cluster_", tema))
    dir.create(pasta, showWarnings = FALSE)
    file.copy(arquivos[i], pasta, overwrite = TRUE)
  }
}

por_tema <- resultado %>%
  mutate(outros = !if_any(everything())) %>%
  summarise(across(everything(), sum)) %>%
  pivot_longer(everything(), names_to = "tema", values_to = "acordos") %>%
  arrange(desc(acordos))

combinacoes <- tibble(
  combinacao = apply(resultado, 1, function(l) paste(names(resultado)[l], collapse = " & "))
) %>%
  mutate(combinacao = if_else(combinacao == "", "nenhum tema", combinacao)) %>%
  count(combinacao, sort = TRUE, name = "acordos")

print(por_tema)
write_xlsx(list(temas = por_tema, combinacoes = combinacoes),
           file.path(DIR_ACORDOS, "temas_dicionario.xlsx"))
