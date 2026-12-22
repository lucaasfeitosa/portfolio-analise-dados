"""Análise exploratória de patentes em tecnologias quânticas (CIMATEC).

Entradas, na mesma pasta: datapatent_quantum_etapa2.txt e
world-administrative-boundaries.shp (com os arquivos .dbf, .shx, .prj e .cpg).
"""
import os
from collections import Counter
from pathlib import Path

import chardet
import geopandas as gpd
import matplotlib.pyplot as plt
import networkx as nx
import nltk
import numpy as np
import pandas as pd
import seaborn as sns
from nltk.corpus import stopwords
from nltk.tokenize import word_tokenize
from wordcloud import WordCloud

DIR_DADOS = Path(os.environ.get("DIR_DADOS", Path.home() / "Downloads"))
PASTA = DIR_DADOS / "CIMATEC" / "CIMATEC"
ANO_FINAL = 2024
MAX_NOS = 20

# Siglas das jurisdições -> ISO3. WO (pedidos internacionais) e EP (escritório
# europeu) não são países e por isso não aparecem no mapa.
ISO3 = {"CN": "CHN", "GB": "GBR", "JP": "JPN", "KR": "KOR",
        "RU": "RUS", "SG": "SGP", "US": "USA"}


# Dados -----------------------------------------------------------------------

def carregar(caminho):
    """Lê a base, padroniza os nomes e extrai o ano do pedido."""
    conteudo = caminho.read_bytes()
    codificacao = chardet.detect(conteudo)["encoding"]
    print(f"Codificação detectada: {codificacao}")
    dados = pd.read_csv(caminho, sep="\t", encoding=codificacao)
    dados.columns = dados.columns.str.strip()
    dados = dados.map(lambda x: x.strip() if isinstance(x, str) else x)
    dados.to_csv(caminho.with_name("dados_estruturados.csv"), index=False)

    dados["Title"] = dados["Title"].str.title()
    dados["Applicants"] = dados["Applicants"].str.title().replace(
        "Inst Mines Telecom", "Inst Mines-Telecom")
    dados["Owners"] = (dados["Owners"].str.title()
                       .str.replace(r"\s*\(.*?\)\s*", "", regex=True)
                       .replace("Institut Mines Telecom", "Institut Mines-Telecom"))
    dados["Application Date"] = pd.to_datetime(
        dados["Application Date"], format="%d/%m/%Y", errors="coerce")
    dados["Application Year"] = dados["Application Date"].dt.year
    return dados


# Gráficos --------------------------------------------------------------------

def barras(contagem, titulo, eixo_x):
    """Barras verticais com a quantidade de cada categoria."""
    plt.figure(figsize=(10, 6))
    ax = sns.barplot(x=contagem.index, y=contagem.values, hue=contagem.index,
                     palette="viridis", legend=False)
    for grupo in ax.containers:
        ax.bar_label(grupo)
    plt.title(titulo)
    plt.xlabel(eixo_x)
    plt.ylabel("Quantidade")
    plt.xticks(rotation=90)
    plt.tight_layout()
    plt.show()


def barras_horizontais(tabela, coluna, titulo, eixo_x):
    """Barras horizontais, indicadas para títulos longos de patentes."""
    plt.figure(figsize=(12, 8))
    sns.barplot(data=tabela, x=coluna, y="Title", hue="Title", palette="viridis", legend=False)
    plt.title(titulo, fontsize=16)
    plt.xlabel(eixo_x, fontsize=14)
    plt.ylabel("Título da Patente", fontsize=14)
    plt.tight_layout()
    plt.show()


def pizza(contagem, titulo, legenda):
    """Participação percentual de cada categoria."""
    percentuais = 100 * contagem / contagem.sum()
    plt.figure(figsize=(10, 6))
    fatias, _ = plt.pie(contagem, startangle=140,
                        colors=sns.color_palette("viridis", len(contagem)))
    plt.legend(fatias, [f"{n} ({p:.1f}%)" for n, p in percentuais.items()],
               title=legenda, bbox_to_anchor=(1, 0.5), loc="center left")
    plt.title(titulo)
    plt.tight_layout()
    plt.show()


def finalizar_facetas(g, titulo, eixo_x, eixo_y):
    """Aplica título, eixos e espaçamento a um gráfico em painéis."""
    g.set_axis_labels(eixo_x, eixo_y)
    g.figure.suptitle(titulo, fontsize=16)
    g.tight_layout()
    g.figure.subplots_adjust(top=0.9)
    plt.show()


