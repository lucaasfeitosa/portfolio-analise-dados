# Portfólio de análise de dados

Sou Lucas Marques Feitosa, especialista em Data Science e Analytics (MBA USP/ESALQ) e mestre em Ciência Política e Relações Internacionais (UFPB). Uso R e Python para transformar dados públicos e documentos em respostas para perguntas concretas.

**Contato:** [LinkedIn](https://www.linkedin.com/in/lucas-feitosa-741487201/) | [lucaas.feitosa@hotmail.com](mailto:lucaas.feitosa@hotmail.com)

![Variação das exportações da Paraíba por produto](02-analise-exploratoria/imagens/variacao_produtos.png)

*As exportações da Paraíba caíram 17,7% em 2025. A causa foi um único produto, o coque de petróleo: sem ele, teriam crescido 4%.*

## Códigos por tipo de tarefa

| Tarefa | O que há na pasta | Ferramentas |
|---|---|---|
| [1. Tratamento de dados](01-tratamento-de-dados) | Leitura, padronização e junção das bases de comércio exterior | R, dplyr, readr |
| [2. Análise exploratória](02-analise-exploratoria) | Exportações da Paraíba e patentes em tecnologias quânticas | R, ggplot2, Python, pandas, seaborn, geopandas |
| [3. Dashboard](03-dashboard) | Aplicação interativa de comércio exterior | R, Shiny, plotly |
| [4. Modelagem estatística](04-modelagem-estatistica) | Regressão logística, qui-quadrado e correspondência múltipla | Python, statsmodels, scikit-learn, prince |
| [5. Clusterização](05-clusterizacao) | Agrupamento de países e parceiros (k-means e hierárquico) | R, Python, scikit-learn |
| [6. Processamento de linguagem natural](06-processamento-de-linguagem-natural) | Classificação de acordos internacionais com BERT | Python, TensorFlow, Transformers, R |

A pasta `comum` guarda a configuração e as funções usadas por mais de um script.

## Projetos

| Projeto | Pergunta | Pastas |
|---|---|---|
| Comércio exterior da Paraíba | Por que as exportações do estado caíram em 2025? | 1, 2, 3 e 5 |
| Classificação de acordos internacionais (TCC do MBA) | Como identificar o tema de mais de mil acordos sem ler todos? | 6 |
| Cooperação energética brasileira (doutorado, UFPE) | Quando o Brasil oferece cooperação e quando recebe? | 4 e 5 |
| Patentes em tecnologias quânticas | Quem lidera e como o setor evoluiu? | 2 |

## Como executar

**R:** abra `portfolio-analise-dados.Rproj` e rode os scripts a partir da raiz. Os pacotes ausentes são instalados na primeira execução.

```r
source("01-tratamento-de-dados/preparar_comercio_exterior.R")
shiny::runApp("03-dashboard")
```

**Python:**

```
pip install -r requirements.txt
python 04-modelagem-estatistica/regressao_logistica.py
```

A pasta 6 tem requisitos próprios, descritos no README dela.

| Variável de ambiente | Conteúdo | Padrão |
|---|---|---|
| `DIR_DADOS` | Pasta dos dados de comércio exterior e de patentes | Downloads |
| `BASE_ACORDOS` | Planilha de acordos de energia | `dados/acordos_energia.xlsx` |
| `DIR_ACORDOS` | Textos dos acordos internacionais | `dados/acordos` |

Os dados não fazem parte do repositório. Os de comércio exterior são públicos e estão no [Comex Stat](https://www.gov.br/mdic/pt-br/assuntos/comercio-exterior/estatisticas/base-de-dados-bruta).
