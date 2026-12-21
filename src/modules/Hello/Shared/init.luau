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
		-- default: menor grupo que recebe (os de cima herdam). Sem default, só o dono.
		["hello.use"] = { description = "hello.perm.use", default = "default" },
		["hello.admin"] = { description = "hello.perm.admin", default = "administrador" },
	},

	-- Comandos "/" do módulo (formato completo em src/shared/Core/Commands): argumentos
	-- tipados, subcomandos, apelidos e a permissão. O servidor trata em ctx.commands.on.
	Commands = {
		hello = {
			description = "hello.cmd.hello",
			icon = "👋",
			permission = "hello.use",
			aliases = { "ola" },
			args = {
				{ name = "name", type = "string", label = "hello.arg.name", optional = true },
			},
		},
	},

	-- Tipos de ponto no mapa (veja src/server/Markers). O ponto é uma peça em
	-- Workspace/Marcadores/Hello com a etiqueta "Marcador" e os atributos modulo = "Hello",
	-- tipo = "placa", id = "hello-placa-1" (único no jogo) e, se quiser, os campos abaixo
	-- (valor inicial). A staff ajusta os campos no jogo: /pontos set hello-placa-1 texto Oi!
	-- Campos: type (string, number, boolean, choice), default, min, max, integer, options.
	-- min do tipo: quantos pontos precisam existir no mapa (o validador avisa).
	Markers = {
		placa = {
			description = "hello.marker.placa",
			min = 0,
			fields = {
				texto = { type = "string", default = "Olá, cidade!", max = 60 },
				cor = { type = "choice", options = { "branco", "amarelo", "verde" }, default = "branco" },
				ativo = { type = "boolean", default = true },
			},
		},
	},

	-- Os textos (as chaves acima e as usadas no código) ficam em src/shared/Lang,
	-- na seção "Hello" de pt_br.txt e en_us.txt.

	-- O que o módulo salva (veja src/server/Data/Schema.luau). Escopos:
	--   player = do jogador nesta cidade e temporada; global = do jogador em todas as
	--   cidades; city = estado da cidade. Mudou o formato? Suba version e escreva a
	--   migração: migrations = { [2] = function(section, scope) ... return section end }.
	DataSchema = {
		version = 1,
		player = { greetingsReceived = 0 },
	},

	-- Comunicação entre cliente e servidor.
	Remotes = {
		-- O cliente pede um cumprimento e o servidor responde com o texto.
		RequestGreeting = {
			kind = "function",
			args = { "string?" },
			rateLimit = { limit = 3, per = 10 },
		},
		-- O servidor avisa todos os jogadores quando alguém é cumprimentado (cada um no seu
		-- idioma), com quantos cumprimentos aquele jogador já recebeu nesta cidade (salvo).
		Greeted = {
			kind = "event",
			from = "server",
			args = { "string", "number" },
		},
	},
}

return manifest