def facetas_tipo(dados, coluna, titulo, limite=None):
    """Tipos de patente (Kind) em um painel para cada valor da coluna."""
    contagem = dados.groupby([coluna, "Kind"]).size().reset_index(name="counts")
    if limite:
        contagem = contagem.nlargest(limite, "counts")
    ordem = sorted(dados["Kind"].dropna().unique())
    g = sns.FacetGrid(contagem, col=coluna, col_wrap=3, height=4, aspect=1.5, sharey=False)
    g.map_dataframe(sns.barplot, x="Kind", y="counts", order=ordem, color="steelblue")
    for ax in g.axes.flat:
        for grupo in ax.containers:
            ax.bar_label(grupo, fmt="%.0f", fontsize=8)
    finalizar_facetas(g, titulo, "Tipo de Patente", "Quantidade")


def serie_total(dados, coluna_ano, titulo, eixo_y):
    """Quantidade de patentes por ano."""
    contagem = dados[coluna_ano].dropna().astype(int).value_counts().sort_index()
    plt.figure(figsize=(12, 6))
    sns.lineplot(x=contagem.index, y=contagem.values, marker="o", color="b")
    plt.title(titulo)
    plt.xlabel("Ano")
    plt.ylabel(eixo_y)
    plt.grid(True)
    plt.tight_layout()
    plt.show()


def serie_por_grupo(dados, grupo, coluna_ano, ano_inicial, titulo, eixo_y):
    """Evolução anual por grupo: um gráfico único e outro em painéis."""
    anos = np.arange(ano_inicial, ANO_FINAL + 1)
    contagem = (pd.crosstab(dados[coluna_ano], dados[grupo])
                .reindex(anos, fill_value=0)
                .rename_axis("Ano").reset_index()
                .melt(id_vars="Ano", var_name=grupo, value_name="Contagem"))

    plt.figure(figsize=(12, 6))
    sns.lineplot(data=contagem, x="Ano", y="Contagem", hue=grupo, marker="o")
    plt.title(titulo)
    plt.ylabel(eixo_y)
    plt.grid(True)
    plt.tight_layout()
    plt.show()

    g = sns.FacetGrid(contagem, col=grupo, col_wrap=3, height=4, aspect=1.5, sharey=False)
    g.map_dataframe(sns.lineplot, x="Ano", y="Contagem", marker="o")
    for ax in g.axes.flat:
        for linha in ax.lines:
            for x, y in zip(linha.get_xdata(), linha.get_ydata()):
                ax.annotate(f"{y:.0f}", (x, y), ha="center", va="bottom", fontsize=8)
    finalizar_facetas(g, titulo, "Ano", eixo_y)


def mapa(jurisdicoes):
    """Mapa-múndi com a quantidade de patentes por país."""
    mundo = gpd.read_file(PASTA / "world-administrative-boundaries.shp")
    contagem = jurisdicoes.rename(index=ISO3).rename_axis("iso3").reset_index(name="counts")
    mundo = mundo.merge(contagem, on="iso3", how="left")
    mundo["counts"] = mundo["counts"].fillna(0)
    _, ax = plt.subplots(figsize=(30, 20))
    mundo.plot(column="counts", cmap="cividis", linewidth=0.8, ax=ax, edgecolor="k", legend=True)
    ax.set_title("Quantidade de Patentes por Jurisdição no Mundo", fontsize=30)
    ax.axis("off")
    plt.show()


# Texto -----------------------------------------------------------------------

def nuvem(textos, titulo):
    """Nuvem com as 50 palavras mais frequentes."""
    imagem = WordCloud(width=800, height=400, background_color="white",
                       max_words=50).generate(" ".join(textos))
    plt.figure(figsize=(10, 6))
    plt.imshow(imagem, interpolation="bilinear")
    plt.axis("off")
    plt.title(titulo)
    plt.show()


def montar_rede(textos):
    """Rede de palavras vizinhas, limitada às MAX_NOS mais conectadas."""
    ignorar = set(stopwords.words("english"))
    pares = Counter()
    for texto in textos:
        palavras = [p for p in word_tokenize(texto.lower())
                    if p.isalpha() and p not in ignorar]
        pares.update(zip(palavras, palavras[1:]))
    grafo = nx.DiGraph()
    grafo.add_weighted_edges_from((a, b, peso) for (a, b), peso in pares.items())
    principais = sorted(grafo.degree(), key=lambda no: no[1], reverse=True)[:MAX_NOS]
    return grafo.subgraph([no for no, _ in principais])


