--!strict
-- Runtime da lista de jogadores: Tab abre e fecha (seta para a direita no controle, botão no alto
-- da tela no toque). Com a lista aberta, quem entra, sai, sobe de nível ou vira VIP muda na hora.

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
			}
		end
		window.render({
			title = ctx.text("playerlist.title"),
			city = cities.hereName(),
			count = `{#rows}/{cities.maxPlayers()}`,
			close = ctx.text("playerlist.close", {
				key = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "B" else "Tab",
			}),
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

	local function toggle()
		if window.isOpen() then
			close()
		elseif not Topbar.resting() then
			ctx.hud.cover(close)
			keys.Enabled = true
			window.open()
			render()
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

	local always = Keys.context("VoxelLista")
	Keys.bind(always, "Lista", { Enum.KeyCode.Tab, Enum.KeyCode.DPadRight }, toggle)
	Keys.mount(always)
	Keys.bind(keys, "FecharLista", { Enum.KeyCode.ButtonB }, close)
	Keys.mount(keys)
end

return PlayerList
