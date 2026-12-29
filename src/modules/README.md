# Módulos

Cada mecânica do jogo é um **módulo no estilo plugin**: uma pasta só, aqui em `src/modules/<Nome>`, dona da sua funcionalidade, com comandos, permissões, textos, configuração e dados próprios. O núcleo (`src/shared/Core`) carrega todos eles na ordem das dependências.

**Para criar um módulo:** copie a pasta `Hello`, troque o nome (pasta e `name` no manifesto), apague o que não usar e rode `.\scripts\gerar-projeto.ps1`.

## Partes de um módulo

| Arquivo | Vai para (no Studio) | O que é |
| --- | --- | --- |
| `Shared/init.luau` | `ReplicatedStorage.Modules.<Nome>` | **manifesto** (obrigatório) |
| `Server/init.luau` | `ServerScriptService.Modules.<Nome>` | runtime do servidor |
| `Client/init.luau` | `StarterPlayer.StarterPlayerScripts.Modules.<Nome>` | runtime do cliente |

Outros arquivos dentro de cada pasta viram filhos do módulo (por exemplo, `Server/Bank.luau` vira `Modules.<Nome>.Bank`). A lógica de jogo que roda com **Server Authority** (previsão no cliente) fica em `Shared/`, porque o servidor e o cliente carregam o mesmo código.

## O manifesto (`Shared/init.luau`)

Devolve uma tabela do tipo `Types.Manifest` (veja `src/shared/Core/Types.luau`):

| Campo | Para quê |
| --- | --- |
| `name` | igual ao nome da pasta |
| `dependencies` | módulos que precisam carregar antes, ex.: `{ "Economy" }` |
| `enabled` | `false` desliga por padrão |
| `Places` | onde o módulo roda: `{ "city" }` (padrão), `{ "lobby" }` ou os dois. No cliente e no servidor, `ctx.place` diz onde está, e no servidor `ctx.city` diz qual cidade (`{ id, season }`) |
| `Config` | valores padrão; o módulo lê em `ctx.config` (ajustáveis ao vivo, abaixo) |
| `ConfigRules` | limites de cada valor de `Config` (abaixo) |
| `Permissions` | nós `modulo.acao` → `{ description = "chave.de.texto", default = "grupo" }` (abaixo) |
| `Commands` | comandos `/` do módulo: argumentos, subcomandos, apelidos e permissões (veja "Comandos") |
| `DataSchema` | o que o módulo salva, por escopo, com versão e migrações (abaixo) |
| `Remotes` | comunicação cliente ↔ servidor (abaixo) |

## O runtime (`Server/init.luau` e `Client/init.luau`)

```lua
local Modulo = {}

function Modulo.init(ctx)  -- prepara: registra remotes, lê config. Não espera (yield).
end

function Modulo.start(ctx) -- começa a rodar, na sua própria thread. Pode esperar.
end

function Modulo.algumaCoisa() -- o resto é a API pública
end

return Modulo
```

O `ctx` traz: `name`, `side`, `manifest`, `config`, `configChanged`, `log` (logger com o nome do módulo), `net` (os remotes), `getModule(nome)` (a API de uma dependência **declarada**) os textos (`text`, `plural`, `language` e `languageChanged`, abaixo) e, no servidor, `perms` (permissões), `guard` (anti-trapaça) e `data` (os dados salvos do módulo), também abaixo.

## Textos

Nenhum texto que o jogador vê fica escrito no código. Os textos do módulo ficam numa seção dele em `src/shared/Lang/pt_br.txt` e `en_us.txt`:

```
# ---------------------------------------------------------------- Hello
hello.greeting = Olá, {name}!
hello.seen.one = Você já recebeu {count} cumprimento
hello.seen.other = Você já recebeu {count} cumprimentos
```

- **Chaves** com o prefixo do módulo (`hello.`), nos dois arquivos, com as mesmas `{variáveis}`. Inclui as descrições de permissões e comandos. O teste de contrato (`src/tests/Modules.spec.luau`) barra o que fugir disso.
- **Usar:** `ctx.text("hello.greeting", { name = "Ana" }, alvo)`. O `alvo` é um `Player` (o texto sai no idioma dele), um idioma (`"en"`) ou nada (no cliente, o jogador local; no servidor, pt-br). No servidor, **sempre** passe o jogador que vai ler.
- **Plural:** `ctx.plural("hello.seen", quantidade, valores, alvo)` escolhe `.one` (1) ou `.other` (o resto), e `.zero` se existir; a quantidade vira `{count}`.
- **Troca de idioma:** `ctx.languageChanged` dispara na hora; no cliente, redesenhe os textos da tela. `ctx.language(alvo)` diz o idioma atual.
- **Mensagem para vários jogadores:** monte o texto para cada um (veja o `Greeted` do Hello).
- **Telas:** fonte, cores e cantos vêm do guia de estilo (`ReplicatedStorage.Shared.Style`, veja o README principal). Os textos já chegam traduzidos; deixe `AutoLocalize` desligado nos `TextLabel` para a tradução automática do Roblox não mexer neles.

Eventos públicos usam `Core.Signal`: `Modulo.AlgoAconteceu = Signal.new()`, e quem ouve faz `:Connect(fn)`.

## Dados salvos

O módulo declara no manifesto o que salva, em até três escopos (veja o README principal):

```lua
DataSchema = {
	version = 2,                      -- suba a cada mudança de formato
	player = { greetingsReceived = 0 }, -- do jogador nesta cidade e temporada
	global = { ... },                 -- do jogador em todas as cidades
	city = { ... },                   -- estado da cidade
	migrations = {                    -- chave = versão de destino
		[2] = function(section, scope) section.total = section.count or 0; section.count = nil; return section end,
	},
},
```

- **Só o que dá para salvar:** texto, número, booleano, buffer e tabelas (lista sem buracos ou dicionário com chaves de texto). Vector3, CFrame, Instance e funções são recusados no carregamento.
- **No servidor:** `ctx.data.player(p)`, `ctx.data.global(p)` e `ctx.data.city()` devolvem **a seção do módulo** (uma tabela; mude direto nela) ou `nil` se ainda não carregou. Cada módulo só enxerga e escreve na sua seção.
- **Esperar os dados:** `ctx.data.onPlayerReady(fn)`, `ctx.data.waitForPlayer(p, segundos)`, `ctx.data.onCityReady(fn)` e `ctx.data.isReady(p)`.
- **Gravar já:** `ctx.data.saveNow(p)` depois de algo importante.
- **Gravar e ter certeza:** `ctx.data.savedAsync(p, "global", function(stored) return ... end)` grava e espera até a seção gravada no banco passar na conferência. É o que protege as compras com Robux.
- **Campo novo:** basta pôr no `DataSchema` com o valor padrão; quem já tinha perfil recebe o padrão ao entrar.
- **Mudou o formato:** suba `version` e escreva a migração. Se ela der erro, o módulo fica sem os dados daquele perfil (nada é perdido) e o console mostra o motivo.
- **Testes:** `Helpers.makeContext` traz um `ctx.data` falso em memória (`Helpers.fakeData`), com `unready(p)` para simular dados que ainda não carregaram. Para operações: `data.online[userId] = player` faz o jogador receber na hora; `data.sent` lista o que foi mandado.

### Jogadores offline, em outro servidor e transações

Para mexer nos dados de **qualquer** jogador (venda de casa, pagamento, punição), nunca leia e grave por fora: mande uma operação.

```lua
-- No init: como o módulo aplica uma operação na própria seção.
ctx.data.onMessage(function(player, section, body, scope)
	if section.money + body.add < 0 then
		return "saldo insuficiente" -- texto = recusada (o motivo)
	end
	section.money += body.add -- nada/true = aplicada; false = tentar depois
end)

-- Mandar: online aqui aplica na hora; em outro servidor chega ao vivo; offline espera no perfil.
local ok, problem, id = ctx.data.sendAsync("player", userId, { add = 500 }, {
	id = "salario-123", -- opcional: repetir o mesmo ID não aplica de novo
	notice = { key = "economy.paid", args = { amount = 500 } }, -- aviso ao jogador
})

-- Duas pontas: se a segunda falhar, a primeira é desfeita com o undo.
local ok, problem = ctx.data.transactAsync({
	{ scope = "player", userId = comprador, body = { add = -preco }, undo = { add = preco } },
	{ scope = "player", userId = vendedor, body = { add = preco }, notice = { key = "property.sold", args = { price = preco } } },
})
```