def rede_palavras(textos, titulo):
    """Desenha a rede de palavras vizinhas."""
    rede = montar_rede(textos)
    posicoes = nx.spring_layout(rede, k=1.5, scale=3.0, seed=42)
    plt.figure(figsize=(12, 10))
    nx.draw_networkx_nodes(rede, posicoes, node_color="skyblue", node_size=2000, alpha=0.8)
    nx.draw_networkx_edges(rede, posicoes, edge_color="gray", width=1.5, node_size=2000)
    nx.draw_networkx_labels(rede, posicoes, font_size=12, font_weight="bold")
    plt.title(f"{titulo} ({len(rede)} palavras mais conectadas)")
    plt.axis("off")
    plt.tight_layout()
    plt.show()


# Execução --------------------------------------------------------------------

def main():
    """Executa todas as análises, na ordem do relatório."""
    for pacote in ("stopwords", "punkt", "punkt_tab"):
        nltk.download(pacote, quiet=True)

    dados = carregar(PASTA / "datapatent_quantum_etapa2.txt")
    jurisdicoes = dados["Jurisdiction"].value_counts()
    tipos = dados["Document Type"].value_counts()
    requerentes = dados["Applicants"].value_counts().head(10)
    proprietarios = dados["Owners"].value_counts().head(10)

    barras(jurisdicoes, "Quantidade de Patentes por Jurisdição", "Jurisdição")
    barras(tipos, "Quantidade de Patentes por Tipo de Patente", "Tipo de Patente")
    barras(requerentes, "Quantidade de Patentes por Requerente (10 maiores)", "Requerente")
    barras(proprietarios, "Quantidade de Patentes por Proprietário (10 maiores)", "Proprietário")

    barras_horizontais(dados.nlargest(10, "Cites Patent Count"), "Cites Patent Count",
                       "Patentes Citadas pelo Projeto", "Contagem de Patentes Citadas pelo Projeto")
    citadas = dados.groupby("Title")["Cited by Patent Count"].sum().nlargest(10).reset_index()
    barras_horizontais(citadas, "Cited by Patent Count",
                       "Quantidade de Citações à Patente", "Contagem de Citações à Patente")

    pizza(jurisdicoes, "Distribuição de Patentes por Jurisdição", "Jurisdição")
    pizza(tipos, "Distribuição de Patentes por Tipo de Patente", "Tipo de Patente")
    pizza(requerentes, "Distribuição entre os 10 maiores Requerentes", "Requerente")
    pizza(proprietarios, "Distribuição entre os 10 maiores Proprietários", "Proprietário")

    facetas_tipo(dados, "Jurisdiction", "Quantidade de Tipos de Patente por Jurisdição")
    facetas_tipo(dados, "Owners", "Quantidade de Tipos de Patente por Proprietário", limite=12)
    facetas_tipo(dados, "Applicants", "Quantidade de Tipos de Patente por Requerente", limite=12)

    mapa(jurisdicoes)

    serie_total(dados, "Publication Year", "Publicação de Patentes ao Longo do Tempo",
                "Contagem de Patentes")
    serie_total(dados, "Application Year", "Pedidos de Patentes ao Longo do Tempo",
                "Contagem de Pedidos")
    serie_por_grupo(dados, "Jurisdiction", "Publication Year", 1996,
                    "Evolução da Publicação de Patentes por Jurisdição", "Contagem de Patentes")
    serie_por_grupo(dados, "Document Type", "Publication Year", 1996,
                    "Evolução da Publicação de Patentes por Tipo de Patente", "Contagem de Patentes")
    serie_por_grupo(dados, "Jurisdiction", "Application Year", 1995,
                    "Evolução dos Pedidos de Patentes por Jurisdição", "Contagem de Pedidos")

    titulos = dados["Title"].dropna().unique()
    resumos = dados["Abstract"].dropna().unique()
    nuvem(titulos, "Palavras mais frequentes nos títulos")
    nuvem(resumos, "Palavras mais frequentes nos resumos")
    rede_palavras(titulos, "Rede de palavras dos títulos")
    rede_palavras(resumos, "Rede de palavras dos resumos")


if __name__ == "__main__":
    main()
