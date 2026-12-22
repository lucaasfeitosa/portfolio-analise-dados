"""Associação entre tipo de matriz, papel do Brasil, presidente e localização do parceiro.

Testes qui-quadrado, resíduos padronizados ajustados e análise de correspondência múltipla.
"""
import sys
from itertools import combinations
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd
import prince
import seaborn as sns
import statsmodels.api as sm
from scipy.stats import chi2_contingency

sys.path.append(str(Path(__file__).resolve().parents[1] / "comum"))
from dados_energia import carregar  # noqa: E402

VARIAVEIS = ["Tipo de Matriz", "Papel do Brasil", "Presidente", "Localização"]


def testar_associacoes(dados):
    """Teste qui-quadrado para cada par de variáveis."""
    linhas = []
    for a, b in combinations(VARIAVEIS, 2):
        qui2, p, gl, esperadas = chi2_contingency(pd.crosstab(dados[a], dados[b]))
        linhas.append({
            "associação": f"{a} x {b}", "qui²": round(qui2, 2), "gl": gl, "p-valor": round(p, 4),
            # O teste perde confiabilidade quando muitas células esperam menos de 5 casos
            "% células < 5": round(100 * (esperadas < 5).mean()),
        })
    return pd.DataFrame(linhas)


def mapa_residuos(dados, a, b):
    """Resíduos acima de 1,96 indicam associação positiva entre as categorias (5%)."""
    residuos = sm.stats.Table(pd.crosstab(dados[a], dados[b])).standardized_resids
    plt.figure(figsize=(8, 5))
    sns.heatmap(residuos, annot=True, fmt=".2f", cmap="RdBu_r", center=0)
    plt.title(f"Resíduos padronizados ajustados: {a} x {b}")
    plt.tight_layout()
    plt.show()


def mapa_perceptual(dados):
    """Posição das categorias nas duas primeiras dimensões da correspondência múltipla."""
    mca = prince.MCA(n_components=2, random_state=42).fit(dados[VARIAVEIS])
    pontos = mca.column_coordinates(dados[VARIAVEIS])
    pontos.index = pontos.index.astype(str)
    variavel = [next(v for v in VARIAVEIS if nome.startswith(v)) for nome in pontos.index]
    inercia = mca.percentage_of_variance_

    plt.figure(figsize=(10, 8))
    sns.scatterplot(x=pontos[0], y=pontos[1], hue=variavel, s=90)
    for (nome, (x, y)), v in zip(pontos.iterrows(), variavel):
        plt.annotate(nome[len(v):].lstrip("_ "), (x, y), xytext=(5, 5),
                     textcoords="offset points", fontsize=9)
    plt.axhline(0, color="gray", linewidth=0.7)
    plt.axvline(0, color="gray", linewidth=0.7)
    plt.xlabel(f"Dimensão 1 ({inercia[0]:.1f}% da inércia)")
    plt.ylabel(f"Dimensão 2 ({inercia[1]:.1f}% da inércia)")
    plt.title("Análise de correspondência múltipla")
    plt.tight_layout()
    plt.show()


if __name__ == "__main__":
    acordos = carregar()
    print(testar_associacoes(acordos).to_string(index=False))
    for par in combinations(VARIAVEIS, 2):
        mapa_residuos(acordos, *par)
    mapa_perceptual(acordos)
