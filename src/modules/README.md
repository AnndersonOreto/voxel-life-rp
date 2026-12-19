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
| `Config` | valores padrão; o módulo lê em `ctx.config` (ajustáveis ao vivo, abaixo) |
| `ConfigRules` | limites de cada valor de `Config` (abaixo) |
| `Permissions` | nós `modulo.acao` → chave de texto que descreve o nó |
| `Commands` | comandos do módulo (descrição, permissão, uso); o motor vem no VOX-12 |
| `Locale` | textos em `pt-br` e `en` (abaixo) |
| `DataSchema` | formato do que o módulo salva; os perfis de dados vêm no VOX-8 |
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

O `ctx` traz: `name`, `side`, `manifest`, `config`, `configChanged`, `log` (logger com o nome do módulo), `net` (os remotes), `getModule(nome)` (a API de uma dependência **declarada**) e os textos: `text`, `plural`, `language` e `languageChanged` (abaixo).

## Textos (`Locale`)

Nenhum texto que o jogador vê fica escrito no código. Cada módulo declara os seus no `Locale`, em `pt-br` e `en`:

```lua
Locale = {
	["pt-br"] = {
		["hello.greeting"] = "Olá, {name}!",
		["hello.seen.one"] = "Você já recebeu {count} cumprimento",
		["hello.seen.other"] = "Você já recebeu {count} cumprimentos",
	},
	en = { ... as mesmas chaves ... },
}
```

- **Chaves** com o prefixo do módulo (`hello.`), nos dois idiomas, com as mesmas `{variáveis}`. O teste de contrato (`src/tests/Modules.spec.luau`) barra o que fugir disso.
- **Usar:** `ctx.text("hello.greeting", { name = "Ana" }, alvo)`. O `alvo` é um `Player` (o texto sai no idioma dele), um idioma (`"en"`) ou nada (no cliente, o jogador local; no servidor, pt-br). No servidor, **sempre** passe o jogador que vai ler.
- **Plural:** `ctx.plural("hello.seen", quantidade, valores, alvo)` escolhe `.one` (1) ou `.other` (o resto), e `.zero` se existir; a quantidade vira `{count}`.
- **Troca de idioma:** `ctx.languageChanged` dispara na hora; no cliente, redesenhe os textos da tela. `ctx.language(alvo)` diz o idioma atual.
- **Mensagem para vários jogadores:** monte o texto para cada um (veja o `Greeted` do Hello).
- **Texto novo:** depois de criar ou mudar textos, o Claude gera de novo o `docs/textos-painel.md` e atualiza as chaves `TextosPtBr` e `TextosEn` no painel da DEV.
- **Telas:** os textos já chegam traduzidos; deixe `AutoLocalize` desligado nos `TextLabel` para a tradução automática do Roblox não mexer neles.

Eventos públicos usam `Core.Signal`: `Modulo.AlgoAconteceu = Signal.new()`, e quem ouve faz `:Connect(fn)`.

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
- **Comandos** (com o motor do VOX-12): `/config get <módulo>`, `/config set <módulo> <chave> <valor>` (vale só neste servidor até reiniciar) e `/reload config` (busca de novo no Roblox). Por baixo, usam `registry.config.get/set/clear/reload`.

## Ligar e desligar

`src/shared/ModuleSwitches.luau` liga ou desliga cada módulo (vence o `enabled` do manifesto). Um módulo desligado não carrega, e quem depende dele também não, com aviso no console. O cliente só carrega o que o servidor carregou. Ligar e desligar módulos com o jogo rodando ainda não existe: precisa reiniciar o servidor.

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
