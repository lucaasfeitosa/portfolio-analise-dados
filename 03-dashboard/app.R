# ============================================================================
# Dashboard de comércio exterior dos municípios brasileiros
#
# Objetivo: explorar exportações e importações por local, produto e país, com
#           destaque para a Paraíba
# Entrada:  comex_municipios.rds, gerado por
#           01-tratamento-de-dados/preparar_comercio_exterior.R
# Uso:      shiny::runApp("03-dashboard")
#
# As funções de cálculo e de gráficos ficam na pasta R/, que o Shiny carrega
# automaticamente.
# ============================================================================

source("../comum/config.R", encoding = "UTF-8")
source("../comum/funcoes_comex.R", encoding = "UTF-8")
carregar_pacotes("shiny", "dplyr", "ggplot2", "plotly", "DT", "scales")

# Dados ----------------------------------------------------------------------

# A UF no nome separa municípios homônimos de estados diferentes
dados <- lapply(ler_dados_comex(), function(d) {
  mutate(d, NO_MUN_MIN = paste(NO_MUN_MIN, SG_UF_MUN, sep = " - "))
})
names(dados) <- c("Exportação", "Importação")

locais <- bind_rows(lapply(dados, distinct, REGIAO, SG_UF_MUN, NO_MUN_MIN)) %>% distinct()
paises <- sort(unique(unlist(lapply(dados, function(d) unique(d$NO_PAIS)))))
anos   <- sort(unique(unlist(lapply(dados, function(d) unique(d$CO_ANO)))), decreasing = TRUE)

# Interface ------------------------------------------------------------------

# Filtros de região, estado e município de uma aba.
#   aba: sufixo dos identificadores ("local", "produto" ou "pais")
filtros_local <- function(aba) {
  tagList(
    selectInput(paste0("regiao_", aba), "Região", c("Todas", sort(unique(locais$REGIAO)))),
    selectInput(paste0("estado_", aba), "Estado", c("Todos", sort(unique(locais$SG_UF_MUN)))),
    selectizeInput(paste0("municipio_", aba), "Município", "Todos")
  )
}

linha_grafico <- function(id) fluidRow(column(12, plotlyOutput(id, height = "400px")))

ui <- fluidPage(
  titlePanel(paste0("Comércio Exterior - Brasil (", min(anos), "-", max(anos), ")")),
  sidebarLayout(
    sidebarPanel(
      width = 3,
      selectInput("tipo_comercio", "Tipo de comércio:", names(dados)),
      radioButtons("sistema", "Sistema Harmonizado:",
                   c("SH4" = "NO_SH4_POR", "SH2" = "NO_SH2_POR"), inline = TRUE),
      selectInput("periodo", "Período:", c("Ano específico", "Intervalo de anos", "Todos os anos")),
      conditionalPanel("input.periodo == 'Ano específico'",
                       selectInput("ano", "Ano:", anos)),
      conditionalPanel("input.periodo == 'Intervalo de anos'",
                       sliderInput("intervalo", "Intervalo:", min(anos), max(anos),
                                   range(anos), step = 1, sep = "")),
      selectInput("tipo_serie", "Série temporal:", c("Mensal", "Anual")),
      conditionalPanel("input.periodo != 'Ano específico' && input.tipo_serie == 'Mensal'",
                       selectInput("agrupamento", "Agrupamento mensal:",
                                   c("Linha por ano", "Linha única"))),
      br(),
      tabsetPanel(
        id = "aba",
        tabPanel("Paraíba", value = "inicio"),
        tabPanel("Local", value = "local", filtros_local("local")),
        tabPanel("Produto", value = "produto",
                 selectizeInput("item_produto", "Produto", "Todos"),
                 filtros_local("produto")),
        tabPanel("País", value = "pais",
                 selectizeInput("item_pais", "País", c("Todos", paises)),
                 filtros_local("pais"),
                 selectizeInput("produto_do_pais", "Produto", "Todos"))
      )
    ),
    mainPanel(
      uiOutput("indicadores"),
      br(),
      # Cada ranking só aparece enquanto a sua dimensão não está filtrada
      conditionalPanel("output.mostrar_estados", linha_grafico("top_estados")),
      conditionalPanel("output.mostrar_municipios", linha_grafico("top_municipios")),
      conditionalPanel("output.mostrar_paises", linha_grafico("top_paises")),
      conditionalPanel("output.mostrar_produtos", linha_grafico("top_produtos")),
      linha_grafico("serie_temporal"),
      hr(),
      h4("Tabela detalhada"),
      DTOutput("tabela")
    )
  )
)

# Servidor -------------------------------------------------------------------

