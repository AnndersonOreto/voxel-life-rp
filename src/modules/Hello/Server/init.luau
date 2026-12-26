--!strict
-- Runtime do Hello no servidor: o MODELO de runtime.
--
-- init(ctx)  : prepara o módulo. Roda em ordem, depois das dependências. Não deve esperar (yield).
-- start(ctx) : começa a rodar. Cada módulo tem sua thread; aqui pode esperar.
-- O resto da tabela é a API pública: outros módulos usam via ctx.getModule("Hello").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hello = {}

-- Evento público: (player, texto)
Hello.Greeted = Signal.new()

local context: Types.Context

-- Quem recebe o aviso Greeted. Os testes trocam por jogadores falsos.
function Hello.audience(): { any }
	return Players:GetPlayers()
end

-- API pública: monta o cumprimento para um nome, no idioma do alvo
-- (um Player, um idioma como "en", ou nil para pt-br).
function Hello.greet(name: string, target: any?): string
	local maxLength = context.config.maxNameLength
	local cleanName = string.sub(name, 1, maxLength)
	return context.text(context.config.greeting, { name = cleanName }, target)
end

-- Soma um cumprimento recebido nos dados salvos do jogador e devolve o total.
-- Se os dados ainda não carregaram, não conta (devolve 0).
function Hello.countGreeting(player: any): number
	local saved = context.data and context.data.player(player)
	if saved == nil then
		return 0
	end
	saved.greetingsReceived += 1
	return saved.greetingsReceived
end

function Hello.init(ctx: Types.Context)
	context = ctx

	-- Exemplo de reação a um ajuste ao vivo. O greet já lê ctx.config na hora,
	-- então aqui só registramos; um módulo com cache recalcularia o que depende do valor.
	ctx.configChanged:Connect(function(keys: { string })
		ctx.log:info("configuração mudou: %s", table.concat(keys, ", "))
	end)

	ctx.net:handle("RequestGreeting", function(player: Player, name: string?)
		-- Espera os dados de quem pediu (o pedido pode chegar antes de carregarem).
		if ctx.data then
			ctx.data.waitForPlayer(player, 10)
		end
		local who = name or player.DisplayName
		local text = Hello.greet(who, player)
		ctx.log:info("%s pediu um cumprimento: %s", player.Name, text)
		Hello.Greeted:Fire(player, text)
		-- Cada jogador recebe o texto no próprio idioma, e o contador salvo dele sobe.
		for _, other in Hello.audience() do
			ctx.net:fire("Greeted", other, Hello.greet(who, other), Hello.countGreeting(other))
		end
		return text
	end)

	-- /hello [nome]: responde só para quem digitou, no idioma dele.
	if ctx.commands then
		ctx.commands.on("hello", function(call)
			local who = call.args.name or call.player.DisplayName
			call.ok(ctx.config.greeting, { name = string.sub(who, 1, ctx.config.maxNameLength) })
		end)
		ctx.commands.on("hudexemplo", function(call)
			local scene = call.args.scene or "pe"
			ctx.net:fire("HudExample", call.player, scene)
			Hello.hudLabels(ctx, call.player, scene)
			call.ok(if scene == "off" then "hello.hud.off" else "hello.hud.on")
		end)
	end
end

-- Os três avisos da HUD, mandados pelo servidor: embaixo, à esquerda e o grande no centro.
function Hello.hudLabels(ctx: Types.Context, player: any, scene: string)
	local hud = ctx.hud
	if hud == nil then
		return
	end
	hud.clear(player, "baixo")
	hud.clear(player, "esquerda")
	if scene == "pe" then
		hud.label(player, "baixo", "hello.hud.goal")
		hud.label(player, "esquerda", "hello.hud.tip")
	elseif scene == "dirigindo" then
		hud.label(player, "baixo", "hello.hud.ride")
	elseif scene == "procurado" then
		hud.label(player, "centro", "hello.hud.wanted", nil, { sub = "hello.hud.wanted.sub", seconds = 6 })
	end
