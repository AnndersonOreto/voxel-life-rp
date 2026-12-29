--!strict
-- A janela dos controles do carro, do botão "?" (escolha do dono em 29/12): um teclado com as teclas do
-- carro coloridas por assunto. No controle e no toque não há teclado: os mesmos quadros coloridos
-- mostram o botão do controle ou o desenho do botão da tela. As cores ficam em Style.CarKeys.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Pieces = require(ReplicatedStorage.Shared.Pieces)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Controls = {}

local make, label, plate = Pieces.make, Pieces.label, Pieces.plate

local C = Style.CarKeys
local CENTER = Enum.TextXAlignment.Center

local TOPBAR = 58 -- a faixa dos botões do Roblox
local BASE = 7 -- a grossura das teclas
local GAP = 9

-- Teclado, nas medidas da tela de 1745 x 974 em que ele foi desenhado.
local SCREEN = Vector2.new(1745, 974)
local KEY, KEY_STEP = Vector2.new(112, 104), Vector2.new(121, 119)
local MARGIN = 46
local HEADER = 100
local BOARD = Vector2.new(1300, 592)
local ROWS = { { "QWERTYUIOP", 0 }, { "ASDFGHJKL", 34 }, { "ZXCVBNM", 90 } }
local SPACE_X, SPACE_WIDTH = 300, 590
local PRESSED = 5

-- Quadros do controle e do toque.
local TILE = 78
local TILES_HEADER = 56

export type Info = { driver: boolean, siren: boolean }
type Kind = "drive" | "lights" | "doors" | "other"
type Control = {
	id: string, -- a chave do texto: vehicles.key.<id>
	kind: Kind,
	keys: { string }, -- no teclado
	pad: Enum.KeyCode?, -- no controle; nil: não tem
	icon: { any }?, -- no toque: o ícone e o giro de cada um; nil: o botão já tem nome na tela
	touch: string?, -- o texto no toque e no controle, quando muda
}

local LIST: { Control } = {
	{ id = "gas", kind = "drive", keys = { "W" }, pad = Enum.KeyCode.ButtonR2, icon = { { "seta", 0 } } },
	{ id = "brake", kind = "drive", keys = { "S" }, pad = Enum.KeyCode.ButtonL2, icon = { { "seta", 180 } } },
	{
		id = "left",
		kind = "drive",
		keys = { "A" },
		pad = Enum.KeyCode.Thumbstick1,
		icon = { { "seta", -90 }, { "seta", 90 } },
		touch = "steer",
	},
	{ id = "hand", kind = "drive", keys = { " " }, pad = Enum.KeyCode.ButtonA, icon = { { "freioDeMao", 0 } } },
	{ id = "horn", kind = "lights", keys = { "K" }, pad = Enum.KeyCode.ButtonL3, icon = { { "buzina", 0 } } },
	{ id = "lights", kind = "lights", keys = { "L" }, pad = Enum.KeyCode.ButtonR1, icon = { { "farol", 0 } } },
	{ id = "beacon", kind = "lights", keys = { "J" }, pad = Enum.KeyCode.ButtonL1, icon = { { "sirene", 0 } } },
	{ id = "wail", kind = "lights", keys = { "B" }, pad = Enum.KeyCode.DPadDown, touch = "siren" },
	{ id = "yelp", kind = "lights", keys = { "N" } },
	{ id = "priority", kind = "lights", keys = { "M" } },
	{ id = "pattern", kind = "lights", keys = { "V" } },
	{ id = "hazard", kind = "lights", keys = { "O" } },
	{ id = "lock", kind = "doors", keys = { "T" }, pad = Enum.KeyCode.ButtonX, icon = { { "cadeado", 0 } } },
	{ id = "eject", kind = "doors", keys = { "P" }, pad = Enum.KeyCode.ButtonY, icon = { { "bota", 0 } } },
	{ id = "leave", kind = "doors", keys = { "F" }, pad = Enum.KeyCode.ButtonB, icon = { { "sair", 0 } } },
	{ id = "help", kind = "other", keys = { "I" }, pad = Enum.KeyCode.ButtonR3, icon = { { "ajuda", 0 } } },
	{ id = "phone", kind = "other", keys = { "X" }, pad = Enum.KeyCode.DPadUp, icon = { { "celular", 0 } } },
}
-- O passageiro só tem estes.
local PASSENGER = { leave = true, help = true, phone = true }
local PATROL = { beacon = true, wail = true, yelp = true, priority = true, pattern = true } -- só na viatura
local LEGEND: { Kind } = { "drive", "lights", "doors" }

local function lit(control: Control, info: Info): boolean
	if not info.driver then
		return PASSENGER[control.id] == true
	end
	return info.siren or not PATROL[control.id]
end

