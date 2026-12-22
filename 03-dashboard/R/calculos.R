# ============================================================================
# Filtros e indicadores do dashboard
# ============================================================================

# Converte a opção "Todos"/"Todas" em NULL, que significa ausência de filtro.
selecionado <- function(valor) {
  if (is.null(valor) || valor %in% c("", "Todos", "Todas")) NULL else valor
}

# Monta a lista de filtros no formato coluna = valor, sem os que estão vazios.
montar_filtros <- function(...) {
  Filter(Negate(is.null), list(...))
}

# Aplica os filtros criados por montar_filtros().
filtrar <- function(dados, filtros) {
  for (coluna in names(filtros)) {
    dados <- dplyr::filter(dados, .data[[coluna]] == filtros[[coluna]])
  }
  dados
}

# Soma o valor FOB por categoria, do maior para o menor, com a posição.
somar_por <- function(dados, coluna) {
  dados %>%
    group_by(categoria = .data[[coluna]]) %>%
    summarise(total = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
    arrange(desc(total)) %>%
    mutate(posicao = row_number())
}

# Número inteiro com ponto como separador de milhar.
formatar_numero <- function(x) {
  format(round(x), big.mark = ".", decimal.mark = ",", scientific = FALSE, trim = TRUE)
}

# Limita o tamanho das descrições de produtos, que são muito longas.
encurtar <- function(texto, limite = 60) {
  ifelse(nchar(texto) > limite, paste0(substr(texto, 1, limite - 3), "..."), texto)
}

# Participação e posição da seleção no município, estado, região e Brasil.
#   base:        dados de todo o Brasil no período
#   filtros:     filtros ativos
#   coluna_item: coluna do produto ou país analisado; NULL quando se analisa o local
#   total:       valor da seleção
#   locais:      tabela que relaciona município, estado e região
calcular_indicadores <- function(base, filtros, coluna_item, total, locais) {
  # Completa o estado e a região do município ou estado escolhido
  local <- filtrar(locais, filtros[intersect(names(filtros), names(locais))])
  if (!is.null(filtros$NO_MUN_MIN)) filtros$SG_UF_MUN <- local$SG_UF_MUN[1]
  if (!is.null(filtros$SG_UF_MUN)) filtros$REGIAO <- local$REGIAO[1]

  niveis <- c("do município" = "NO_MUN_MIN", "do estado" = "SG_UF_MUN", "da região" = "REGIAO")
  niveis <- niveis[niveis %in% names(filtros)]

  if (is.null(coluna_item)) {
    # O local é comparado aos do mesmo tipo dentro dos níveis acima dele
    if (length(niveis) == 0) return(list(participacao = "100% do Brasil", posicao = "-"))
    coluna_ranking <- niveis[[1]]
    niveis <- niveis[-1]
  } else {
    coluna_ranking <- coluna_item
  }
  alvo <- filtros[[coluna_ranking]]
  if (is.null(alvo)) return(list(participacao = "Escolha um item na aba", posicao = "-"))

  escopos <- c(
    lapply(niveis, function(coluna) filtrar(base, filtros[coluna])),
    list("do Brasil" = base)
  )
  participacao <- vapply(escopos, function(d) {
    100 * total / sum(d$VL_FOB, na.rm = TRUE)
  }, numeric(1))
  posicao <- vapply(escopos, function(d) {
    ranking <- somar_por(d, coluna_ranking)
    as.numeric(c(ranking$posicao[ranking$categoria %in% alvo], NA)[1])
  }, numeric(1))

  numeros <- format(round(participacao, 2), decimal.mark = ",", nsmall = 2, trim = TRUE)
  list(
    participacao = ifelse(is.finite(participacao), paste0(numeros, "% ", names(escopos)), "-"),
    posicao = paste0(ifelse(is.na(posicao), "-", paste0(posicao, "º")), " ",
                     sub("^d", "n", names(escopos)))
  )
}
