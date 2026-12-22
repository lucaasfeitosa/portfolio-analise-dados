# Tratamento de dados

`preparar_comercio_exterior.R` une 22 arquivos anuais do Comex Stat (exportação e importação, de 2015 a 2025) às tabelas de município, produto e país.

- Padroniza os códigos de produto, que têm zero à esquerda em uma base e não em outra.
- Lida com arquivos em codificações diferentes.
- Avisa quais anos estão faltando e segue com os disponíveis.
- Gera uma base única, usada pelas análises e pelo dashboard.
