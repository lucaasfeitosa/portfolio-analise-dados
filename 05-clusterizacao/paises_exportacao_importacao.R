# ============================================================================
# Agrupamento dos países parceiros da Paraíba
#
# Objetivo: agrupar os países pelo valor exportado e importado pelo estado em 2025
# Entrada:  comex_municipios.rds
# Saída:    gráficos do cotovelo, da silhueta e dos grupos
# Método:   k-means
# ============================================================================

source("comum/config.R")
source("comum/funcoes_comex.R")
carregar_pacotes("dplyr", "tidyr", "ggplot2", "ggrepel", "cluster")

# Dados ----------------------------------------------------------------------

dados <- ler_dados_comex()
pb_2025 <- function(d) d %>% filter(SG_UF_MUN == "PB", CO_ANO == 2025)

# Apenas países com exportação e importação em 2025
dados_exp_imp_2025 <- inner_join(
  valores_por_ano(pb_2025(dados$exp), NO_PAIS),
  valores_por_ano(pb_2025(dados$imp), NO_PAIS, prefixo = "imp_ano_"),
  by = "NO_PAIS"
) %>%
  filter(ano_2025 != 0, imp_ano_2025 != 0)

valores <- dados_exp_imp_2025 %>% select(ano_2025, imp_ano_2025)

# Escolha do número de grupos ------------------------------------------------

grafico_cotovelo(valores, max_clusters = 42)

# Número de clusters escolhido à mão a partir do gráfico e da silhueta
n_clusters <- 7
set.seed(123)
modelo_kmeans <- kmeans(valores, centers = n_clusters, nstart = 25)
dados_exp_imp_2025$Cluster <- modelo_kmeans$cluster

# Silhueta próxima de zero ou negativa indica país no cluster inadequado
plot(silhouette(modelo_kmeans$cluster, dist(valores)))

# Visualização ---------------------------------------------------------------

grafico <- ggplot(dados_exp_imp_2025,
                  aes(x = ano_2025, y = imp_ano_2025,
                      color = as.factor(Cluster), label = NO_PAIS)) +
  geom_point() +
  geom_text_repel(size = 3, hjust = 0, vjust = 0, max.overlaps = 84) +
  labs(title = "Resultados do Cluster", x = "Exportações em 2025",
       y = "Importações em 2025", color = "Cluster") +
  theme_minimal()
print(grafico)
