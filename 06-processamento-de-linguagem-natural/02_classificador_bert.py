"""Etapa 2: confirma o tema de cada acordo com um classificador BERTimbau.

O dicionário da etapa 1 traz muitos falsos positivos (por exemplo, "defesa civil"
no tema defesa). Para cada tema, um modelo é ajustado com 20% dos acordos rotulados
à mão e depois aplicado ao restante.

    python 02_classificador_bert.py amostrar energia    # gera a planilha para rotular
    python 02_classificador_bert.py treinar energia     # treina, testa e prevê o restante
    python 02_classificador_bert.py avaliar energia     # compara com a segunda rotulação
    python 02_classificador_bert.py consolidar          # une os temas em uma tabela

Rótulos: 1 = o acordo trata do tema; 0 = não trata.
"""
import argparse
import os
from pathlib import Path

import pandas as pd
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.model_selection import train_test_split

DIR_ACORDOS = Path(os.environ.get("DIR_ACORDOS", "dados/acordos"))
MODELO = os.environ.get("MODELO", "neuralmind/bert-base-portuguese-cased")
TEMAS = ["agricultura", "ciencia", "cultura", "defesa", "educacao", "energia", "meio_ambiente"]

SEMENTE = 123
FRACAO_AMOSTRA = 0.2
MAX_TOKENS = 512  # limite do BERT: só o começo dos acordos longos é lido

AMOSTRA = "sample_docs.xlsx"            # primeira rotulação: treino e teste
VALIDACAO = "sample_predicted.xlsx"     # segunda rotulação: conferência das previsões
PREVISOES = "remaining_docs.xlsx"


def pasta(tema):
    """Pasta com os acordos de um tema."""
    return DIR_ACORDOS / f"Cluster_{tema}"


def ler_acordos(tema):
    """Tabela com o nome do arquivo e o texto de cada acordo do tema."""
    arquivos = sorted(pasta(tema).glob("*.txt"))
    if not arquivos:
        raise SystemExit(f"Nenhum acordo em {pasta(tema)}. Rode antes 01_dicionario.R")
    return pd.DataFrame({
        "file": [a.name for a in arquivos],
        "text": [a.read_text(encoding="utf-8").replace("\n", " ") for a in arquivos],
    })


def salvar_para_rotular(dados, caminho):
    """Grava a planilha com a coluna label vazia, sem nunca apagar rótulos já feitos."""
    if caminho.exists():
        print(f"{caminho.name} já existe e foi mantido.")
        return
    dados[["file"]].assign(label=None).to_excel(caminho, index=False)
    print(f"Preencha a coluna label em {caminho}")


def ler_rotulos(caminho):
    """Lê uma planilha rotulada à mão e confere se está completa."""
    if not caminho.exists():
        raise SystemExit(f"{caminho} não encontrado.")
    rotulos = pd.read_excel(caminho, dtype={"file": str})
    if "label" not in rotulos or rotulos["label"].isna().any():
        raise SystemExit(f"Há acordos sem rótulo em {caminho.name}.")
    return rotulos[["file", "label"]].astype({"label": int})


def mostrar_metricas(observado, previsto):
    """Precisão, recall, F1, acurácia e matriz de confusão."""
    print(classification_report(observado, previsto, labels=[0, 1],
                                target_names=["Outro tema", "Do tema"], zero_division=0))
    print(pd.DataFrame(confusion_matrix(observado, previsto, labels=[0, 1]),
                       index=["real 0", "real 1"], columns=["previsto 0", "previsto 1"]))


def amostrar(tema):
    """Sorteia os acordos da primeira rotulação."""
    amostra = ler_acordos(tema).sample(frac=FRACAO_AMOSTRA, random_state=SEMENTE)
    salvar_para_rotular(amostra, pasta(tema) / AMOSTRA)


