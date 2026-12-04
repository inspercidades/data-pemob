# Dicionários PEMOB

O dicionário consolidado (`codebook.csv`) reúne os dois questionários por
edição e código. `R/pemob_dataverse.R` o gera junto com o rascunho para o
Dataverse, e cada rascunho publicado o inclui como asset da
[release](https://github.com/inspercidades/data-pemob/releases).

- `dicionario_variaveis_pemob_*.csv`: dicionários municipais por edição.
- `dicionario_variaveis_pemob_metro_*.csv`: dicionários metropolitanos por edição.
- `dict_portal_pemob.csv`, `dict_tabela_pemob.csv` e `pemob_category.json`:
  metadados antigos do portal; não substituem o dicionário consolidado.
  O registro de perguntas lê `dict_portal_pemob.csv`.

Os dicionários por edição são gerados por `R/build_pemob.R`.
Os metadados revisados ficam no [registro de perguntas](../registry/pemob_questions.csv).
