# ============================================================================
# Exportações da Paraíba: rankings, variações e participação
#
# Objetivo: identificar os produtos, destinos e municípios que explicam o desempenho
#           das exportações do estado
# Entrada:  comex_municipios.rds
# Saída:    exportacoes_paraiba.xlsx, com uma aba para cada resultado
# ============================================================================

source("comum/config.R")
source("comum/funcoes_comex.R")
carregar_pacotes("dplyr", "tidyr", "writexl")

dados_exp_unidos <- ler_dados_comex()$exp

# Ranking dos municípios brasileiros -----------------------------------------

dados_unidos_resumo <- dados_exp_unidos %>%
  group_by(NO_MUN_MIN, SG_UF_MUN, REGIAO) %>%
  summarise(total_VL_FOB = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
  mutate(
    percentual = total_VL_FOB / sum(total_VL_FOB) * 100,
    rank = rank(-total_VL_FOB, ties.method = "first")
  ) %>%
  arrange(rank)

# Paraíba: variação entre 2024 e 2025 ----------------------------------------

dados_pb <- dados_exp_unidos %>% filter(SG_UF_MUN == "PB")
dados_pb_2024_2025 <- dados_pb %>% filter(CO_ANO %in% c(2024, 2025))

ranking_pb <- dados_pb_2024_2025 %>%
  valores_por_ano(NO_SH4_POR) %>%
  variacao_2024_2025()

ranking_pb_eua <- dados_pb_2024_2025 %>%
  filter(NO_PAIS == "Estados Unidos") %>%
  valores_por_ano(NO_SH4_POR) %>%
  variacao_2024_2025()

ranking_pb_pais <- dados_pb_2024_2025 %>%
  valores_por_ano(NO_PAIS) %>%
  variacao_2024_2025()

# Participação dos municípios em cada produto --------------------------------

resultado    <- participacao_por_produto(dados_exp_unidos)
resultado_pb <- resultado %>% filter(SG_UF_MUN == "PB")
resultado_coque <- resultado %>%
  filter(NO_SH4_POR == "Coque de petróleo, betume de petróleo e outros resíduos dos óleos de petróleo ou de minerais betuminosos")

# Só dentro do Nordeste
resultado_NE <- dados_exp_unidos %>%
  filter(REGIAO == "Nordeste") %>%
  participacao_por_produto()
resultado_pb_NE <- resultado_NE %>% filter(SG_UF_MUN == "PB")

# Calçados -------------------------------------------------------------------

dados_calcado <- dados_exp_unidos %>%
  filter(NO_SH4_POR == "Outro calçado com sola exterior e parte superior de borracha ou plástico")

dados_calcado_var <- dados_calcado %>%
  valores_por_ano(NO_PAIS) %>%
  variacao_2024_2025()

calcado_por_pais <- dados_calcado %>%
  group_by(NO_PAIS) %>%
  summarise(total_VL_FOB = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
  mutate(
    percentual = total_VL_FOB / sum(total_VL_FOB) * 100,
    rank = rank(-total_VL_FOB, ties.method = "first")
  ) %>%
  arrange(rank)

# Municípios da Paraíba que exportaram em no máximo 3 anos -------------------

dados_pb_resumo <- dados_pb %>%
  group_by(NO_MUN_MIN, CO_ANO) %>%
  summarise(total_exportacoes = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
  group_by(NO_MUN_MIN) %>%
  mutate(anos_exportou = sum(total_exportacoes > 0)) %>%
  ungroup() %>%
  filter(anos_exportou <= 3) %>%
  arrange(NO_MUN_MIN, CO_ANO)

# Exportação dos resultados --------------------------------------------------

write_xlsx(
  list(
    municipios_brasil = dados_unidos_resumo,
    pb_produtos = ranking_pb,
    pb_paises = ranking_pb_pais,
    pb_produtos_eua = ranking_pb_eua,
    pb_participacao_brasil = resultado_pb,
    pb_participacao_nordeste = resultado_pb_NE,
    coque_municipios = resultado_coque,
    calcados_destinos = calcado_por_pais,
    calcados_variacao = dados_calcado_var,
    pb_exportadores_ocasionais = dados_pb_resumo
  ),
  caminho_resultados("exportacoes_paraiba.xlsx")
)
