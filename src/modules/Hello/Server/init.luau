--!strict
-- Runtime do Hello no servidor: o MODELO de runtime.
--
-- init(ctx)  : prepara o módulo. Roda em ordem, depois das dependências. Não deve esperar (yield).
-- start(ctx) : começa a rodar. Cada módulo tem sua thread; aqui pode esperar.
-- O resto da tabela é a API pública: outros módulos usam via ctx.getModule("Hello").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hello = {}

-- Cores da placa de exemplo (campo cor dos pontos "placa").
Hello.COLORS = {
	branco = Color3.fromRGB(255, 255, 255),
	amarelo = Color3.fromRGB(255, 220, 80),
	verde = Color3.fromRGB(120, 230, 120),
}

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
	end
end

-- Mostra (ou atualiza) o texto de uma placa acima do ponto. Os valores vêm sempre de
-- marker.fields, nunca do código: assim a staff muda no jogo e a placa acompanha.
function Hello.showSign(marker: any)
	local sign = marker.part:FindFirstChild("HelloPlaca")
	if sign == nil then
		sign = Instance.new("BillboardGui")
		sign.Name = "HelloPlaca"
		sign.Size = UDim2.fromOffset(240, 50)
		sign.StudsOffset = Vector3.new(0, 3, 0)
		sign.MaxDistance = 120
		local label = Instance.new("TextLabel")
		label.Name = "Texto"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.FontFace = Style.Font
		label.TextStrokeTransparency = 0.3
		label.Parent = sign
		sign.Parent = marker.part
	end
	local label = sign:FindFirstChild("Texto") :: TextLabel
	label.Text = marker.fields.texto
	label.TextColor3 = Hello.COLORS[marker.fields.cor] or Hello.COLORS.branco
	sign.Enabled = marker.fields.ativo
end

function Hello.start(ctx: Types.Context)
	-- Pontos de exemplo: as placas do Hello no mapa (se houver).
	if ctx.markers then
		for _, marker in ctx.markers.get("placa") do
			Hello.showSign(marker)
		end
		ctx.markers.onAdded(function(marker: any)
			if marker.kind == "placa" then
				Hello.showSign(marker)
			end
		end)
		ctx.markers.onChanged(function(marker: any)
			if marker.kind == "placa" then
				Hello.showSign(marker)
			end
		end)
	end

	ctx.languageChanged:Connect(function(player: Player, language: string)
		ctx.log:info("%s agora joga em %s", player.Name, language)
	end)
	ctx.log:info("pronto")
end

return Hello
