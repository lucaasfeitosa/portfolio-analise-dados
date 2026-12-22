# Dashboard de comércio exterior

Aplicação Shiny para explorar as exportações e importações dos municípios brasileiros por local, produto (SH2 ou SH4), país e período. Mostra o valor, a participação e a posição da seleção no município, no estado, na região e no Brasil.

![Dashboard](imagens/dashboard.png)

| Arquivo | Conteúdo |
|---|---|
| `app.R` | Interface e reatividade |
| `R/calculos.R` | Filtros, participações e rankings |
| `R/graficos.R` | Gráficos |

Para abrir, gere a base com o script da pasta 1 e rode `shiny::runApp("03-dashboard")` na raiz do projeto.
