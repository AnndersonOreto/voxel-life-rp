--!strict
-- Ponto de entrada do cliente: carrega os módulos que o servidor carregou.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Click = require(ReplicatedStorage.Shared.Core.Click)
local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Hud = require(script.Hud)
local Interaction = require(script.Interaction)
local Loader = require(ReplicatedStorage.Shared.Core.Loader)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local ModuleSwitches = require(ReplicatedStorage.Shared.ModuleSwitches)
local Notices = require(ReplicatedStorage.Shared.Core.Notices)
local Panel = require(script.Panel)
local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local PointEditor = require(script.PointEditor)
local Style = require(ReplicatedStorage.Shared.Style)

print(`[{GameInfo.name}] cliente iniciado (v{GameInfo.version})`)

-- Fonte do jogo também no chat.
Style.applyChat(game:GetService("TextChatService"))

-- O volume geral, que o jogador ajusta no celular.
Audio.start()

-- O toque de todos os botões.
task.spawn(Click.start)

-- Avisos do servidor (vendas, pagamentos e punições feitos enquanto o jogador estava fora).
task.spawn(Notices.client, Logger.new("Notices"))

-- Respostas dos comandos "/" e sugestões do chat só com o que o jogador pode usar.
task.spawn(CommandsClient.start, Logger.new("Commands"))

-- Painel de admin (F2 ou o botão Painel), só para quem tem panel.open.
task.spawn(Panel.start, Logger.new("Panel"))

local registry = Loader.run({
	side = "Client",
	manifests = ReplicatedStorage:WaitForChild("Modules"),
	runtimes = script.Parent:WaitForChild("Modules"),
	switches = ModuleSwitches,
	commands = CommandsClient.api,
	interact = Interaction.api,
	hud = Hud.api,
	phone = Phone,
})

-- A HUD: barras, dinheiro, avisos, itens e o telefone. H esconde e mostra.
task.spawn(Hud.start, Logger.new("Hud"), Interaction.menuChanged)

-- Pontos de interação (atendentes, círculos, placas, botões) e o menu padrão.
task.spawn(Interaction.start, Logger.new("Interacao"), registry.localizer)

-- Mover os pontos das mecânicas dentro do jogo (/pontos edit), só para quem pode.
task.spawn(PointEditor.start, Logger.new("Pontos"), registry.localizer, {
	hud = Hud.api.forModule("Pontos"),
	pause = Interaction.api.pause,
	restPanel = function(on: boolean)
		if Panel.rest then
			Panel.rest(on)
		end
	end,
})