- **Ordem dos passos:** ponha primeiro o que pode ser recusado e é de quem está aqui (o saldo do comprador). Um passo de quem está offline só é aplicado quando ele entra, então não pode ser recusado na hora: dar dinheiro, sim; tirar dinheiro de quem está offline, só se puder ficar negativo.
- **Avisos:** o jogador vê no chat, na hora ou quando entrar, no idioma dele. A chave vai nos arquivos de idioma do módulo. Para dinheiro, mande `{ money = 500 }` na variável: vira `$500` no formato do idioma dele. Para um nome que muda com o idioma, mande a chave: `{ text = "core.job.medico" }`.
- **Levar o jogador a outro servidor:** `ctx.data.releaseAsync(player)` grava e solta todos os dados dele e espera a gravação; `ctx.data.releaseCityAsync()` faz o mesmo com o perfil da cidade. Só para quem vai teleportar (é o que o restart das cidades usa): depois disso, nenhum módulo vê mais esses dados neste servidor.
- **Ler o perfil de outro jogador (só leitura):** `local section, pending, online = ctx.data.peekAsync("global", userId)` devolve uma cópia da seção do módulo (online aqui ou offline), os corpos das operações que ainda esperam na fila dele e se ele está com o perfil aberto em algum servidor agora. Use para mostrar (ex.: `/history`); para mudar, mande uma operação.
- **Outra cidade (`-c`):** `peekAsync("player", userId, { id = "geral-2", season = 1 })` lê o perfil de lá, `sendAsync` aceita `city = { id, season }` nas opções e `ctx.data.peekCityAsync(cidade)` lê uma cópia do estado dela (sem argumento, o desta). A temporada vem de `ctx.getModule("Cities").seasonAsync(id)`. O estado de outra cidade não pode ser mudado daqui.
- **Transação que não pôde ser desfeita** aparece no console como erro e em `registry.data.unfinished()` para a staff.

## Permissões

Cada módulo declara as suas permissões no manifesto, no formato `modulo.acao` (só letras minúsculas, números e `_`), e diz qual é o **menor grupo** que recebe cada uma (os de cima herdam):

```lua
Permissions = {
	["eco.balance"] = { description = "eco.perm.balance", default = "default" },             -- todo jogador
	["eco.balance.others"] = { description = "eco.perm.balanceOthers", default = "coordenador" },
	["eco.give"] = { description = "eco.perm.give", default = "administrador" },
	["eco.cash"] = { description = "eco.perm.cash" },                                        -- sem default: só o dono
},
```

- **Grupos padrão:** `default` → `vip`; `default` → `ajudante` → `moderador` → `coordenador` → `administrador` → `dono`.
- **Ação em outro jogador:** declare o nó com `.others` (ex.: `eco.balance.others`) e confira os dois.
- **No servidor:** `ctx.perms.has(p, "eco.give")` e `ctx.perms.limit(p, "staff.tempban.max")` (limites por cargo, em segundos).
- **Cargo de alguém:** `local weight, owner = ctx.perms.rankAsync(playerOuUserId)` dá o peso do maior grupo (mesmo offline; `nil` se não deu para ler) e se é dono.
- **Só cargo abaixo:** `ctx.perms.outranksAsync(quemAge, alvo)` devolve `true` se quem age tem cargo maior (o dono age em qualquer um), `false` se não, e `nil` se não deu para ler. Use em tudo que a staff faz com outro jogador.
- **Cargos de profissão:** `ctx.perms.defineRole("pm.comandante", { nodes = { ["pm.fire"] = true } })` no `init` e `ctx.perms.setRole(p, "pm.comandante", true/false)` quando o jogador entra e sai do cargo.
- **Testes:** `Helpers.makeContext` traz um `ctx.perms` falso: ninguém tem nada até `ctx.perms.grant(p, nó)`.
- **Contrato:** o teste dos módulos barra nó fora do formato, nó que não começa com o nome do módulo e `default` que não é um grupo padrão.

## Segurança: o cliente só pede

O servidor é a autoridade. Todo handler de remote confere, antes de agir:

- **Permissão:** `ctx.perms.has(player, "modulo.acao")`.
- **Distância:** `ctx.guard.near(player, alvo, maxStuds)` (alvo: Vector3, BasePart ou Model). Longe demais devolve `false` e sinaliza para a staff.
- **Cooldown:** `ctx.guard.cooldown(player, "comprar", 2)` devolve `false` se for cedo demais (sem sinalizar).
- **Saldo, estoque, estado:** sempre lidos no servidor, nunca do que o cliente mandou.
- **O que for impossível** (dinheiro negativo, item duplicado): `ctx.guard.flag(player, "money", "detalhe")`.
- **Teleporte feito pelo jogo:** chame `ctx.guard.allowTeleport(player)` antes, para não virar sinalização.
- **Movimento liberado:** `ctx.guard.exempt(player, "fly", true)` faz o anti-trapaça parar de conferir o movimento dele (voo, velocidade da staff); com `false`, volta a conferir depois de uma folga. Saindo do jogo, a dispensa some.
- **Testes:** `Helpers.makeContext` traz um `ctx.guard` falso (`guard.far[player] = true` faz o `near` falhar; `guard.flags` lista o que foi sinalizado).

## Mecânicas de movimento (Server Authority)

Mecânica que mexe no personagem, em veículos ou em física (correr, dirigir, atirar) **não** vai no runtime do módulo: vai num grupo da simulação compartilhada, em `src/modules/<Nome>/Shared/Simulation.luau`. O núcleo junta os grupos dos módulos carregados e roda tudo numa única `BindToSimulation`, nos dois lados.

```lua
local group = {}
group.Actions = { -- input: criado pelo servidor num InputContext único debaixo de cada jogador
	{ Name = "HornAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.K, Enum.KeyCode.ButtonY } },
}
function group.Start() end -- preparação, fora da simulação
function group.SimulatePlayer(player, humanoid, root, context, deltaTime) end -- a cada passo, por jogador
function group.Simulate(deltaTime) end -- a cada passo, uma vez
return group
```

- **Dentro da simulação:** estado em atributos do HumanoidRootPart (nunca no Player nem em variáveis), `time()` em vez de `os.time`, `Random` com semente em vez de `math.random`, sem `task.wait`, `Health`, `Destroy`, `Sound:Play` nem RemoteEvents.
- **Nomes de ação** terminam em `Action`, são únicos no jogo e nunca `JumpAction`.
- **Ligar pelo servidor:** o runtime marca um atributo no HumanoidRootPart e o grupo aplica a cada passo. Exemplo: `Staff/Shared/Simulation.luau` (fly, speed e freeze).
- **Mexer nas juntas do personagem** (`Transform`) só aparece se for feito dentro da simulação, que roda depois da animação. Use `Shared/Core/Pose.luau`: `Pose.layer()` muda uma junta por cima da animação e `Pose.others` faz o mesmo nos outros jogadores perto. Exemplos: `Sprint/Shared/Lean.luau` e `Fall/Shared/Limp.luau`.
- **O grupo só pode ter** `Actions`, `Start`, `SimulatePlayer` e `Simulate`; constantes e funções de apoio vão em outro arquivo (ex.: `Rules.luau`).
- O guia completo é a skill `rbx-server-authority` do Studio.

## Remotes

Declarados no manifesto. O núcleo cria tudo e confere o que chega do cliente **antes** de o módulo ver:

```lua
Remotes = {
	Comprar = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 5, per = 10 } },
	Aviso = { kind = "event", from = "server", args = { "string" } },
}
```

- **Tipos aceitos:** `string` (até 1000 caracteres), `number` (sem NaN nem infinito), `integer`, `boolean`, `table`, `Instance`, `Vector3`, `CFrame`, `Color3`, `EnumItem`, `any`. Termine com `?` para opcional.
- **Recusados:** tipo errado, argumento faltando ou sobrando, chamadas acima do limite (padrão: 10 por segundo por jogador) e o cliente disparando um evento que só o servidor envia. Cada recusa dispara `Net.Rejected` para o anti-trapaça (VOX-10).
- **Servidor:** `ctx.net:handle(nome, fn)`, `ctx.net:on(nome, fn)`, `ctx.net:fire(nome, jogador, ...)`, `ctx.net:fireAll(nome, ...)`.
- **Cliente:** `ctx.net:invoke(nome, ...)`, `ctx.net:fire(nome, ...)`, `ctx.net:on(nome, fn)`.
- Tabelas (`table`) chegam sem conferência do conteúdo: o módulo precisa validar cada campo.

## Configuração ao vivo

Preços, salários e tempos ficam em `Config` e podem mudar **sem republicar o jogo**.

```lua
Config = { salary = 100, mode = "normal", spawnSlots = 4, cheatLimit = 30 },
ConfigRules = {
	salary = { description = "Salário por hora", min = 0, max = 100000, integer = true },
	mode = { description = "Modo da economia", oneOf = { "normal", "evento" } },
	spawnSlots = { description = "Vagas de spawn", restart = true },
	cheatLimit = { description = "Limite do anti-trapaça", private = true },
},
```