-- info: quem está olhando, na hora de abrir.
function Controls.new(ctx: Types.Context, info: () -> Info)
	local self = {}
	local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local backdrop = Backdrop.new(parent, "VoxelControlesFundo")
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelControles",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)
	-- Na frente das teclas do carro: com a janela aberta, o B do controle fecha em vez de descer.
	local keys = Keys.context("VoxelControles", { Enabled = false, Priority = 2200, Sink = true })
	local caps: { [string]: Frame } = {} -- as tampas das teclas, para afundar

	-- A placa, o título e o X. Devolve a placa.
	local function panel(size: Vector2, margin: number, top: number, title: number, scale: number): Frame
		local board: Frame = make("Frame", {
			Name = "Painel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.panel,
			BorderSizePixel = 0,
			Position = UDim2.new(0.5, 0, 0.5, if gui.AbsoluteSize.Y < 500 then TOPBAR / 2 else 0),
			Size = UDim2.fromOffset(size.X, size.Y),
		}, gui)
		Style.corner(board, UDim.new(0, title * 0.8))
		make("UIStroke", { Color = C.edge, Thickness = 3 }, board)
		make("UIScale", { Scale = scale }, board)
		label({
			Name = "Titulo",
			FontFace = Style.FontBold,
			Position = UDim2.fromOffset(margin, 0),
			Size = UDim2.new(1, -margin * 2 - top, 0, top),
			Text = ctx.text("vehicles.controls"),
			TextSize = title,
		}, board)
		local side = top * 0.62
		local close: TextButton = make("TextButton", {
			Name = "Fechar",
			AnchorPoint = Vector2.new(1, 0.5),
			AutoLocalize = false,
			BackgroundColor3 = C.key,
			BorderSizePixel = 0,
			FontFace = Style.FontBold,
			Modal = true, -- solta o mouse em primeira pessoa
			Position = UDim2.new(1, -margin, 0, top / 2),
			Size = UDim2.fromOffset(side, side),
			Text = "X",
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = title * 0.8,
		}, board)
		Style.corner(close, UDim.new(0, side / 5))
		close.Activated:Connect(function()
			self.close()
		end)
		return board
	end

	-- Uma tecla: a base escura e a tampa. Devolve a tampa.
	local function key(board: Frame, x: number, y: number, size: Vector2, kind: Kind?): Frame
		local round = size.Y / 7.5
		local area = UDim2.fromOffset(size.X, size.Y)
		local base = plate("Base", C.base, UDim2.fromOffset(x, y + BASE), area, round, board)
		base.Name = "Tecla"
		return plate("Tampa", if kind then C[kind] else C.key, UDim2.fromOffset(0, -BASE), area, round, base)
	end

	local function keyboard(who: Info)
		local size = gui.AbsoluteSize
		local wanted = math.max(math.min(size.X / SCREEN.X, size.Y / SCREEN.Y), 0.72)
		local scale = math.min(wanted, size.X * 0.96 / BOARD.X, size.Y * 0.9 / BOARD.Y)
		local board = panel(BOARD, MARGIN, HEADER, 32, scale)
		local used: { [string]: { kind: Kind, text: string } } = {}
		for _, control in LIST do
			if lit(control, who) then
				used[control.keys[1]] = { kind = control.kind, text = ctx.text(`vehicles.key.{control.id}`) }
			end
		end
		if who.driver then
			used.D = { kind = "drive", text = ctx.text("vehicles.key.right") }
		end
		local function draw(name: string, title: string, x: number, y: number, area: Vector2)
			local use = used[name]
			local cap = key(board, x, y, area, use and use.kind)
			caps[name] = if use then cap else nil :: any
			label({
				Name = "Letra",
				FontFace = Style.FontBold,
				Position = UDim2.fromOffset(0, if use then 14 else 0),
				Size = if use then UDim2.new(1, 0, 0, 40) else UDim2.fromScale(1, 1),
				Text = title,
				TextColor3 = if use then C.ink else C.keyText,
				TextSize = if use then 32 else 26,
				TextXAlignment = CENTER,
			}, cap)
			if use then
				label({
					Name = "Nome",
					FontFace = Style.FontBold,
					Position = UDim2.fromOffset(2, 60),
					Size = UDim2.new(1, -4, 0, 26),
					Text = use.text,
					TextColor3 = C.ink,
					TextSize = 17,
					TextXAlignment = CENTER,
				}, cap)
			end
		end
		for row, line in ROWS do
			local letters, shift = line[1] :: string, line[2] :: number
			for index = 1, #letters do
				local letter = letters:sub(index, index)
				local x = MARGIN + shift + (index - 1) * KEY_STEP.X
				draw(letter, letter, x, HEADER + (row - 1) * KEY_STEP.Y, KEY)
			end
		end
		local low = HEADER + 3 * KEY_STEP.Y
		draw(" ", ctx.text("vehicles.key.space"), MARGIN + SPACE_X, low, Vector2.new(SPACE_WIDTH, KEY.Y))
		if who.driver then
			for index, kind in LEGEND do
				local y = low + 4 + (index - 1) * 36
				plate("Cor", C[kind], UDim2.fromOffset(978, y + 2), UDim2.fromOffset(22, 22), 6, board)
				label({
					Name = "Assunto",
					Position = UDim2.fromOffset(1012, y),
					Size = UDim2.fromOffset(240, 26),
					Text = ctx.text(`vehicles.keys.{kind}`),
					TextSize = 19,
				}, board)
			end
		end
	end

	local function tiles(who: Info, gamepad: boolean)
		local size = gui.AbsoluteSize
		local portrait = size.Y > size.X
		local columns = if portrait then 3 else 4
		local tile = Vector2.new(if portrait then 108 else 140, TILE)
		local margin = if portrait then 16 else 20
		local list: { Control } = {}
		for _, control in LIST do
			if lit(control, who) and (if gamepad then control.pad ~= nil else control.icon ~= nil) then
				table.insert(list, control)
			end
		end
		local rows = math.ceil(#list / columns)
		local step = tile + Vector2.new(GAP, GAP + BASE)
		local area =
			Vector2.new(margin * 2 + columns * step.X - GAP, TILES_HEADER + rows * step.Y - GAP + BASE + margin)
		local most = if gamepad then 1.7 else 1.15
		local room = size.Y - (if size.Y < 500 then TOPBAR + 24 else 40)
		local board = panel(area, margin, TILES_HEADER, 21, math.min(most, size.X * 0.96 / area.X, room / area.Y))
		for index, control in list do
			local column, row = (index - 1) % columns, (index - 1) // columns
			local cap = key(board, margin + column * step.X, TILES_HEADER + row * step.Y + BASE, tile, control.kind)
			local color = C[control.kind]
			if gamepad then
				local hole = plate("Botao", C.ink, UDim2.new(0.5, -19, 0, 7), UDim2.fromOffset(38, 38), 10, cap)
				make("ImageLabel", {
					Name = "Imagem",
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = UserInputService:GetImageForKeyCode(control.pad :: Enum.KeyCode),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(32, 32),
				}, hole)
			else
				local icons = control.icon or {}
				for spot, icon in icons do
					local cell = make("Frame", {
						Name = "Icone",
						AnchorPoint = Vector2.new(0.5, 0),
						BackgroundTransparency = 1,
						Position = UDim2.new(0.5, (spot - (#icons + 1) / 2) * 34, 0, 11),
						Rotation = icon[2],
						Size = UDim2.fromOffset(30, 30),
					}, cap)
					Icons.draw(cell, icon[1], C.ink, color)
				end
			end
			label({
				Name = "Nome",
				FontFace = Style.FontBold,
				Position = UDim2.fromOffset(2, 50),
				Size = UDim2.new(1, -4, 0, 18),
				Text = ctx.text(`vehicles.key.{control.touch or control.id}`),
				TextColor3 = C.ink,
				TextSize = 14,
				TextXAlignment = CENTER,
			}, cap)
		end
	end

	local function render()
		if not gui.Enabled then
			return
		end
		gui:ClearAllChildren()
		table.clear(caps)
		local who = info()
		local input = UserInputService.PreferredInput
		if input == Enum.PreferredInput.Touch or input == Enum.PreferredInput.Gamepad then
			tiles(who, input == Enum.PreferredInput.Gamepad)
		else
			keyboard(who)
		end
	end

	function self.close()
		if gui.Enabled then
			gui.Enabled = false
			gui:ClearAllChildren()
			table.clear(caps)
			backdrop.hide()
			keys.Enabled = false
			ctx.hud.cover(nil)
			ctx.interact.window(nil)
		end
	end

	function self.toggle()
		if gui.Enabled then
			self.close()
			return
		end
		ctx.hud.clear("esquerda") -- a dica das teclas
		ctx.hud.cover(self.close)
		ctx.interact.window(self.close)
		gui.Enabled = true
		keys.Enabled = true
		backdrop.show()
		render()
	end

	Keys.bind(keys, "FecharControles", { Enum.KeyCode.ButtonB }, self.close)
	Keys.mount(keys)

	-- As teclas do desenho afundam junto com as de verdade.
	local function press(input: InputObject, down: boolean)
		local code = input.KeyCode
		local cap = gui.Enabled and caps[if code == Enum.KeyCode.Space then " " else code.Name]
		if cap then
			cap.Position = UDim2.fromOffset(0, if down then PRESSED - BASE else -BASE)
		end
	end
	UserInputService.InputBegan:Connect(function(input: InputObject)
		press(input, true)
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		press(input, false)
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
	ctx.languageChanged:Connect(render)
	return self
end

return Controls
