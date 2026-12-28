--!strict
-- Painel de admin (VOX-15), a tela. O servidor (src/server/Panel) diz o que a pessoa
-- pode ver; aqui só se desenha e se monta o texto do comando.
--
--   Abre com F2 (teclado) ou a seta para a esquerda do controle (Input Action System), ou
--   com o botão "Painel" na barra do topo (mouse e toque). Só aparece para quem tem panel.open.
--   Os botões dos formulários rodam o comando pelo mesmo caminho do chat (Commands.Run),
--   e as respostas aparecem embaixo, em "Respostas".
--   Tela larga: abas à esquerda. Tela pequena (celular): abas numa faixa no topo e o
--   painel ocupa a tela toda. No toque, linhas mais altas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local PanelForm = require(ReplicatedStorage.Shared.Core.PanelForm)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

type Logger = Types.Logger

local Panel = {}

local WAIT_SECONDS = 30
local MAX_OUTPUT = 40
local COMPACT_WIDTH = 720
local COMPACT_HEIGHT = 420

local COLORS = {
	window = Style.Colors.window,
	header = Style.Colors.header,
	row = Style.Colors.card,
	rowHover = Style.Colors.cardHover,
	accent = Style.Colors.primary,
	text = Style.Colors.text,
	muted = Style.Colors.muted,
	input = Style.Colors.input,
	info = Style.Colors.info,
	ok = Style.Colors.ok,
	error = Style.Colors.error,
	warn = Style.Colors.warn,
}

local REGULAR = Style.Font
local BOLD = Style.FontBold

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function corner(radius: number?): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 6) })
end

local function padding(size: number): UIPadding
	local value = UDim.new(0, size)
	return make("UIPadding", { PaddingLeft = value, PaddingRight = value, PaddingTop = value, PaddingBottom = value })
end

-- Primeira linha de um comando: emoji e descrição.
local function titleOf(action: any): string
	return if action.icon then `{action.icon}  {action.description}` else action.description
end