- **O tipo vem do padrão** (número, texto, verdadeiro/falso ou objeto). Regras: `description` (**obrigatória**: o que o valor faz, aparece no painel), `min`, `max`, `integer`, `oneOf`, `private` (não vai para o cliente, ex.: limites do anti-trapaça) e `restart` (não muda ao vivo; vale no próximo início do servidor).
- **Mudou `Config`?** Gere de novo o [docs/configs-painel.md](../../docs/configs-painel.md) com `ConfigTemplate.markdown` e compare o painel com `ConfigTemplate.compare` (o contrato em `src/tests/Modules.spec.luau` já barra campo sem descrição).
- **No painel do Roblox** (Creator Hub → a experiência → Configs), cada módulo tem **uma chave com o nome dele** e um objeto JSON só com o que muda. Ex.: chave `Hello`, valor `{ "maxNameLength": 5 }`. Uma chave por módulo porque o Roblox aceita no máximo 100 chaves por experiência.
- **Ajuste inválido** (tipo errado, fora da faixa, chave que não existe) é ignorado e aparece no console com o motivo; o valor segue o padrão.
- **No módulo:** leia `ctx.config.x` **na hora de usar**, não copie para uma variável no `init`: a tabela é atualizada no lugar. Se o módulo guarda algo calculado a partir da config, recalcule em `ctx.configChanged:Connect(function(chaves) ... end)`.
- **No cliente,** `ctx.config` recebe os mesmos valores do servidor (menos os `private`), e `configChanged` também dispara.
- **Comandos:** `/config get <módulo>[.chave]`, `/config set <módulo>.<chave> <valor>` (vale só neste servidor até reiniciar) e `/reload config` (busca de novo no Roblox). Por baixo, usam `registry.config.get/set/clear/reload`.

## Comandos

Os comandos ficam em `Commands` no manifesto, como uma árvore. O servidor trata cada um com `ctx.commands.on`:

```lua
-- Shared/init.luau
Commands = {
	eco = {
		description = "eco.cmd.eco",
		permission = "eco.balance", -- os subcomandos herdam, se não tiverem a sua
		aliases = { "economia" },
		subcommands = {
			give = {
				description = "eco.cmd.give",
				icon = "💸", -- emoji antes da descrição no painel (os subcomandos herdam)
				permission = "eco.give",
				args = {
					{ name = "target", type = "player" },
					{ name = "amount", type = "number", min = 1 },
					{ name = "account", type = "choice", options = { "money", "cash" }, optional = true },
				},
				city = true, -- aceita [-c cidade]
				log = true, -- vai para o histórico da staff
			},
		},
	},
},

-- Server/init.luau, no init
ctx.commands.on("eco give", function(call)
	-- call.args.target = { userId, name, player? } (player = nil se estiver offline)
	call.ok("eco.given", { name = call.args.target.name, amount = call.args.amount })
end)
```

- **Tipos de argumento:** `string` (uma palavra), `text` (o resto da linha, só no fim), `player`, `city`, `choice` (`options`), `integer` e `number` (`min`, `max`), `duration` (em segundos), `boolean` (sim/não) e `list` (`of` = tipo dos itens, separados por vírgula). `label` troca o nome mostrado no uso por uma chave de texto. Um `choice` opcional no meio pode ficar de fora: em `/eco give Ana 500 prêmio`, a palavra vai para o argumento seguinte.
- **Respostas:** `call.reply` (normal), `call.ok` (deu certo), `call.fail` (erro), com chave de texto e variáveis; `call.raw` para listas já montadas; `call.text` traduz para quem rodou.
- **Regras (o teste de contrato barra):** nomes em minúsculas; toda parte com `description` que existe nos textos; toda permissão declarada em `Permissions` do próprio módulo; opcionais só no fim; com subcomandos, os argumentos antes deles não podem ser opcionais nem `text`.
- **Emoji:** todo comando ganha um `icon` (pode repetir entre comandos). Ele aparece antes da descrição no painel de admin. Sem `icon`, o comando usa o de cima; sem nenhum, aparece 🔹.
- **Erros no código do comando** não derrubam nada: quem rodou vê "algo deu errado" e o erro fica no console.
- **Histórico:** marque com `log = true` todo comando que muda algo (dar dinheiro, punir, mexer em dados). Ele vai para o `/logs` com autor, alvo, argumentos, cidade e resultado. Se tiver um argumento `reason`, ele vira o motivo da linha.

## Histórico de eventos (`ctx.audit`)

Para eventos importantes que não são comandos (venda de imóvel, transação grande, morte em combate):

```lua
ctx.audit.record("imovel.venda", { player = vendedor, target = comprador, amount = 250000, detail = "Casa 12" })
```

`player` e `target` aceitam um `Player` ou `{ userId, name }`. Grave só o que a staff vai querer auditar: cada linha fica guardada por `retentionDays` (90 dias por padrão).

## Chat (`ctx.chat`)

O Roblox aceita um só `ShouldDeliverCallback` por canal, então quem olha o chat é o núcleo ([src/server/Chat](../server/Chat)) e os módulos se inscrevem:

- **Bloquear a entrega:** `ctx.chat.canDeliver(function(senderId, recipientId, message) return false end)` não entrega a mensagem (é o mute do Punish). Roda uma vez por quem recebe: precisa ser rápido e não pode esperar.
- **Ver cada mensagem:** `ctx.chat.onMessage(function(player, text, channel) end)` roda uma vez por mensagem (são as provas das denúncias). O texto vem **sem filtro**: nunca mostre a outro jogador sem passar pelo `TextService`.
- **Avisar a staff:** `ctx.commands.notify("modulo.permissao", "modulo.texto", args)` manda uma linha no chat de todos deste servidor com a permissão. Para as outras cidades, publique pelo MessagingService e chame o `notify` ao receber.
- **Etiquetas e facção:** com `Chat` em `dependencies`, `ctx.getModule("Chat").setJob(player, "medico")` põe a profissão antes do nome (ids e cores em `src/shared/Jobs.luau`) e `setFaction(player, id)` diz quem se ouve no `/f` (`nil` tira). O cargo e o VIP vêm sozinhos dos grupos. O chat e a tag em cima da cabeça mudam na hora. Uma etiqueta nova entra em `Chat/Shared/Marks.luau` e no `tagOrder`.
- **Conversa entre jogadores** só pelos canais do Chat, nunca por remote ou MessagingService: é regra do Roblox. Aviso de mão única da staff ou do sistema pode.
- **Achar um jogador pelo nome fora de um comando:** `ctx.commands.resolveAsync(texto)`, no servidor, aceita o mesmo que um argumento `player` (nome, apelido ou ID, mesmo fora do jogo) e devolve o alvo, ou `nil`, a chave do erro e os argumentos.
- **Linha do sistema no cliente:** `ctx.commands.line(texto, "info" | "ok" | "error" | "warn")`.
- **Testes:** `Helpers.makeContext` traz um `ctx.chat` falso: `ctx.chat.say(player, "oi")` e `ctx.chat.delivers(senderId, recipientId, mensagem?)`.

## Painel de admin (`ctx.panel`)

- **Aba do módulo:** sai sozinha dos comandos. Todo comando de staff (permissão com grupo padrão `ajudante` ou acima, ou só do dono) que a pessoa pode rodar vira um formulário. O título da aba é o texto `<módulo>.panel.tab` (ex.: `cities.panel.tab = Cidades`); sem ele, aparece o nome do módulo.
- **Ações rápidas na ficha:** todo comando com um argumento `player` aparece na ficha do jogador, com ele já preenchido.
- **Linhas na ficha** (no painel e, com o VOX-17, no `/whois`):

```lua
ctx.panel.profile(function(target, viewer)
	-- target = { userId, name, player? } (player = nil se não está neste servidor)
	return { { label = ctx.text("eco.profile.balance", nil, viewer), value = "$1.500" } }
end)
```

Devolva `nil` quando não houver nada a mostrar. Se a função der erro, a ficha sai sem as linhas do módulo e o erro vai para o console.

- **Ler a ficha pelo código:** `local profile, problem, args = ctx.panel.profileAsync(quemVê, "nome ou UserId")` devolve `{ userId, name, online, lines = { { label, value } } }`, com as mesmas regras do painel. É o que o `/whois` usa.

## Pontos no mapa (`ctx.markers`)

Toda posição e todo valor que a staff pode querer mudar (onde fica a entrega, o preço do ponto de venda, se está ligado) ficam num **ponto** do mapa, nunca no código. O Hello tem o exemplo completo.

**1. Declare os tipos de ponto no manifesto** (`Markers`), com os campos de cada tipo:

```lua
Markers = {
	venda = {
		description = "loja.marker.venda", -- chave de texto
		min = 1, -- quantos precisam existir no mapa (o validador avisa)
		fields = {
			produto = { type = "string", default = "Água", max = 40 },
			preco = { type = "number", default = 10, min = 1, max = 1000000, integer = true },
			ativo = { type = "boolean", default = true },
		},
	},
	entrega = { description = "loja.marker.entrega" }, -- tipo sem campos: só a posição
},
```