end

-- Os pontos de interação de exemplo, um de cada estilo. O módulo só diz o que acontece; o
-- núcleo desenha, abre o menu e confere a distância. `use` e `choose` devolvem um menu
-- (abre ou troca), um texto (aviso) ou nil (fecha). Os valores vêm de point.fields na hora.
function Hello.points(ctx: Types.Context)
	local interact = ctx.interact

	-- Atendente com menu de compra.
	interact.on("atendente", {
		style = "npc",
		title = "hello.point.atendente",
		icon = "🥤",
		look = { camisa = "branco", calca = "preto", colete = "verde", chapeu = "bone", corDoChapeu = "verde" },
		use = function(player: any, point: any): any
			local function text(key: string): string
				return ctx.text(key, nil, player)
			end
			return {
				title = text("hello.shop.title"),
				text = text("hello.shop.text"),
				icon = "🥤",
				options = {
					{ id = "agua", icon = "💧", name = text("hello.shop.agua"), price = point.fields.preco },
					{
						id = "lanche",
						icon = "🥪",
						name = text("hello.shop.lanche"),
						detail = text("hello.shop.lanche.detail"),
						price = point.fields.preco * 3,
					},
					{
						id = "bolo",
						icon = "🍰",
						name = text("hello.shop.bolo"),
						price = point.fields.preco * 4,
						enabled = false,
					},
				},
			}
		end,
		choose = function(player: any, _point: any, optionId: string): any
			local item = ctx.text(`hello.shop.{optionId}`, nil, player)
			return ctx.text("hello.shop.done", { item = item }, player)
		end,
	})

	-- Círculo no chão: entrar abre o menu.
	interact.on("trabalho", {
		style = "circulo",
		title = "hello.point.trabalho",
		use = function(player: any): any
			local function text(key: string): string
				return ctx.text(key, nil, player)
			end
			return {
				title = text("hello.job.title"),
				text = text("hello.job.text"),
				icon = "📦",
				options = {
					{
						id = "aceitar",
						icon = "✅",
						name = text("hello.job.accept"),
						detail = text("hello.job.accept.detail"),
					},
					{ id = "agora_nao", icon = "👋", name = text("hello.job.later") },
				},
			}
		end,
		choose = function(player: any, _point: any, optionId: string): any
			if optionId == "aceitar" then
				-- Um menu novo no lugar do primeiro.
				return {
					title = ctx.text("hello.job.done", nil, player),
					icon = "📦",
					options = { { id = "fechar", icon = "👍", name = ctx.text("hello.job.ok", nil, player) } },
				}
			end
			return nil
		end,
	})

	-- Placa: título, texto e preço vêm dos campos do ponto.
	interact.on("placa", {
		style = "placa",
		title = "hello.point.placa",
		text = "hello.point.placa.text",
		icon = "📋",
		use = function(player: any, point: any): any
			return {
				title = ctx.text("hello.board.title", nil, player),
				icon = "📋",
				options = {
					{
						id = "pagar",
						icon = "🧾",
						name = ctx.text("hello.board.pay", nil, player),
						button = ctx.text("hello.board.button", nil, player),
						price = point.fields.preco,
					},
				},
			}
		end,
		choose = function(player: any): any
			return ctx.text("hello.board.done", nil, player)
		end,
	})

	-- Só o botão: segurar por 2 segundos. Sem menu, só um aviso.
	interact.on("coleta", {
		style = "botao",
		action = "hello.point.coleta.action",
		hold = 2,
		use = function(player: any): any
			return ctx.text("hello.collect.done", nil, player)
		end,
	})
end

function Hello.start(ctx: Types.Context)
	-- Pontos de exemplo no mapa (se houver).
	if ctx.interact then
		Hello.points(ctx)
	end

	ctx.languageChanged:Connect(function(player: Player, language: string)
		ctx.log:info("%s agora joga em %s", player.Name, language)
	end)
	ctx.log:info("pronto")
end

return Hello
