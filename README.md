# PEMOB

Pipeline em R que harmoniza os dados municipais e metropolitanos da PEMOB
(Pesquisa Nacional de Mobilidade Urbana) de 2019 a 2026. O
[roteiro](ROADMAP.md) registra prioridades, decisões e situação atual.

## Onde encontrar

| O que você procura | Arquivo ou pasta |
| --- | --- |
| Dados harmonizados municipais, 2019–2026 | [pemob_harmonizada_2026.csv](data/harmonized/pemob_harmonizada_2026.csv) |
| Dados harmonizados metropolitanos, 2019–2026 | [pemob_metro_harmonizada_2026.csv](data/harmonized/pemob_metro_harmonizada_2026.csv) |
| Dicionário consolidado dos dois questionários | [codebook.csv](data/dataverse_draft/codebook.csv) |
| Dicionários por edição e metadados antigos do portal | [data/dictionaries/](data/dictionaries/README.md) |
| Planilha para selecionar variáveis da tabela e do dashboard | [pemob_indicator_review.xlsx](review/dashboard/pemob_indicator_review.xlsx) |
| Script que prepara as tabelas de revisão | [build_indicator_review.R](review/dashboard/build_indicator_review.R) |
| Script que gera e formata o Excel | [format_indicator_review.py](review/dashboard/format_indicator_review.py) |

Os CSVs com sufixo `2026` contêm todo o histórico harmonizado até essa edição.
Os sufixos `2024` e `2025` identificam etapas anteriores do build.
O [guia dos dados](data/README.md) distingue respostas harmonizadas,
séries tratadas e arquivos de exportação.

### Revisar variáveis para o dashboard

Abra a planilha e preencha `Tabela?`, `Dashboard?` e `Notas` nas abas municipal
e metropolitana. Para regenerar o Excel, execute na raiz do projeto:

```sh
Rscript review/dashboard/build_indicator_review.R
python3 review/dashboard/format_indicator_review.py
```

As decisões existentes são preservadas por questionário e código de pergunta.
O [guia da revisão](review/dashboard/README.md) descreve os insumos e as verificações.
O [breve relato interno de 2025 e 2026](docs/internal/pemob-2025-2026-brief.md)
descreve as fontes e as adaptações da harmonização.

## Uso

```sh
Rscript -e 'renv::restore()'  # instala as versões fixadas em renv.lock
Rscript tests/test-pemob.R    # testes
Rscript R/build_pemob.R       # reconstrói 2019–2026 a partir dos arquivos originais
Rscript R/build_pemob_question_registry.R  # atualiza o registro de perguntas
Rscript R/pemob_dataverse.R   # prepara os arquivos locais para o Dataverse
Rscript R/build_pemob_portal.R  # exporta 2025 e 2026 para o portal
```

`R/build_pemob.R` roda `R/pemob.R` e `R/pemob_metropolitana.R`, que gravam os
históricos de 2019 a 2024 em `data/harmonized/`. Em seguida, `R/pemob_2025.R` e
`R/pemob_2026.R` acrescentam as edições seguintes. As saídas mais recentes são
`data/harmonized/pemob_harmonizada_2026.csv` e
`data/harmonized/pemob_metro_harmonizada_2026.csv`, com uma linha por local e edição e a
coluna `participated`. Por fim, `R/pemob_treatment.R` trata as séries de tarifa e
de infraestrutura cicloviária.

