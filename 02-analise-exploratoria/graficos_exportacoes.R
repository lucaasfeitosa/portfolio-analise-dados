# ============================================================================
# Gráficos: variação das exportações da Paraíba em 2025
#
# Objetivo: mostrar os produtos e destinos que mais contribuíram para a variação
# Entrada:  comex_municipios.rds
# Saída:    imagens variacao_produtos.png e variacao_paises.png
# ============================================================================

source("comum/config.R")
source("comum/funcoes_comex.R")
carregar_pacotes("dplyr", "tidyr", "ggplot2", "stringr")

dados_pb <- ler_dados_comex()$exp %>% filter(SG_UF_MUN == "PB", CO_ANO %in% c(2024, 2025))

# Início da descrição oficial (SH4) e nome usado no gráfico
nomes_curtos <- c(
  "Outro calçado com sola" = "Calçados de borracha ou plástico",
  "Coque de petróleo" = "Coque de petróleo",
  "Açúcares de cana" = "Açúcar",
  "Granito, pórfiro" = "Granito",
  "Sumos de frutas" = "Sucos de frutas",
  "Melões, melancias" = "Melão, melancia e mamão"
)
# Substitui as descrições oficiais, muito longas, pelos nomes acima.
encurtar <- function(nome) {
  for (inicio in names(nomes_curtos)) {
    nome <- if_else(startsWith(nome, inicio), nomes_curtos[[inicio]], nome)
  }
  str_trunc(nome, 45)
}

# Barras com as 10 categorias de maior variação absoluta, positiva ou negativa.
#   variavel: coluna de agrupamento, sem aspas
#   arquivo:  nome da imagem gerada
grafico_variacao <- function(variavel, titulo, arquivo) {
  tabela <- dados_pb %>%
    valores_por_ano({{ variavel }}) %>%
    mutate(variacao = (ano_2025 - ano_2024) / 1e6) %>%
    slice_max(abs(variacao), n = 10) %>%
    mutate(nome = reorder(encurtar({{ variavel }}), variacao))

  grafico <- ggplot(tabela, aes(variacao, nome, fill = variacao > 0)) +
    geom_col(width = 0.7) +
    geom_text(aes(label = format(round(variacao, 1), decimal.mark = ",", nsmall = 1, trim = TRUE),
                  hjust = if_else(variacao > 0, -0.2, 1.2)), size = 3.5) +
    scale_fill_manual(values = c(`TRUE` = "#2C7FB8", `FALSE` = "#D95F0E"), guide = "none") +
    scale_x_continuous(expand = expansion(mult = 0.15)) +
    labs(title = titulo, subtitle = "Variação de 2024 para 2025, em milhões de US$ FOB",
         x = NULL, y = NULL, caption = "Fonte: Comex Stat (MDIC)") +
    theme_minimal(base_size = 12) +
    theme(panel.grid.major.y = element_blank(), plot.title.position = "plot",
          plot.title = element_text(face = "bold"))
  ggsave(file.path("02-analise-exploratoria", "imagens", arquivo), grafico, width = 8, height = 4.5, dpi = 130, bg = "white")
}

grafico_variacao(NO_SH4_POR, "O coque de petróleo explica a queda das exportações da Paraíba", "variacao_produtos.png")
grafico_variacao(NO_PAIS, "Estados Unidos concentram a perda entre os destinos", "variacao_paises.png")

# Peso do coque na queda total e na queda para os Estados Unidos
dados_pb %>%
  mutate(coque = startsWith(NO_SH4_POR, "Coque de petróleo"), eua = NO_PAIS == "Estados Unidos") %>%
  group_by(CO_ANO, eua, coque) %>%
  summarise(milhoes_usd = round(sum(VL_FOB) / 1e6, 1), .groups = "drop") %>%
  pivot_wider(names_from = CO_ANO, values_from = milhoes_usd) %>%
  print()