function Panel.start(log: Logger)
	local player = Players.LocalPlayer
	local net = ReplicatedStorage:WaitForChild("Net", WAIT_SECONDS)
	local folder = net and net:WaitForChild("Panel", WAIT_SECONDS)
	local commandsFolder = net and net:WaitForChild("Commands", WAIT_SECONDS)
	if folder == nil or commandsFolder == nil then
		log:warn("remotes do painel não encontrados")
		return
	end
	local layoutRemote = folder:WaitForChild("Layout") :: RemoteFunction
	local playersRemote = folder:WaitForChild("Players") :: RemoteFunction
	local profileRemote = folder:WaitForChild("Profile") :: RemoteFunction
	local changedRemote = folder:WaitForChild("Changed") :: RemoteEvent
	local runRemote = commandsFolder:WaitForChild("Run") :: RemoteFunction
	local replyRemote = commandsFolder:WaitForChild("Reply") :: RemoteEvent
	local playerGui = player:WaitForChild("PlayerGui")

	local layout: any = nil
	local isOpen = false
	local view: any = { kind = "players" }
	local output: { { text: string, kind: string } } = {}
	local shell: any = nil -- partes da janela da vez
	local render: () -> () = function() end

	local function ui(key: string, args: { [string]: any }?): string
		local textValue = (layout and layout.ui[key]) or key
		for name, value in args or {} do
			textValue = string.gsub(textValue, "{" .. name .. "}", function()
				return tostring(value)
			end)
		end
		return textValue
	end

	local function touch(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end

	local function rowHeight(): number
		return if touch() then 44 else 32
	end

	local function textSize(): number
		return if touch() then 17 else 15
	end

	local function addOutput(text: string, kind: string)
		table.insert(output, { text = text, kind = kind })
		while #output > MAX_OUTPUT do
			table.remove(output, 1)
		end
		if isOpen and shell then
			shell.renderOutput()
		end
	end

	replyRemote.OnClientEvent:Connect(function(text: string, kind: string)
		addOutput(text, kind or "info")
	end)

	local resting = false
	-- Botão "Painel" na barra do topo (mouse e toque).
	local buttonGui = make("ScreenGui", {
		Name = "VoxelPanelButton",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
		DisplayOrder = 27, -- embaixo da notificação do celular
		Enabled = false,
		Parent = playerGui,
	})
	local toggleButton = make("TextButton", {
		Name = "Open",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.new(0, 0, 1, -8),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = COLORS.header,
		BackgroundTransparency = 0.2,
		TextColor3 = COLORS.text,
		FontFace = BOLD,
		TextSize = 14,
		Text = "",
		Parent = buttonGui,
	}, { corner(999), make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })

	local gui = make("ScreenGui", {
		Name = "VoxelPanel",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		DisplayOrder = 50,
		Enabled = false,
		Parent = playerGui,
	})

	local function textLabel(props: { [string]: any }): TextLabel
		local base = {
			BackgroundTransparency = 1,
			TextColor3 = COLORS.text,
			FontFace = REGULAR,
			TextSize = textSize(),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
		}
		for key, value in props do
			base[key] = value
		end
		return make("TextLabel", base)
	end

	local function button(props: { [string]: any }, onClick: () -> ()): TextButton
		local base = {
			BackgroundColor3 = COLORS.row,
			AutoButtonColor = true,
			TextColor3 = COLORS.text,
			FontFace = REGULAR,
			TextSize = textSize(),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, 0, 0, rowHeight()),
		}
		for key, value in props do
			base[key] = value
		end
		local instance = make("TextButton", base, {
			corner(),
			make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
		instance.Activated:Connect(onClick)
		return instance
	end

	local function input(props: { [string]: any }): TextBox
		local base = {
			BackgroundColor3 = COLORS.input,
			TextColor3 = COLORS.text,
			PlaceholderColor3 = COLORS.muted,
			FontFace = REGULAR,
			TextSize = textSize(),
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			Text = "",
			Size = UDim2.new(1, 0, 0, rowHeight()),
		}
		for key, value in props do
			base[key] = value
		end
		return make("TextBox", base, {
			corner(),
			make("UIStroke", { Color = COLORS.row, Thickness = 1 }),
			make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
	end

	-- Monta a janela (de novo quando o tamanho da tela ou o tipo de controle muda).
	local function buildShell()
		if shell then
			shell.window:Destroy()
		end
		local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		local compact = viewport.X < COMPACT_WIDTH or viewport.Y < COMPACT_HEIGHT
		local row = rowHeight()
		-- Tela pequena: sem a barra de título (o X fica ao lado das abas) e respostas em uma linha.
		local headerHeight = if compact then 0 else row + 12
		local outputHeight = if compact then row + 12 else row * 3 + 16
		local navSize = if compact then row + 12 else 190

		local window = make("Frame", {
			Name = "Window",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = if compact
				then UDim2.fromScale(1, 1)
				else UDim2.fromOffset(math.min(920, viewport.X * 0.9), math.min(620, viewport.Y * 0.85)),
			BackgroundColor3 = COLORS.window,
			Parent = gui,
		}, { corner(if compact then 0 else 10), make("UIStroke", { Color = COLORS.row, Thickness = 1 }) })

		local body = make("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, headerHeight),
			Size = UDim2.new(1, 0, 1, -headerHeight - outputHeight),
			Parent = window,
		})

		local closeButton = button({
			Name = "Close",
			Text = "X",
			FontFace = BOLD,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(1, 0),
			Position = if compact then UDim2.new(1, -6, 0, 6) else UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(row, row),
		}, function()
			Panel.toggle(false)
		end)
		if compact then
			closeButton.Parent = body
		else
			local header = make("Frame", {
				Name = "Header",
				Size = UDim2.new(1, 0, 0, headerHeight),
				BackgroundColor3 = COLORS.header,
				Parent = window,
			}, { corner(10), padding(6) })
			textLabel({
				Text = ui("title"),
				FontFace = BOLD,
				TextSize = textSize() + 2,
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.new(1, -row - 8, 1, 0),
				Position = UDim2.fromOffset(6, 0),
				TextYAlignment = Enum.TextYAlignment.Center,
				Parent = header,
			})
			closeButton.Parent = header
		end

		local nav = make("ScrollingFrame", {
			Name = "Tabs",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			Size = if compact then UDim2.new(1, -row - 12, 0, navSize) else UDim2.new(0, navSize, 1, 0),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = if compact then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
			ScrollingDirection = if compact then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
			Parent = body,
		}, {
			padding(6),
			make("UIListLayout", {
				FillDirection = if compact then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})

		local content = make("ScrollingFrame", {
			Name = "Content",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			Position = if compact then UDim2.fromOffset(0, navSize) else UDim2.fromOffset(navSize, 0),
			Size = if compact then UDim2.new(1, 0, 1, -navSize) else UDim2.new(1, -navSize, 1, 0),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = body,
		}, {
			make("UIPadding", {
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
			}),
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})

		local outputFrame = make("Frame", {
			Name = "Output",
			BackgroundColor3 = COLORS.input,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, outputHeight),
			Parent = window,
		}, { corner(if compact then 0 else 10) })
		local outputList = make("ScrollingFrame", {
			Name = "Lines",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = outputFrame,
		}, { padding(8), make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })

		local parts = {}
		parts.window = window
		parts.nav = nav
		parts.content = content
		parts.compact = compact

		function parts.renderOutput()
			for _, child in outputList:GetChildren() do
				if child:IsA("TextLabel") then
					child:Destroy()
				end
			end
			if #output == 0 then
				textLabel({ Text = ui("output"), TextColor3 = COLORS.muted, LayoutOrder = 0, Parent = outputList })
			end
			for index, line in output do
				textLabel({
					Text = line.text,
					TextColor3 = (COLORS :: any)[line.kind] or COLORS.info,
					TextSize = textSize() - 1,
					LayoutOrder = index,
					Parent = outputList,
				})
			end
			task.defer(function()
				outputList.CanvasPosition = Vector2.new(0, math.max(0, outputList.AbsoluteCanvasSize.Y))
			end)
		end

		shell = parts
		parts.renderOutput()
	end

	local function clearContent()
		for _, child in shell.content:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		shell.content.CanvasPosition = Vector2.new()
	end

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local function heading(text: string)
		textLabel({
			Text = text,
			FontFace = BOLD,
			TextSize = textSize() + 1,
			LayoutOrder = nextOrder(),
			Parent = shell.content,
		})
	end

	local function note(text: string, color: Color3?)
		textLabel({
			Text = text,
			TextColor3 = color or COLORS.muted,
			LayoutOrder = nextOrder(),
			Parent = shell.content,
		})
	end

	local function go(nextView: any)
		view = nextView
		render()
	end

	local function backButton(target: any)
		button({
			Name = "Back",
			Text = "← " .. ui("back"),
			LayoutOrder = nextOrder(),
			Size = UDim2.fromOffset(140, rowHeight()),
		}, function()
			go(target)
		end).Parent =
			shell.content
	end

	local function runCommand(text: string)
		addOutput("> " .. text, "muted")
		task.spawn(function()
			local ok, problem = pcall(function()
				runRemote:InvokeServer(text)
			end)
			if not ok then
				log:warn("comando do painel falhou: %s", tostring(problem))
			end
		end)
	end

	local function openProfile(query: string, backTo: any)
		local trimmed = string.gsub(query, "^%s*(.-)%s*$", "%1")
		if trimmed == "" then
			return
		end
		go({ kind = "loading", back = backTo })
		task.spawn(function()
			local ok, result = pcall(function()
				return profileRemote:InvokeServer(trimmed)
			end)
			if view.kind ~= "loading" then
				return
			end
			if not ok or type(result) ~= "table" then
				addOutput(tostring(result), "error")
				go(backTo)
			elseif result.error then
				addOutput(result.error, "error")
				go(backTo)
			else
				go({ kind = "profile", profile = result, back = backTo })
			end
		end)
	end

	local function renderPlayers()
		heading(ui("players"))
		local searchRow = make("Frame", {
			Name = "SearchRow",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, rowHeight()),
			LayoutOrder = nextOrder(),
			Parent = shell.content,
		})
		local box = input({
			Name = "SearchBox",
			PlaceholderText = ui("searchHint"),
			Size = UDim2.new(1, -110, 1, 0),
			Parent = searchRow,
		})
		local backHere = { kind = "players" }
		box.FocusLost:Connect(function(enterPressed: boolean)
			if enterPressed then
				openProfile(box.Text, backHere)
			end
		end)
		button({
			Name = "Search",
			Text = ui("search"),
			TextXAlignment = Enum.TextXAlignment.Center,
			BackgroundColor3 = COLORS.accent,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0, 100, 1, 0),
		}, function()
			openProfile(box.Text, backHere)
		end).Parent =
			searchRow

		heading(ui("online"))
		local listOrder = nextOrder()
		local holder = make("Frame", {
			Name = "List",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = listOrder,
			Parent = shell.content,
		}, { make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
		textLabel({ Text = ui("loading"), TextColor3 = COLORS.muted, Parent = holder })
		task.spawn(function()
			local ok, list = pcall(function()
				return playersRemote:InvokeServer()
			end)
			if holder.Parent == nil then
				return
			end
			for _, child in holder:GetChildren() do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			if not ok or type(list) ~= "table" or #list == 0 then
				textLabel({ Text = ui("empty"), TextColor3 = COLORS.muted, Parent = holder })
				return
			end
			for index, entry in list do
				local group = if entry.group then `  ·  {entry.group}` else ""
				button({
					Name = `Player_{entry.userId}`,
					Text = `{entry.displayName} (@{entry.name}){group}`,
					LayoutOrder = index,
				}, function()
					openProfile(tostring(entry.userId), backHere)
				end).Parent =
					holder
			end
		end)
	end

	local function renderProfile()
		local profile = view.profile
		backButton(view.back)
		heading(profile.name)
		note(if profile.online then ui("here") else ui("offline"), if profile.online then COLORS.ok else COLORS.muted)
		for _, line in profile.lines do
			textLabel({ Text = `{line.label}: {line.value}`, LayoutOrder = nextOrder(), Parent = shell.content })
		end
		heading(ui("quickActions"))
		local found = false
		for _, tab in layout.tabs do
			for _, action in tab.actions do
				local index = PanelForm.playerArg(action)
				if index then
					found = true
					button({
						Name = "Quick_" .. string.gsub(action.path, " ", "_"),
						Text = titleOf(action),
						LayoutOrder = nextOrder(),
					}, function()
						go({
							kind = "form",
							action = action,
							prefill = { [index] = profile.name },
							back = view,
						})
					end).Parent =
						shell.content
				end
			end
		end
		if not found then
			note(ui("noActions"))
		end
	end

	local function renderTab()
		local tab = layout.tabs[view.index]
		if tab == nil then
			go({ kind = "players" })
			return
		end
		heading(tab.title)
		for _, action in tab.actions do
			local card = button({
				Name = "Action_" .. string.gsub(action.path, " ", "_"),
				Text = "",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = nextOrder(),
			}, function()
				go({ kind = "form", action = action, prefill = {}, back = view })
			end)
			make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
			make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = card })
			textLabel({ Text = titleOf(action), LayoutOrder = 1, Parent = card })
			textLabel({
				Text = action.usage,
				TextColor3 = COLORS.muted,
				TextSize = textSize() - 2,
				LayoutOrder = 2,
				Parent = card,
			})
			card.Parent = shell.content
		end
	end

	local function hintFor(spec: any): string
		if spec.type == "duration" then
			return ui("hint.duration")
		elseif spec.type == "number" or spec.type == "integer" then
			return ui("hint.number")
		elseif spec.type == "list" then
			return ui("hint.list")
		elseif spec.type == "player" then
			return ui("hint.player")
		end
		return ""
	end

	local function renderForm()
		local action = view.action
		backButton(view.back)
		heading(titleOf(action))
		note(action.usage)
		local values: { string } = {}
		for index, spec in action.args do
			values[index] = view.prefill[index] or ""
			local name = if spec.optional then `{spec.label} ({ui("optional")})` else spec.label
			if spec.type == "choice" or spec.type == "boolean" then
				local choices = if spec.type == "choice" then table.clone(spec.options or {}) else { "true", "false" }
				if spec.optional then
					table.insert(choices, 1, "")
				end
				if values[index] == "" and not spec.optional then
					values[index] = choices[1] or ""
				end
				local function shown(value: string): string
					if value == "" then
						return ui("none")
					elseif spec.type == "boolean" then
						return if value == "true" then ui("yes") else ui("no")
					end
					return value
				end
				local cycle: TextButton
				cycle = button({ Text = `{name}: {shown(values[index])}`, LayoutOrder = nextOrder() }, function()
					local position = table.find(choices, values[index]) or 0
					values[index] = choices[position % #choices + 1] or ""
					cycle.Text = `{name}: {shown(values[index])}`
				end)
				cycle.Parent = shell.content
			else
				local hint = hintFor(spec)
				local box = input({
					PlaceholderText = if hint ~= "" then `{name} — {hint}` else name,
					Text = values[index],
					LayoutOrder = nextOrder(),
					Parent = shell.content,
				})
				box:GetPropertyChangedSignal("Text"):Connect(function()
					values[index] = box.Text
				end)
			end
		end
		local cityBox: TextBox? = nil
		if action.city then
			cityBox = input({
				PlaceholderText = `{ui("city")} — {ui("cityHint")}`,
				LayoutOrder = nextOrder(),
				Parent = shell.content,
			})
		end
		button({
			Name = "Run",
			Text = ui("run"),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = BOLD,
			BackgroundColor3 = COLORS.accent,
			LayoutOrder = nextOrder(),
		}, function()
			local text, problem, field = PanelForm.buildCommand(action, values, cityBox and cityBox.Text)
			if text == nil then
				addOutput(ui(problem :: string, { field = field }), "error")
				return
			end
			runCommand(text)
		end).Parent =
			shell.content
	end

	local function renderNav()
		for _, child in shell.nav:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		-- A aba de onde veio a tela atual (um formulário ou a ficha voltam para ela).
		local current = view
		while current and current.kind ~= "tab" and current.kind ~= "players" do
			current = current.back
		end
		local entries = {
			{
				title = ui("players"),
				view = { kind = "players" },
				active = current == nil or current.kind == "players",
			},
		}
		for index, tab in layout.tabs do
			local active = current ~= nil and current.kind == "tab" and current.index == index
			table.insert(entries, { title = tab.title, view = { kind = "tab", index = index }, active = active })
		end
		for index, entry in entries do
			local tabButton = button({
				Name = `Tab_{index}`,
				Text = entry.title,
				LayoutOrder = index,
				BackgroundColor3 = if entry.active then COLORS.accent else COLORS.row,
				Size = if shell.compact then UDim2.fromScale(0, 1) else UDim2.new(1, 0, 0, rowHeight()),
				AutomaticSize = if shell.compact then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
			}, function()
				go(entry.view)
			end)
			tabButton.Parent = shell.nav
		end
	end

	render = function()
		if not isOpen or layout == nil then
			return
		end
		if shell == nil then
			buildShell()
		end
		order = 0
		clearContent()
		renderNav()
		if view.kind == "players" then
			renderPlayers()
		elseif view.kind == "profile" then
			renderProfile()
		elseif view.kind == "tab" then
			renderTab()
		elseif view.kind == "form" then
			renderForm()
		else
			note(ui("loading"))
		end
	end

	-- O modo de edição dos pontos usa o topo da tela: o painel fecha e o botão some enquanto isso.
	function Panel.rest(on: boolean)
		resting = on
		buttonGui.Enabled = layout ~= nil and not resting
		if on then
			Panel.toggle(false)
		end
	end

	function Panel.toggle(state: boolean?)
		local nextState = if state == nil then not isOpen else state
		if layout == nil or resting then
			nextState = false
		end
		isOpen = nextState
		gui.Enabled = isOpen
		if isOpen then
			render()
		end
	end

	local function rebuild()
		if shell then
			shell.window:Destroy()
			shell = nil
		end
		render()
	end

	local function refresh()
		local ok, result = pcall(function()
			return layoutRemote:InvokeServer()
		end)
		if not ok then
			log:warn("painel: %s", tostring(result))
			return
		end
		layout = if type(result) == "table" then result else nil
		buttonGui.Enabled = layout ~= nil and not resting
		if layout then
			toggleButton.Text = layout.ui.open
		end
		if layout == nil then
			Panel.toggle(false)
		else
			rebuild()
		end
	end

	-- Tecla e controle pelo Input Action System.
	local okInput, inputProblem = pcall(function()
		local context = Instance.new("InputContext")
		context.Name = "VoxelPanel"
		local action = Instance.new("InputAction")
		action.Name = "TogglePanel"
		action.Type = Enum.InputActionType.Bool
		action.Parent = context
		local keyboard = Instance.new("InputBinding")
		keyboard.Name = "Keyboard"
		keyboard.KeyCode = Enum.KeyCode.F2
		keyboard.Parent = action
		local gamepad = Instance.new("InputBinding")
		gamepad.Name = "Gamepad"
		gamepad.KeyCode = Enum.KeyCode.DPadLeft
		gamepad.Parent = action
		Keys.pressed(action, function()
			Panel.toggle()
		end)
		Keys.mount(context)
	end)
	if not okInput then
		log:warn("Input Action System indisponível (%s); o painel abre só pelo botão", tostring(inputProblem))
	end
	-- Mouse e toque: o botão da barra do topo.
	toggleButton.Activated:Connect(function()
		Panel.toggle()
	end)

	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if isOpen then
				rebuild()
			elseif shell then
				shell.window:Destroy()
				shell = nil
			end
		end)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rebuild)
	changedRemote.OnClientEvent:Connect(refresh)
	-- Os textos do painel vêm prontos do servidor: trocou o idioma, pede de novo.
	Players.LocalPlayer:GetAttributeChangedSignal("Language"):Connect(refresh)
	refresh()
end

return Panel
