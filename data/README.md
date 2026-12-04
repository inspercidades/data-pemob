# Dados PEMOB

As bases atuais estão em [harmonized/](harmonized/). Cada arquivo com sufixo
`2026` reúne o histórico de 2019 a 2026, com uma linha por local e edição.
A coluna `participated` indica participação na pesquisa.

| Pasta | Conteúdo |
| --- | --- |
| [harmonized/](harmonized/) | Bases municipais e metropolitanas; versões até 2024, 2025 e 2026 |
| [dictionaries/](dictionaries/README.md) | Dicionários por edição e metadados antigos do portal |
| [registry/](registry/) | Perguntas, elegibilidade e evidências de revisão |
| [treated/](treated/) | Séries tratadas de tarifa e infraestrutura cicloviária |
| [diagnostics/](diagnostics/) | Respostas incompletas, contagens do tratamento e validações |
| [portal/v1/](portal/v1/) | Rótulos e árvore de categorias do portal v1, lidos pelo registro de perguntas |
| `dataverse_draft/` | Rascunho local para o Dataverse; fora do Git |

Execute `Rscript R/build_pemob.R` para reconstruir as bases harmonizadas e as
séries tratadas. Em seguida, `Rscript R/build_pemob_question_registry.R`
atualiza o registro de perguntas e `Rscript R/pemob_dataverse.R` grava o
rascunho em `dataverse_draft/`. Os rascunhos publicados, com o dicionário
consolidado (`codebook.csv`), ficam nas
[releases do repositório](https://github.com/inspercidades/data-pemob/releases).
