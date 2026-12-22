# Modelagem estatística

**Pergunta:** o que está associado ao Brasil atuar como doador ou como receptor de cooperação em energia? A base tem 447 acordos assinados entre 1990 e 2022 e faz parte da minha pesquisa de doutorado em Ciência Política (UFPE).

| Arquivo | Métodos |
|---|---|
| `associacao_correspondencia.py` | Qui-quadrado, resíduos padronizados ajustados e análise de correspondência múltipla |
| `regressao_logistica.py` | Seleção de variáveis, razões de chance, Hosmer-Lemeshow, curva ROC, corte de Youden e validação cruzada |

**Cuidados na análise**

- O papel do Brasil não está especificado em 281 acordos, que ficam fora dos testes. As conclusões valem para os acordos em que ele é explícito.
- O script informa a proporção de frequências esperadas abaixo de 5, que limita a confiança no qui-quadrado.
- O desempenho do modelo é medido também por validação cruzada, e não só nos dados do ajuste.

A base e os resultados serão divulgados com a tese.