Os arquivos originais de 2026 vêm da [página do Ministério das Cidades](https://www.gov.br/cidades/pt-br/assuntos/mobilidade-urbana/pesquisa-nacional-de-mobilidade-urbana-pemob-2026).
O pipeline preserva as respostas anteriores e acrescenta 96 municípios e 37
regiões respondentes em 2026. Nove respostas de infraestrutura cicloviária
entraram no ledger como `pending`; exigem revisão antes de servir como pontos
de apoio para tratamento. A revisão de tipos e unidades de seis perguntas foi estendida a 2026 após
comparação com os questionários de 2025. Os demais metadados continuam vazios
onde ainda não houve revisão específica.

`R/pemob_dataverse.R` grava os arquivos longos municipais e metropolitanos,
participação, codebook, ledger de tratamentos e manifest em
`data/dataverse_draft/`. O manifest registra o commit, a situação do worktree
e os checksums. O arquivo é um rascunho local; a publicação no Dataverse
depende de revisão. `value_type` e `unit` ficam vazios até o registro de
perguntas ter metadados revisados. `parsed_unit` guarda apenas a unidade
escrita na resposta. `missing_code = blank` identifica uma célula vazia;
`value_raw` mantém o texto literal `NA` quando ele aparece na fonte. As linhas
interpoladas de edições sem participação têm `participated = FALSE` e
`value_raw` vazio.
O exportador só substitui um diretório existente quando encontra o marcador
do rascunho, os arquivos esperados e checksums válidos no manifest. Ele
recusa diretórios do projeto e dos insumos.

Em 2019, cada opção das perguntas de múltipla escolha vinha numa coluna própria.
O pipeline junta as opções marcadas com "Sim" numa única resposta. Quando outra
opção da mesma pergunta traz um código de ausência, como "NR", a resposta fica
listada em `data/diagnostics/pemob_range_incomplete.csv` e
`data/diagnostics/pemob_metro_range_incomplete.csv`, com as opções sem resposta.

## Estrutura

- `R/pemob.R`, `R/pemob_metropolitana.R`: leitura das edições, compatibilização
  dos códigos de perguntas e junção dos municípios e regiões.
- `R/build_pemob.R`: ponto de entrada do pipeline.
- `R/pemob_2025.R`: leitura dos CSVs de 2025 e junção ao histórico.
- `R/pemob_2026.R`: leitura dos XLSX de 2026 e junção ao histórico.
- `R/pemob_helpers.R`, `R/pemob_series.R`: leitura das respostas, missing
  reasons, parsing de valores e camada de revisão.
- `R/pemob_review.R`: candidatos a revisão de tarifas e infraestrutura
  cicloviária.
- `R/pemob_treatment.R`: aplica as decisões de revisão e preenche lacunas de
  uma edição nas tarifas e na infraestrutura cicloviária. Grava
  `data/treated/pemob_target_treated.csv`, com status para cada célula, a contagem
  por status e o erro da validação por mascaramento.
- `R/pemob_dataverse.R`: prepara os arquivos locais da Fase 4 a partir do
  rebuild e do tratamento.
- `R/pemob_portal_export.R` e `R/build_pemob_portal.R`: exportam as edições
  2025 e 2026 para `data/portal/v1/pemob_AAAA.json` (dashboard) e
  `data/portal/v1/site/pemob-AAAA.ts` (formato que o site importa). Usam os
  rótulos e as regras de escala congelados com a exportação de 2019 a 2024.
- `R/pemob_final.R`, `R/pemob_portal.R`, `R/pemob_portal_final.R`,
  `R/pemob_data_portal.R`: cálculos e exportações antigas do portal. Dependem
  de arquivos que não estão no repositório.
- `data-raw/`: arquivos originais da PEMOB.
- `tabelas/`: mapa de códigos das perguntas e planilha harmonizada de 2024.
- `data/harmonized/`: bases harmonizadas municipais e metropolitanas.
- `data/dictionaries/`: dicionários por edição e metadados antigos do portal.
- `data/registry/`: registro de perguntas e evidências de revisão.
- `data/treated/`: séries de tarifa e infraestrutura cicloviária tratadas.
- `data/diagnostics/`: lacunas, contagens, diferenças e validações.
- `data/dataverse_draft/`: pacote de exportação com dados longos, dicionário
  consolidado e manifest.
- `data/portal/`: saídas antigas do portal.
- `review/dashboard/`: planilha de seleção de variáveis, scripts e insumos.
- `docs/internal/`: revisões, logs e planos de trabalho.

O dashboard e a tabela do [Observatório](https://observatorio.insper.edu.br/projetos/dashboard)
leem arquivos `pemob-AAAA.ts` próprios no repositório `observatorio`. Os
arquivos de `data/portal/v1/site/` seguem esse formato; os JSON de
`data/portal/v1/` não são lidos pelo site.

## Notas

- Arquivos grandes ficam fora do controle de versão; ver `.gitignore`.
- O `renv` fixa os pacotes listados em `DESCRIPTION`, que cobrem o build e os
  testes. Os scripts antigos do portal usam pacotes fora dessa lista.
- Projeto RStudio: `simu_pemob.Rproj`.
