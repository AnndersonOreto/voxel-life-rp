--!strict
-- Runtime da lista de jogadores: aparece enquanto o Tab está apertado. No controle (seta para a
-- direita) e no toque (botão no alto da tela), um toque abre e outro fecha. Com a lista aberta, quem
-- entra, sai, sobe de nível ou vira VIP muda na hora.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local LevelRules = require(ReplicatedStorage.Modules.Level.Rules)
local Marks = require(ReplicatedStorage.Modules.Chat.Marks)
local Rules = require(ReplicatedStorage.Modules.PlayerList.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Topbar = require(ReplicatedStorage.Shared.Topbar)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Window = require(script.Window)

local PlayerList = {}

local VANISH_ATTRIBUTE = "VoxelVanish"
local WATCHED = {
	ChatStaff = true,
	ChatVip = true,
	ChatNick = true,
	[LevelRules.LEVEL] = true,
	[VANISH_ATTRIBUTE] = true,
	[Rules.DEVICE] = true,
}
-- Várias mudanças juntas (alguém entrando escreve vários atributos) viram um desenho só.
local REFRESH_SECONDS = 0.1

local function colored(text: string, color: Color3): string
	return `<font color="{Style.hex(color)}">{CommandsClient.escape(text)}</font>`
end

function PlayerList.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local chat = ctx.getModule("Chat")
	local cities = ctx.getModule("Cities")
	local keys = Keys.context("VoxelListaAberta", { Enabled = false })
	local window: any
	local held = false -- aberta pelo Tab: fecha ao soltar

	local function lineOf(player: Player, entry: Rules.Entry): string
		local parts = {}
		local mark = Marks.main(player)
		if mark then
			table.insert(parts, colored(`[{ctx.text(mark.key :: string)}]`, mark.color))
		end
		table.insert(parts, colored(`[{entry.level}]`, Style.Colors.tagLevel))
		table.insert(parts, CommandsClient.escape(entry.name))
		if entry.hidden then
			table.insert(parts, colored(ctx.text("playerlist.hidden"), Style.Colors.muted))
		end
		return table.concat(parts, " ")
	end

	local function render()
		if not window.isOpen() then
			return
		end
		local staff = Marks.rank(me) ~= nil
		local list: { { player: Player, entry: Rules.Entry } } = {}
		for _, player in Players:GetPlayers() do
			local level = player:GetAttribute(LevelRules.LEVEL)
			local entry: Rules.Entry = {
				name = chat.nameOf(player),
				rank = Marks.rank(player),
				level = if type(level) == "number" then level else LevelRules.MIN_LEVEL,
				hidden = player:GetAttribute(VANISH_ATTRIBUTE) == true,
			}
			if Rules.visible(entry, staff) then
				table.insert(list, { player = player, entry = entry })
			end
		end
		table.sort(list, function(a, b)
			return Rules.before(a.entry, b.entry)
		end)
		local rows = {}
		for index, one in list do
			rows[index] = {
				userId = one.player.UserId,
				text = lineOf(one.player, one.entry),
				mine = one.player == me,
				hidden = one.entry.hidden,
				device = one.player:GetAttribute(Rules.DEVICE),
			}
		end
		window.render({
			title = ctx.text("playerlist.title"),
			city = cities.hereName(),
			count = `{#rows}/{cities.maxPlayers()}`,
			-- Com o Tab, soltar já fecha: o X é para quem abriu com um toque.
			close = not held,
			rows = rows,
		})
	end

	local waiting = false
	local function refresh()
		if window.isOpen() and not waiting then
			waiting = true
			task.delay(REFRESH_SECONDS, function()
				waiting = false
				render()
			end)
		end
	end

	local function close()
		if window.isOpen() then
			window.close()
			keys.Enabled = false
			ctx.hud.cover(nil)
		end
	end

	local function open(byTab: boolean)
		if not window.isOpen() and not Topbar.resting() then
			held = byTab
			ctx.hud.cover(close)
			keys.Enabled = true
			window.open()
			render()
		end
	end

	local function toggle()
		if window.isOpen() then
			close()
		else
			open(false)
		end
	end

	window = Window.new({ parent = me:WaitForChild("PlayerGui"), onClose = close })

	-- No toque não há Tab: o botão fica ao lado dos do Roblox.
	local button = Topbar.button("Jogadores", 1)
	local icon = Instance.new("Frame")
	icon.Name = "Icone"
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(0, 0.5)
	icon.Size = UDim2.fromOffset(20, 20)
	icon.Parent = button
	Icons.draw(icon, "jogadores", Style.Colors.text, Topbar.COLOR)
	button.Activated:Connect(toggle)
	local function showButton()
		button.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showButton)
	showButton()

	local function watch(player: Player)
		player.AttributeChanged:Connect(function(name: string)
			if WATCHED[name] then
				refresh()
			end
		end)
		refresh()
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(refresh)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	ctx.languageChanged:Connect(refresh)
	cities.hereChanged:Connect(refresh)

	-- O aparelho deste jogador, para o ícone que os outros veem.
	local sent: string? = nil
	local function sendDevice()
		local device = Rules.device({
			console = GuiService:IsTenFootInterface(),
			touch = UserInputService.TouchEnabled,
			mouse = UserInputService.MouseEnabled,
		})
		if device and device ~= sent then
			sent = device
			ctx.net:fire("Device", device)
		end
	end
	for _, name in { "TouchEnabled", "MouseEnabled" } do
		UserInputService:GetPropertyChangedSignal(name):Connect(sendDevice)
	end
	sendDevice()

	local always = Keys.context("VoxelLista")
	Keys.bind(
		always,
		"ListaSegurar",
		{ Enum.KeyCode.Tab },
		function()
			open(true)
		end,
		nil,
		function()
			if held then
				close()
			end
		end
	)
	Keys.bind(always, "Lista", { Enum.KeyCode.DPadRight }, toggle)
	Keys.mount(always)
	Keys.bind(keys, "FecharLista", { Enum.KeyCode.ButtonB }, close)
	Keys.mount(keys)
end

return PlayerList
