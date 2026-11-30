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
| [diagnostics/](diagnostics/) | Respostas incompletas, candidatos a revisão e validações |
| [dataverse_draft/](dataverse_draft/) | Dados longos, participação, dicionário consolidado e manifest |
| [portal/](portal/) | Saídas antigas do portal |

O [dicionário consolidado](dataverse_draft/codebook.csv) descreve as perguntas
por questionário, edição e código. Ele integra o pacote de exportação e seu
manifest; mantenha os arquivos desse pacote juntos.

Execute `Rscript R/build_pemob.R` para reconstruir as bases harmonizadas e as
séries tratadas. Execute `Rscript R/pemob_dataverse.R` em seguida para atualizar
os dados longos e o dicionário consolidado. Esses arquivos são rascunhos locais
para revisão antes da publicação.

A [planilha de seleção de variáveis](../review/dashboard/pemob_indicator_review.xlsx)
e seus scripts ficam em [review/dashboard/](../review/dashboard/README.md).
