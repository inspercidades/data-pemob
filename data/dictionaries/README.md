# Dicionários PEMOB

O [dicionário consolidado](../dataverse_draft/codebook.csv) reúne os dois
questionários por edição e código. Ele é gerado por `R/pemob_dataverse.R` e
permanece no pacote de exportação, junto ao manifest que valida seus arquivos.

- `dicionario_variaveis_pemob_*.csv`: dicionários municipais por edição.
- `dicionario_variaveis_pemob_metro_*.csv`: dicionários metropolitanos por edição.
- `dict_portal_pemob.csv`, `dict_tabela_pemob.csv` e `pemob_category.json`:
  metadados antigos do portal; não substituem o dicionário consolidado.

Os dicionários por edição são gerados por `R/build_pemob.R`.
Os metadados revisados ficam no [registro de perguntas](../registry/pemob_questions.csv).