Tipos de campo: `string` (`max`, padrão 200 letras), `number` (`min`, `max`, `integer`), `boolean` e `choice` (`options`). Nomes de tipo em minúsculas (`a-z`, `0-9`, `_`). Os campos `modulo`, `tipo` e `id` são reservados. Tipo errado no manifesto: o módulo não carrega e o motivo aparece no console.

**2. Coloque os pontos no Studio** (convenção):

- Uma peça invisível e ancorada (`Transparency = 1`, `CanCollide`, `CanTouch` e `CanQuery` desligados) em `Workspace/Marcadores/<Módulo>/`. O nome da peça é o próprio id.
- Etiqueta (Tags) **`Marcador`** e os atributos `modulo` (nome do módulo, ex.: `Hello`), `tipo` (ex.: `placa`) e `id`.
- **id único no jogo todo**, no formato `<módulo>-<tipo>-<n>` em minúsculas: `transportador-entrega-3`, `loja-venda-1`. É o id que a staff usa nos comandos e que fica nos ajustes salvos; não troque o id de um ponto que já foi ajustado no jogo.
- Os campos do tipo também podem ir como atributos (é o valor inicial). Sem atributo, vale o `default`.
- Mover o ponto é só arrastar a peça no Studio e publicar.

**Pontos que já vêm com os prédios.** Os prédios do mapa já trazem os pontos deles (caixa do banco, maca, cela, bomba do posto...), com a etiqueta `PontoDoPredio`, o `tipo` e um `id` único (`banco-caixa-1`, `hotel-porta_do_quarto-301`). Não crie outra peça: diga no tipo de ponto qual é o do prédio, com `building` (um nome ou uma lista):

```lua
Markers = {
	saque = { description = "banco.marker.saque", min = 1, building = { "caixa", "atm" } },
	quarto = {
		description = "hotel.marker.quarto",
		building = "porta_do_quarto",
		fields = { quarto = { type = "number", default = 0 } }, -- o atributo que o prédio já traz
	},
},
```

Daí em diante eles são pontos do módulo como os outros (`ctx.markers.get("saque")`, `/pontos set`...). Cada tipo de prédio é de um módulo só; os outros leem com `ctx.markers.of`. Pontos que ninguém declarou ficam quietos. A lista de tipos de cada prédio está em `src/tools/README.md`.

**3. Use no runtime** (os pontos estão prontos no `start`):

```lua
function Loja.start(ctx)
	for _, ponto in ctx.markers.get("venda") do
		-- ponto = { id, module, kind, part, position, fields = { produto, preco, ... } }
		criarVenda(ponto)
	end
	ctx.markers.onAdded(criarVenda) -- ponto novo (a staff criou com /pontos edit, ou o Studio com o jogo rodando)
	ctx.markers.onRemoved(tirarVenda)
	ctx.markers.onChanged(function(ponto, campo)
		-- a staff mudou um campo (/pontos set), em qualquer servidor: ponto.fields já tem o valor novo
		-- campo == nil: o ponto mudou de lugar (/pontos edit); refaça o que depende de ponto.position
	end)
end
```

Também: `ctx.markers.all()` (todos do módulo), `ctx.markers.find(id)` (de qualquer módulo) e `ctx.markers.of("OutroModulo", "tipo")`. Leia `ponto.fields` **na hora de usar** (o preço pode ter mudado). Ponto pode ser criado, movido e apagado com o jogo aberto: guarde as coisas pelo `ponto.id`, trate `onRemoved` e nunca copie a posição para usar depois. Texto de campo `string` já chega filtrado pelo Roblox quando vem do jogo.

