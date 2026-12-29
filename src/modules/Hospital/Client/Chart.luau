--!strict
-- A tela de quem desmaiou (escolha do dono em 28/12): o prontuário numa prancheta, com a foto, os
-- descontos de tempo, a conta e o carimbo da alta. Nos segundos caído na rua, só o texto. As cores
-- ficam em Style.Hospital.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Pieces = require(ReplicatedStorage.Shared.Pieces)
local Style = require(ReplicatedStorage.Shared.Style)

local Chart = {}

local C = Style.Hospital
local make, label, plate = Pieces.make, Pieces.label, Pieces.plate
local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local TOPBAR = 60
local MAX_ROWS = 7

-- Medidas da prancheta: em pé (PC e celular em pé) e deitada (celular deitado, para a letra caber).
local TALL = {
	size = Vector2.new(500, 748),
	paper = { 26, 52, 26 }, -- lados, em cima, embaixo
	clip = Vector2.new(200, 88),
	photo = { 34, 48, 92 },
	name = 32,
	rows = { 34, 162, 380, 260, 52 }, -- x, y, largura, altura de todas, altura máxima de uma
	stamp = { 224, 537, 360, 178 }, -- centro e tamanho
	time = 92,
	tilt = 2.2,
}
local WIDE = {
	size = Vector2.new(620, 410),
	paper = { 20, 38, 18 },
	clip = Vector2.new(170, 64),
	photo = { 24, 32, 72 },
	name = 28,
	rows = { 24, 120, 312, 222, 46 },
	stamp = { 462, 216, 196, 144 },
	time = 66,
	tilt = 1.5,
}

-- short: o nome no celular deitado, onde a linha é mais estreita. look: "gain" ou "loss".
export type Row = { name: string, short: string?, value: string, look: string? }
export type View = { name: string, title: string, state: string, leave: string, rows: { Row } }

