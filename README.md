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
- **Cidade:** o jogo em si. Cada cidade (Geral 1, Experientes 1, VIP 1...) é um **servidor reservado** deste lugar, sempre com o mesmo ID, então nunca existem dois servidores da mesma cidade.
- **O mesmo projeto do Rojo vale para os dois lugares.** O servidor descobre onde está pelo ID do lugar (`src/server/City.luau`) e só carrega os módulos daquele lugar: cada manifesto diz em `Places` onde roda (o padrão é só na Cidade). No Lobby rodam só os módulos com `"lobby"`, como o Cities.
- **Para testar a jogabilidade no Studio, abra o lugar Cidade da DEV.** No Lobby só aparecem a lista de cidades e a fila. Fora do Lobby, o Studio usa a cidade `studio`, com dados próprios.
- **Como o jogador chega numa cidade:** escolhe no Lobby → vai direto se há vaga, ou entra na fila (VIP na frente). Quando abre vaga, a própria cidade chama o próximo, e o Lobby faz o teleporte. Detalhes no módulo `src/modules/Cities`.
- **Restart das cidades:** cada servidor de cidade reinicia 3 h depois de abrir, com avisos no chat e na tela aos 10, 5 e 1 min. No último minuto, compras grandes ficam bloqueadas (`Cities.purchasesLocked()`, para os módulos de compra). Na hora, a cidade grava e solta os dados de todos, troca o servidor reservado por um novo e leva todo mundo junto, sem passar pelo Lobby. A fila continua. Veículos e itens no chão somem, e tudo o que é salvo fica. Quem chegar no servidor antigo é mandado para o novo; quem não for levado em 90 s sai com um aviso para entrar de novo. A staff (administrador) pode usar `/city restart <cidade> [aviso]` (padrão: 10 min). O `/city` mostra quanto falta. Os tempos ficam na chave `Cities` do painel de Configs.
- **Manutenção e whitelist:** `/maintenance on [mensagem]` fecha o jogo: só a staff (a partir de ajudante, permissão `cities.access`) e quem está na whitelist entram nas cidades. Quem está numa cidade sem acesso recebe um aviso e volta ao Lobby em 1 min; no Lobby, todos veem a mensagem (passada pelo filtro do Roblox) e a fila esvazia. `/maintenance off` reabre, e `/maintenance` mostra como está. A whitelist (`/whitelist`, `/whitelist add <jogador>`, `/whitelist remove <jogador>`) serve também para o teste fechado. Os dois são do administrador.
- **Lista de cidades pelo jogo:** `/city lock <cidade>` e `/city unlock` (administrador) fecham uma cidade só para staff e whitelist; quem está dentro continua. `/city create <cidade> <general|experienced|vip>` e `/city delete <cidade>` (só o dono) mudam a lista na hora, em todos os servidores. Apagar manda quem está na cidade para o Lobby, mas não apaga os dados: criar de novo com o mesmo nome traz tudo de volta. A lista do painel de Configs é só a inicial; depois da primeira mudança pelo jogo, vale a do banco (chave `estado` do banco Cidades).
- **Temporadas:** cada cidade tem um número de temporada (`/season` mostra). `/season reset <cidade>` (só o dono) explica o que vai acontecer; repetir com `confirm` em até 60 s começa a próxima temporada. Se a cidade está aberta, ela reinicia em 1 min (como no restart) e todos vão para a temporada nova. Os dados da cidade e dos jogadores nela começam do zero; o que é global (Cash, VIP, horas globais, staff, bans e compras com Robux) fica. Nada é apagado: os dados das temporadas antigas continuam no banco, com o número da temporada na chave, e o `/data` consegue ler.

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

