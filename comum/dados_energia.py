"""Leitura da base de acordos internacionais de energia assinados pelo Brasil (1990-2022).

A variável de ambiente BASE_ACORDOS indica o caminho da planilha.
"""
import os
from pathlib import Path

import pandas as pd

ARQUIVO = Path(os.environ.get("BASE_ACORDOS", "dados/acordos_energia.xlsx"))

SIGLAS = {
    "Agência Internacional de Energia Atômica": "AIEA",
    "Organização Meteorológica Mundial": "OMM",
    "Instituto Interamericano de Cooperação para a Agricultura": "IICA",
}

# Início de cada mandato
MANDATOS = {
    "Collor": "1990-03-15", "Itamar": "1992-10-03", "FHC": "1995-01-01",
    "Lula": "2003-01-01", "Dilma": "2011-01-01", "Temer": "2016-05-13",
    "Bolsonaro": "2019-01-01",
}
FIM = "2023-01-01"

COLUNAS = ["Data", "Parceiro", "Tipo de Matriz", "Papel do Brasil", "Localização"]


def carregar(caminho=ARQUIVO):
    """Lê a base e acrescenta o presidente em exercício na data de assinatura.

    Mantém apenas os acordos em que o papel do Brasil (doador, receptor ou ambos)
    está especificado.
    """
    dados = pd.read_excel(caminho, usecols=COLUNAS).dropna()
    dados["Parceiro"] = dados["Parceiro"].replace(SIGLAS)
    limites = pd.to_datetime([*MANDATOS.values(), FIM])
    dados["Presidente"] = pd.cut(dados["Data"], bins=limites, right=False,
                                 labels=list(MANDATOS)).astype(str)
    return dados[dados["Papel do Brasil"] != "Não Especificado"].reset_index(drop=True)
