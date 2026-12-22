# Classificação de acordos internacionais com BERT

O repositório oficial de atos internacionais do Brasil (Concórdia) não permite buscar por tema. Este projeto, meu TCC no MBA em Data Science e Analytics da USP/ESALQ (2025), classifica 1.074 acordos assinados entre 2011 e 2023 em sete temas.

## Abordagem

1. **Dicionário de palavras:** separa os acordos que citam termos de cada tema. É rápido, mas gera falsos positivos: "defesa civil", por exemplo, entra no tema defesa.
2. **BERTimbau:** para cada tema, 20% dos acordos foram rotulados à mão e usados para ajustar um modelo de linguagem em português, aplicado ao restante.
3. **Conferência manual:** uma nova amostra de 20% das previsões foi rotulada para medir o desempenho fora do treino.

## Resultados na conferência manual

| Tema | Precisão | Recall | F1 | Acurácia |
|---|---|---|---|---|
| Defesa | 86% | 86% | 86% | 93% |
| Agricultura | 77% | 89% | 83% | 73% |
| Ciência | 84% | 78% | 81% | 81% |
| Energia | 67% | 100% | 80% | 70% |
| Cultura | 67% | 77% | 72% | 70% |
| Educação | 87% | 59% | 70% | 72% |
| Meio ambiente | 43% | 29% | 35% | 59% |

O corpus de cada tema encolheu entre 16% (agricultura) e 69% (defesa) em relação ao dicionário, com a retirada de falsos positivos.

## Limitações

- As amostras rotuladas são pequenas (25 a 99 acordos por tema), e houve sinais de sobreajuste.
- O modelo de meio ambiente não teve desempenho suficiente para uso.
- O BERT lê apenas os primeiros 512 tokens, o que corta os acordos longos.

## Como executar

Coloque um `.txt` por acordo em uma pasta e defina `DIR_ACORDOS` com o caminho dela. Rode os comandos nesta pasta.

```
pip install -r requirements.txt
Rscript 01_dicionario.R
python 02_classificador_bert.py amostrar energia
python 02_classificador_bert.py treinar energia
python 02_classificador_bert.py avaliar energia
python 02_classificador_bert.py consolidar
```

Depois de `amostrar` e de `treinar`, preencha a coluna `label` da planilha indicada. É preciso Python 3.10 a 3.12. Uma GPU acelera bastante o treino.
