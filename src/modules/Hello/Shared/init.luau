--!strict
-- Manifesto do módulo Hello: o MODELO para todos os outros módulos.
-- Copie a pasta src/modules/Hello, troque o nome e preencha só o que o módulo usa.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Hello",
	version = "1.0.0",

	-- Módulos que precisam carregar antes deste. Ex.: { "Economy" }
	dependencies = {},

	-- Valores padrão. O módulo lê em ctx.config, na hora de usar.
	-- Ajuste ao vivo no painel do Roblox: chave "Hello", valor { "maxNameLength": 5 }.
	Config = {
		greeting = "hello.greeting",
		maxNameLength = 20,
	},

	-- Descrição e limites de cada valor. Toda chave de Config precisa de description
	-- (aparece no painel do Roblox). Ajuste fora da regra é ignorado e aparece no console.
	-- Opções: min, max, integer, oneOf, private (não vai para o cliente), restart (só no próximo início).
	ConfigRules = {
		greeting = {
			description = "Texto do cumprimento (chave de tradução)",
			oneOf = { "hello.greeting" },
		},
		maxNameLength = {
			description = "Quantas letras do nome aparecem no cumprimento",
			min = 1,
			max = 50,
			integer = true,
		},
	},

	-- Nós de permissão do módulo, no formato "modulo.acao".
	Permissions = {
		["hello.use"] = "hello.perm.use",
		["hello.admin"] = "hello.perm.admin",
	},

	-- Comandos do módulo. O motor de comandos (VOX-12) lê esta tabela.
	Commands = {
		hello = {
			description = "hello.cmd.hello",
			permission = "hello.use",
			usage = "/hello [nome]",
		},
	},

	-- Textos em cada idioma. Nenhum texto que o jogador vê fica escrito no código.
	-- Toda chave começa com o nome do módulo ("hello."). {nome} é trocado pelo valor.
	-- Plural: duas chaves, ".one" e ".other" (e ".zero", se quiser), usadas com ctx.plural.
	-- O dono pode editar qualquer texto no painel de Configs, chaves TextosPtBr e TextosEn (veja o README).
	Locale = {
		["pt-br"] = {
			["hello.greeting"] = "Olá, {name}!",
			["hello.seen.one"] = "Você já recebeu {count} cumprimento",
			["hello.seen.other"] = "Você já recebeu {count} cumprimentos",
			["hello.language"] = "Idioma: português",
			["hello.perm.use"] = "Usar o /hello",
			["hello.perm.admin"] = "Administrar o módulo Hello",
			["hello.cmd.hello"] = "Diz olá para alguém",
		},
		en = {
			["hello.greeting"] = "Hello, {name}!",
			["hello.seen.one"] = "You have received {count} greeting",
			["hello.seen.other"] = "You have received {count} greetings",
			["hello.language"] = "Language: English",
			["hello.perm.use"] = "Use /hello",
			["hello.perm.admin"] = "Manage the Hello module",
			["hello.cmd.hello"] = "Says hello to someone",
		},
	},

	-- O que o módulo salva por jogador. O Hello não salva nada.
	DataSchema = {},

	-- Comunicação entre cliente e servidor.
	Remotes = {
		-- O cliente pede um cumprimento e o servidor responde com o texto.
		RequestGreeting = {
			kind = "function",
			args = { "string?" },
			rateLimit = { limit = 3, per = 10 },
		},
		-- O servidor avisa todos os jogadores quando alguém é cumprimentado (cada um no seu idioma).
		Greeted = {
			kind = "event",
			from = "server",
			args = { "string" },
		},
	},
}

return manifest