def treinar(tema):
    """Ajusta o modelo, avalia no conjunto de teste e prevê os acordos restantes."""
    # Importados aqui porque as outras etapas não precisam do TensorFlow
    os.environ["TF_USE_LEGACY_KERAS"] = "1"
    import tensorflow as tf
    from transformers import AutoTokenizer, TFAutoModelForSequenceClassification

    tf.keras.utils.set_random_seed(SEMENTE)
    acordos = ler_acordos(tema)
    rotulados = acordos.merge(ler_rotulos(pasta(tema) / AMOSTRA), on="file")
    treino, teste = train_test_split(rotulados, test_size=0.2, random_state=SEMENTE,
                                     stratify=rotulados["label"])

    tokenizador = AutoTokenizer.from_pretrained(MODELO)
    modelo = TFAutoModelForSequenceClassification.from_pretrained(MODELO, num_labels=2)

    def tokenizar(textos):
        return dict(tokenizador(list(textos), padding="max_length", truncation=True,
                                max_length=MAX_TOKENS, return_tensors="tf"))

    def prever(textos):
        return modelo.predict(tokenizar(textos), batch_size=8).logits.argmax(axis=-1)

    modelo.compile(
        optimizer=tf.keras.optimizers.Adam(5e-5),
        loss=tf.keras.losses.SparseCategoricalCrossentropy(from_logits=True),
        metrics=["accuracy"],
    )
    modelo.fit(
        tokenizar(treino["text"]), treino["label"].to_numpy(),
        epochs=10, batch_size=8, validation_split=0.2,
        callbacks=[
            tf.keras.callbacks.EarlyStopping(monitor="val_loss", patience=3,
                                             restore_best_weights=True),
            tf.keras.callbacks.ReduceLROnPlateau(monitor="val_loss", factor=0.2, patience=2),
        ],
    )

    print(f"\nConjunto de teste ({len(teste)} acordos)")
    mostrar_metricas(teste["label"], prever(teste["text"]))

    restante = acordos[~acordos["file"].isin(rotulados["file"])].copy()
    restante["predicted_label"] = prever(restante["text"])
    restante[["file", "predicted_label"]].to_excel(pasta(tema) / PREVISOES, index=False)
    salvar_para_rotular(restante.sample(frac=FRACAO_AMOSTRA, random_state=SEMENTE),
                        pasta(tema) / VALIDACAO)


def ler_previsoes(tema):
    """Previsões do modelo para os acordos não rotulados."""
    previsoes = pd.read_excel(pasta(tema) / PREVISOES, dtype={"file": str})
    return previsoes[["file", "predicted_label"]]


def avaliar(tema):
    """Compara as previsões com a segunda rotulação manual."""
    comparacao = ler_previsoes(tema).merge(ler_rotulos(pasta(tema) / VALIDACAO), on="file")
    print(f"Previsões conferidas à mão ({len(comparacao)} acordos)")
    mostrar_metricas(comparacao["label"], comparacao["predicted_label"])


def acordos_do_tema(tema):
    """Acordos do tema. O rótulo manual, quando existe, prevalece sobre a previsão."""
    manuais = pd.concat([ler_rotulos(pasta(tema) / AMOSTRA),
                         ler_rotulos(pasta(tema) / VALIDACAO)]).set_index("file")["label"]
    previstos = ler_previsoes(tema).set_index("file")["predicted_label"]
    final = manuais.combine_first(previstos)
    return set(final[final == 1].index)


def consolidar():
    """Une os temas em uma tabela com uma linha por acordo."""
    arquivos = sorted(a.name for a in DIR_ACORDOS.glob("*.txt"))
    tabela = pd.DataFrame({t: pd.Series(arquivos).isin(acordos_do_tema(t)) for t in TEMAS})
    tabela.insert(0, "file", arquivos)
    tabela["outros"] = ~tabela[TEMAS].any(axis=1)
    print(tabela.drop(columns="file").sum().sort_values(ascending=False).to_string())
    tabela.to_excel(DIR_ACORDOS / "temas_modelo.xlsx", index=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("etapa", choices=["amostrar", "treinar", "avaliar", "consolidar"])
    parser.add_argument("tema", nargs="?", choices=TEMAS)
    args = parser.parse_args()
    if args.etapa == "consolidar":
        consolidar()
    elif args.tema is None:
        parser.error("informe o tema")
    else:
        {"amostrar": amostrar, "treinar": treinar, "avaliar": avaliar}[args.etapa](args.tema)


if __name__ == "__main__":
    main()
