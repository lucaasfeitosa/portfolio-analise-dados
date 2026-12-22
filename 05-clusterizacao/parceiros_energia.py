"""Agrupa os parceiros pelo número de acordos em cada papel do Brasil."""
import sys
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd
import scipy.cluster.hierarchy as sch
import seaborn as sns
from sklearn.cluster import AgglomerativeClustering, KMeans
from sklearn.feature_selection import f_classif
from sklearn.metrics import silhouette_score

sys.path.append(str(Path(__file__).resolve().parents[1] / "comum"))
from dados_energia import carregar  # noqa: E402

# Escolhido pelo corte do dendrograma
N_CLUSTERS = 7


def contar_por_parceiro(dados):
    """Parceiros com mais de um acordo; uma coluna para cada papel do Brasil."""
    contagem = pd.crosstab(dados["Parceiro"], dados["Papel do Brasil"])
    return contagem[contagem.sum(axis=1) > 1]


def comparar_numero_de_clusters(contagem):
    """Gráficos do cotovelo e da silhueta média para diferentes números de clusters."""
    # Parceiros com contagens iguais são o mesmo ponto, o que limita o número de clusters
    valores = range(2, len(contagem.drop_duplicates()))
    modelos = [KMeans(k, n_init=10, random_state=100).fit(contagem) for k in valores]
    _, eixos = plt.subplots(1, 2, figsize=(14, 5))
    eixos[0].plot(valores, [m.inertia_ for m in modelos], marker="o")
    eixos[0].set(title="Método do cotovelo", xlabel="Número de clusters", ylabel="Inércia")
    eixos[1].plot(valores, [silhouette_score(contagem, m.labels_) for m in modelos], marker="o")
    eixos[1].set(title="Silhueta média", xlabel="Número de clusters", ylabel="Silhueta")
    plt.tight_layout()
    plt.show()


def dendrograma(contagem):
    """Agrupamento hierárquico dos parceiros."""
    plt.figure(figsize=(16, 8))
    sch.dendrogram(sch.linkage(contagem, method="complete"), labels=list(contagem.index))
    plt.title("Dendrograma (distância euclidiana, encadeamento completo)")
    plt.ylabel("Distância")
    plt.tight_layout()
    plt.show()


def grafico_clusters(contagem, grupos):
    """Parceiros conforme o número de acordos como doador e receptor."""
    plt.figure(figsize=(10, 8))
    sns.scatterplot(data=contagem, x="Doador", y="Receptor", hue=grupos, palette="muted", s=70)
    # Parceiros no mesmo ponto dividem um rótulo
    for (x, y), nomes in contagem.groupby(["Doador", "Receptor"]).groups.items():
        rotulo = ", ".join(nomes[:3]) + (f" e mais {len(nomes) - 3}" if len(nomes) > 3 else "")
        plt.annotate(rotulo, (x, y), xytext=(6, 4), textcoords="offset points", fontsize=8)
    plt.title("Parceiros por papel do Brasil nos acordos")
    plt.tight_layout()
    plt.show()


if __name__ == "__main__":
    parceiros = contar_por_parceiro(carregar())
    dendrograma(parceiros)
    comparar_numero_de_clusters(parceiros)

    grupos = AgglomerativeClustering(N_CLUSTERS, linkage="complete").fit_predict(parceiros)
    print(parceiros.assign(cluster=grupos).sort_values("cluster").to_string())
    print(f"\nSilhueta média: {silhouette_score(parceiros, grupos):.3f}")

    # Variáveis que mais separam os clusters
    f, p = f_classif(parceiros, grupos)
    print(pd.DataFrame({"F": f, "p-valor": p}, index=parceiros.columns).round(4))
    grafico_clusters(parceiros, grupos)
