--!strict
-- Ponto de entrada do servidor: carrega todos os módulos pelo núcleo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Loader = require(ReplicatedStorage.Shared.Core.Loader)
local ModuleSwitches = require(ReplicatedStorage.Shared.ModuleSwitches)

local AntiCheat = require(script.AntiCheat)
local Audit = require(script.Audit)
local AuditCommands = require(script.Audit.Commands)
local Chat = require(script.Chat)
local City = require(script.City)
local CommandService = require(script.Commands)
local CoreCommands = require(script.Commands.Core)
local Data = require(script.Data)
local GroupStore = require(script.Permissions.GroupStore)
local Hud = require(script.Hud)
local Interaction = require(script.Interaction)
local LiveConfig = require(script.LiveConfig)
local Localization = require(ReplicatedStorage.Shared.Core.Localization)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local MarkerCommands = require(script.Markers.Commands)
local MarkerEditor = require(script.Markers.Editor)
local Markers = require(script.Markers)
local ModuleOverrides = require(script.ModuleOverrides)
local Notices = require(ReplicatedStorage.Shared.Core.Notices)
local Panel = require(script.Panel)
local Permissions = require(script.Permissions)
local PurchaseCommands = require(script.Purchases.Commands)
local Purchases = require(script.Purchases)
local Text = require(ReplicatedStorage.Shared.Core.Text)

print(`[{GameInfo.name}] servidor iniciado (v{GameInfo.version})`)

-- Lotes das construções (VOX-25): são um guia do Studio e não aparecem no jogo.
local lotes = workspace:FindFirstChild("Lotes")
if lotes then
	lotes.Parent = ServerStorage
end

-- Lobby ou Cidade (pelo lugar) e qual cidade. A cidade decide quais dados de cidade este servidor abre.
local place = City.place()
local city = City.current()
local data = Data.new({ city = city })

-- Permissões (grupos e nós). Os grupos de cada jogador ficam no perfil global dele.
local permissions = Permissions.new({ data = data, groupStore = GroupStore.new(Logger.new("Perms")) })

-- Anti-trapaça: só sinaliza para a staff. O movimento é protegido pelo Server Authority.
local anticheat = AntiCheat.new({ data = data, permissions = permissions, city = city and city.id })

-- Comandos "/" no chat (e no painel de admin, pelo mesmo caminho).
local commands = CommandService.new({ permissions = permissions, city = city and city.id })

-- O chat: um só ponto olha as mensagens (mute, provas das denúncias).
local chat = Chat.new()

-- Ajustes ao vivo vindos do painel do Roblox (Creator Hub → Configs).
local configSource = LiveConfig.new()

-- Histórico da staff e dos módulos (DataStore "Historico"; consulta por /logs).
local audit = Audit.new({
	server = `{if city then city.id else "lobby"}-{if game.JobId ~= "" then string.sub(game.JobId, 1, 8) else "studio"}`,
	city = city and city.id,
	config = configSource.read(Audit.SETTINGS.name),
})

-- Compras com Robux. Liga antes dos módulos: um recibo sem ninguém para receber se perderia.
local purchases = Purchases.new({ data = data, audit = audit })
purchases.bind()

-- Painel de admin: abas com os comandos de staff de cada um, lista e ficha de jogadores.
local registry: any = nil
local panel = Panel.new({
	commands = commands,
	permissions = permissions,
	anticheat = anticheat.admin,
	city = city and city.id,
	text = function(player: any, key: string, args: any): string
		return commands.text(player, key, args)
	end,
	resolve = function(player: any, key: string): string?
		local localizer = registry and registry.localizer
		if localizer == nil then
			return nil
		end
		return localizer:resolve(Localization.languageOf(player), key) or localizer:resolve(Text.DEFAULT_LANGUAGE, key)
	end,
})

-- Pontos das mecânicas no mapa (Workspace/Marcadores), com os ajustes da staff (/pontos).
local markers = Markers.new({ log = Logger.new("Pontos") })

