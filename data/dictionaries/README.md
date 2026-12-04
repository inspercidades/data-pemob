# Dicionários PEMOB

O dicionário consolidado (`codebook.csv`) reúne os dois questionários por
edição e código. `R/pemob_dataverse.R` o gera junto com o rascunho para o
Dataverse, e cada rascunho publicado o inclui como asset da
[release](https://github.com/inspercidades/data-pemob/releases).

- `dicionario_variaveis_pemob_*.csv`: dicionários municipais por edição.
- `dicionario_variaveis_pemob_metro_*.csv`: dicionários metropolitanos por edição.
- `dict_portal_pemob.csv`: metadados antigos do portal, lidos pelo registro
  de perguntas. Não substitui o dicionário consolidado.

Os dicionários por edição são gerados por `R/build_pemob.R`.
Os metadados revisados ficam no [registro de perguntas](../registry/pemob_questions.csv).
