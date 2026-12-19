# Voxel Life RP

Jogo de simulação de vida real no Roblox: profissões, dinheiro, propriedades, veículos e armas, tudo salvo. Cada servidor fixo é uma cidade, e cada mecânica é um módulo no estilo plugin, com comandos e permissões próprios.

- **Planejamento:** projeto [Voxel Life RP](https://linear.app/voxel-life/project/voxel-life-rp-5638df9b6782) no Linear (time VOX).
- **Contrato do projeto:** [Brief — Definições do projeto](https://linear.app/voxel-life/document/brief-definicoes-do-projeto-58f57a5cee72).

## Experiências e lugares

São duas experiências separadas, cada uma com os mesmos dois lugares. Como são experiências diferentes, os dados salvos (DataStores) de uma nunca aparecem na outra.

| Experiência | ID da experiência | Lobby (lugar inicial) | Cidade |
| --- | --- | --- | --- |
| Voxel Life RP [DEV] (privada) | 10789906154 | 106045728904385 | 108817727480495 |
| Voxel Life RP (oficial) | 10775558128 | 129629934376998 | 90574132654458 |

- **Lobby:** onde o jogador entra; mostra a lista de cidades (Geral, Experientes, VIP) e a fila. É o lugar inicial, e no Roblox o nome do lugar inicial é o nome da experiência. Por isso, no Roblox ele se chama "Voxel Life RP" (ou "Voxel Life RP [DEV]"), e "Lobby" é só como o chamamos aqui e no código.
- **Cidade:** o jogo em si. Cada servidor fixo é uma instância deste lugar.
- Por enquanto, o mesmo projeto do Rojo vale para os dois lugares. Quando o Lobby ganhar código próprio, cada lugar passa a carregar só o que precisa.

Nas duas experiências, em **Game Settings → Security**, fica ligado **Enable Studio Access to API Services** (para testar o salvamento no Studio). Pedidos HTTP ficam desligados até algum módulo precisar.

### Publicação

| Branch | Para onde vai | Quem publica |
| --- | --- | --- |
| `develop` | experiência DEV | Claude ou você, depois de cada história aprovada no playtest |
| `main` | experiência oficial | só com a sua aprovação explícita, a cada lançamento |

Passo a passo para publicar um lugar:

1. Faça checkout da branch certa (`develop` para a DEV, `main` para a oficial) e rode `rojo serve`.
2. No Studio, abra o lugar dessa experiência e conecte o Rojo (**Plugins → Rojo → Connect**).
3. Confira no Output se não há erros e faça um playtest rápido.
4. **File → Publish to Roblox**. Repita para o outro lugar da mesma experiência.

Nunca conecte o Rojo de uma branch de trabalho (`feature/*`) num lugar da experiência oficial.

## Ferramentas

Todas as versões ficam fixas no `rokit.toml`. Primeira vez numa máquina, na pasta do projeto:

```powershell
rokit install
selene generate-roblox-std   # cria o roblox.yml local que o Selene usa (fica fora do git)
```

| Ferramenta | Para quê |
| --- | --- |
| Rojo | sincroniza os arquivos daqui com o Studio |
| Wally | pacotes Luau (`wally install`) |
| Selene | encontra erros no código |
| StyLua | formata o código |
| luau-lsp | tipos e autocompletar no VS Code |

Extensões recomendadas do VS Code estão em `.vscode/extensions.json`.

## Dia a dia

```powershell
# 1. Atualizar o mapa de pastas do Rojo (sempre que criar ou renomear um módulo)
.\scripts\gerar-projeto.ps1

# 2. Ligar a sincronização e, no Studio, clicar em Plugins → Rojo → Connect
rojo serve

# 3. Antes de cada commit
stylua src
selene src
.\scripts\gerar-projeto.ps1 -Check
# e os testes no Studio (abaixo), todos passando
```

> Mudou a **estrutura** do projeto (módulo novo, pasta nova)? Reinicie o `rojo serve` e conecte de novo no Studio: o Rojo só sincroniza pastas novas da raiz depois de reiniciar.

## Testes

Cada regra importante tem teste automático, num arquivo `Nome.spec.luau` **ao lado** do código que testa (ex.: `src/shared/Core/Loader.spec.luau`, `src/modules/Hello/Server/Hello.spec.luau`). O executor e os dublês ficam em `src/tests` (→ `ServerStorage.Tests`).

**Para rodar no Studio:**

- **A cada Play:** selecione `ServerStorage.Tests` no Explorer, marque o atributo **RunOnPlay** e dê Play. O relatório sai no Output:
  `[TESTES] 60 rodados, 60 passaram, 0 falharam (0.02s) ✅`
- **Na hora:** com o jogo rodando, na Command Bar do servidor: `require(game.ServerStorage.Tests).run()`. Para só alguns: `.run({ filter = "Loader" })`; para ver cada teste: `.run({ verbose = true })`.

**Regra:** nenhuma história vai para a `develop` com teste falhando. O Claude roda os testes antes de cada commit e informa o resultado no commit e no Linear.

**Dublês disponíveis** (`ServerStorage.Tests.Mocks`): `Clock` (tempo controlado), `DataStoreService`, `MemoryStoreService` e `MarketplaceService`, todos em memória, com falha simulada (`failNext`). Ajudantes em `ServerStorage.Tests.Helpers`: `requireFresh`, `makeContext`, `makeNet`, `fakePlayer` e `fakeConfigSource`. O modelo de teste de módulo é o `Hello.spec.luau`.

## Configuração ao vivo

Valores de jogo (preços, salários, tempos) mudam sem republicar, pelo painel do Roblox:

1. [Creator Hub](https://create.roblox.com/dashboard/creations) → a experiência → **Configs**.
2. Cada módulo já tem a sua chave (o **nome do módulo**, tipo JSON) com **todos** os valores. Edite só o número ou texto que quer mudar.
3. Publique. Os servidores recebem em segundos (no pior caso, até 5 minutos), e o console mostra cada valor que mudou, ou o motivo de um valor ter sido ignorado.

**O modelo do painel** está em [docs/configs-painel.md](docs/configs-painel.md): para cada módulo, a chave, a descrição e o JSON prontos para colar, e uma tabela do que cada campo faz. Ele é gerado a partir dos manifestos.

**Mantendo em dia:** o painel é onde os valores vivem. Quando uma história cria ou muda um valor de `Config`, o Claude atualiza o `docs/configs-painel.md`, compara com o painel e diz o que falta (chave nova, campo novo, campo que saiu, valor fora da regra). Antes de cada lançamento, a comparação é feita de novo.

- **DEV:** o Claude tem a permissão `universe:read` e `universe:write` do Studio Assistant e grava as chaves direto no **rascunho** do painel. Publicar o rascunho só com a aprovação do dono. Nas sessões de Play do Studio, o rascunho já vale.
- **Oficial:** sem permissão de escrita. Antes do lançamento, o dono cola as chaves do `docs/configs-painel.md` (ou libera a escrita só para isso).
- **Descrição das chaves:** a API do Roblox não grava a descrição. Ela está no `docs/configs-painel.md`; colar no painel é opcional.

Detalhes das regras (`Config` e `ConfigRules`) em [src/modules/README.md](src/modules/README.md#configuração-ao-vivo). Nas sessões de Play do Studio, os valores que ainda estão só em rascunho no painel também aparecem.

## Textos e idiomas

O jogo fala **português (pt-BR)** e **inglês (en)**. Nenhum texto que o jogador vê fica escrito no código: tudo passa por chaves (`hello.greeting`), com os textos no `Locale` de cada módulo.

- **Idioma de cada jogador:** ao entrar, o do idioma da conta do Roblox (português vira pt-BR; qualquer outro, inglês). O jogador troca no app de Configurações do celular, e os textos mudam na hora.
- **Editar um texto sem republicar:** no painel de **Configs** (o mesmo dos valores de jogo), as chaves `TextosPtBr` e `TextosEn` têm **todos** os textos, um por linha. Edite só o texto entre aspas e publique: os servidores recebem em segundos (no pior caso, até 5 minutos) e os jogadores veem na próxima vez que o texto aparecer.
- **Modelo pronto:** [docs/textos-painel.md](docs/textos-painel.md), gerado a partir dos manifestos, com o JSON das duas chaves e a tabela de todos os textos. O Claude mantém o painel da DEV em dia e compara com o código, como nos valores de jogo.
- **Variáveis:** `{nome}` é trocado pelo valor. Mantenha as mesmas `{variáveis}` do texto original: um texto com variáveis diferentes é ignorado e o console avisa.
- **Plural:** duas chaves, `<chave>.one` e `<chave>.other` (e `.zero`, se quiser).
- **Por que não a tabela de localização do Roblox:** testamos no VOX-7 e ela não chega aos servidores (nem ao Play do Studio), então os textos montados no servidor nunca a veriam. A experiência fica com o idioma de origem **Portuguese** e **English** como idioma suportado, para o nome e a descrição do jogo.
- **Comandos (motor no VOX-12):** `/lang missing` lista o que falta traduzir e as chaves usadas sem texto; `/lang reload` busca o painel de novo; `/lang set <jogador> <pt-br|en>` troca o idioma de alguém.

## Estrutura

```
src/
  server/        → ServerScriptService.Server          (ponto de entrada do servidor e LiveConfig)
  client/        → StarterPlayerScripts.Client         (ponto de entrada do cliente)
  shared/        → ReplicatedStorage.Shared            (código comum do núcleo)
  modules/<Nome>/
    Server/      → ServerScriptService.Modules.<Nome>
    Client/      → StarterPlayerScripts.Modules.<Nome>
    Shared/      → ReplicatedStorage.Modules.<Nome>
  tests/         → ServerStorage.Tests                 (executor, dublês e exemplos de teste)
scripts/         → utilitários (gerar-projeto.ps1)
docs/            → documentos gerados (configs-painel.md, textos-painel.md)
```

O `default.project.json` é **gerado** pelo `scripts/gerar-projeto.ps1`; não edite à mão. Detalhes dos módulos em [src/modules/README.md](src/modules/README.md).

## Convenções de código

- Nomes no código (variáveis, funções, pastas de módulos) em **inglês**; comentários em **português**.
- Textos que o jogador vê ficam nas tabelas de tradução (pt-BR e en), nunca fixos no código.
- `--!strict` em todo arquivo; o modo estrito também é o padrão pelo `.luaurc`.
- O servidor valida tudo: dinheiro, compras, dano, distâncias e tempos de espera.

## Branches

| Branch | Para quê | Recebe código de |
| --- | --- | --- |
| `main` | versão oficial publicada | `develop`, só quando o lançamento é aprovado |
| `develop` | integração; versão publicada na experiência DEV | `feature/*` por pull request |
| `feature/<modulo>-<assunto>` | trabalho em andamento (ex.: `feature/economia-banco`) | criada a partir da `develop` |
| `hotfix/<assunto>` | correção urgente na oficial | criada a partir da `main`, volta para `main` e `develop` |
