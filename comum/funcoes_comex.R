# ============================================================================
# Funções compartilhadas pelas análises de comércio exterior
# ============================================================================

# Lê a base gerada por 01-tratamento-de-dados/preparar_comercio_exterior.R.
# Retorna uma lista com dois data frames: exp (exportação) e imp (importação).
ler_dados_comex <- function() {
  arquivo <- caminho_resultados("comex_municipios.rds")
  if (!file.exists(arquivo)) stop("Rode antes 01-tratamento-de-dados/preparar_comercio_exterior.R")
  readRDS(arquivo)
}

# Soma o valor FOB por ano e devolve uma coluna para cada ano.
# Combinações sem registro recebem 0.
#   variavel: coluna de agrupamento (produto, país etc.), sem aspas
#   prefixo:  prefixo do nome das colunas de ano
valores_por_ano <- function(dados, variavel, prefixo = "ano_") {
  dados %>%
    group_by(CO_ANO, {{ variavel }}) %>%
    summarise(VL_FOB = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
    pivot_wider(names_from = CO_ANO, values_from = VL_FOB,
                names_prefix = prefixo, values_fill = 0)
}

# Calcula a variação absoluta e percentual entre 2024 e 2025, com os rankings.
# Itens sem valor em 2024 ficam com variação percentual infinita (Inf).
variacao_2024_2025 <- function(tabela) {
  tabela %>%
    mutate(
      variacao_absoluta = ano_2025 - ano_2024,
      variacao_percentual = round((ano_2025 - ano_2024) / ano_2024 * 100, 2)
    ) %>%
    arrange(desc(variacao_absoluta)) %>%
    mutate(rank_abs = row_number()) %>%
    arrange(desc(variacao_percentual)) %>%
    mutate(rank_perc = row_number())
}

# Calcula a participação e a posição de cada município no total de cada produto.
participacao_por_produto <- function(dados) {
  dados %>%
    group_by(NO_SH4_POR, NO_MUN_MIN, SG_UF_MUN, REGIAO) %>%
    summarise(VL_FOB = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
    group_by(NO_SH4_POR) %>%
    mutate(
      Total_Produto = sum(VL_FOB),
      Perc_Contribuicao = VL_FOB / Total_Produto * 100,
      Ranking = rank(-VL_FOB, ties.method = "min")
    ) %>%
    ungroup()
}

# Desenha o gráfico do cotovelo e devolve o k sugerido. O número de clusters testados nunca passa do número de
# observações distintas, senão o kmeans() dá erro.
grafico_cotovelo <- function(x, max_clusters) {
  x <- as.data.frame(x)
  max_clusters <- min(max_clusters, nrow(unique(x)) - 1)
  wss <- vapply(seq_len(max_clusters), function(k) {
    set.seed(123)
    kmeans(x, centers = k, nstart = 25)$tot.withinss
  }, numeric(1))

  plot(seq_len(max_clusters), wss, type = "b",
       xlab = "Número de clusters", ylab = "Soma dos quadrados intragrupo")
  # diff(diff()) começa em k = 2, por isso o + 1
  cotovelo <- which.max(diff(diff(wss))) + 1
  points(cotovelo, wss[cotovelo], col = "red", cex = 1.5, pch = 20)
  text(cotovelo, wss[cotovelo], paste("Cotovelo em k =", cotovelo), pos = 4, col = "red")
  invisible(cotovelo)
}