-- Pontos de interação: NPC, círculo, placa e botão nesses pontos, e o menu padrão.
local interact = Interaction.new({
	guard = anticheat.forModule("Interaction"),
	log = Logger.new("Interacao"),
	text = function(player: any, key: string): string
		return commands.text(player, key)
	end,
})

-- Os avisos da HUD mandados pelo servidor.
local hud = Hud.new({
	log = Logger.new("Hud"),
	text = function(player: any, key: string, args: any): string
		return commands.text(player, key, args)
	end,
})

-- Os avisos ao jogador (vendas, pagamentos e punições, também os de quando ele estava fora) e as
-- notificações do celular.
local notices = Notices.new({
	log = Logger.new("Notices"),
	text = function(player: any, key: string, args: any): string
		local language = Localization.languageOf(player)
		local function translate(other: string): string
			return registry.localizer:format(language, other)
		end
		return registry.localizer:format(language, key, Text.withMoney(language, args, translate))
	end,
})
notices.watch(data.noticed)

-- Módulos ligados/desligados por /module enable|disable (valem a partir deste início).
local overrides = ModuleOverrides.new()
overrides.loadAsync()

registry = Loader.run({
	side = "Server",
	manifests = ReplicatedStorage.Modules,
	runtimes = ServerScriptService.Modules,
	switches = overrides.merge(ModuleSwitches),
	-- Cada módulo roda só nos lugares do manifesto (Places).
	place = place,
	city = city,
	configSource = configSource,
	data = data,
	permissions = permissions,
	guard = anticheat,
	audit = audit,
	panel = panel,
	chat = chat,
	commands = commands,
	markers = markers,
	interact = interact,
	hud = hud,
	phone = notices,
	purchases = purchases,
	-- Os pontos são lidos depois que todos declararam os seus tipos, antes do start.
	beforeStart = markers.start,
})

-- Os perfis só começam a abrir depois que todos os módulos registraram seus esquemas.
registry.data = data.admin
registry.perms = permissions.admin
registry.anticheat = anticheat.admin
registry.commands = commands
registry.audit = audit
registry.panel = panel
CoreCommands.install(commands, permissions, {
	registry = registry,
	overrides = overrides,
	season = city and city.season,
})
commands.text = function(player: any, key: string, args: any): string
	return registry.localizer:format(Localization.languageOf(player), key, args)
end

-- Todo comando de staff (log = true) vai para o histórico, com o resultado.
commands.executed:Connect(audit.recordCommand)
local markerEditor: any = nil
AuditCommands.install(commands, permissions, audit, { registry = registry })
local markerPerms = MarkerCommands.install(commands, permissions, markers, {
	guard = anticheat.forModule(MarkerCommands.MODULE),
	edit = function(player: any)
		markerEditor.open(player)
	end,
})
markerEditor = MarkerEditor.new({
	markers = markers,
	interact = interact,
	perms = markerPerms,
	audit = audit,
	text = commands.text,
	log = Logger.new("Pontos"),
})
PurchaseCommands.install(commands, permissions, purchases)
panel.install()

-- Alertas do anti-trapaça no chat de quem tem ac.notify (na 1ª vez e a cada 10 repetições).
anticheat.flagged:Connect(function(player: any, entry: any)
	if entry.count == 1 or entry.count % 10 == 0 then
		commands.notify("ac.notify", "core.ac.alert", {
			name = player.Name,
			kind = entry.kind,
			detail = entry.detail,
			count = entry.count,
		})
	end
end)

permissions.start()
chat.start()
anticheat.start()
commands.start()
panel.start()
audit.start()
data.start({
	text = function(key: string, player: any): string
		return registry.localizer:format(Localization.languageOf(player), key)
	end,
})

purchases.open()

-- No Studio, com o atributo RunOnPlay marcado em ServerStorage.Tests, roda os testes a cada Play.
if RunService:IsStudio() then
	local tests = ServerStorage:FindFirstChild("Tests")
	if tests and tests:IsA("ModuleScript") and tests:GetAttribute("RunOnPlay") == true then
		task.defer(function()
			require(tests).run()
		end)
	end
end