**4. Ajustes no jogo:** a staff vê e muda os campos com `/pontos` (veja o README principal). Com `/pontos edit` ela também move, gira, cria e apaga pontos dentro do jogo. Quem pode ajustar os pontos de um módulo: `markers.edit.<módulo>` (ex.: `markers.edit.hello`; administrador para cima por padrão; `markers.edit.*` para todos). Ponto em que o jogador interage (atendente, círculo no chão, placa ou botão): veja [Pontos de interação](#pontos-de-interação-ctxinteract).

**5. Validador:** no Studio, sem dar Play, na barra de comandos:

```lua
require(game.ServerScriptService.Server.Markers).validateStudio()
```

Lista pontos sem id, com id repetido, de módulo ou tipo desconhecido, com campo fora da regra ou com atributo que o tipo não tem, e tipos com menos pontos que o `min`. No jogo, `/pontos check` faz o mesmo e mostra também os ajustes de pontos que saíram do mapa.

## Pontos de interação (`ctx.interact`)

Comprar, vender, pegar um trabalho, entregar: o jogador interage sempre do mesmo jeito, no PC, no controle e no celular. O módulo só diz **o que acontece**; o núcleo desenha o ponto, mostra o botão, abre o menu padrão e confere no servidor a distância, se o jogador está vivo e se está dirigindo.

| Estilo | O que aparece | Como usa |
|--------|---------------|----------|
| `npc` | atendente parado, com o nome em cima | E (controle: X), clique ou toque |
| `placa` | placa com título, texto e preço | E (controle: X), clique ou toque |
| `circulo` | círculo de luz no chão | entrar nele; sair fecha o menu |
| `botao` | só o botão, perto do ponto | E ou toque; com `hold`, segurar |

A cor diz o tipo: `trabalho` (amarelo), `comercio` (verde), `crime` (vermelho) e `governo` (azul).

**1. No manifesto**, use `Interaction.fields`. Ele cria os campos `estilo`, `cor`, `titulo`, `texto` e `ativo`, iguais em todo módulo; o segundo argumento são os campos do seu ponto:

```lua
Markers = {
	venda = {
		description = "loja.marker.venda",
		fields = Interaction.fields({ estilo = "npc", cor = "comercio" }, {
			preco = { type = "number", default = 10, min = 1, max = 1000000, integer = true },
		}),
	},
},
```

**2. No runtime**, um `on` por tipo de ponto, no `start`:

```lua
ctx.interact.on("venda", {
	style = "npc", -- vale se o ponto não disser outro no campo estilo
	title = "loja.point.venda", -- chave de texto: o nome do atendente
	icon = "🥤",
	look = { camisa = "branco", colete = "verde", chapeu = "bone" }, -- roupa (cores de Style.World)
	use = function(player, point)
		return {
			title = ctx.text("loja.menu.title", nil, player),
			options = {
				{ id = "agua", icon = "💧", name = ctx.text("loja.agua", nil, player), price = point.fields.preco },
			},
		}
	end,
	choose = function(player, point, optionId)
		-- cobrar e entregar aqui, com as conferências do módulo
		return ctx.text("loja.comprou", nil, player)
	end,
})
```

Se o texto do botão muda de um ponto para outro, use `view`, que recebe os campos do ponto:

```lua
action = "shop.action", -- "{item}: {price}"
label = true, -- é um rótulo: com hold, não ganha o "Segure para"
view = function(fields)
	-- "@chave" vira o texto no idioma do jogador, e price vira dinheiro; active = false desliga o ponto
	return { args = { item = `@inventory.item.{fields.produto}`, price = 10 }, active = true }
end,
```

`view` recebe também o id do ponto, para desligar só aquele (a Academia desliga o aparelho em uso).

Mudou algo que não é campo do ponto, como o preço? `ctx.interact.refresh("venda")`.

O que `use` e `choose` devolvem:

- **um menu** (tabela): abre, ou troca o que está aberto;
- **um texto**: aviso no alto da tela; o menu, se houver, continua aberto;
- **`nil`**: fecha o menu.

Opção do menu: `id`, `name`, e se quiser `icon`, `detail`, `price`, `button` (o texto do botão; sem ele é "Comprar" com preço e "Escolher" sem) e `enabled = false` (apagada, não dá para escolher). Até 60 opções; dali em diante, divida em menus.

Outros campos do `on`: `text`, `color`, `action` (chave de texto do botão, ex.: "Abastecer"), `hold` (segundos segurando), `reach` (alcance em studs), `vehicle = true` (vale dirigindo, ex.: bomba do posto) e `offset` (`CFrame` a partir do ponto, para afastar o atendente do balcão). `ctx.interact.close(player)` fecha o menu aberto por um ponto do módulo.

**Regras:**

- O servidor só aceita opção que ele mesmo ofereceu, com o jogador ainda perto. Mesmo assim, **saldo, vaga e estoque são conferidos no `choose`**: podem ter mudado com o menu aberto.
- Leia o preço de `point.fields` na hora. Quando a staff muda um campo com `/pontos set`, o ponto muda na tela de todos e o menu dele fecha, para ninguém pagar o preço antigo.
- `titulo` e `texto` escritos no ponto vencem os do módulo e não são traduzidos; vazios, valem as chaves de texto.
- `ativo = false` desliga o ponto: ele some (a placa fica cinza) e o servidor recusa.
- `hold` é uma demora na tela, não uma prova: o servidor só garante o intervalo entre duas ações de segurar. Ação que dá dinheiro precisa do próprio limite.
- Com um `ProximityPrompt` do Roblox na tela (botão do elevador), o nosso botão espera, porque a tecla é a mesma.

**Quem usou:** o sinal `ctx.interact.used` (servidor) dispara com o jogador a cada ação aceita, de qualquer módulo. O Level usa para saber quem está ativo.

**No cliente**, `ctx.interact` serve para o que não é ponto do mapa: `ctx.interact.source(function(position, humanoid) return { key, position, distance, text, use } end)` oferece algo ao mesmo botão (ganha o mais perto; `nil` = nada por perto) e `ctx.interact.notice(texto)` mostra o aviso no topo da tela. Quem abre uma janela própria num ponto (o Eco, no caixa eletrônico) chama `ctx.interact.window(fechar)` ao abrir e `ctx.interact.window(nil)` ao fechar: o botão do ponto some e o E fecha a janela. O módulo Doors usa os dois; o servidor confere tudo de novo. `ctx.interact.caption("gym.action", function(point) return texto end)` troca o texto do botão dos pontos com aquela chave em `action` enquanto a função devolver algo (o Gym mostra nele o tempo que falta para treinar de novo).

**Nos testes**, `ctx.interact` é falso (`Helpers.fakeInteract`): `ctx.interact.use(player, "venda", { preco = 10 })` e `ctx.interact.choose(player, "venda", { preco = 10 }, "agua")` devolvem o que o módulo respondeu. O Hello tem um ponto de cada estilo, ao lado do spawn da praça na DEV.

## HUD (`ctx.hud`)

A tela do jogo é uma só, desenhada pelo núcleo (`src/client/Hud`). Cada parte dela é um **encaixe**: o módulo pega o encaixe dele e diz o valor; lugar, tamanho, PC, celular e recorte da tela são problema do núcleo. Encaixe sem valor não aparece, então módulo desligado não deixa buraco.

```lua
-- cliente
local fome = ctx.hud.slot("fome") -- pega o encaixe (um módulo por encaixe; pegar um ocupado dá erro)
fome.set({ value = 72 })
fome.set({ value = 14, alert = true }) -- nível crítico: fica vermelha e o ícone pisca
fome.clear() -- some, e continua sendo seu
fome.release() -- devolve
```

| Encaixe | O que `set` recebe |
|---------|--------------------|
| `vida`, `fome`, `sede`, `sprint` | `{ value, max?, mark?, alert? }`: `max` é 100 se faltar, e a barra termina sempre no mesmo lugar; `mark` põe um risco num valor (100 com bônus da Academia, 50 com fome). Sem módulo, `vida` mostra a do personagem |
| `mapa` | `{ heading, distance? }`: graus do norte e o texto da distância. O desenho vai em `slot.content` |
| `procurado` | `{ stars }`, de 0 a 5 |
| `cash`, `banco`, `dinheiro` | `{ text }`, já formatado. `banco` (saldo) e `dinheiro` (carteira) são do módulo Eco. `cash` aceita `onClick`, e a linha vira botão (é do módulo Cash) |
| `efeitos` | `{ list = { { icon, text } } }`: o que vale por um tempo, acima das barras. Livre: nenhum módulo usa hoje |
| `nivel` | `{ xp, level }`, em texto (`"3/6"`, `"12"`). É do módulo Level |
| `profissao`, `staff` | `{ text }`, já traduzido. `profissao` é só o nome da profissão |
| `itens` | `{ items = { [1..9] = { icon, amount? } }, selected?, onSelect? }`: `icon` é um emoji ou o nome de um ícone de [Icons.luau](../shared/Icons.luau); no lugar dele, `draw` é uma função que desenha dentro do quadro. É do módulo Inventory |
| `arma` | `{ name, icon?, ammo?, reserve? }` |
| `veiculo` | `{ speed, gear?, lights?, fuel?, condition?, buttons? }`: `gear` é o texto da marcha, `fuel` e `condition` vão de 0 a 100, e `buttons` são até 3 `{ icon, on?, use? }`, de cima para baixo (`on = false` não clica). `slot.box` é o espaço embaixo das barras, para o módulo desenhar (a caixa da viatura); o atributo `Toque` dele diz qual é a tela. Com o jogador no carro, a tecla do celular some, e o telefone aberto fica no lugar do painel. No toque, os pedais são desenhados em `slot.content`, e correr, inventário e itens somem. É do módulo Vehicles |
| `celular` | É do módulo Phone. Para pôr um app no celular, veja [Celular](#celular-ctxphone) |
| `correr`, `inventario` | `{}` mostra o botão perto do pulo, só no toque. O botão está em `slot.button`, para o `UIButton` de um `InputBinding` |

**Avisos**, no cliente ou no servidor, em três lugares: `baixo` (o que fazer agora), `esquerda` (explicação) e `centro` (grande, para o que importa muito; some em 4 s se não disser outro tempo):

```lua
-- cliente: texto já traduzido
ctx.hud.label("baixo", ctx.text("taxi.goal")) -- fica até o clear
ctx.hud.label("centro", ctx.text("taxi.done"), { sub = ctx.text("taxi.done.sub"), seconds = 5 })
ctx.hud.clear("baixo")
-- servidor: chave de texto; cada um recebe no idioma dele (nil = todos deste servidor)
ctx.hud.label(player, "baixo", "taxi.goal", { place = "píer" })
ctx.hud.clear(player, "baixo")
```

- `*Entre asteriscos*` o texto fica na cor de destaque. `accent` troca a cor por outra de `Style.Colors`: `{ accent = "espera" }` é a do tempo que falta.
- `sound = "erro"`, `"concluido"`, `"sininho"` ou `"plano"` toca um som junto com o aviso. Sem aviso, no cliente: `ctx.hud.sound("concluido")`.
- Dois módulos no mesmo lugar: aparece o mais novo e, quando ele sai, volta o anterior. `clear` só tira o do próprio módulo.
- Avisos curtos de resultado ("Você comprou...") continuam no `ctx.interact.notice`.
- Valor que muda o tempo todo (velocidade, sprint): chame `set` no máximo uma vez por quadro.
- **Machucou:** no cliente, `ctx.hud.hurt(força)`, de 0 a 1, deixa a borda da tela vermelha por um instante.
- A HUD só mostra. Dinheiro, vida e munição de verdade ficam no servidor.

**Janela no meio da tela.** Ao abrir uma, chame `ctx.hud.cover(fechar)`; ao fechar, `ctx.hud.cover(nil)`. A HUD e a conversa dão lugar (no PC, os avisos ficam), e o núcleo chama `fechar` quando o telefone, um atendimento ou outra janela precisa do espaço. `ctx.hud.cover(fechar, true)` também impede o telefone de abrir (o Hospital usa com quem está desmaiado).

Teclas já em uso: **H** esconde e mostra a HUD, **X** (seta para cima no controle) abre o telefone, **1 a 9**, **Q** e **G** são do inventário, **E** é dos pontos de interação e, sem ponto por perto, do inventário (`ctx.interact.idle`), **Tab** (seta para a direita) mostra a lista de jogadores, **F2** é do painel e **/** é do chat. Não use essas em módulos. Dentro de um carro valem as teclas do módulo Vehicles: W, A, S, D, **Espaço**, **K**, **L**, **J** e **F**.

**Tecla de um módulo:** use [Keys](../shared/Core/Keys.luau) (`Keys.context`, `Keys.bind` e `Keys.mount`) e não `action.Pressed`. Com Server Authority, o Roblox repete o `Pressed` de um toque só; o `Keys` chama uma vez por toque e ignora enquanto o jogador digita. Não ponha o contexto debaixo do jogador: o Roblox manda essas ações ao servidor, que não as conhece e enche o log de "Unknown action nil".

**Peças de janela:** [Pieces](../shared/Pieces.luau) tem o texto, a placa, o desenho em blocos e o botão que afunda, usados na carteirinha da Academia e nos planos do Hospital.

**Botão na barra do topo**, ao lado dos do Roblox: `Topbar.button(nome, ordem)`, de [Topbar](../shared/Topbar.luau). Ele nasce escondido, e a HUD abre espaço sozinha. Hoje estão lá o Painel da staff e, no toque, a lista de jogadores.

O Hello tem um exemplo com todos os encaixes: `/hudexemplo pe|correndo|procurado|dirigindo|fome|off` ([HudExample.luau](Hello/Client/HudExample.luau)).

## Celular (`ctx.phone`)

O aparelho é da HUD, e a tela dele é do módulo [Phone](Phone). Cada módulo registra o próprio app, no cliente; módulo desligado não deixa ícone.

```lua
ctx.phone.app({
	id = "taxi",
	name = "taxi.app", -- chave de texto
	icon = "pino", -- um desenho de src/shared/Icons.luau
	colors = { Color3, Color3 }, -- o degradê do ícone (guarde em Style.Phone)
	order = 50, -- posição na tela inicial
	draw = function(page)
		page.title(ctx.text("taxi.app"))
		local card = page.card()
		local set = page.row(card, "Corridas", "3") -- set("4") troca o valor
		page.every(1, function() ... end) -- roda agora e a cada segundo, até a página fechar
	end,
})
-- Uma parte dentro do app de outro módulo (ex.: o som de passos, nos Ajustes):
ctx.phone.section({ app = "ajustes", group = "som", order = 20, draw = function(page, card) ... end })
```

- **As peças** da página estão em [Kit.luau](Phone/Client/Kit.luau): `title`, `card`, `row`, `item`, `note`, `bar`, `rings`, `link`, `slider`, `choice`, `switch`, `text`, `button`, `field`, `person`, `keypad`, `label`, `block`, `wide`, `sheet` (o menu que sobe), `thread` (a conversa), `back`, `every` e `connect`. Use só elas: os apps ficam com a mesma cara e tudo se desliga quando a página fecha.
- **Texto longo:** `page.note(card, texto, { color, size, center })`. Não use `AutomaticSize` com quebra de linha: ele erra a altura dentro do aparelho e corta o fim.
- **App com mais de uma etapa:** guarde a etapa fora do `draw`, desenhe conforme ela e chame `page.refresh()` ao trocar. `page.back(nome, cor, fn)` põe o "voltar" no alto, que também vale para o B do controle. Exemplo: [Transfer.luau](Eco/Client/Transfer.luau).
- Botão feito à mão usa `Kit.press(botao, fn)`, que toca o clique do aparelho.
- `group` junta partes no mesmo cartão. Grupos de hoje: `topo`, `nivel` e `dados` no `perfil`; `som`, `idioma` e `avisos` nos `ajustes`.
- `ctx.phone.refresh("taxi")` redesenha o app se ele estiver aberto, sem perder a rolagem. App com várias telas chama `page.at(etapa)` no começo do `draw` (`nil` na principal): a tela nova começa do alto, e a principal volta para onde estava. `page.mark()` devolve a função que apaga o que veio depois dela, para uma busca não perder o que foi digitado. `isOpen()` e o sinal `toggled` dizem se o celular está aberto. Guardar o aparelho fecha o app: ao voltar, o jogador cai na tela inicial, e `page.entered` vem verdadeiro na próxima vez que o app abrir (é a hora de voltar à primeira etapa).
- **Notificação:** no servidor, `ctx.phone.notify(player, "taxi.called", { name = "Ana" })`. Aparece no alto da tela, no idioma do jogador, mesmo com o celular guardado, e tocar nela abre o app do módulo. Os avisos dos comandos da staff também passam por lá, além do chat.
- **No cliente:** `ctx.phone.notify(texto, "taxi")` mostra uma notificação feita ali mesmo, `ctx.phone.badge("taxi", 3)` põe a bolinha com o número no ícone (0 tira), e `ctx.phone.open("taxi")` e `close()` abrem e guardam o aparelho.
- **Contatos e mensagens:** com `"Contacts"` em `dependencies`, o servidor pergunta `ctx.getModule("Contacts").isFriend(player, userId)` e `blocked(player, userId)`, e o cliente lista as pessoas com `Contacts.lists(page, busca, fn)`. Só aparece quem está na mesma cidade. As conversas são canais do `TextChatService` cujo nome começa com `Phone.CHANNEL`: o chat da rua ignora esses canais.
- **Texto escrito por jogador** que outro vai ler fora do chat (nome de grupo, legenda) passa por `Chat.filter` no servidor antes de ser guardado.
- **Os dados continuam no servidor.** O app só mostra e pede, como qualquer tela.
- **Idioma:** `ctx.setLanguage(player, "en")` no servidor, `ctx.setLanguage("en")` no cliente. O Phone guarda a escolha para todas as cidades.

**Som:** todo som do jogo passa pelo volume geral do celular ([Audio.luau](../shared/Core/Audio.luau)): `sound.SoundGroup = Audio.group()` num `Sound`, ou `Audio.wire(player)` num `AudioPlayer`.

**Botões:** todo botão da tela já faz o som de toque sozinho ([Click.luau](../shared/Core/Click.luau)); a janela nova não precisa fazer nada.

- Compra ou pedido: quando o servidor responder, toque o resultado com `ctx.hud.sound("concluido")` ou `ctx.hud.sound("erro")`.
- Botão com som próprio: `botao:SetAttribute("SemToque", true)`, nele ou em algo que o contém.
- Botão que se apaga ao ser apertado: chame `Click.play()` antes de apagar.

## Compras com Robux e VIP

O núcleo recebe todos os recibos do Roblox ([src/server/Purchases](../server/Purchases/init.luau)). O módulo só diz como entregar o produto, no `init`:

```lua
ctx.purchases.product("vip", {
	name = "vip.product", -- chave de texto, usada no /purchases
	grant = function(player, receipt)
		-- Mude os dados do jogador aqui, sem esperar (task.wait), e devolva true se entregou.
		return true
	end,
})
ctx.purchases.available("vip") -- o produto já existe nesta experiência?
```

- Os IDs ficam em [src/shared/Products.luau](../shared/Products.luau), um por experiência (DEV e oficial). O preço mora no Roblox.
- O Roblox só ouve "entregue" depois que a entrega e o número da compra foram gravados juntos. Se o servidor cair no meio, a compra volta e é entregue uma vez só.
- Nunca entregue nada pelo `PromptProductPurchaseFinished`: ele não prova que a compra foi paga.
- Nos testes, `ctx.purchases.buy(player, "vip")` compra de mentira.

**Salário por hora:** o módulo [Salary](Salary) paga no banco quando o jogador sobe de nível jogando (1 hora ativa): o salário da profissão (`Jobs.salaryOf`), menos o imposto, e o extra do VIP (`Vip.salary(player)`), que não paga imposto. O imposto é o config `tax` do Salary, em %. Começa em 0: vai mudar com as leis da cidade, pelo presidente eleito. `/salary tick [jogador]` (dono) paga uma hora na hora, para testar.

**Dar algo a quem é VIP:** prefira uma permissão com `default = "vip"` no manifesto e `ctx.perms.has(player, nó)`. O VIP é o grupo `vip` com data para acabar; `ctx.perms.changed` avisa quando ele entra ou sai. Para grupos com data: `ctx.perms.expiresAt`, `expiresAtAsync` e `extendAsync`.

## Dinheiro (`Eco`)

Declare `"Eco"` em `dependencies` e use `ctx.getModule("Eco")` no servidor. Nunca guarde dinheiro em outro lugar.

```lua
local Eco = ctx.getModule("Eco")
Eco.get(player) -- { bank, wallet }, ou nil: os dados ainda estão carregando
Eco.add(player, "bank", 500, "taxi.entry.salary") -- entrou; false: não deu
if Eco.take(player, "wallet", 60, "loja.entry.buy", { item = "Refeição" }) then
	-- cobrou: entregue o item aqui
end
Eco.move(player, "bank", 100) -- do banco para a carteira; "wallet": o contrário
Eco.payAsync(player, { userId = id, name = nome }, 100, "pay") -- transferência entre jogadores, com as regras do /pay
Eco.frozen(player) -- a staff congelou a conta: ele não saca nem transfere
Eco.tax(120) -- imposto: soma no Tesouro da cidade (tire do jogador antes)
Eco.Changed:Connect(function(player) end)
Eco.deferDeath() -- quem morre não perde na hora: outro módulo chama Eco.died(player) depois (é do Hospital)
```

- **O quarto argumento** é a chave do texto que aparece no extrato, com os argumentos dele depois.
- **Valor:** inteiro maior que zero. Valor ou conta errada dá erro, porque é defeito de quem chamou; falta de saldo devolve `false`.
- **Cobre primeiro e entregue depois**, só se `take` devolver `true`, e sem esperar (`task.wait`) entre os dois.

## Nível e ausência (`Level`)

Ponha `"Level"` em `dependencies` e use, no servidor:

```lua
local level = ctx.getModule("Level")
level.get(player) -- { level, xp }, ou nil se os dados ainda não carregaram
level.isAfk(player) -- salário e outros contadores de tempo pausam quando for true
level.active(player) -- o jogador fez algo que o Level não vê sozinho (ex.: mexeu no inventário)
level.LevelUp:Connect(function(player, novo, ganhos, motivo) end) -- motivo: "time" ou "staff"
level.AfkChanged:Connect(function(player, ausente) end)
```

No cliente, os atributos do jogador `Level`, `Xp` e `Afk` dizem o mesmo, de qualquer jogador da cidade.

## Lojas sem caixa (`Shop`)

O produto fica à mostra na própria prateleira: o jogador chega perto, segura E por um instante (0,2 s), paga na hora (carteira; se não tiver tudo, cartão) e o item vai para o inventário. Tudo o que aparece numa loja tem de estar à venda.

- **Produto novo:** uma linha em [Catalog.luau](Shop/Shared/Catalog.luau) (preço, freezer ou prateleira, cor da placa). O nome e o desenho vêm do item do Inventory.
- **Prateleira nova:** um ponto `prateleira` com o campo `produto`, pela ferramenta do prédio ou dentro do jogo, com `/pontos edit`. O ponto fica onde o jogador para e olha para o móvel, que nasce 2,5 studs à frente.
- **Quem desenha:** o servidor põe só um bloco invisível; cada cliente monta as prateleiras que estão perto. O móvel não aparece no Studio fora do Play.
- `/shop list`, `/shop price <item> <valor>` e `/shop enable|disable <item>` valem na hora nesta cidade e em até 60 s nas outras. Desligado, a prateleira fica vazia, com "Em falta".

## Itens (`Inventory`)

Ponha `"Inventory"` em `dependencies` e use, no servidor:

```lua
local inventory = ctx.getModule("Inventory")
-- no init: o item do módulo (formato em Inventory/Shared/Items.luau; pieces é o desenho,
-- que vira ícone, item no chão e item na mão)
inventory.define("vara", { name = "fishing.item.rod", stack = 1, pieces = { ... } })
-- o que acontece ao usar; devolva true para gastar um
inventory.onUse("vara", function(player, stack) return false end)
-- com o terceiro valor, usar leva um tempo com o item na boca; trocar de item ou morrer cancela
inventory.onUse("pastel", comeu, {
	how = "comer", -- ou "beber" (Inventory/Shared/Hands.luau)
	seconds = function() return ctx.config.eatSeconds end,
	check = function(player, stack) return true end, -- opcional: false, "chave", { args } recusa antes
})

inventory.room(player, "peixe") -- quantos ainda cabem: confira antes de cobrar
inventory.give(player, "peixe", 3) -- devolve quantos NÃO couberam
inventory.giveOrDrop(player, "peixe", 3) -- o que não couber cai no chão
inventory.take(player, "peixe", 3) -- true se tirou; se faltar, não tira nada
inventory.count(player, "peixe")
inventory.selected(player) -- a pilha na mão, ou nil
inventory.dropAt(position, "peixe", 3) -- no chão da cidade
inventory.clear(player, "motivo", true) -- true: só os ilegais (prisão)
inventory.about("peixe", { value = 15 }) -- os valores do texto info ("Recupera {value} de fome")
inventory.setBackpack(player, true) -- veste ou tira a mochila, sem gastar o item
inventory.Changed:Connect(function(player) end)
```

- `illegal = true` marca o que a polícia apreende.
- **A mochila** é o item `mochila`: usar veste (abre a linha e aparece nas costas). Quem morre a perde, e ela cai no chão vazia.
- `onUse` pode devolver `true, "chave", { args }`: gasta o item e mostra esse aviso no lugar do comum.
- `data` (último valor de `give`) guarda algo só daquele item, como a munição; itens com `data` não empilham.
- Os itens já registrados estão em [Items.luau](Inventory/Shared/Items.luau).
- O desenho de um item em outra janela: `Icon.draw(quadro, item)` ([Icon.luau](Inventory/Shared/Icon.luau)).

## Cash e loja (`Cash`)

O Cash é comprado com Robux, vale em todas as cidades, não passa de um jogador para outro e nunca vira dinheiro. Em `dependencies`, `"Cash"`:

```lua
local cash = ctx.getModule("Cash")
cash.get(player) -- o saldo, ou nil enquanto carrega
local ok, problem, args = cash.spend(player, 100, "loja.entry.item") -- cobra; se não deu, o texto do motivo
```

- **Vender um item em outra janela** (o Gym vende o Energético na recepção): no cliente, `Cash.offer(id)` dá saldo, preço e se está desligado, `Cash.buyAsync(id)` compra e devolve `(deu certo, mensagem)`, e `Cash.onChanged(fn)` avisa quando algo muda.
- **Só o saldo, no cliente:** `Cash.balance()`.
- **Os pacotes** são produtos de desenvolvedor (`cash_100`... em [Products.luau](../shared/Products.luau)); o recibo soma o Cash uma vez só.
- **Os itens** vão para o inventário. Um item novo entra em [Rules.luau](Cash/Shared/Rules.luau) (ordem e preço), em [Goods.luau](Cash/Shared/Goods.luau) (o desenho e a pilha), nos textos `cash.item.<id>` e, no servidor, no que acontece ao usar.
- **O Energético** corta pela metade o que falta do descanso do treino, uma vez por descanso (`vitals.halveRest`).
- `/cashshop item enable|disable <item>` vale na hora nesta cidade e em até 60 s nas outras. Desligar não tira o item de quem já comprou.

## Vida, stamina, fome e sede (`Vitals`)

Ponha `"Vitals"` em `dependencies` e use, no servidor:

```lua
local vitals = ctx.getModule("Vitals")
vitals.get(player) -- { life, lifeMax, stamina, staminaMax, food, drink, hungry, thirsty }, ou nil
vitals.heal(player, 25) -- cura até o máximo, mesmo com fome; false se já estava cheia
vitals.feed(player, 40, 0) -- mata a fome e a sede
vitals.spendStamina(player, 10) -- true se tinha tudo isso e gastou
vitals.setBonus(player, "vida", 100) -- ou "stamina"; 0 a 100, fica salvo (só a Academia muda)
vitals.startRest(player, "vida", 600) -- depois do treino: 10 min de descanso, com o relógio na HUD (Academia)
vitals.rest(player, "vida") -- segundos que faltam (0: pode treinar) e se já foi cortado; nil enquanto carrega
vitals.halveRest(player) -- corta pela metade os que estão correndo, uma vez por descanso; true se cortou
```

- São dois descansos: `"vida"` (força) e `"stamina"`. Eles contam também fora do jogo. Para testar: `/vitals rest <jogador> <forca|stamina> <minutos>` (0 tira).
- No cliente, `ctx.getModule("Vitals").card(function(page) ... end)` no `init` põe um cartão no app Fitness.
- Para dar dano, use `Humanoid:TakeDamage`. Qualquer perda de vida pausa a regeneração.
- Levar o jogador de um lugar para outro (`PivotTo`) não conta como queda: o módulo Fall percebe o salto de posição.
- Não mude `Humanoid.MaxHealth`: o Vitals é o dono dele.
- No cliente, os atributos do jogador `Fome` e `Sede` dizem os valores, em números inteiros. A vida está no `Humanoid`.
- A stamina está no HumanoidRootPart, como valor, instante e ritmo: leia com `Stamina.read(root, time())` (`Vitals/Shared/Stamina.luau`), também dentro da simulação. Quem gasta aos poucos muda o ritmo com `Stamina.set`, como a corrida.
- **Impedir a corrida** (algemas, ferimento): mude o `Humanoid.WalkSpeed`. Ela só começa na velocidade normal (16) e para se outro muda a velocidade. `ctx.getModule("Sprint").isRunning(player)` diz se está correndo.

## Morte e Hospital (`Hospital`)

Quem morre fica caído, e só perde os itens e metade da carteira se ninguém o reanimar. Em `dependencies`, `"Hospital"`:

```lua
local hospital = ctx.getModule("Hospital")
hospital.phase(player) -- "" (de pé), "down" (caído na rua) ou "bed" (na maca)
hospital.rescue(player) -- reanima quem está caído, no mesmo lugar e sem perder nada; false: não estava caído
hospital.wake(player) -- alta de quem está na maca
hospital.extend(player, 30) -- mais tempo na maca (negativo: menos); devolve quanto falta, ou nil se ele não está nela
```

- **Um módulo que mata** só zera a vida do `Humanoid`; o resto é do Hospital.
- **Não use `player:LoadCharacterAsync()`** em quem está caído ou na maca: ele volta para a maca.
- `Staff.onRevive(fn)` liga o `/revive` a um módulo: `fn(player)` devolve `true` se cuidou do jogador.

## Profissões (`Jobs`)

O módulo [Jobs](Jobs) guarda a profissão, a experiência e o cargo de cada um, abre a vaga no expositor da Agência de Empregos e cuida da espera entre trocas. A lista das 21, com seção, nível e salário padrão, está em `Jobs/Shared/Catalog.luau`. O módulo de cada profissão põe `Jobs` em `dependencies` e a abre no `init` do servidor. Sem isso ela aparece como "Em breve".

```lua
local Jobs = ctx.getModule("Jobs")
Jobs.define("medico", {
	-- Opcional. xp: a experiência para chegar ao cargo (sem xp, só a staff ou o módulo dá).
	-- salary: no lugar do salário da profissão. Nome do cargo: texto jobs.rank.medico.doutor.
	ranks = { { id = "enfermeiro", xp = 0 }, { id = "doutor", xp = 500, salary = 2000 } },
})
Jobs.Changed:Connect(function(player, nova, anterior) end) -- entrou ou saiu: uniforme, itens...
Jobs.RankChanged:Connect(function(player, cargo) end)
Jobs.addXp(player, 10) -- na profissão atual; sobe de cargo sozinho
```

- `Jobs.get(player)` (o id, ou `nil` se os dados ainda não carregaram), `rankOf`, `xpOf`, `salaryOf`, `setRank(player, cargo)` e `leave(player)` (demite).
- A profissão, a experiência e o cargo são salvos por cidade e temporada. A experiência continua guardada quando o jogador troca.
- Nível e salário mudam ao vivo no Config do Jobs (`salaryMedico`, `levelMedico`); a espera é `cooldownMinutes`.
- A tag, a HUD, os painéis dos expositores e a janela da vaga se atualizam sozinhos. Textos: `core.job.<id>`, `jobs.about.<id>` e, com `extra` no catálogo, `jobs.extra.<id>`.
- `study` no catálogo ainda só mostra "Requer estudo": quem vai exigir o diploma é a Faculdade.

## Lista de jogadores (`PlayerList`)

O módulo [PlayerList](PlayerList) é a lista do Tab: `[cargo ou VIP] [nível] nome`, sem a profissão. Ele só lê: a etiqueta vem de `Marks.main` e a ordem dos cargos de `Marks.rank` ([Marks.luau](Chat/Shared/Marks.luau)), o nome é o do Chat e o nível é o atributo do Level. Cargo novo da staff entra em `RANK_COLORS` e `RANK_ORDER`, no Marks.

- Ordem: staff (do maior cargo ao menor), depois do maior nível ao menor. Quem está no `/vanish` só aparece para a staff e não entra na contagem dos outros.
- No PC ela aparece só enquanto o Tab está apertado: `Keys.bind` aceita, no fim, uma função para quando a tecla é solta. No controle e no toque, um toque abre e outro fecha.
- Uma coluna no meio da tela; a segunda abre com mais de 25 jogadores no PC e mais de 6 no celular deitado (`limit`, em [Window.luau](PlayerList/Client/Window.luau)).
- O ícone no fim da linha vem do atributo `Device` (`pc` ou `phone`), que o cliente informa. É só enfeite: não use para decidir nada no jogo.
- No cliente, `ctx.getModule("Cities").hereName()` dá o nome desta cidade e `maxPlayers()` a lotação; `hereChanged` avisa quando mudam.

## Veículos (`Vehicles`)

O módulo [Vehicles](Vehicles) põe os carros para andar. O carro é uma caixa invisível só, com 4 raios para o chão no lugar das rodas; cada cliente desenha a lataria por cima.

```lua
-- servidor
local Vehicles = ctx.getModule("Vehicles")
local chassi = Vehicles.spawn("patroller", cf) -- cf no chão, com a frente para -Z; nil se não couber mais nenhum
local chassi, lugar = Vehicles.of(player) -- em que carro ele está
Vehicles.leave(player, true) -- tira do carro mesmo andando
Vehicles.remove(chassi)
Vehicles.RanOver:Connect(function(vitima, motorista, dano, velocidade) end)
```

- **Carro novo:** uma ficha em [Models.luau](Vehicles/Shared/Models.luau) (tamanho, rodas, velocidade, força, lugares, sirene). Os testes de física rodam sozinhos para cada ficha: subir 8, 13 e 20 graus saindo parado, não descer solto, não capotar.
- **Física:** só contas, em [Physics.luau](Vehicles/Shared/Physics.luau). O motor soma o peso da ladeira, por isso todo carro sobe as ruas. Servidor e previsão do cliente usam a mesma conta ([Simulation.luau](Vehicles/Shared/Simulation.luau)); as teclas viram atributos do chassi.
- **Lataria:** vem de `ReplicatedStorage.Veiculos.<asset>`, montada por `Malhas.Preparar` ([guia](../../scripts/malhas/README.md)). Sem ela aparecem caixas do mesmo tamanho.
- Carro vazio e parado fica preso no lugar; tombado, desvira em 2 s.
- **Trancar e tirar passageiros:** `Vehicles.lock(player)` e `Vehicles.eject(player)`, só para quem está ao volante. O estado e a gasolina são os atributos `Rules.HEALTH` e `Rules.FUEL` do chassi (de 0 a 100): o velocímetro já mostra, e quem gasta é o VOX-77.
- **Luzes e sirene da viatura** ([Siren.luau](Vehicles/Shared/Siren.luau)): os atributos `Rules.BEACON` (luzes, sem som), `Rules.SIREN` (toque de 1 a 3), `Rules.PATTERN` (padrão das piscadas) e `Rules.HAZARD` (pisca-alerta, em todo carro). A sirene acende as luzes; apagar as luzes ou descer do carro cala a sirene. Os sons ficam em [Sounds.luau](Vehicles/Client/Sounds.luau), e a caixa da HUD, em [SirenBox.luau](Vehicles/Client/SirenBox.luau).
- **Velocidade no painel:** `Rules.kmh`, uma curva ajustada pelo dono (50 studs/s são 60 km/h; 70 são 100).
- **Marchas e giro** ([Gears.luau](Vehicles/Shared/Gears.luau)) são só aparência e som. **Toque:** [Touch.luau](Vehicles/Client/Touch.luau). **Janela dos controles:** [Controls.luau](Vehicles/Client/Controls.luau); tecla nova do carro entra também na lista `LIST` dela.
- **Atropelar:** até `safeSpeed` só empurra; em `lethalSpeed` tira 100 de vida.
- Staff: `/vehicle spawn <modelo>`, `/vehicle flip`, `/vehicle remove` e `/vehicle clear`.

## Uniforme de uma profissão (`Outfit`)

O módulo da profissão põe `"Outfit"` em `dependencies`, declara o uniforme e a regra no `init`, e veste ou tira quando a pessoa entra ou sai do serviço:

```lua
local Outfit = require(ServerScriptService.Modules.Outfit)

function Medic.init(ctx)
	Outfit.define("medico", {
		title = "medic.uniform", -- chave de texto com o nome
		shirt = "ciano", pants = "ciano", shoes = "branco", -- cores de Style.World
		coat = "branco", stethoscope = true,
	})
	Outfit.rule("medico", function(player)
		return Medic.isWorking(player) -- quem pode vestir no vestiário
	end)
end

Outfit.wear(player, "medico") -- entrou no serviço (quando não há vestiário)
Outfit.remove(player) -- saiu do serviço: volta a roupa dele
```

- **Peças:** `coat`, `vest`, `belt`, `tie` e `gloves` (uma cor), `hat` (`"quepe"`, `"bone"` ou `"capacete"`, com `hatColor`), `badge`, `radio`, `stethoscope` e `shortSleeves`. A lista fica em [Uniforms.luau](Outfit/Shared/Uniforms.luau) e o desenho em [Pieces.luau](Outfit/Server/Pieces.luau).
- **Vestiário novo:** um tipo de ponto no manifesto do Outfit (`locker(...)`) para o ponto `uniforme_<nome>` do prédio, e o nome dele na lista de `Outfit.start`.
- O uniforme volta sozinho depois de morrer. Ao trocar de cidade, o módulo da profissão veste de novo.

## Ligar e desligar

`src/shared/ModuleSwitches.luau` liga ou desliga cada módulo (vence o `enabled` do manifesto). Um módulo desligado não carrega, e quem depende dele também não, com aviso no console. O cliente só carrega o que o servidor carregou. A staff também liga e desliga com `/module enable|disable <módulo>` (e volta ao padrão do código com `/module reset`): fica salvo no banco e vale para os servidores que iniciarem depois. Um módulo não liga nem desliga no meio de um servidor rodando.

## Situações no console

| Situação | Significa |
| --- | --- |
| carregado | rodando |
| desligado | desligado na configuração |
| inválido | manifesto ausente, com erro ou com nome diferente da pasta |
| falta dependência | depende de um módulo que não existe |
| dependência indisponível | depende de um módulo desligado, com falha ou em ciclo |
| ciclo de dependências | A depende de B, que depende de A |
| falhou | erro no require, no init ou no start (só ele para; os outros seguem) |

## Testes

Todo módulo tem testes das suas regras em `*.spec.luau` ao lado do código, seguindo o modelo `Server/Hello.spec.luau`: cópia nova do runtime (`Helpers.requireFresh`), `ctx` falso (`Helpers.makeContext`) e dublês dos serviços do Roblox (`ServerStorage.Tests.Mocks`). Lógica que roda no cliente e precisa de teste fica em `Shared/`, porque os testes rodam no servidor. Como rodar: veja o README principal.

## Regras

- Nome da pasta em **PascalCase, em inglês**, sem acentos (ex.: `Economy`, `Police`, `Properties`).
- Depois de criar, renomear ou apagar um módulo (ou uma das partes), rode `.\scripts\gerar-projeto.ps1`.
- Um módulo nunca mexe direto nos dados de outro: usa a API pública e os eventos dele, e só de módulos declarados em `dependencies`.
- O servidor valida tudo; o cliente só pede.
- Para ser testável, um módulo recebe os serviços que usa (DataStore, tempo etc.) de fora, com o serviço real como padrão.
