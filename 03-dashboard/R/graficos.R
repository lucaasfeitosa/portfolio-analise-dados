# ============================================================================
# Gráficos do dashboard
# ============================================================================

COR_PADRAO  <- "#2C7FB8"
COR_PARAIBA <- "#E41A1C"
MESES <- c("jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez")

grafico_vazio <- function() {
  plotly_empty(type = "scatter", mode = "markers") %>% layout(title = "Nenhum dado disponível")
}

# Eixo de valores com a escala abreviada (mil, mi, bi).
eixo_valor <- function() {
  scale_y_continuous(
    labels = label_number(scale_cut = c(0, " mil" = 1e3, " mi" = 1e6, " bi" = 1e9),
                          decimal.mark = ",", big.mark = "."),
    limits = c(0, NA)
  )
}

# Barras horizontais com as 10 maiores categorias.
#   destacar_pb: pinta a Paraíba e a inclui, com a posição, se estiver fora das 10
grafico_top <- function(dados, coluna, titulo, destacar_pb = FALSE) {
  ranking <- somar_por(dados, coluna)
  if (nrow(ranking) == 0) return(grafico_vazio())

  ranking <- ranking %>%
    mutate(paraiba = destacar_pb & grepl("(^| - )PB$", categoria), rotulo = categoria)
  top <- head(ranking, 10)
  if (destacar_pb && !any(top$paraiba)) {
    melhor_pb <- ranking %>%
      filter(paraiba) %>%
      head(1) %>%
      mutate(rotulo = paste0(categoria, " (", posicao, "º)"))
    top <- bind_rows(top, melhor_pb)
  }

  p <- ggplot(top, aes(
    x = reorder(encurtar(rotulo), total), y = total, fill = paraiba,
    text = paste0(rotulo, "<br>US$ ", formatar_numero(total))
  )) +
    geom_col() +
    coord_flip() +
    eixo_valor() +
    scale_fill_manual(values = c(`FALSE` = COR_PADRAO, `TRUE` = COR_PARAIBA)) +
    labs(title = titulo, x = NULL, y = "US$ FOB") +
    theme_minimal() +
    theme(legend.position = "none")
  ggplotly(p, tooltip = "text")
}

# Evolução do valor no tempo.
#   anual:         TRUE para um ponto por ano; FALSE para um ponto por mês
#   linha_por_ano: na série mensal, desenha uma linha para cada ano
grafico_serie <- function(dados, titulo, anual, linha_por_ano) {
  if (nrow(dados) == 0) return(grafico_vazio())
  if (anual) dados$CO_MES <- 1L

  serie <- dados %>%
    group_by(CO_ANO, CO_MES) %>%
    summarise(total = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
    mutate(
      data = as.Date(sprintf("%d-%02d-01", as.integer(CO_ANO), as.integer(CO_MES))),
      ano = factor(CO_ANO),
      dica = paste0(if (anual) "" else paste0(MESES[CO_MES], "/"), CO_ANO,
                    "<br>US$ ", formatar_numero(total))
    )

  if (!anual && linha_por_ano) {
    p <- ggplot(serie, aes(CO_MES, total, group = ano, color = ano, text = dica)) +
      geom_line() +
      geom_point(size = 1.8) +
      scale_x_continuous(breaks = 1:12, labels = MESES)
  } else {
    um_ano <- n_distinct(serie$CO_ANO) == 1 && !anual
    p <- ggplot(serie, aes(data, total, group = 1, text = dica)) +
      geom_line(color = COR_PADRAO) +
      geom_point(color = COR_PADRAO, size = 1.8) +
      if (um_ano) {
        scale_x_date(breaks = serie$data, labels = MESES[serie$CO_MES])
      } else {
        scale_x_date(date_labels = "%Y", date_breaks = "1 year")
      }
  }

  p <- p +
    eixo_valor() +
    labs(title = titulo, x = NULL, y = "US$ FOB", color = "Ano") +
    theme_minimal()
  ggplotly(p, tooltip = "text")
}