**Tudo o que a oficial precisa e que não vai com o código** (painel de Configs, RTBF, conferências) fica num lugar só: o documento [Checklist da experiência oficial (antes de lançar)](https://linear.app/voxel-life/document/checklist-da-experiencia-oficial-antes-de-lancar-376f5c19bb4c) no Linear. O Claude acrescenta uma linha a cada história que criar uma tarefa lá.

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

O jogo fala **português (pt-BR)** e **inglês (en)**. Nenhum texto que o jogador vê fica escrito no código: tudo passa por chaves (`hello.greeting`), com os textos em dois arquivos:

- [src/shared/Lang/pt_br.txt](src/shared/Lang/pt_br.txt) e [src/shared/Lang/en_us.txt](src/shared/Lang/en_us.txt), uma seção por módulo, no formato `chave = texto` (linhas com `#` são comentários).
- **Mudou um texto?** Vale na próxima publicação do jogo (o Rojo leva os arquivos para o Studio como `ReplicatedStorage.Shared.Lang`).
- **Idioma de cada jogador:** ao entrar, o do idioma da conta do Roblox (português vira pt-BR; qualquer outro, inglês). O jogador troca no app Ajustes do celular, os textos mudam na hora e a escolha vale em todas as cidades.
- **Variáveis:** `{nome}` é trocado pelo valor; os dois arquivos usam as mesmas `{variáveis}` na mesma chave.
- **Plural:** duas chaves, `<chave>.one` e `<chave>.other` (e `.zero`, se quiser). Quebra de linha dentro do texto: `\n`.
- **Testes:** o teste de contrato barra chave faltando em um dos arquivos, variável diferente, plural incompleto, chave repetida ou de módulo que não existe.
- **Por que não a tabela de localização do Roblox:** testamos no VOX-7 e ela não chega aos servidores (nem ao Play do Studio). A experiência fica com o idioma de origem **Portuguese** e **English** como suportado, só para o nome e a descrição do jogo.
- **Comandos:** `/lang missing` lista o que falta traduzir e as chaves usadas sem texto; `/lang set <jogador> <pt-br|en>` troca o idioma de alguém.

## Dados salvos

Os dados ficam em perfis da [ProfileStore](https://madstudioroblox.github.io/ProfileStore/) (pacote do Wally, em `ServerPackages/`), com o código em [src/server/Data](src/server/Data). Três escopos:

| Escopo | O que guarda | Banco / chave |
| --- | --- | --- |
| `global` | do jogador em todas as cidades: Cash, VIP, horas globais, staff, punições, compras | `Jogador` / `User_<id>` |
| `player` | do jogador numa cidade e temporada: money, nível, inventário, profissão… | `JogadorCidade_<id>` / `<cidade>_T<temporada>` |
| `city` | estado da cidade: imóveis, empresas, Tesouro, leis, eleições, estoque | `Cidade` / `<cidade>_T<temporada>` |

- **Bloqueio de sessão:** um perfil só fica aberto num servidor. Se outro servidor tomar a sessão, o jogador é desconectado aqui com um aviso; ao trocar de cidade, o servidor solta os perfis e espera a última gravação (`releaseAsync`) antes de mandar o jogador.
- **Gravação:** a cada 5 minutos, ao sair e ao fechar o servidor. Cada gravação vira uma versão que o Roblox guarda por 30 dias: é dela que vem o rollback.
- **Cidade do servidor** ([src/server/City.luau](src/server/City.luau)): no Studio, `studio`; no Lobby, nenhuma; nos servidores da Cidade, a cidade do registro (o servidor reservado leva a ela). A temporada vem do banco (chave `temporada:<cidade>` do banco Cidades, 1 se não há). Os atributos `CityId` e `Season` no Workspace trocam isso nos testes.
- **Falha ao carregar:** o jogador é desconectado com o texto `core.data.loadFailed` (nada é gravado por cima).
- **Pedido de exclusão (RTBF):** as chaves usam o ID do usuário. No lançamento, cadastre no Creator Hub → **Data stores manager → RTBF Deletion**: *Standard Key* banco `Jogador`, chave `User_{UserId}`; e *Standard Data Store* `JogadorCidade_{UserId}`.
- **Operações com quem não está aqui (VOX-11):** `ctx.data.sendAsync(escopo, userId, corpo, {id, notice})` manda uma mudança para a seção do módulo no perfil de alguém online aqui (aplica na hora), em outro servidor (caixa de entrada do perfil + aviso ao vivo) ou offline (aplica quando o perfil abrir). A escrita é atômica e respeita o bloqueio de sessão. Cada operação tem um ID guardado no perfil (60 dias, até 1000): repetir não duplica. `ctx.data.transactAsync(passos)` faz as duas pontas (comprador e vendedor) e desfaz as já feitas se uma falhar; o que não puder ser desfeito vai para `registry.data.unfinished()`. Avisos ("Sua casa foi vendida por $X") chegam no chat do jogador, na hora ou quando ele entrar. Detalhes no README dos módulos.
- **Staff (comandos `/data`):** `inspectAsync`, `versionsAsync`, `snapshotAsync`, `rollbackAsync` e `wipeAsync` em `registry.data`. Rollback e limpeza de quem está online gravam, soltam o perfil e desconectam o jogador antes; o estado de uma cidade aberta no próprio servidor não é mexido.

## Permissões

No estilo LuckPerms, com o código em [src/server/Permissions](src/server/Permissions):

- **Nós** `modulo.acao`, curinga `modulo.*` (e `*`), sufixo `.others` para agir em outros jogadores e negação (`false`). O nó exato vence o curinga.
- **Grupos com herança:** `default` → `vip`; `default` → `ajudante` → `moderador` → `coordenador` → `administrador` → `dono`. Todo jogador está no `default`. O `dono` tem `*`.
- **Ordem:** as permissões do próprio jogador vêm primeiro; depois os grupos dele, do de maior peso para o menor, cada um antes dos que ele herda.
- **Dono fixo:** os IDs do Roblox em `Groups.OWNER_IDS` são sempre dono, em qualquer cidade, mesmo se os dados não carregarem.
- **Onde fica:** os grupos e permissões de cada jogador ficam no perfil **global** (valem em todas as cidades). Grupos criados e ajustes de grupo ficam no DataStore `Permissoes` e passam para os outros servidores na hora (MessagingService), com releitura a cada 5 minutos.
- **Offline e outro servidor:** a mudança vai por mensagem no perfil do jogador: vale na hora se ele estiver online (aqui ou em outro servidor) ou quando ele entrar.
- **Temporárias:** grupos e permissões com duração vencem sozinhos (conferido a cada 10 s).
- **Limites por cargo** (`staff.mute.max`, `staff.jail.max`, `staff.tempban.max`), da tabela do Brief: vale o maior entre os grupos do jogador.
- **Grupos de cargo** (ex.: `pm.comandante`): definidos e ligados pelos módulos, só enquanto o jogador está no cargo.
- **Cliente:** o atributo `PermGroups` do Player tem os grupos diretos (ex.: `dono,default`), para tags e `/perms`.
- **Staff (comandos `/perm` e `/perms`):** `registry.perms` tem `groupsOf`, `check`, `infoAsync`, `addGroupAsync`, `removeGroupAsync`, `setNodeAsync`, `unsetNodeAsync`, `groupList`, `groupNodes`, `groupCreateAsync`, `groupSetAsync`, `groupUnsetAsync`, `groupDeleteAsync` e `declared`.

## Segurança e anti-trapaça

- **Server Authority ligado** (`Workspace.AuthorityMode = Server`), definido no próprio projeto do Rojo (`scripts/gerar-projeto.ps1`), então vale em todo lugar em que o Rojo conectar: o servidor roda o jogo e o cliente só prevê. Speed, fly e teleporte do personagem padrão não funcionam (testado: um teleporte feito pelo cliente é desfeito). Também liga StreamingEnabled, sinais adiados, a simulação fixa e o Input Action System. Antes de publicar a oficial, só conferir (está no checklist da oficial).
- **Simulação compartilhada** ([src/shared/Core/Simulation.luau](src/shared/Core/Simulation.luau)): a única `BindToSimulation` do jogo. Mecânicas de movimento (veículos, armas) entram como grupo em `src/modules/<Nome>/Shared/Simulation.luau` (veja o README dos módulos).
- **O cliente só pede:** toda ação passa pelo servidor, que confere tipos e limite de chamadas (Net) e, nos módulos, distância e cooldown (`ctx.guard`).
- **Anti-trapaça** ([src/server/AntiCheat](src/server/AntiCheat)): só **sinaliza** para a staff na v1. Fontes: chamadas recusadas pela rede (`remote`, `spam`), movimento por amostras no servidor (`speed`, `teleport`, `noclip`), distância (`distance`) e o que os módulos sinalizarem (`money`, `item`...). Sinalizações iguais em 60 s viram uma com contagem; as últimas 50 ficam no perfil global do jogador.
- **Staff (comandos `/ac`):** `registry.anticheat` tem `flagsOf`, `flagsAsync` (offline também), `online` e `clearAsync`. Permissões `ac.flags` e `ac.notify` (moderador) e `ac.clear` (administrador).

## Comandos

Tudo o que a staff faz no jogo passa por comandos `/` no chat ([src/server/Commands](src/server/Commands)), no estilo dos plugins de Minecraft.

- **No chat:** cada comando principal vira um `TextChatCommand`, então o chat do Roblox sugere os nomes enquanto você digita (PC e celular). Cada jogador só vê nas sugestões e no `/help` os comandos que pode usar. Quem não pode usar nada de um comando recebe "comando desconhecido", como se ele não existisse.
- **Respostas:** só para quem digitou, no idioma dele, coloridas (verde deu certo, vermelho erro). Erro de digitação mostra o motivo e a linha de uso.
- **`<jogador>`:** nome, começo do nome, nome de exibição ou ID. Quem está offline também vale (busca a conta no Roblox).
- **Números e durações:** `1.500`, `1,5`, `2k`, `1,5m`; `30m`, `2h`, `7d`, `1d12h`. `[-c cidade]` escolhe outra cidade nos comandos que aceitam.
- **Do núcleo:** `/help [módulo ou comando]`, `/module list|enable|disable|reset`, `/config get|set|clear`, `/reload config`, `/lang missing|set`, `/data inspect|versions|snapshot|rollback|wipe`, `/perms`, `/perm user|group|check` e `/ac flags|clear`. A lista completa, com permissões, sai do `/help` de quem é dono.
- **`/module enable|disable`:** fica salvo no banco (DataStore `Nucleo`) e vale para os servidores que iniciarem depois.
- **Alertas do anti-trapaça:** quem tem `ac.notify` (moderador para cima) recebe no chat, em laranja, a 1ª sinalização de cada tipo e a cada 10 repetições.
- **Histórico (`/logs`):** veja a seção abaixo.
- **Dica enquanto se digita:** a caixa do chat mostra os comandos que servem, o que cada um faz e o que falta escrever, já filtrado pelas permissões. O chat e o painel usam o mesmo caminho (remotes `Run` e `Suggest`).

## Relógio, luz e guia de estilo (VOX-23)

**Relógio da cidade** (módulo [Time](src/modules/Time)): ciclo de 24 min, com dia das 5h às 21h em 16 min e noite das 21h às 5h em 8 min (1 hora do jogo = 1 minuto). Os valores ficam no `Config` do módulo e podem ser ajustados ao vivo pela chave `Time`.

- **Cada cidade tem a sua hora**, salva no estado da cidade: o restart e a troca de servidor não voltam o dia ao começo, e o `/time set` continua valendo depois do restart. A hora sai do relógio do servidor somado a um deslocamento salvo, então nada trafega pela rede a cada segundo.
- **Comandos:** `/time` (ou `/hora`) mostra a hora para todos; `/time set <hora>` (ex.: `20` ou `20:30`), `/time freeze` e `/time unfreeze` são de administrador para cima (`time.set`).
- **Para outros módulos:** no servidor, `Time.hour()`, `Time.isNight()`, `Time.format()` e os eventos `HourChanged(hora)`, `Dawn` e `Dusk`; no cliente, `Time.hour()`, `Time.isNight()`, `Dawn` e `Dusk`.
- **Sol:** o sol do Roblox nasce às 6h e se põe às 18h, então a hora do jogo é convertida (`Clock.sunHour`) para o pôr do sol cair no anoitecer do jogo (21h).
- **Luz de cada hora:** [Look.luau](src/modules/Time/Shared/Look.luau) tem os momentos do dia (noite, amanhecer rosado, dia, pôr do sol laranja), e o cliente passa suavemente de um para o outro. A noite é escura, mas dá para ver. Para mudar o visual, ajuste ali e veja no Studio com `/time set`.
- **No lugar (só pelo Studio):** em Lighting, `LightingStyle = Soft` e `PrioritizeLightingQuality` ligado. O script do jogo não pode mudar essas duas; o servidor confere ao iniciar e avisa no console se estiverem diferentes. O resto (sombras, névoa leve, nuvens, desfoque desligado) o servidor aplica sozinho.
- **Luzes da noite:** marque um poste, uma janela ou um modelo com a etiqueta `LuzNoturna` (CollectionService). À noite, as luzes dentro dele (PointLight, SpotLight, SurfaceLight) acendem, e as peças com o atributo `Lampada = true` viram Neon. Exemplos na DEV: os postes do parque central.

**Visual do mundo** (decisão de 21/12): tudo nos **tons do Minecraft**, numa paleta só, para tudo combinar.

- **Natureza e chão têm textura:** o terreno (grama com tufos, pedra, areia) e também as ruas, calçadas, praças e o calçadão, que são chão.
- **O que é construído tem cores lisas:** prédios, casas, carros, móveis, postes e placas, em `SmoothPlastic` com a paleta `Style.World` (as 16 cores do concreto e da lã do Minecraft, mais quartzo, pedra, tijolo, terracota, arenito e madeiras). `Glass` nas janelas e `Neon` só no que é luz.
- **Materiais do chão** (`Style.Material`): ruas em `Asphalt`, calçadas em `Concrete`, praças em `Pavement`, calçadão em `WoodPlanks`.

**Guia de estilo** ([src/shared/Style.luau](src/shared/Style.luau)): toda tela e toda construção usam a fonte, as cores e os cantos daqui, sem cor ou fonte solta no código.

| O quê | Valor |
| --- | --- |
| Fonte | Montserrat em tudo, inclusive no chat e nas placas da cidade: `Font` (média) no texto comum, `FontBold` em títulos, números, botões e placas, `FontBlack` só no aviso grande do centro |
| Fundos das telas | `window` (26, 30, 44), `header` (36, 42, 60), `card` (42, 50, 72), `input` (18, 21, 32) |
| Textos | `text` (245, 247, 252), `muted` (165, 173, 192) |
| Ações | `primary` azul (64, 150, 255), `ok` verde (80, 200, 95), `warn` laranja (255, 170, 40), `error` vermelho (240, 85, 85), `off` cinza (88, 96, 114) |
| Moedas e cargos | `money` (97, 212, 108), `bank` roxo (212, 120, 255), `cash` amarelo (255, 198, 25), `vip` dourado (255, 205, 50), `staff` (255, 95, 95) |
| Mundo construído (`Style.World`) | `branco`, `cinzaClaro`, `cinza`, `preto`, `marrom`, `vermelho`, `laranja`, `amarelo`, `lima`, `verde`, `ciano`, `azulClaro`, `azul`, `roxo`, `magenta`, `rosa`; blocos `quartzo`, `pedra`, `tijolo`, `terracota`, `arenito`, `carvalho`, `abeto`, `betula`; `vidro` |
| Cantos | 12 px (`Style.corner`), 8 px nos pequenos; contorno escuro de 2 px (`Style.stroke`) |
| Texto | título 26, subtítulo 20, corpo 17, pequeno 14 |
| Ícones | emoji por enquanto (arte final no VOX-105) |

## Histórico

Quem da staff fez o quê, em quem, onde e quando, e os eventos importantes dos módulos ([src/server/Audit](src/server/Audit)).

- **O que entra:** todo comando marcado com `log = true` (autor, comando, alvo, argumentos, motivo, cidade, horário e resultado: `ok`, `error` quando o comando recusou, `crash` quando quebrou) e o que os módulos gravam com `ctx.audit.record`.
- **Consulta:** `/logs [jogador|módulo|staff] [período]` (coordenador+, permissão `logs.view`). Ex.: `/logs`, `/logs Chumiga 3d`, `/logs staff`, `/logs Economy 2d`. Mostra as 15 linhas mais novas, com horário UTC. O painel de admin (VOX-15) usa a mesma consulta (`registry.audit.queryAsync`).
- **Onde fica:** DataStore `Historico`. Cada servidor grava em lotes (a cada 30 s e ao fechar), cada lote numa chave nova (`<dia>/<servidor>/<n>`), com um índice por dia (`indice:<dia>`). O que ainda não foi gravado aparece no `/logs` do próprio servidor.
- **Ninguém apaga.** Só a retenção automática tira, uma vez por dia, os dias mais velhos que `retentionDays`.
- **Ajustes:** chave `Historico` no painel de Configs (retenção, intervalo de gravação, maior período do `/logs`). Ela não é um módulo, então gere a seção dela no [docs/configs-painel.md](docs/configs-painel.md) passando `Audit.SETTINGS` junto dos manifestos para o `ConfigTemplate`.

## Painel de admin

Painel visual da staff ([src/server/Panel](src/server/Panel) monta, [src/client/Panel](src/client/Panel) desenha), para quem tem `panel.open` (ajudante para cima).

- **Abrir:** tecla **F2**, seta para a esquerda no controle, ou o botão **Painel** na barra do topo (mouse e toque). O botão só aparece para quem pode abrir.
- **Jogadores:** quem está neste servidor e a busca de qualquer jogador (nome, começo do nome ou ID, online ou offline). A ficha mostra ID, apelido, onde está, grupos, sinalizações do anti-trapaça e as linhas que os módulos acrescentam (ex.: horas globais), mais as **ações rápidas**: os comandos com `<jogador>` já preenchido.
- **Abas por módulo, montadas sozinhas:** cada comando de staff que a pessoa pode rodar vira um formulário com os campos dos argumentos. O botão **Executar** roda o mesmo comando do chat, então a permissão, as respostas (em **Respostas**, embaixo) e o histórico são os mesmos. Comandos só de jogador comum (permissão `default` ou `vip`) não aparecem.
- **Aba Histórico:** é o `/logs` com os filtros (jogador, módulo ou staff, e período).
- **Celular e telas pequenas:** abas numa faixa no topo, painel na tela toda e linhas maiores no toque.
- **Aba de denúncias:** entra com o VOX-18 (`/report`), que só precisa declarar os comandos.

## Pontos das mecânicas

Lugares do mapa que as mecânicas usam (entregas, pontos de venda, spawns...): peças com a etiqueta `Marcador` em `Workspace/Marcadores/<Módulo>/`, posicionadas no Studio. Cada módulo declara os tipos de ponto e os campos (ex.: `preco`) no manifesto. Guia completo em [src/modules/README.md](src/modules/README.md#pontos-no-mapa-ctxmarkers).

- **Ajustar no jogo, sem publicar:** `/pontos set <id> <campo> <valor>` muda um campo (confere tipo e limites) e vale na hora em todas as cidades e temporadas. `/pontos reset <id> [campo]` volta ao valor do Studio. Ordem: padrão do manifesto < atributo no Studio < ajuste do jogo.
- **Mover, criar e apagar no jogo:** `/pontos edit` (ou o botão na aba **Pontos** do painel) abre o modo de edição, no PC e no celular. Os pontos por perto aparecem com luz e nome, só para quem edita. Clique num ponto e puxe as setas. Teclas: `1` mover, `2` girar, `3` trazer até mim, `4` desfazer, `5` lugar original, `6` novo ponto, `7` apagar, `Enter` salvar. Nada muda para os jogadores antes do **Salvar**; ao salvar, vale na hora em todas as cidades. Ponto dentro da parede, no ar ou na água pede confirmação. Sem nada pendente, o desfazer volta a última mudança salva. Só cria tipos que algum módulo já declarou.
- **Trazer para o Studio** o que mudou no jogo: sem Play, `require(game.ServerScriptService.Server.Markers).bringStudio()` na barra de comandos; confira e salve o lugar. Se um ponto mudar de lugar no Studio depois de movido no jogo, vale o Studio.
- **Ver:** `/pontos` (perto de você), `/pontos near <raio>`, `/pontos list <módulo> [tipo]`, `/pontos info <id>` (o que vale, e o valor do Studio ao lado do que foi ajustado), `/pontos tp <id>`, `/pontos check` (validador).
- **Permissões:** `markers.view` e `markers.tp` (moderador+); `markers.edit.<módulo>` (administrador+, um nó por módulo, para dar a alguém só os pontos de uma profissão); `markers.clean` (administrador+, limpa ajuste de ponto que saiu do mapa).
- **Onde fica:** DataStore `Pontos`, chaves `ajustes` (`id → campo → valor`) e `lugares` (posição, pontos criados e apagados, e as últimas 40 mudanças). Os outros servidores recebem o aviso na hora (MessagingService `VoxelPontos`) e releem a cada 60 s. Todo `set`, `reset` e mudança de lugar vai para o histórico (`/logs staff`). Textos digitados passam pelo filtro do Roblox.
- **Painel de admin:** aba **Pontos**, com os mesmos comandos.
- **Pontos de interação** (atendente, círculo no chão, placa e botão, com o menu padrão): um jeito só para todas as mecânicas, no PC, no controle e no celular. `/pontos set <id> estilo|cor|titulo|texto|ativo <valor>` muda o ponto na hora, na tela de todos. Como um módulo usa: [src/modules/README.md](src/modules/README.md#pontos-de-interação-ctxinteract).
- **Validador no Studio:** `require(game.ServerScriptService.Server.Markers).validateStudio()` na barra de comandos.

## Mapa

O terreno da ilha sai de um gerador no repositório, a partir da planta aprovada: `require(game.ServerStorage.Ferramentas.Ilha).gerar()` na barra de comandos do Studio (lugar Cidade, sem Play). Depois dele, as ruas, avenidas e a linha de trem: `require(game.ServerStorage.Ferramentas.Ruas).gerar()`. Escala, alturas, traçado das vias e como mudar em [src/tools/README.md](src/tools/README.md). Construções e pontos das mecânicas ficam no lugar (Studio), em `Workspace`. Depois dos retoques à mão, o mapa de verdade é o do lugar Cidade da DEV: trava do gerador, cópias de segurança (`.rbxm`, na pasta `voxel-life-rp-mapas`, fora do git) e envio para a oficial com a ferramenta `Mapa` (mesmo guia).

## Ponte de içamento

A ponte da Avenida da Praia até a ilha do sul (lugar do aeroporto) tem um vão que sobe para os barcos passarem (módulo [Bridge](src/modules/Bridge), modelo feito pelo gerador de ruas). A staff (a partir de moderador, permissão `bridge.operate`) usa `/bridge` (ou `/ponte`) para ver o estado, `/bridge up` para subir e `/bridge down` para descer.

- **Subir:** os sinais piscam e as cancelas fecham; o vão só sobe vazio (espera até 20 s e desiste, abrindo as cancelas de novo). Enquanto o vão não está embaixo, paredes invisíveis nas pontas impedem que alguém pule a cancela e caia.
- **Descer:** o vão desce e, quando chega, as cancelas abrem e os sinais apagam. Dá para inverter no meio do caminho.
- **Tempos** (cancelas, subida, espera, pisca-pisca) no `Config` do módulo, ajustáveis ao vivo pela chave `Bridge`.
- **Para outros módulos** (os barcos, quando existirem): `Bridge.raise()`, `Bridge.lower()`, `Bridge.state()` e o evento `StateChanged(estado)`.

## Portas, portões e cancelas

Todas as portas da cidade (módulo [Doors](src/modules/Doors), peças feitas pelo gerador de prédios). Começam fechadas, abrem com o botão de interação (E, X no controle ou toque) e fecham sozinhas em 5 s. Nunca prendem ninguém: a folha aberta não tem colisão e só fecha com o vão livre.

- **Vidro:** nas lojas e nos prédios, abre sozinha para quem chega. Nas casas, abre com o botão.
- **Trancadas:** o atributo `Acesso` da porta diz a regra (`policia`, `funcionarios`, `cofre`, `estudio`, `reality`). Quem não pode vê um aviso. Enquanto as profissões não existem, só a staff abre.
- **Prisão:** os portões 1 a 5 abrem pela mesa da sala de controle, um de cada vez, e fecham em 15 s.
- **Cancelas:** sobem quando um veículo chega. A da Polícia, a da Prefeitura e a dos Estúdios só para quem tem acesso.
- **Staff** (a partir de moderador): abre qualquer porta com regra (`doors.open`). `/door` (ou `/porta`) mostra o estado da mais perto; `/door open|close|lock|unlock` mexe nela (`doors.manage`). `lock` vale para todos, inclusive a staff. `/door pass` desliga a sua passagem de staff, para testar como jogador comum.
- **Para outros módulos:** `Doors.rule("policia", function(player, door) return ... end)` diz quem abre; `Doors.setAccess(porta, regra)`, `Doors.find(peça)`, `Doors.open`, `Doors.close`, `Doors.lock` e o evento `Changed(porta, aberta)`.
- **No mapa:** as portas ficam salvas fechadas, com o pivô na dobradiça. Pode mover o prédio à mão: a porta vai junto.
- **Tempos e distâncias** no `Config` do módulo, ajustáveis ao vivo pela chave `Doors`.

## Elevadores

Os elevadores dos prédios (módulo [Elevator](src/modules/Elevator), modelo feito pelo gerador de prédios em [Elevador.luau](src/tools/Predios/Elevador.luau)). Os primeiros são os dois da Prefeitura, um em cada torre, do subsolo (Câmara e Senado) ao gabinete presidencial. O jogador chama pelo botão ao lado da porta e escolhe o andar clicando no painel da cabine.

- **Como funciona:** cada andar tem uma cabine igual e parada. Na viagem a porta fecha, o visor conta os andares e quem está dentro passa para a mesma posição na cabine do destino. Ninguém cai no poço nem fica preso.
- **Paradas:** primeiro os andares pedidos no sentido em que o elevador vai, depois os do outro lado. A porta reabre se houver alguém no vão.
- **Staff** (a partir de moderador, permissão `elevator.operate`): `/elevator` (ou `/elevador`) mostra onde cada um está; `/elevator off` termina a viagem em curso e para com a porta aberta; `/elevator on` religa.
- **Tempos** (porta, parada, viagem por andar) no `Config` do módulo, ajustáveis ao vivo pela chave `Elevator`.
- **Outro prédio:** `Elevador.construir(obra, nome, andares, cor)` na planta do prédio; o módulo acha o elevador sozinho pela etiqueta `Elevador`.

## HUD

A tela do jogo ([src/client/Hud](src/client/Hud), regras em [src/shared/Core/Hud.luau](src/shared/Core/Hud.luau)): mini-mapa e barras, dinheiro, XP e nível, estrelas de procurado, itens, arma, veículo, telefone e três avisos. Cada módulo encaixa a parte dele; sem o módulo, a parte não aparece. Há um desenho para PC e outro para o toque (deitado e em pé), e os dois crescem com a tela.

- **H** esconde e mostra a HUD; **X** abre e fecha o telefone (no toque, o botão perto do pulo). Um menu de atendimento guarda o telefone.
- Substitui a vida, a mochila e a lista de jogadores do Roblox.
- `/hudexemplo pe|correndo|procurado|dirigindo|fome|off` mostra a HUD com valores de mentira, só na tela de quem digitou.
- Como um módulo usa: [src/modules/README.md](src/modules/README.md#hud-ctxhud).

## Chat

O módulo [Chat](src/modules/Chat) faz a conversa por proximidade, em cima à esquerda, no estilo Minecraft: `[Staff] [Profissão] [Tag] [VIP] Nome: mensagem`, com uma cor para cada canal. A janela some sozinha sem conversa e volta ao apertar `/`.

| Como falar | Quem recebe |
| --- | --- |
| texto normal | quem está a até 70 studs |
| `/s` (`/sussurrar`) | a até 15 studs |
| `/g` (`/gritar`) | a até 140 studs |
| `/me` (`/eu`) `<ação>` | a até 70 studs, em itálico |
| `/f` (`/faccao`) | a facção, em qualquer lugar da cidade |
| `/sc` (`/staffchat`) | a staff **desta cidade** |

- **Com a cidade toda** só falam o sistema e a staff (`/announce` e `/broadcast`). Não há mensagem particular: longe, só pelo telefone.
- **Balão** em cima da cabeça para quem recebe, maior no grito e discreto no sussurro. A facção e a staff não fazem balão.
- **Comando errado** (`/cs segredo`) não vira conversa: ninguém recebe, e a pessoa é avisada.
- **`/ignore <jogador>`** (ou `/ignorar`) esconde as mensagens dele e, de novo, volta a mostrar; sem nome, lista. Fica salvo. O chat da staff não se ignora.
- **Staff:** `/chat clear` e `/chat slow <segundos>` (moderador; a staff não espera) e `/nick <jogador> [apelido]` (administrador; sem apelido, tira). O apelido passa pelo filtro, fica salvo, e a staff vê também o nome de verdade.
- **Mute** (Punish) vale em todos os canais.
- **Distâncias e tempo do balão** no `Config` do módulo, ajustáveis ao vivo pela chave `Chat`.
- **Para outros módulos:** `setJob` e `setFaction`. Veja [src/modules/README.md](src/modules/README.md#chat-ctxchat).
- **Ordem das etiquetas** em `tagOrder` (chave `Chat`): vale no chat e em cima da cabeça.

**Regras do Roblox.** Toda conversa entre jogadores tem de passar pelo `TextChatService`, inclusive a da staff. Por isso o `/sc` não atravessa cidades: o Roblox não oferece canal entre servidores. **Em maio de 2027** o chat integrado do Roblox passa a ser obrigatório: ele mostra os nomes do jeito dele e esconde o texto das mensagens do código. As etiquetas antes do nome deixam de aparecer; os canais e as distâncias continuam.

**Teste com duas pessoas.** Os jogadores simulados do Studio não recebem mensagens um do outro (o Roblox trata como contas sem idade verificada). Use duas contas de verdade.

## Inventário

O módulo [Inventory](src/modules/Inventory) guarda os itens de cada jogador, por cidade e temporada. A mecânica é a do Minecraft, com o desenho da HUD.

| Linha | Quem tem |
| --- | --- |
| 9 espaços na barra | todos |
| 9 no inventário | todos |
| 9 da mochila | quem comprou a mochila (até lá, a linha aparece apagada) |
| 9 do VIP | quem é VIP (para os outros, a linha aparece apagada). Sem mochila, a linha do VIP desce para junto dos bolsos |

- **1 a 9** (R1 e L1 no controle) pega o item na mão, e todos veem; a mesma tecla guarda. **Clique** (R2) usa.
- **E** (Y no controle, botão no toque) abre o inventário. Com um botão de interação na tela ("E Abrir"), o E é do ponto; o **G** abre sempre.
- Na janela, o jogo escurece e desfoca. Mouse em cima do item mostra os detalhes. Arrastar move, com o botão direito leva metade, Shift + clique (dois toques no celular) manda para a outra parte, e arrastar para fora larga. O **botão direito** sem arrastar usa o item.
- **Q** (seta para baixo no controle) larga um; **Ctrl + Q** larga a pilha. O item fica **2 minutos** no chão, e qualquer um pega passando por cima.
- **Quem morre perde todos os itens**, se ninguém o reanimar em 5 segundos ([Hospital](#hospital)). A mochila cai no chão, vazia. Com `dropOnDeath` ligado, os itens caem no chão em vez de sumir.
- **Quem perde o VIP** com itens naquela linha não perde os itens: pode tirar, mas não pôr.
- **Staff:** `/invsee <jogador>` (só olha, vale para quem está offline), `/give <jogador> <item> [quantidade]`, `/clearinv <jogador>`, `/inv backpack <jogador> <sim|não>`, `/inv history <jogador>` e `/inv restore <jogador> [número]`, que devolve um dos últimos inventários perdidos.
- **Comer e beber** leva 2 segundos, com o item indo à boca e o som; todos por perto veem. Trocar de item, largar ou morrer no meio cancela, e o item não é gasto. O que cada um faz: [Vida, stamina, fome e sede](#vida-stamina-fome-e-sede).
- **Tempos e limites** no `Config` do módulo, ajustáveis ao vivo pela chave `Inventory`.
- Como outro módulo cria, dá e tira itens: [src/modules/README.md](src/modules/README.md#itens-inventory).

## VIP

O módulo [Vip](src/modules/Vip) cuida do VIP de 30 dias, que vale em todas as cidades. Comprar de novo soma mais 30 dias.

- **`/vip`** abre a janela: quanto falta, o que o VIP dá e a compra. O preço vem do Roblox.
- **Staff (administrador):** `/vip give <jogador> <dias>` soma dias, `/vip take <jogador> [dias]` tira (sem os dias, tira tudo) e `/purchases <jogador>` lista as compras com Robux. Valem também para quem está fora do jogo.
- **Avisos no chat:** 3 dias antes de acabar e quando acaba.
- **O que o VIP dá hoje:** a frente da fila, a cidade VIP, a linha a mais no inventário, a tag `[VIP]` e o salário extra de $2.000 no banco a cada nível ganho jogando (1 hora ativa; nível dado pela staff não paga). Quem paga é o módulo [Salary](src/modules/Salary).
- **O produto** é criado no Creator Hub de cada experiência, e o ID vai em [src/shared/Products.luau](src/shared/Products.luau). Sem o ID, a compra fica indisponível.
- **Ajustes** na chave `Vip`: dias por compra, quantos dias antes avisar e o salário extra.

## Dinheiro: banco e carteira

O módulo [Eco](src/modules/Eco) guarda o dinheiro de cada jogador em duas contas, por cidade e temporada: o **banco**, seguro, e a **carteira**, para pagar em mãos. A HUD mostra os dois: o banco, com um cartão roxo, e a carteira, com o ícone verde.

- **Começo:** $500 no banco e a carteira vazia, uma vez por cidade e temporada.
- **Caixas eletrônicos** (17 no mapa) **e os 5 caixas do Banco:** a mesma tela, com saldo, valores prontos, campo para digitar e as últimas 12 movimentações. É a frente de uma máquina roxa e dourada, com teclas de metal e o extrato impresso (cores em `Style.Atm`). Sem taxa e sem limite.
- **Morrer:** perde metade da carteira, com um aviso. O banco não muda.
- **Jogador:** `/balance` (`/saldo`), `/withdraw <valor>` (`/sacar`) e `/deposit <valor>` (`/depositar`), os dois últimos só perto de um caixa.
- **Transferir:** `/pay <jogador> <valor>` (`/pagar`, `/transferir`) passa de banco para banco, de qualquer lugar e mesmo com o outro fora do jogo, que recebe ao entrar. Só para quem já jogou na cidade. O limite é de $1.500 por hora para cada jogador, contando os últimos 60 minutos; dinheiro de empresa e salário não contam.
- **Pagar em mãos:** `/hand <jogador> <valor>` (`/entregar`) passa de carteira para carteira, só de perto (12 studs) e sem limite por hora. `handLimit` na chave `Eco` faz ele contar no mesmo limite.
- **Aviso e extrato:** quem recebe vê um aviso no chat, na hora ou ao entrar, e os dois têm a linha no extrato. Se o dinheiro não chega, ele volta para quem pagou.
- **Staff, para ver:** `/eco top` (administrador), os 10 mais ricos da cidade, também quem está fora; `/eco history <jogador>` (coordenador), o dinheiro e as últimas 15 movimentações de qualquer jogador, com o motivo das mudanças da staff.
- **Staff, para mudar** (administrador): `/eco give`, `/eco take` e `/eco set <jogador> <valor> [banco|carteira] [motivo]`. Sem a conta, vale o banco. `/eco freeze` e `/eco unfreeze <jogador> [motivo]` travam a conta de um suspeito: ele não saca, não transfere e não paga em mãos, mas recebe e deposita. Só o dono: `/eco reset <jogador>`, que volta ao dinheiro inicial e pede para repetir com `confirm`.
- **Como valem:** também para quem está fora do jogo (na hora em que ele entrar) e em outra cidade, com `-c geral-2`. O jogador recebe um aviso sem o motivo. Tirar, definir e congelar só servem para quem tem cargo abaixo. Tudo fica no `/logs`.
- **Tesouro da cidade:** junta os impostos e nada o usa sozinho. Aparece no painel do saguão da Prefeitura, com o tesoureiro da sala do Tesouro e no `/treasury` (`/tesouro`), para todos. Só o dono: `/treasury withdraw <valor> <jogador> [motivo]`, que paga no banco do jogador, e `/treasury deposit <valor> [motivo]`. Fica em $0 até existirem os salários (VOX-47).
- **Segurança:** só o servidor muda os valores, sempre inteiros e nunca negativos. Cada movimentação vira uma linha do extrato (as últimas 50 ficam salvas).
- **Ajustes** na chave `Eco`: dinheiro inicial, porcentagem perdida ao morrer, distância do caixa, limite de transferência e pagamento em mãos.
- **Para outros módulos:** `Eco.add`, `Eco.take`, `Eco.move` e `Eco.tax`. Veja [src/modules/README.md](src/modules/README.md#dinheiro-eco).

## Vida, stamina, fome e sede

O módulo [Vitals](src/modules/Vitals) cuida das quatro, por cidade e temporada. **A fome manda na vida e a sede manda na stamina**, com a mesma regra:

| | Máximo | Regenera até |
| --- | --- | --- |
| Alimentado | 100 + bônus da Academia (até 200) | o máximo |
| Com fome (ou sede): abaixo de 20 | 100, sem o bônus | 50 |

- Exemplo com fome: quem está com 100 fica com 100; se cair para 70, não regenera; se cair para 40, volta até 50.
- A vida regenera 1 ponto a cada 2 segundos e para por 10 segundos depois de levar dano.
- A **fome** vai de 100 a 0 em 60 minutos e a **sede** em 40. Elas não matam, e só caem com o jogador dentro do jogo (mesmo ausente).
- Quem morre volta com tudo cheio. Sair e entrar de novo não cura.
- Abaixo de 20, a barra (de vida, fome ou sede) fica vermelha e o ícone pisca. Ao ficar com fome ou sede, aparece um aviso à esquerda. O risco na barra da vida mostra até onde ela regenera.
- A stamina serve para [correr](#corrida).

| Item | Efeito |
| --- | --- |
| Biscoito · pão | +20 · +40 de fome |
| Refrigerante · água | +40 · +60 de sede |
| Lanche · refeição · suco | dos restaurantes, ainda sem lugar de venda |
| Bandagem · kit médico | +25 · +100 de vida, na hora, mesmo com fome |

- `/vitals` mostra os próprios números. **Staff:** `/vitals check <jogador>`, `/vitals set <jogador> <vida|stamina|fome|sede> <valor>` (vale também para quem está offline) e `/vitals rest <jogador> <forca|stamina> <minutos>` (o descanso da Academia; 0 tira). O bônus da Academia muda com o `/gym set`.
- Todos os números ficam no `Config` do módulo, ajustáveis ao vivo pela chave `Vitals`.
- Como outro módulo cura, alimenta ou gasta stamina: [src/modules/README.md](src/modules/README.md#vida-stamina-fome-e-sede-vitals).

## Academia

O módulo [Gym](src/modules/Gym) tem 4 aparelhos, 3 de cada, e cada um é de um jogador por vez. **Força** aumenta a vida máxima, e **stamina**, a stamina máxima.

| Treino | Aparelhos | Como se completa |
| --- | --- | --- |
| Força | Supino e levantamento terra (térreo) | 5 repetições: aperte Espaço várias vezes para subir o peso. Cada uma pede um pouco mais de toques, e quem passa de 10 segundos numa delas falha. |
| Stamina | Esteira e bicicleta (2º andar) | 25 segundos: aperte Espaço para manter a barra acima da marca (25%) em pelo menos 70% do tempo. |

- **Níveis:** 3 treinos completos sobem 1 nível, até 5. Cada nível dá +20 (com 15 treinos, 200 de vida ou de stamina).
- **Cansaço:** depois de um treino completo, 10 minutos até o próximo da mesma barra. A outra continua livre. O Energético corta pela metade os descansos que estiverem correndo. Treino que falha não conta e não cansa. O tempo que falta aparece no app Fitness e no botão do aparelho ("Supino - Cooldown: 9:02").
- **Perda:** a cada 20 minutos de jogo sem treinar, some 1 treino daquela barra. O nível só cai quando somem 3.
- **Mensalidade:** $500 na recepção liberam os aparelhos por 7 dias reais. O E abre a carteirinha, com os dias que faltam e a validade. Só vale o saldo do banco, não renova sozinha, e só dá para assinar de novo quando acaba. Na mesma janela dá para comprar o Energético com Cash.
- Com fome não dá para treinar força, e com sede, stamina.
- A tela do treino não tem janela: uma barra em pé e os números, como no GTA San Andreas. No celular, aparecem o botão de treinar e o de sair. Os níveis ficam no app Fitness.
- `/gym` mostra os próprios treinos. **Staff:** `/gym check <jogador>`, `/gym set <jogador> <forca|stamina> <0 a 5>`, `/gym pass <jogador> <dias>` e `/gym loss [minutos]`, que muda o tempo da perda em todas as cidades, em até 1 minuto (0: ninguém perde).
- Os aparelhos são pontos do mapa: no `/pontos edit` dá para mover, criar e apagar. Os outros números ficam na chave `Gym`.

## Hospital

O módulo [Hospital](src/modules/Hospital) cuida de quem morre.

1. **Caído:** o corpo fica no chão por 5 segundos. Quem é reanimado a tempo não perde nada. Hoje só a staff reanima; o Médico entra com a profissão dele.
2. **Desmaiado:** sem socorro, o jogador acorda deitado numa maca do Hospital e espera 2 minutos. A tela mostra o prontuário: os descontos de tempo, a conta e o que ele perdeu (metade da carteira e todos os itens).
3. **Alta:** ele levanta ao lado da maca, com a vida cheia, e ouve um sininho.

| | Preço | Usos | Conta | Tempo |
| --- | --- | --- | --- | --- |
| Sem plano | | | $300 | 2:00 |
| Plano Padrão | $900 (só do banco) | 3 desmaios | $0 | -30 s |
| Plano Max | 100 Cash | 5 desmaios | $0 | -60 s |

- **Outros descontos:** VIP -40 s e Médico -30 s. Somam com o plano, e o mínimo é 10 s.
- **Conta:** sai do banco e, se faltar, da carteira. Quem não tem tudo paga o que tiver, sem dívida.
- **Planos:** com o atendente da recepção, de frente para a porta, com o E. Um por vez: dá para contratar de novo quando os usos acabam. Quem tem o Padrão pode passar para o Max antes, e perde os usos que sobraram.
- **Sair do jogo não adianta:** quem volta continua na maca (o tempo corre também fora). Quem sai caído volta já desmaiado.
- **Preso** que morre volta para a cela, sem conta e sem maca.
- São 5 macas na emergência; com todas ocupadas, usa os quartos do 2º andar.
- `/plano` (ou `/healthplan`) mostra os usos que faltam. **Staff:** `/healthplan check <jogador>` (moderador), `/healthplan give <jogador> <padrao|max>` e `/healthplan remove <jogador>` (administrador), que valem também para quem está offline; `/revive` levanta quem está caído ou na maca.
- **Staff, na maca** (coordenador): `/hospital` lista quem está desmaiado e quanto falta; `/hospital release <jogador>` tira da maca agora; `/hospital time <jogador> <segundos>` aumenta o tempo (`30`) ou diminui (`-30`), até 30 minutos.
- Macas, quartos e atendente são pontos do mapa (`/pontos edit`). Preços, tempos e usos ficam na chave `Hospital`.

## Corrida

O módulo [Sprint](src/modules/Sprint) faz correr 60% mais rápido que andar (25,6 em vez de 16 studs por segundo).

- **PC:** segure Shift. **Celular:** um toque no botão do raio liga e outro desliga. **Controle:** aperte o analógico esquerdo, do mesmo jeito.
- 100 de stamina duram **20 segundos** de corrida; 200, com a Academia, duram 40. Parado ou andando, ela enche em **10 segundos** (com sede, só até a metade).
- Se a stamina acaba, a barra fica vermelha, o jogador volta a andar e só corre de novo com 15.
- A barra aparece em cima da vida ao correr e some quando a stamina para de subir.
- Quem corre se inclina para a frente, e a câmera abre um pouco. `/sprint camera` desliga a câmera (fica salvo); quem pede menos movimento nas configurações do Roblox já começa sem ela.
- Não corre sentado, congelado nem com a velocidade mudada por outra regra (`/speed`, algemas).
- O servidor manda na velocidade e na stamina: o cliente só envia as teclas.
- A trava de câmera do Roblox, que também usa o Shift, fica desligada no jogo.
- Velocidade, duração e mínimo ficam no `Config` do módulo (chave `Sprint`); o tempo de encher, no `staminaFillSeconds` do `Vitals`.

## Veículos

Módulo [Vehicles](src/modules/Vehicles): dirigir (VOX-44). O primeiro modelo é o Vord Patroller, o SUV da polícia.

- **Entrar:** **E** perto da porta. O lado do motorista diz "Dirigir"; os outros, "Entrar". **F** sai, com o carro parado ou devagar.
- **Dirigir:** **W A S D** ou as setas (R2, L2 e o analógico no controle), **Espaço** é o freio de mão, **K** buzina, **L** farol e **O** pisca-alerta.
- **Viatura:** **J** liga as luzes, sem som; **B**, **N** e **M** são os três toques da sirene (Wail, Yelp e Priority; o mesmo de novo desliga) e **V** troca o padrão das piscadas. Uma caixa embaixo do velocímetro tem os mesmos botões. No controle, L1 liga as luzes e a seta para baixo passa os toques.
- **No toque:** o analógico vira, os pedais aceleram e freiam (parado, o freio dá ré) e os botões redondos são freio de mão, buzina, farol, luzes da viatura e sair.
- **Painel do carro,** embaixo à direita: velocidade, marcha e farol; a barra vermelha é o estado do carro e a amarela, a gasolina (as duas ficam cheias até o VOX-77). Em cima: a bota tira os passageiros (**P**), o cadeado tranca (**T**) e a interrogação mostra os controles (**I**), num teclado com as teclas coloridas. O celular (**X**) abre por cima do painel.
- **Trancar:** só o motorista, e ninguém mais entra. Quem está dentro sai quando quiser, e o carro destranca quando o motorista sai.
- **Ladeiras:** todo carro sobe as ruas da cidade, inclusive saindo parado, e não desce sozinho.
- **Atropelar:** até 44 km/h só empurra; acima disso tira vida pela velocidade e pode levar ao Hospital.
- **Staff** (coordenador, `vehicles.manage`): `/vehicle spawn <modelo>`, `/vehicle flip`, `/vehicle remove` e `/vehicle clear` (ou `/veiculo`).
- De quem é o carro, garagem e chave: VOX-76. Combustível e estrago: VOX-77.
- **Valores** no `Config` do módulo, ao vivo pela chave `Vehicles`. **Carro novo:** [src/modules/README.md](src/modules/README.md#veículos-vehicles).

## Queda

O módulo [Fall](src/modules/Fall) machuca quem cai de um lugar alto.

- Até **16 studs** (mais ou menos um andar) não acontece nada. Daí o dano cresce com a altura e chega a **100 de vida em 60 studs**. Quem tem vida extra da Academia aguenta um pouco mais.
- **Queda forte** (40 de vida ou mais): manca por 3 segundos, na metade da velocidade e sem correr. Os outros veem.
- Quem caiu vê a borda da tela vermelha por um instante, e quem está perto ouve a batida.
- **Não machuca:** pular, descer escada ou morro, cair na água, teleporte, voo da staff, elevador, acabar de nascer e descer devagar (paraquedas).
- O servidor mede a altura e tira a vida: o cliente não informa nada.
- Alturas, mancada e o liga e desliga (`enabled`) ficam no `Config` do módulo, ajustáveis ao vivo pela chave `Fall`.

## Tags em cima da cabeça

O módulo [Tags](src/modules/Tags) mostra os outros jogadores em duas linhas, sem fundo: em cima a profissão (`[Desempregado]` para quem não tem), na cor dela, e embaixo as etiquetas, o nível e o nome, como `[Admin] [VIP] [0] Chumiga`. O nome do Roblox fica escondido.

- **Tamanho:** fixo no mundo, então a tag diminui com a distância junto com o corpo.
- **Profissões:** ids e cores em [Jobs.luau](src/shared/Jobs.luau); o nome é o texto `core.job.<id>`.
- **Etiquetas:** as mesmas do chat, com a mesma ordem e as mesmas cores ([Marks.luau](src/modules/Chat/Shared/Marks.luau)). Uma nova, como Presidente, entra só ali e no `tagOrder`.
- **Distância:** até 60 studs (`distance`, chave `Tags`), e some atrás de paredes. Staff invisível não tem tag, e ninguém vê a própria.
- **"Ausente"** aparece em cima da profissão, e o balão de fala acima de tudo.
- **Tag especial** (administrador): `/tag set <jogador> <texto>` e `/tag reset <jogador>`. De 2 a 16 letras ou números, uma por minuto, com o filtro do Roblox. Fica salva e vale em todas as cidades.

## Som de passos

O módulo [Steps](src/modules/Steps) troca o som de passos do Roblox por um som para cada piso: grama, terra, areia, asfalto, calçada, madeira, metal, piso interno, pedra, água rasa e tapete.

- O som sai quando o pé encosta no chão na animação: andar, correr e mancar já têm o ritmo certo. Pousar de um pulo também faz som.
- **Os outros:** ouvidos a até 30 studs andando e 50 correndo. Staff invisível não faz som.
- **Volume:** `/passos volume` e um número de 0 a 100 (50 é o normal). É o mesmo controle do app Ajustes do celular. Vale só para quem mudou e fica salvo em todas as cidades.
- **Qual piso é qual** (`Shared/Floors.luau`): o material decide; nas peças lisas, o nome da peça. Para mudar um piso à mão no Studio, ponha o atributo `Passo` (texto) na peça ou no modelo dela, com o tipo: `grama`, `terra`, `areia`, `asfalto`, `calcada`, `madeira`, `metal`, `interno`, `pedra`, `agua` ou `tapete`.
- **Os sons** ficam em `Client/Sounds.luau`, com o nome de cada gravação. São todos do acervo gratuito do Roblox (Pro Sound Effects).
- Distâncias e o liga e desliga (`enabled`) ficam no `Config` do módulo (chave `Steps`).

## Celular

O módulo [Phone](src/modules/Phone) é o celular do jogo: **X** no PC, seta para cima no controle, ou o botão no toque.

- **Apps:** Perfil (nome, VIP, nível e XP, profissão, cargo, estado civil), Fitness (vida, stamina, fome, sede, Academia e descanso do treino), Banco (saldo, transferência, extrato e o caixa eletrônico mais perto) e Ajustes (som geral, som de passos, idioma e notificações).
- **Transferir pelo Banco:** escolha alguém da lista (os mais perto primeiro) ou digite o nome, ponha o valor e envie. São as mesmas regras do `/pay`: chega a quem está fora do jogo, com o limite por hora, e fica no `/logs`.
- **Na mão:** com ele aberto, o personagem segura um celular e olha para a tela. Todos por perto veem.
- Com ele aberto dá para andar, mas não correr. Ele fecha sozinho quando o jogador leva dano.
- **Notificações** aparecem no alto da tela mesmo com ele guardado; o tempo na tela é `noticeSeconds` (chave `Phone`).
- O relógio é o do jogo; a data é a de verdade. O papel de parede muda com a hora.
- **Ajustes** valem em todas as cidades e no Lobby.
- Como pôr um app novo: [src/modules/README.md](src/modules/README.md#celular-ctxphone).

## Nível, XP e ausência

O módulo [Level](src/modules/Level) conta o tempo ativo de cada jogador na cidade: **10 minutos = 1 XP, 6 XP = 1 nível**. Todo mundo começa no nível 0. O XP só guarda e mostra o progresso. Nível e XP são por cidade e por temporada.

- **Subir de nível:** aviso grande no centro, som curto e um brilho no personagem que os outros também veem (staff invisível: só ela vê).
- **Ausente:** depois de 10 minutos parado, o tempo para de contar, sem expulsar. O jogador recebe um aviso à esquerda e os outros veem "Ausente" em cima da cabeça dele. O próprio Roblox desconecta quem passa 20 minutos sem tocar em nada.
- **Conta como ativo:** andar, dirigir, usar um ponto de interação, falar no chat e, quando existir, usar o inventário. Pular no lugar, ser empurrado ou ser levado de carona não conta.
- **Horas globais** (todas as cidades, do módulo Cities, liberam as Experientes): também param enquanto a pessoa está ausente.
- **Jogador:** `/level` (ou `/nivel`) e `/playtime` (ou `/horas`). **Staff:** `/level set|add <jogador> <valor>` (administrador), `/playtime global set <jogador> <horas>` (dono) e `/afk check <jogador>` (ajudante). As mudanças valem também para quem está offline, quando entrar.
- **Tempos** no `Config` do módulo, ajustáveis ao vivo pela chave `Level`.
- **Para outros módulos:** [src/modules/README.md](src/modules/README.md#nível-e-ausência-level).

## Personagem e uniformes

Todos os jogadores têm o mesmo corpo: R15, um tamanho só, com o rosto, o cabelo e a roupa do avatar de cada um (módulo [Outfit](src/modules/Outfit)). Assim portas, bancos, veículos e uniformes servem em todo mundo. Asas, mochilas, espadas e outros acessórios grandes das costas, da cintura, do ombro e da frente não aparecem.

- **Uniforme:** cores no corpo e peças em bloco presas nele (jaleco, colete, quepe, distintivo...), sem nenhuma imagem enviada ao Roblox. A pessoa continua com o rosto e o cabelo dela; chapéus e roupas saem enquanto ela está de uniforme.
- **Vestiário:** no Hospital e na Delegacia, segurar o botão veste, e de novo tira. Só veste quem a regra da profissão deixa; enquanto as profissões não existem, só a staff (`outfit.any`).
- **Continua de uniforme** depois de morrer e renascer. Não é salvo: ao trocar de cidade a pessoa chega com a própria roupa.
- **Staff** (a partir de moderador, `outfit.manage`): `/outfit` (ou `/roupa`) lista os uniformes; `/outfit set <jogador> <uniforme>` e `/outfit reset <jogador>`.
- **Para outros módulos:** `Outfit.define`, `Outfit.rule`, `Outfit.wear`, `Outfit.remove`, `Outfit.current` e o evento `Changed(jogador, uniforme)`. Veja [como uma profissão declara o uniforme](src/modules/README.md#uniforme-de-uma-profissão-outfit).
- **Corpo, acessórios grandes e tempo da troca** no `Config` do módulo, ajustáveis ao vivo pela chave `Outfit`.

## Punições

Módulo [Punish](src/modules/Punish): `/warn`, `/unwarn`, `/kick`, `/mute`, `/tempmute`, `/unmute`, `/ban`, `/tempban`, `/unban`, `/jail`, `/unjail` e `/history` para a staff, e `/checkwarn` para todo jogador. Motivo obrigatório; valem no Lobby e em todas as cidades, com o jogador online ou offline.

- **Advertências:** cada `/warn` soma uma advertência ativa. Na 3ª, o jogador leva um tempban automático de 1 h e o contador zera. Esse ban vale mesmo quando quem advertiu não pode dar tempban, porque é regra do jogo. `/unwarn <jogador> [quantidade]` retira advertências (1 se não disser quantas), e `/checkwarn` mostra ao jogador quantas ele tem. O limite e a duração ficam na chave `Punish` do painel de Configs (`warnLimit`, `warnBanSeconds`).

- **Quem pune quem:** só cargo maior pune cargo menor. O dono pune qualquer um.
- **Limites de tempo:** os do cargo (`staff.mute.max`, `staff.jail.max`, `staff.tempban.max` em [Groups.luau](src/server/Permissions/Groups.luau)). Para sempre (`/mute`, `/ban`) só sem limite (administrador para cima).
- **Ban e tempban:** Ban API do Roblox (`Players:BanAsync`), com `BanningEnabled` ligado pelo Rojo. Derruba de qualquer servidor, pega contas alternativas e mostra o motivo e o tempo restante na tela de entrada. No Studio o ban não vale no jogo de verdade.
- **Mute:** a mensagem de quem está mutado não é entregue a ninguém, e ele recebe um aviso com o tempo e o motivo. Comandos continuam funcionando.
- **Prisão federal:** o tempo só corre jogando numa cidade. Enquanto o mapa não tem a cela, o jogo monta uma cela provisória bem acima do mapa; quando tiver, marque o chão da cela com a tag `VoxelJailCell`.
- **Histórico:** fica no perfil global de cada jogador (as 100 últimas). O `/history` mostra também o que foi aplicado enquanto ele estava offline. A ficha do painel mostra as advertências, o mute e a prisão.

## Denúncias

Módulo [Report](src/modules/Report). Qualquer jogador usa `/report <jogador> <motivo>` e vê as próprias denúncias, com o resultado, em `/myreports`. A staff (ajudante para cima) usa `/reports` para a fila (as mais antigas primeiro), `/reports view <id>` para as provas, `/reports claim <id>` e `/reports close <id> [nota]`.

- **Provas automáticas:** as últimas 20 mensagens de chat (até 5 min) de quem denunciou e do denunciado, já filtradas pelo Roblox; a posição dos dois; e quem estava a até 50 studs. Se o denunciado não está no servidor, vai sem as mensagens e a posição dele.
- **Limites:** uma denúncia por minuto, no máximo 3 abertas por jogador e a mesma pessoa só de novo depois de 10 min.
- **Avisos:** a staff online de todas as cidades e do Lobby recebe a denúncia nova no chat. Quem denunciou recebe o resultado com a nota, mesmo se estiver offline (aviso na próxima vez que entrar).
- **Guarda:** DataStore `Denuncias`, compartilhado. As abertas ficam até alguém fechar; as fechadas somem depois de 90 dias.
- **Configs:** chave `Report` no painel (limites, quantidade de provas, retenção).

## Utilidades de staff

Módulo [Staff](src/modules/Staff). Cada comando segue o cargo (padrões em parênteses) e os que mudam algo vão para o histórico.

- **Movimento:** `/tp <jogador>` vai até ele (ajudante); `/tp <a> <b>` leva um até o outro e `/bring <jogador>` puxa até você (coordenador). Funcionam só com quem está **nesta** cidade; se o jogador estiver em outra, o comando diz em qual.
- **Locais:** `/goto <local>` (ajudante). `/locais` lista, `/locais set <nome>` salva onde você está e `/locais del <nome>` apaga (coordenador). Valem em todas as cidades (o mapa é o mesmo) e só existem nas cidades.
- **Observação:** `/spectate <jogador>` assiste (sem nome, volta para você), `/vanish`, `/freeze` e `/unfreeze`, `/fly` (E sobe, Q desce) e `/speed <valor>` (0 = normal) (moderador).
- **Vanish:** personagem invisível, sem nome acima da cabeça, e fica ligado ao trocar de cidade. A lista padrão de jogadores do Roblox ainda mostra quem está em vanish; isso some quando tivermos a nossa lista (VOX-49).
- **Fly, speed e freeze** rodam na simulação do Server Authority, e o anti-trapaça não confere quem está voando ou com velocidade mudada.
- **Jogador:** `/heal`, `/kill` (só em cargo menor) e `/revive`, que levanta quem está caído ou na maca do [Hospital](#hospital) (coordenador); `/whois` mostra a mesma ficha do painel e `/seen` diz onde e quando o jogador foi visto (ajudante).
- **Comunicação:** `/announce <mensagem>` mostra um aviso na tela desta cidade, `-c <cidade>` em outra (moderador) e `-g` no começo da mensagem em todas (coordenador). `/broadcast` manda uma linha no chat de todas as cidades (coordenador). O chat da staff (`/sc`) é do módulo [Chat](#chat). Todo texto passa pelo filtro do Roblox.
- **Configs:** chave `Staff` no painel (`announceSeconds`, `maxSpeed`, `seenTickSeconds`).

## Estrutura

```
src/
  server/        → ServerScriptService.Server          (ponto de entrada, LiveConfig, City, Data, Permissions, AntiCheat, Commands e Markers)
  client/        → StarterPlayerScripts.Client         (ponto de entrada do cliente)
  shared/        → ReplicatedStorage.Shared            (código comum do núcleo)
  modules/<Nome>/
    Server/      → ServerScriptService.Modules.<Nome>
    Client/      → StarterPlayerScripts.Modules.<Nome>
    Shared/      → ReplicatedStorage.Modules.<Nome>
  tests/         → ServerStorage.Tests                 (executor, dublês e exemplos de teste)
  tools/         → ServerStorage.Ferramentas           (ferramentas do Studio: geradores da ilha e das ruas, cópias do mapa)
scripts/         → utilitários (gerar-projeto.ps1)
docs/            → documentos gerados (configs-painel.md)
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
