--!strict
-- A janela do balcão "Planos de saúde" (escolha do dono em 28/12): duas carteirinhas, azul para o Padrão
-- e amarela para o Max, cada uma com o botão de contratar embaixo. As cores ficam em Style.Hospital.
--
-- Só desenha: quem pede é o Plans, e quem cobra é o servidor.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Pieces = require(ReplicatedStorage.Shared.Pieces)
local Rules = require(ReplicatedStorage.Modules.Hospital.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local PlansWindow = {}

local C = Style.Hospital
local make, label, plate = Pieces.make, Pieces.label, Pieces.plate
local CENTER = Enum.TextXAlignment.Center
local CARD = Vector2.new(640, 400)
local HEADER = 88
local EDGE = 14
local BUTTON, NOTE = 80, 28
local BETWEEN = 80 -- entre as duas carteirinhas
local MAX_DOTS = 10
local TOPBAR = 60

export type Card = {
	title: string,
	big: string,
	uses: number, -- usos acesos
	most: number,
	bill: string, -- os dois benefícios
	time: string,
	change: string, -- embaixo do tempo, em cinza
	buy: string,
	canBuy: boolean,
	note: string,
	look: string?, -- "bom" ou "ruim"
}

export type Options = { parent: Instance, onBuy: (id: string) -> (), onClose: () -> () }

local function tone(look: string?): Color3
	return if look == "bom" then C.good elseif look == "ruim" then C.bad else C.muted
end

function PlansWindow.new(options: Options)
	local self = {}
	local backdrop = Backdrop.new(options.parent, "VoxelPlanosFundo")
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelPlanos",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Modal = true, -- solta o mouse em primeira pessoa
		Size = UDim2.fromOffset(52, 52),
		Text = "X",
		TextColor3 = C.close,
		TextSize = 28,
	}, gui)
	close.Activated:Connect(options.onClose)

	type Column = {
		frame: Frame,
		scale: UIScale,
		button: TextButton,
		note: TextLabel,
		render: (Card) -> (),
	}
	local columns: { Column } = {}
	for index, plan in Rules.PLANS do
		local look = C.plans[plan.id]
		local frame: Frame = make("Frame", { Name = plan.id, BackgroundTransparency = 1 }, gui)
		local card: Frame = make("Frame", {
			Name = "Carteirinha",
			BackgroundTransparency = 1,
			Rotation = if index == 1 then -2 else 2,
			Size = UDim2.fromOffset(CARD.X, CARD.Y),
		}, frame)
		local full = UDim2.fromScale(1, 1)
		plate("Sombra", Color3.new(), UDim2.fromOffset(6, 38), full, 34, card).BackgroundTransparency = 0.72
		plate("Espessura", look.edge, UDim2.fromOffset(0, EDGE), full, 26, card)
		local body = plate("Corpo", Color3.new(1, 1, 1), UDim2.new(), full, 26, card)
		local edge = HEADER / CARD.Y
		make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, look.accent),
				ColorSequenceKeypoint.new(edge, look.accent),
				ColorSequenceKeypoint.new(edge + 0.001, C.body[1]),
				ColorSequenceKeypoint.new(1, C.body[2]),
			}),
			Rotation = 90,
		}, body)
		local white = Color3.new(1, 1, 1)
		for _, mark in Pieces.blocks(Pieces.CROSS, white, white, UDim2.fromOffset(372, 112), 250, card):GetChildren() do
			(mark :: Frame).BackgroundTransparency = 0.94
		end
		Pieces.blocks(Pieces.CROSS, look.ink, look.ink, UDim2.fromOffset(32, 20), 48, card)
		local title = label({
			Name = "Titulo",
			FontFace = Style.FontBlack,
			Position = UDim2.fromOffset(98, 0),
			Size = UDim2.fromOffset(520, HEADER),
			TextColor3 = look.ink,
			TextSize = 34,
		}, card)
		local big = label({
			Name = "Usos",
			FontFace = Style.FontBlack,
			Position = UDim2.fromOffset(36, 108),
			Size = UDim2.fromOffset(568, 90),
			TextColor3 = look.accent,
			TextScaled = true,
		}, card)
		make("UITextSizeConstraint", { MaxTextSize = 76, MinTextSize = 20 }, big)
		local dots: { Frame } = {}
		for dot = 1, MAX_DOTS do
			dots[dot] =
				plate("Uso", C.off, UDim2.fromOffset(36 + (dot - 1) * 55, 206), UDim2.fromOffset(46, 18), 0, card)
		end
		local function line(name: string, y: number, height: number, props: { [string]: any }): TextLabel
			props.Name = name
			props.Position, props.Size = UDim2.fromOffset(36, y), UDim2.fromOffset(568, height)
			return label(props, card)
		end
		local bill = line("Conta", 242, 36, { FontFace = Style.FontBold, TextSize = 25 })
		local time = line("Tempo", 284, 36, { FontFace = Style.FontBold, TextSize = 25 })
		local change = line("DeParaTempo", 320, 32, { TextColor3 = C.muted, TextSize = 24 })
		local button, setButton = Pieces.button("Contratar", 10, 6, 28, C.hover, frame)
		button.Activated:Connect(function()
			options.onBuy(plan.id)
		end)
		local note = label({ Name = "Aviso", TextSize = 20, TextWrapped = true, TextXAlignment = CENTER }, frame)
		columns[index] = {
			frame = frame,
			scale = make("UIScale", {}, frame),
			button = button,
			note = note,
			render = function(view: Card)
				title.Text, big.Text = view.title, view.big
				bill.Text, time.Text, change.Text = view.bill, view.time, view.change
				for dot, one in dots do
					one.Visible = dot <= view.most
					one.BackgroundColor3 = if dot <= view.uses then look.accent else C.off
				end
				setButton(view.buy, if view.canBuy then look.button else C.buttonOff, view.canBuy)
				note.Text, note.TextColor3 = view.note, tone(view.look)
			end,
		}
	end
	local hint = label({
		Name = "SemPlano",
		AnchorPoint = Vector2.new(0.5, 0),
		FontFace = Style.FontBold,
		RichText = true,
		TextScaled = true,
		TextXAlignment = CENTER,
	}, gui)
	make("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 11 }, hint)

	-- Lado a lado; na tela em pé, uma embaixo da outra.
	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local upright = screen.Y > screen.X
		local small = upright or screen.Y < 600
		local top = CARD.Y + (if small then 40 else 76)
		local height = top + BUTTON + 14 + NOTE
		for _, one in columns do
			one.button.Position, one.button.Size = UDim2.fromOffset(30, top), UDim2.fromOffset(CARD.X - 60, BUTTON)
			one.note.Position = UDim2.fromOffset(0, top + BUTTON + 14)
			one.note.Size = UDim2.fromOffset(CARD.X, NOTE)
			one.note.TextSize = if small then 26 else 20
			one.frame.Size = UDim2.fromOffset(CARD.X, height)
		end
		local free = screen.Y - TOPBAR - 8
		local line = if small then 22 else 40
		local scale, start
		if upright then
			scale = math.min((screen.X - 36) / CARD.X, (free - line - 30) / (2 * height + 40), 1.2)
			start = TOPBAR + math.max(0, free - line - 14 - (2 * height + 40) * scale) / 2
			for index, one in columns do
				one.frame.Position =
					UDim2.fromOffset((screen.X - CARD.X * scale) / 2, start + (index - 1) * (height + 40) * scale)
			end
			start += (2 * height + 40) * scale
		else
			local wide = 2 * CARD.X + BETWEEN
			scale = math.min((free - line - 8) / height, (screen.X - 40) / wide, 1.35)
			if not small then
				scale = math.min(scale, screen.X * 0.85 / wide)
			end
			start = TOPBAR + math.max(0, free - line - height * scale) / 2
			for index, one in columns do
				one.frame.Position =
					UDim2.fromOffset((screen.X - wide * scale) / 2 + (index - 1) * (CARD.X + BETWEEN) * scale, start)
			end
			start += height * scale
		end
		for _, one in columns do
			one.scale.Scale = scale
		end
		hint.Position = UDim2.new(0.5, 0, 0, start + (if small then 6 else 40 * scale))
		hint.Size = UDim2.new(1, -24, 0, if small then line else 34 * scale)
		close.Position = if small then UDim2.new(1, -4, 0, 4) else UDim2.new(1, -28, 0, 20)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	function self.render(cards: { Card }, text: string)
		for index, card in cards do
			columns[index].render(card)
		end
		hint.Text = text
	end

	function self.open()
		gui.Enabled = true
		backdrop.show()
		layout()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			for _, one in columns do
				if one.button.Interactable then
					GuiService.SelectedObject = one.button
					break
				end
			end
		end
	end

	function self.close()
		gui.Enabled = false
		backdrop.hide()
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
	end

	function self.isOpen(): boolean
		return gui.Enabled
	end

	return self
end

return PlansWindow
