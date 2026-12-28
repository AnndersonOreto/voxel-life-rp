--!strict
-- A tela de mover pontos (VOX-127), escolhida pelo dono em 27/12: o título em cima, as ferramentas
-- em quadrados embaixo (no toque, em duas colunas à direita) e, no lugar delas, a pergunta antes de
-- salvar um ponto num lugar ruim. Aqui só se desenha; quem decide é o init.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Style = require(ReplicatedStorage.Shared.Style)

local View = {}

local C = Style.Editor
local TOP = 58
local SIDE, GAP = 108, 12
local NOTICE_SECONDS = 4

export type Tool = { id: string, icon: string, text: string }
export type Question = { icon: string?, title: string, text: string, yes: string, no: string, color: Color3? }

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local item: any = Instance.new(className)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	if item:IsA("TextButton") then
		item.AutoButtonColor = false
	end
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

-- tools: na ordem da barra. more: os que no toque ficam atrás do botão "Mais".
function View.new(options: {
	tools: { Tool },
	more: { [string]: boolean },
	text: (key: string, args: { [string]: any }?) -> string,
	onTool: (id: string) -> (),
	onSave: () -> (),
	onCancel: () -> (),
	onClose: () -> (),
})
	local text = options.text
	local self = {}
	local connections: { RBXScriptConnection } = {}
	local gui: ScreenGui = make("ScreenGui", {
		DisplayOrder = 26,
		Name = "VoxelPontos",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))

	-- O título -------------------------------------------------------------------------------
	local head: Frame = make("Frame", {
		BackgroundColor3 = C.dark,
		BackgroundTransparency = 0.06,
		Size = UDim2.new(1, 0, 0, TOP),
	}, gui)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 0.12),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, head)
	-- O título e o X ficam entre os ícones do Roblox e a borda, em qualquer tela.
	local safe: ScreenGui = make("ScreenGui", {
		DisplayOrder = 27,
		Name = "VoxelPontosTopo",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
	}, Players.LocalPlayer.PlayerGui)
	local titles: Frame = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -80, 1, 0),
	}, safe)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 16),
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, titles)
	make("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 30),
		Text = text("core.points.title"),
		TextColor3 = Style.Colors.text,
		TextSize = 21,
	}, titles)
	local count: TextLabel = make("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = Style.Font,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 30),
		Text = "",
		TextColor3 = Style.Colors.info,
		TextSize = 15,
	}, titles)
	local close: TextButton = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Name = "Fechar",
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(TOP, TOP),
		Text = "X",
		TextColor3 = C.close,
		TextSize = 25,
	}, safe)
	close.Activated:Connect(options.onClose)

	-- As ferramentas ---------------------------------------------------------------------------
	local dock: Frame = make("Frame", { BackgroundTransparency = 1, Name = "Ferramentas" }, gui)
	local dockScale: UIScale = make("UIScale", {}, dock)
	local squares: { [string]: { button: TextButton, key: TextLabel, label: TextLabel, paint: (on: boolean, off: boolean) -> () } } =
		{}

	local function square(id: string, icon: string, caption: string, key: string): TextButton
		local button: TextButton = make("TextButton", {
			BackgroundColor3 = C.panel,
			Name = id,
			Size = UDim2.fromOffset(SIDE, SIDE),
			Text = "",
		}, dock)
		Style.corner(button, UDim.new(0, 7))
		local stroke = Style.stroke(button, C.light, 1.5)
		local holder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 0, 42),
			Size = UDim2.fromOffset(34, 34),
		}, button)
		Icons.draw(holder, icon, Style.Colors.text, C.panel)
		local label = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			FontFace = Style.FontBold,
			LineHeight = 0.95,
			Position = UDim2.new(0.5, 0, 0, 81),
			Size = UDim2.new(1, -8, 0, 36),
			Text = caption,
			TextColor3 = Style.Colors.text,
			TextSize = 14,
			TextWrapped = true,
		}, button)
		local number: TextLabel = make("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = Style.Font,
			Position = UDim2.fromOffset(8, 5),
			Size = UDim2.fromOffset(20, 16),
			Text = key,
			TextColor3 = Style.Colors.muted,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, button)
		local veil = make("Frame", {
			BackgroundColor3 = C.panel,
			BackgroundTransparency = 0.35,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 5,
		}, button)
		Style.corner(veil, UDim.new(0, 7))
		local function paint(on: boolean, off: boolean)
			button.BackgroundColor3 = if on then C.panel:Lerp(C.light, 0.22) else C.panel
			button.BackgroundTransparency = if on then 0.08 else 0.18
			stroke.Thickness = if on then 2.5 else 1.5
			stroke.Transparency = if on then 0 elseif off then 0.75 else 0.45
			veil.Visible = off
			label.TextTransparency = 0
		end
		paint(false, false)
		squares[id] = { button = button, key = number, label = label, paint = paint }
		return button
	end

	local more = false -- toque: os botões atrás do "Mais" estão à mostra
	local place: () -> ()
	for index, tool in options.tools do
		square(tool.id, tool.icon, tool.text, tostring(index)).Activated:Connect(function()
			options.onTool(tool.id)
		end)
	end
	square("mais", "pontos", text("core.points.tool.more"), "").Activated:Connect(function()
		more = not more
		place()
	end)

	local function wide(parent: Instance, name: string, caption: string, strong: boolean): TextButton
		local button: TextButton = make("TextButton", {
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = if strong then C.light else C.panel,
			BackgroundTransparency = if strong then 0 else 0.18,
			FontFace = Style.FontBold,
			Name = name,
			Size = UDim2.fromOffset(0, 50),
			Text = caption,
			TextColor3 = if strong then C.lightInk else Style.Colors.text,
			TextSize = 17,
		}, parent)
		Style.corner(button, UDim.new(0, 7))
		if not strong then
			Style.stroke(button, C.light, 1.5).Transparency = 0.45
		end
		make("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }, button)
		return button
	end
	local save = wide(dock, "Salvar", text("core.points.save"), true)
	local cancel = wide(dock, "Cancelar", text("core.points.cancel"), false)
	save.AutomaticSize, cancel.AutomaticSize = Enum.AutomaticSize.None, Enum.AutomaticSize.None
	save.Activated:Connect(options.onSave)
	cancel.Activated:Connect(options.onCancel)

	-- A pergunta e os avisos ---------------------------------------------------------------------
	local ask: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.05,
		Name = "Pergunta",
		Size = UDim2.fromOffset(0, 94),
		Visible = false,
	}, gui)
	local askScale: UIScale = make("UIScale", {}, ask)
	Style.corner(ask, UDim.new(0, 8))
	local askStroke = Style.stroke(ask, C.bad, 2)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 18),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, ask)
	make("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 22) }, ask)
	local askIcon: Frame = make("Frame", {
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(42, 42),
	}, ask)
	local askTexts: Frame = make("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 50),
	}, ask)
	local function askLine(y: number, height: number, font: Font, size: number, color: Color3): TextLabel
		return make("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			FontFace = font,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(0, height),
			TextColor3 = color,
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, askTexts)
	end
	local askTitle = askLine(0, 26, Style.FontBold, 19, Style.Colors.text)
	local askText = askLine(28, 20, Style.Font, 15, Style.Colors.info)
	local yes = wide(ask, "Sim", "", true)
	local no = wide(ask, "Nao", "", false)
	yes.LayoutOrder, no.LayoutOrder = 3, 4
	local answer: ((boolean) -> ())? = nil
	local function reply(value: boolean)
		local now = answer
		answer = nil
		ask.Visible = false
		dock.Visible = true
		if now then
			now(value)
		end
	end
	yes.Activated:Connect(function()
		reply(true)
	end)
	no.Activated:Connect(function()
		reply(false)
	end)

	local notice: TextLabel = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.08,
		FontFace = Style.FontBold,
		Name = "Aviso",
		Position = UDim2.new(0.5, 0, 0, TOP + 14),
		Size = UDim2.fromOffset(0, 40),
		TextColor3 = Style.Colors.text,
		TextSize = 16,
		Visible = false,
	}, gui)
	Style.corner(notice, UDim.new(0, 7))
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, notice)
	local noticeId = 0

	-- A lista de tipos de um ponto novo -------------------------------------------------------
	local picker: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.05,
		Name = "NovoPonto",
		Visible = false,
	}, gui)
	local pickerScale: UIScale = make("UIScale", {}, picker)
	Style.corner(picker, UDim.new(0, 8))
	Style.stroke(picker, C.light, 1.5).Transparency = 0.6
	make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -80, 0, 26),
		Text = text("core.points.new.title"),
		TextColor3 = Style.Colors.text,
		TextSize = 19,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, picker)
	local pickerClose: TextButton = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Position = UDim2.new(1, -6, 0, 4),
		Size = UDim2.fromOffset(46, 46),
		Text = "X",
		TextColor3 = C.close,
		TextSize = 20,
	}, picker)
	local rows: ScrollingFrame = make("ScrollingFrame", {
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(20, 54),
		ScrollBarImageColor3 = Style.Colors.muted,
		ScrollBarThickness = 5,
		Size = UDim2.new(1, -30, 1, -70),
	}, picker)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, rows)
	pickerClose.Activated:Connect(function()
		picker.Visible = false
	end)

	-- O Salvar do celular fica onde está o botão de pular.
	local hidden: GuiObject? = nil
	local function jump()
		local controls = Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
		local button = controls and controls:FindFirstChild("JumpButton", true)
		if button and button:IsA("GuiObject") and button.Visible then
			button.Visible = false
			hidden = button
		end
	end

	-- Onde cada coisa fica ---------------------------------------------------------------------
	place = function()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		jump()
		local tools = options.tools
		if touch then
			-- Duas colunas à direita; o que é menos usado fica atrás do "Mais".
			local scale = math.clamp(math.min((area.Y - TOP - 24) / 440, area.X / 900), 0.42, 1.1)
			dockScale.Scale = scale
			local index = 0
			local function set(id: string, visible: boolean)
				squares[id].button.Visible = visible
				squares[id].label.TextSize = 17
				if visible then
					squares[id].button.Position = UDim2.fromOffset(index % 2 * (SIDE + GAP), index // 2 * (SIDE + GAP))
					index += 1
				end
			end
			for _, tool in tools do
				squares[tool.id].key.Visible = false
				set(tool.id, (options.more[tool.id] == true) == more)
			end
			set("mais", true)
			local width = SIDE * 2 + GAP
			local y = math.ceil(index / 2) * (SIDE + GAP)
			save.Position, save.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(width, 58)
			cancel.Visible = more
			cancel.Position, cancel.Size = UDim2.fromOffset(0, y + 58 + GAP), UDim2.fromOffset(width, 50)
			dock.AnchorPoint = Vector2.new(1, 0)
			dock.Position = UDim2.new(1, -44, 0, TOP + 10)
			dock.Size = UDim2.fromOffset(width, y + 58)
		else
			local width = #tools * (SIDE + GAP) + 10 + 136
			local scale = math.clamp(math.min(area.X / 1600, area.Y / 900), 0.62, 1.4)
			dockScale.Scale = math.min(scale, (area.X - 40) / width)
			for index, tool in tools do
				local item = squares[tool.id]
				item.key.Visible = true
				item.label.TextSize = 14
				item.button.Visible = true
				item.button.Position = UDim2.fromOffset((index - 1) * (SIDE + GAP), 0)
			end
			squares.mais.button.Visible = false
			local x = #tools * (SIDE + GAP) + 10
			save.Position, save.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(136, 49)
			cancel.Visible = true
			cancel.Position, cancel.Size = UDim2.fromOffset(x, 59), UDim2.fromOffset(136, 49)
			dock.AnchorPoint = Vector2.new(0.5, 1)
			dock.Position = UDim2.new(0.5, 0, 1, -26)
			dock.Size = UDim2.fromOffset(width, SIDE)
		end
		-- No celular o aviso e a lista ficam maiores: as ferramentas somem enquanto eles aparecem.
		local full = if touch then Vector2.new(900, 480) else Vector2.new(1300, 700)
		local fit = math.clamp(math.min(area.X / full.X, area.Y / full.Y), 0.6, 1.3)
		askScale.Scale = math.min(fit, (area.X - 24) / 900)
		ask.Position = UDim2.new(0.5, 0, 1, if touch then -14 else -30)
		pickerScale.Scale = fit
		local above = if touch then 14 else 26 + SIDE * dockScale.Scale + 14
		picker.Position = UDim2.new(0.5, 0, 1, -above)
		picker.Size = UDim2.fromOffset(480, math.min(360, (area.Y - above - TOP - 14) / fit))
	end
	place()
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(place))

	-- O que o init usa ---------------------------------------------------------------------------
	function self.count(line: string)
		count.Text = line
	end

	-- on: a ferramenta ligada. off: as que não servem agora.
	function self.tools(on: string, off: { [string]: boolean })
		jump() -- renascer traz o botão de volta
		for id, item in squares do
			item.paint(id == on or (id == "mais" and more), off[id] == true)
		end
	end

	function self.saving(can: boolean)
		save.BackgroundTransparency = if can then 0 else 0.5
		cancel.TextTransparency = if can then 0 else 0.5
	end

	function self.ask(question: Question, done: (boolean) -> ())
		picker.Visible = false
		answer = nil
		askIcon:ClearAllChildren()
		local color = question.color or C.bad
		Icons.draw(askIcon, question.icon or "alerta", color, C.panel)
		askStroke.Color = color
		askTitle.Text, askText.Text = question.title, question.text
		yes.Text, no.Text = question.yes, question.no
		answer = done
		dock.Visible = false
		ask.Visible = true
	end

	function self.asking(): boolean
		return ask.Visible
	end

	function self.dismiss()
		reply(false)
	end

	function self.notice(line: string, bad: boolean?)
		noticeId += 1
		local mine = noticeId
		notice.Text = line
		notice.TextColor3 = if bad then C.close else Style.Colors.text
		notice.Visible = true
		task.delay(NOTICE_SECONDS, function()
			if noticeId == mine then
				notice.Visible = false
			end
		end)
	end

	-- kinds: { { name, color } }. done(número da linha)
	function self.pick(kinds: { { name: string, color: Color3 } }, done: (number) -> ())
		if picker.Visible then
			picker.Visible = false
			return
		end
		for _, child in rows:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index, kind in kinds do
			local row: TextButton = make("TextButton", {
				BackgroundColor3 = C.light,
				BackgroundTransparency = 0.94,
				LayoutOrder = index,
				Size = UDim2.new(1, -12, 0, 48),
				Text = "",
			}, rows)
			Style.corner(row, UDim.new(0, 6))
			local dot = make("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = kind.color,
				Position = UDim2.new(0, 11, 0.5, 0),
				Size = UDim2.fromOffset(28, 28),
			}, row)
			Style.corner(dot, UDim.new(0, 5))
			local holder = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(18, 18),
			}, dot)
			Icons.draw(holder, "pino", C.ink, kind.color)
			make("TextLabel", {
				BackgroundTransparency = 1,
				FontFace = Style.FontBold,
				Position = UDim2.fromOffset(52, 0),
				Size = UDim2.new(1, -60, 1, 0),
				Text = kind.name,
				TextColor3 = Style.Colors.text,
				TextSize = 16,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, row)
			row.Activated:Connect(function()
				picker.Visible = false
				done(index)
			end)
		end
		picker.Visible = true
	end

	function self.destroy()
		for _, connection in connections do
			connection:Disconnect()
		end
		gui:Destroy()
		safe:Destroy()
		if hidden and hidden.Parent then
			hidden.Visible = true
		end
	end

	return self
end

return View
