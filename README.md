# PEMOB

Pipeline em R que harmoniza os dados municipais e metropolitanos da PEMOB
(Pesquisa Nacional de Mobilidade Urbana) de 2019 a 2026. Ele lê os arquivos
originais, monta os painéis harmonizados, gera o registro de perguntas, trata
as séries de tarifa e de infraestrutura cicloviária e prepara o rascunho para
o Dataverse. O [roteiro](ROADMAP.md) registra prioridades e situação atual.

O dashboard e a tabela do Observatório ficam no repositório
[onms-painel-mobilidade](https://github.com/inspercidades/onms-painel-mobilidade),
que baixa os arquivos publicados aqui.

## Onde encontrar

| O que você procura | Onde |
| --- | --- |
| Painel municipal, 2019–2026 | [pemob_harmonizada_2026.csv](data/harmonized/pemob_harmonizada_2026.csv) |
| Painel metropolitano, 2019–2026 | [pemob_metro_harmonizada_2026.csv](data/harmonized/pemob_metro_harmonizada_2026.csv) |
| Dicionário consolidado dos dois questionários | [codebook.csv](https://github.com/inspercidades/data-pemob/releases/download/draft-2026-12-04/codebook.csv), no rascunho `draft-2026-12-04` |
| Rascunhos publicados para o Dataverse | [Releases](https://github.com/inspercidades/data-pemob/releases) |
| Registro de perguntas | [data/registry/](data/registry/) |
| Séries tratadas de tarifa e ciclovias | [pemob_target_treated.csv](data/treated/pemob_target_treated.csv) |

O [guia dos dados](data/README.md) descreve cada pasta de `data/`.

## Uso

```sh
Rscript -e 'renv::restore()'               # instala as versões de renv.lock
Rscript tests/test-pemob.R                 # testes
Rscript R/build_pemob.R                    # painéis 2019–2026 e séries tratadas
Rscript R/build_pemob_question_registry.R  # registro de perguntas
Rscript R/pemob_dataverse.R                # rascunho em data/dataverse_draft/
```

Rode os comandos na raiz do projeto e nessa ordem, porque cada etapa lê as
saídas da anterior. Arquivos com acento no nome exigem locale UTF-8, como
`LANG=en_US.UTF-8`.

`R/build_pemob.R` roda `R/pemob.R` e `R/pemob_metropolitana.R`, que gravam os
históricos de 2019 a 2024. Depois, `R/pemob_2025.R` e `R/pemob_2026.R`
acrescentam as edições seguintes, e `R/pemob_treatment.R` aplica o ledger de
revisão e preenche lacunas de uma edição. Os painéis têm uma linha por local e
edição e a coluna `participated`. Os sufixos `2024` e `2025` identificam
etapas intermediárias do build.

`R/pemob_dataverse.R` grava os arquivos longos, a participação, o codebook, o
ledger de tratamentos e um manifest com commit, situação do worktree e
checksums. A pasta `data/dataverse_draft/` fica fora do Git.

## Publicar um rascunho

Cada rascunho vira uma pre-release no GitHub. Antes de publicar, faça o
commit e o push do código, rode o pipeline completo e confira que o manifest
registra o `HEAD` atual e `working_tree_dirty = FALSE`.

```sh
tag="draft-$(date +%F)-$(git rev-parse --short HEAD)"
gh release create "$tag" --prerelease \
  --target "$(git rev-parse HEAD)" \
  --title "Dataverse $tag" \
  --notes "Rascunho gerado no commit $(git rev-parse --short HEAD)." \
  data/dataverse_draft/{municipal_long,metropolitan_long,participation,codebook,treatment_ledger,manifest}.csv \
  data/harmonized/pemob_harmonizada_2026.csv \
  data/harmonized/pemob_metro_harmonizada_2026.csv \
  data/treated/pemob_target_treated.csv \
  data/registry/pemob_questions.csv \
  data/dictionaries/dict_portal_pemob.csv
```

A tag leva o commit, então dois rascunhos no mesmo dia não colidem. O
`onms-painel-mobilidade` baixa esses arquivos da release e confere cada um com
um MD5 fixado. Depois de publicar, atualize a tag e os MD5 em
`scripts/import_pemob.R` daquele repositório e o link do codebook neste
README.

## Estrutura

- `R/`: pipeline. `build_pemob.R`, `build_pemob_question_registry.R` e
  `pemob_dataverse.R` são os pontos de entrada.
- `R/check_pemob_baseline.R`: compara o histórico reconstruído com a planilha
  harmonizada de 2024.
- `R/pemob_review.R`: lista candidatos a revisão de tarifas e ciclovias.
- `data-raw/`: arquivos originais da PEMOB, mapa de códigos das perguntas,
  tabelas de correção e snapshots de rótulos do site antigo.
- `data/`: saídas do pipeline.
- `docs/internal/`: notas sobre as edições de 2025 e 2026 e o ledger de
  revisão lido por `R/pemob_treatment.R`.
- `tests/`: testes; `tests/test-pemob.R` roda todos.