server <- function(input, output, session) {

  # Opções dos filtros --------------------------------------------------------

  # Região limita os estados, que limitam os municípios. Vale para as três abas.
  lapply(c("local", "produto", "pais"), function(aba) {
    observeEvent(input[[paste0("regiao_", aba)]], {
      opcoes <- filtrar(locais, montar_filtros(
        REGIAO = selecionado(input[[paste0("regiao_", aba)]])
      ))
      updateSelectInput(session, paste0("estado_", aba),
                        choices = c("Todos", sort(unique(opcoes$SG_UF_MUN))))
    })
    observeEvent(list(input[[paste0("regiao_", aba)]], input[[paste0("estado_", aba)]]), {
      opcoes <- filtrar(locais, montar_filtros(
        REGIAO = selecionado(input[[paste0("regiao_", aba)]]),
        SG_UF_MUN = selecionado(input[[paste0("estado_", aba)]])
      ))
      updateSelectizeInput(session, paste0("municipio_", aba), server = TRUE,
                           choices = c("Todos", sort(opcoes$NO_MUN_MIN)), selected = "Todos")
    })
  })

  observeEvent(list(input$tipo_comercio, input$sistema), {
    produtos <- c("Todos", sort(unique(dados[[input$tipo_comercio]][[input$sistema]])))
    for (id in c("item_produto", "produto_do_pais")) {
      updateSelectizeInput(session, id, choices = produtos, selected = "Todos", server = TRUE)
    }
  })

  # Seleções ------------------------------------------------------------------

  # Filtros ativos na aba aberta, no formato coluna = valor
  filtros <- reactive({
    if (input$aba == "inicio") return(list(REGIAO = "Nordeste", SG_UF_MUN = "PB"))

    f <- montar_filtros(
      REGIAO     = selecionado(input[[paste0("regiao_", input$aba)]]),
      SG_UF_MUN  = selecionado(input[[paste0("estado_", input$aba)]]),
      NO_MUN_MIN = selecionado(input[[paste0("municipio_", input$aba)]])
    )
    if (input$aba == "produto") f[[input$sistema]] <- selecionado(input$item_produto)
    if (input$aba == "pais") {
      f$NO_PAIS <- selecionado(input$item_pais)
      f[[input$sistema]] <- selecionado(input$produto_do_pais)
    }
    f
  })

  # Todo o Brasil no período escolhido: base dos percentuais e rankings
  dados_periodo <- reactive({
    d <- dados[[input$tipo_comercio]]
    switch(input$periodo,
      "Ano específico"    = filter(d, CO_ANO == as.integer(input$ano)),
      "Intervalo de anos" = filter(d, between(CO_ANO, input$intervalo[1], input$intervalo[2])),
      d
    )
  })

  dados_filtrados <- reactive(filtrar(dados_periodo(), filtros()))

  # Título dos gráficos: assunto, filtros ativos e período
  titulo <- function(assunto) {
    f <- filtros()
    local <- head(c(f$NO_MUN_MIN, f$SG_UF_MUN, f$REGIAO), 1)  # o mais específico
    periodo <- switch(input$periodo,
      "Ano específico"    = input$ano,
      "Intervalo de anos" = paste(input$intervalo, collapse = " a "),
      "todos os anos"
    )
    produto <- f[[input$sistema]]
    if (!is.null(produto)) produto <- encurtar(produto)
    paste(c(assunto, f$NO_PAIS, produto, local, periodo), collapse = " | ")
  }

  # Indicadores ---------------------------------------------------------------

  output$indicadores <- renderUI({
    # Na aba Produto ou País, o ranking é do item escolhido; nas demais, do local
    coluna_item <- switch(input$aba, produto = input$sistema, pais = "NO_PAIS", NULL)
    total <- sum(dados_filtrados()$VL_FOB, na.rm = TRUE)
    resumo <- calcular_indicadores(dados_periodo(), filtros(), coluna_item, total, locais)

    caixa <- function(titulo, ...) column(4, wellPanel(h5(titulo), ...))
    fluidRow(
      caixa("Valor total (US$ FOB)", h4(formatar_numero(total))),
      caixa("Participação", lapply(resumo$participacao, h5)),
      caixa("Posição no ranking", lapply(resumo$posicao, h5))
    )
  })

  # Rankings ------------------------------------------------------------------

  output$mostrar_estados    <- reactive(is.null(filtros()$SG_UF_MUN) && is.null(filtros()$NO_MUN_MIN))
  output$mostrar_municipios <- reactive(is.null(filtros()$NO_MUN_MIN))
  output$mostrar_paises     <- reactive(is.null(filtros()$NO_PAIS))
  output$mostrar_produtos   <- reactive(is.null(filtros()[[input$sistema]]))
  for (id in c("mostrar_estados", "mostrar_municipios", "mostrar_paises", "mostrar_produtos")) {
    outputOptions(output, id, suspendWhenHidden = FALSE)
  }

  output$top_estados <- renderPlotly({
    grafico_top(dados_filtrados(), "SG_UF_MUN", titulo("Principais estados"), destacar_pb = TRUE)
  })
  output$top_municipios <- renderPlotly({
    grafico_top(dados_filtrados(), "NO_MUN_MIN", titulo("Principais municípios"), destacar_pb = TRUE)
  })
  output$top_paises <- renderPlotly({
    grafico_top(dados_filtrados(), "NO_PAIS", titulo("Principais países"))
  })
  output$top_produtos <- renderPlotly({
    grafico_top(dados_filtrados(), input$sistema, titulo("Principais produtos"))
  })

  # Série temporal e tabela ---------------------------------------------------

  output$serie_temporal <- renderPlotly({
    linha_por_ano <- input$periodo != "Ano específico" && input$agrupamento == "Linha por ano"
    grafico_serie(dados_filtrados(), titulo(input$tipo_comercio),
                  anual = input$tipo_serie == "Anual", linha_por_ano = linha_por_ano)
  })

  output$tabela <- renderDT({
    tabela <- dados_filtrados() %>%
      group_by(Ano = CO_ANO, Região = REGIAO, Município = NO_MUN_MIN,
               Produto = .data[[input$sistema]], País = NO_PAIS) %>%
      summarise(`Valor (US$ FOB)` = sum(VL_FOB, na.rm = TRUE), .groups = "drop") %>%
      arrange(desc(`Valor (US$ FOB)`))
    datatable(tabela, rownames = FALSE, options = list(pageLength = 15, scrollX = TRUE)) %>%
      formatRound("Valor (US$ FOB)", digits = 0, mark = ".", dec.mark = ",")
  })
}

shinyApp(ui, server)
