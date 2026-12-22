"""O que está associado ao Brasil ser doador (1) ou receptor (0) em um acordo de energia?

Regressão logística com o tipo de matriz, a localização do parceiro e o governo Lula.
"""
import sys
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import statsmodels.api as sm
from scipy.stats import chi2
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import recall_score, roc_auc_score, roc_curve
from sklearn.model_selection import RepeatedStratifiedKFold, cross_val_score

sys.path.append(str(Path(__file__).resolve().parents[1] / "comum"))
from dados_energia import carregar  # noqa: E402


def preparar(dados):
    """Separa as variáveis explicativas (x) e a resposta (y).

    Referências: matriz híbrida, Norte Global e outros presidentes. Se uma categoria é
    retirada na seleção, ela passa a compor a referência.
    """
    dados = dados[dados["Papel do Brasil"].isin(["Doador", "Receptor"])
                  & dados["Localização"].isin(["Sul Global", "Norte Global"])]
    x = pd.DataFrame({
        "Matriz renovável": dados["Tipo de Matriz"] == "Renovável",
        "Matriz não renovável": dados["Tipo de Matriz"] == "Não Renovável",
        "Matriz não especificada": dados["Tipo de Matriz"] == "Não Especificado",
        "Parceiro do Sul Global": dados["Localização"] == "Sul Global",
        "Governo Lula": dados["Presidente"] == "Lula",
    }).astype(int)
    return x, (dados["Papel do Brasil"] == "Doador").astype(int)


def selecionar_variaveis(x, y, limite=0.05):
    """Retira, uma a uma, a variável com maior p-valor até todas ficarem abaixo do limite."""
    x = x.copy()
    while True:
        modelo = sm.Logit(y, sm.add_constant(x)).fit(disp=False)
        p = modelo.pvalues.drop("const")
        if p.max() <= limite:
            return modelo, x
        x = x.drop(columns=p.idxmax())


def hosmer_lemeshow(y, prob):
    """Teste de Hosmer-Lemeshow. Devolve a estatística, os graus de liberdade e o p-valor.

    H0: as probabilidades previstas são compatíveis com as frequências observadas.
    Com probabilidades repetidas, formam-se menos de 10 grupos; os graus de liberdade
    consideram apenas os grupos com observações.
    """
    grupos = pd.qcut(prob, 10, duplicates="drop")
    t = pd.DataFrame({"y": y, "p": prob}).groupby(grupos, observed=True).agg(
        n=("y", "size"), obs=("y", "sum"), esp=("p", "sum"))
    estatistica = ((t["obs"] - t["esp"]) ** 2 / (t["esp"] * (1 - t["esp"] / t["n"]))).sum()
    gl = len(t) - 2
    return estatistica, gl, chi2.sf(estatistica, gl)


def grafico_razoes_de_chance(modelo):
    """Razões de chance com intervalo de confiança de 95%."""
    tabela = np.exp(modelo.conf_int().assign(rc=modelo.params)).drop("const").sort_values("rc")
    plt.figure(figsize=(9, 4))
    plt.errorbar(tabela["rc"], tabela.index, fmt="o", color="black", ecolor="gray", capsize=5,
                 xerr=[tabela["rc"] - tabela[0], tabela[1] - tabela["rc"]])
    plt.axvline(1, color="red", linestyle="--")
    plt.xscale("log")
    plt.xlabel("Razão de chance (escala logarítmica, IC 95%)")
    plt.title("Chance de o Brasil ser doador")
    plt.tight_layout()
    plt.show()


def grafico_roc(y, prob, auc):
    """Curva ROC do modelo."""
    fpr, tpr, _ = roc_curve(y, prob)
    plt.figure(figsize=(6, 6))
    plt.plot(fpr, tpr, marker="o")
    plt.plot([0, 1], [0, 1], color="gray", linestyle="--")
    plt.xlabel("1 - Especificidade")
    plt.ylabel("Sensibilidade")
    plt.title(f"Curva ROC (AUC = {auc:.3f})")
    plt.tight_layout()
    plt.show()


def main():
    x, y = preparar(carregar())
    completo = sm.Logit(y, sm.add_constant(x)).fit(disp=False)
    modelo, x_final = selecionar_variaveis(x, y)
    print(modelo.summary())
    print("\nRazões de chance:\n" + np.exp(modelo.params).round(2).to_string())
    print(f"\nAIC: {completo.aic:.2f} (completo) | {modelo.aic:.2f} (final)")
    print(f"BIC: {completo.bic:.2f} (completo) | {modelo.bic:.2f} (final)")

    # Qualidade do ajuste
    prob = pd.Series(modelo.predict(), index=y.index)
    hl, gl, p = hosmer_lemeshow(y, prob)
    print(f"Hosmer-Lemeshow: {hl:.3f} (gl = {gl}, p = {p:.3f})")

    # Capacidade de discriminação
    auc = roc_auc_score(y, prob)
    # O AUC acima usa os mesmos dados do ajuste; a validação cruzada mede o desempenho
    # em acordos que o modelo não viu.
    cv = cross_val_score(LogisticRegression(C=np.inf, max_iter=1000), x_final, y, scoring="roc_auc",
                         cv=RepeatedStratifiedKFold(n_splits=5, n_repeats=20, random_state=42))
    print(f"AUC: {auc:.3f} | validação cruzada: {cv.mean():.3f} (dp {cv.std():.3f})")

    fpr, tpr, cortes = roc_curve(y, prob)
    corte = cortes[np.argmax(tpr - fpr)]  # índice de Youden
    previsto = (prob >= corte).astype(int)
    print(f"Corte de Youden: {corte:.3f} | sensibilidade: {recall_score(y, previsto):.3f} | "
          f"especificidade: {recall_score(y, previsto, pos_label=0):.3f}")

    grafico_razoes_de_chance(modelo)
    grafico_roc(y, prob, auc)


if __name__ == "__main__":
    main()