function Chart.new(parent: Instance, userId: number)
	local self = {}
	local function screen(name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
		return make("ScreenGui", {
			Name = name,
			DisplayOrder = order,
			Enabled = false,
			ResetOnSpawn = false,
			ScreenInsets = insets,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		}, parent)
	end
	local full = UDim2.fromScale(1, 1)
	local shade = screen("VoxelDesmaiadoFundo", 4, Enum.ScreenInsets.None)
	plate("Fundo", Color3.new(), UDim2.new(), full, 0, shade).BackgroundTransparency = 0.7
	local gui = screen("VoxelDesmaiado", 20, Enum.ScreenInsets.DeviceSafeInsets)
	local curtain = screen("VoxelDesmaiadoEscuro", 60, Enum.ScreenInsets.None)
	local dark = plate("Escuro", Color3.new(), UDim2.new(), full, 0, curtain)
	dark.BackgroundTransparency = 1

	local function outlined(props: { [string]: any }): TextLabel
		local text = label(props, gui)
		make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
			Color = Style.Colors.outline,
			LineJoinMode = Enum.LineJoinMode.Round,
			Thickness = 3,
		}, text)
		return text
	end
	local title = outlined({ Name = "Titulo", FontFace = Style.FontBlack })
	local sub = outlined({ Name = "Detalhe" })

	-- Prancheta ------------------------------------------------------------------------------------
	local board: Frame = make("Frame", {
		Name = "Prontuario",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	local scale: UIScale = make("UIScale", {}, board)
	plate("Espessura", C.woodEdge, UDim2.fromOffset(0, 12), full, 18, board)
	plate("Madeira", C.wood, UDim2.new(), full, 18, board)
	local paper = plate("Papel", C.paper, UDim2.new(), full, 0, board)
	local clip = plate("Prendedor", Color3.new(1, 1, 1), UDim2.new(), full, 12, board)
	clip.AnchorPoint = Vector2.new(0.5, 0)
	make("UIGradient", { Color = ColorSequence.new(C.clip[1], C.clip[2]), Rotation = 90 }, clip)
	local hole = plate("Furo", C.clipHole, UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(34, 34), 17, clip)
	hole.AnchorPoint = Vector2.new(0.5, 0.5)

	local photo: ImageLabel = make("ImageLabel", {
		Name = "Foto",
		BackgroundColor3 = C.photo,
		BorderSizePixel = 0,
		Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, userId)}&w=150&h=150`,
	}, paper)
	Style.stroke(photo, C.title, 4)
	local header = label({
		Name = "Cabecalho",
		FontFace = Style.FontBold,
		TextColor3 = C.title,
		TextSize = 17,
	}, paper)
	local owner = label({
		Name = "Nome",
		FontFace = Style.FontBlack,
		TextColor3 = C.ink,
		TextScaled = true,
	}, paper)
	local ownerSize: UITextSizeConstraint = make("UITextSizeConstraint", { MinTextSize = 12 }, owner)
	local condition = label({ Name = "Situacao", TextColor3 = C.inkSoft, TextSize = 17 }, paper)

	local rows: { { frame: Frame, name: TextLabel, value: TextLabel } } = {}
	for index = 1, MAX_ROWS do
		local row: Frame = make("Frame", { Name = `Linha{index}`, BackgroundTransparency = 1 }, paper)
		plate("Risco", C.line, UDim2.new(0, 0, 1, -2), UDim2.new(1, 0, 0, 2), 0, row)
		rows[index] = {
			frame = row,
			name = label({ Name = "Nome", Size = full, TextColor3 = C.inkSoft, TextSize = 19 }, row),
			value = label({
				Name = "Valor",
				FontFace = Style.FontBold,
				Size = full,
				TextSize = 20,
				TextXAlignment = RIGHT,
			}, row),
		}
	end

	local stamp: Frame = make("Frame", {
		Name = "Carimbo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Rotation = -4,
	}, paper)
	Style.corner(stamp, UDim.new(0, 14))
	Style.stroke(stamp, C.loss, 6)
	local leave = label({
		Name = "Alta",
		FontFace = Style.FontBold,
		Position = UDim2.fromScale(0, 0.1),
		Size = UDim2.fromScale(1, 0.18),
		TextColor3 = C.loss,
		TextSize = 23,
		TextXAlignment = CENTER,
	}, stamp)
	local time = label({
		Name = "Tempo",
		FontFace = Style.FontBlack,
		Position = UDim2.fromScale(0, 0.3),
		Size = UDim2.fromScale(1, 0.58),
		TextColor3 = C.loss,
		TextXAlignment = CENTER,
	}, stamp)

	local count = 0
	local listed: { Row } = {}
	local function layout()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local upright = size.Y > size.X
		local small = not upright and size.Y < 600
		local use = if small then WIDE else TALL
		board.Size = UDim2.fromOffset(use.size.X, use.size.Y)
		board.Rotation = use.tilt
		local side, top, bottom = use.paper[1], use.paper[2], use.paper[3]
		paper.Position = UDim2.fromOffset(side, top)
		paper.Size = UDim2.new(1, -2 * side, 1, -top - bottom)
		clip.Position, clip.Size = UDim2.new(0.5, 0, 0, -18), UDim2.fromOffset(use.clip.X, use.clip.Y)
		local x, y, face = use.photo[1], use.photo[2], use.photo[3]
		photo.Position, photo.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(face, face)
		local beside = x + face + 20
		header.Position, header.Size = UDim2.fromOffset(beside, y), UDim2.new(1, -beside - 16, 0, 20)
		owner.Position = UDim2.fromOffset(beside, y + 20)
		owner.Size = UDim2.new(1, -beside - 16, 0, face - 42)
		ownerSize.MaxTextSize = use.name
		condition.Position = UDim2.fromOffset(beside, y + face - 20)
		condition.Size = UDim2.new(1, -beside - 16, 0, 20)
		local height = math.min(use.rows[5], use.rows[4] / math.max(1, count))
		for index, row in rows do
			row.frame.Position = UDim2.fromOffset(use.rows[1], use.rows[2] + (index - 1) * height)
			row.frame.Size = UDim2.fromOffset(use.rows[3], height)
			local one = listed[index]
			if one then
				row.name.Text = if small then one.short or one.name else one.name
			end
		end
		stamp.Position = UDim2.fromOffset(use.stamp[1], use.stamp[2])
		stamp.Size = UDim2.fromOffset(use.stamp[3], use.stamp[4])
		time.TextSize = use.time

		local across, down = use.size.X + 30, use.size.Y + 46
		if upright then
			scale.Scale = math.min((size.X - 16) / across, (size.Y - TOPBAR) * 0.62 / down, 1.3)
			board.Position = UDim2.new(0.5, 0, 1, -(down / 2) * scale.Scale + 4)
			title.Position, title.TextSize = UDim2.fromOffset(0, TOPBAR + 4), 36
			title.Size = UDim2.new(1, 0, 0, 44)
			sub.Position, sub.TextSize = UDim2.fromOffset(0, TOPBAR + 48), 17
			sub.Size = UDim2.new(1, 0, 0, 24)
			title.TextXAlignment, sub.TextXAlignment = CENTER, CENTER
			return
		end
		local letters = math.clamp(size.Y / 900, 0.55, 1.5)
		if small then
			scale.Scale = math.min((size.Y - 10) / down, size.X * 0.6 / across)
			board.Position = UDim2.new(1, -(across / 2) * scale.Scale - 6, 0.5, 4)
		else
			scale.Scale = math.min((size.Y - 40) / down, size.X * 0.4 / across, size.Y / 900)
			board.Position = UDim2.new(1, -math.max(size.X * 0.228, across / 2 * scale.Scale + 20), 0.5, -4)
		end
		local left = if small then 20 else size.X * 0.05
		title.Position = UDim2.new(0, left, 1, -(210 * letters))
		title.Size, title.TextSize = UDim2.fromOffset(size.X * 0.5, 74 * letters), 60 * letters
		sub.Position = UDim2.new(0, left + 2, 1, -(134 * letters))
		sub.Size, sub.TextSize = UDim2.fromOffset(size.X * 0.5, 32 * letters), math.max(15, 23 * letters)
		title.TextXAlignment, sub.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	-- O texto grande: vermelho nos segundos caído (down), branco na maca. A prancheta só aparece com
	-- setChart.
	function self.show(big: string, small: string, down: boolean)
		title.Text, sub.Text = big, small
		title.TextColor3 = if down then C.out else Color3.new(1, 1, 1)
		if not gui.Enabled then
			gui.Enabled, shade.Enabled = true, true
			layout()
		end
	end

	function self.setChart(view: View?)
		board.Visible = view ~= nil
		if view == nil then
			return
		end
		header.Text, owner.Text, condition.Text, leave.Text = view.title, view.name, view.state, view.leave
		listed, count = view.rows, math.min(#view.rows, MAX_ROWS)
		for index, row in rows do
			local one = view.rows[index]
			row.frame.Visible = one ~= nil
			if one then
				row.value.Text = one.value
				row.value.TextColor3 = if one.look then C[one.look] else C.ink
			end
		end
		layout()
	end

	function self.setTime(text: string)
		time.Text = text
	end

	function self.hide()
		gui.Enabled, shade.Enabled, board.Visible = false, false, false
	end

	-- Escurece ou clareia a tela inteira: esconde a ida para a maca e a volta.
	local moving: Tween? = nil
	function self.curtain(on: boolean, seconds: number)
		curtain.Enabled = true
		if moving then
			moving:Cancel()
		end
		local tween = TweenService:Create(
			dark,
			TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = if on then 0 else 1 }
		)
		moving = tween
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not on then
				curtain.Enabled = false
			end
		end)
		tween:Play()
	end

	return self
end

return Chart
