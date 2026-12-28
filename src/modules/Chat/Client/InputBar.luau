--!strict
-- A caixa de digitar do chat, embaixo da janela, e a dica dos comandos (o que falta escrever,
-- como no Minecraft).
--
-- A caixa é nossa, mas ligada ao chat do Roblox (ChatInputBarConfiguration.TextBox): a tecla /
-- abre, Enter envia, e o filtro e as restrições da conta valem do mesmo jeito. O Roblox não
-- deixa o código escrever nela, então a dica mostra o que falta, mas não completa sozinha.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local Rules = require(ReplicatedStorage.Modules.Chat.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local InputBar = {}

local START_SECONDS = 30 -- por quanto tempo, no mínimo, solta o cursor que o Roblox põe sozinho
local FIRST_SECONDS = 2 -- e até este tempo depois da primeira tecla
local IDLE_SECONDS = 8 -- sem conversa, a caixa fica quase transparente
local ASK_SECONDS = 0.25 -- no máximo 4 perguntas por segundo ao servidor
local ROWS = { pc = 7, touch = 4 }

local function padding(parent: Instance, x: number, y: number)
	local item = Instance.new("UIPadding")
	item.PaddingLeft = UDim.new(0, x)
	item.PaddingRight = UDim.new(0, x)
	item.PaddingTop = UDim.new(0, y)
	item.PaddingBottom = UDim.new(0, y)
	item.Parent = parent
end

local function font(text: string, color: Color3): string
	return `<font color="{Style.hex(color)}">{CommandsClient.escape(text)}</font>`
end

-- As linhas da dica, em rich text. nil = nada para mostrar.
local function hintText(ctx: Types.Context, answer: any, typed: string, rows: number): string?
	local lines = {}
	if type(answer.usage) == "string" then
		local parts = {}
		for _, part in Rules.hint(answer.usage, typed) do
			if part.state == "now" then
				table.insert(parts, `<b>{font(part.text, Style.Colors.cash)}</b>`)
			else
				table.insert(
					parts,
					font(part.text, if part.state == "done" then Style.Colors.ok else Style.Colors.muted)
				)
			end
		end
		table.insert(lines, table.concat(parts, " "))
	end
	local options = answer.options or {}
	if #options == 0 and answer.note then
		table.insert(lines, font(answer.note, Style.Colors.info))
	end
	for index, option in options do
		if index > rows then
			table.insert(lines, font(ctx.text("chat.hint.more", { count = #options - rows }), Style.Colors.muted))
			break
		end
		local note = answer.notes and answer.notes[index]
		table.insert(
			lines,
			`<b>{font(option, Style.Colors.text)}</b>` .. (if note then font(`  {note}`, Style.Colors.muted) else "")
		)
	end
	return if #lines > 0 then table.concat(lines, "\n") else nil
end

function InputBar.start(ctx: Types.Context)
	local player = Players.LocalPlayer
	local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if bar == nil or not bar.Enabled then
		return
	end
	-- Conta sem permissão para conversar: fica a caixa do Roblox, que explica o motivo.
	local allowed, canChat = pcall(TextChatService.CanUserChatAsync, TextChatService, player.UserId)
	if allowed and not canChat then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "VoxelChat"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 20

	local box = Instance.new("TextBox")
	box.Name = "Box"
	box.BackgroundColor3 = Style.Colors.hud
	box.BorderSizePixel = 0
	box.FontFace = Style.Font
	box.TextColor3 = Style.Colors.text
	box.PlaceholderColor3 = Style.Colors.muted
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextTruncate = Enum.TextTruncate.None
	box.ClipsDescendants = true
	box.ClearTextOnFocus = false
	box.Text = ""
	Style.corner(box, Style.CornerSmall)
	padding(box, 12, 0)
	box.Parent = gui

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.BackgroundColor3 = Style.Colors.hud
	hint.BackgroundTransparency = 0.15
	hint.BorderSizePixel = 0
	hint.AutomaticSize = Enum.AutomaticSize.Y
	hint.FontFace = Style.Font
	hint.RichText = true
	hint.TextColor3 = Style.Colors.text
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextYAlignment = Enum.TextYAlignment.Top
	hint.TextWrapped = true
	hint.LineHeight = 1.15
	hint.Visible = false
	Style.corner(hint, Style.CornerSmall)
	padding(hint, 12, 8)
	hint.Parent = gui

	local touch = false
	local function layout()
		touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local corner = bar.AbsolutePosition - gui.AbsolutePosition
		local width = bar.AbsoluteSize.X
		box.Position = UDim2.fromOffset(corner.X, corner.Y + 4)
		box.Size = UDim2.fromOffset(width, 36)
		box.TextSize = if touch then 14 else 15
		box.PlaceholderText = ctx.text(if touch then "chat.box.touch" else "chat.box.keyboard")
		hint.TextSize = if touch then 12 else 14
		-- Com o celular deitado, o teclado cobre tudo abaixo da caixa, e a janela do Roblox fica
		-- por cima da nossa tela: a dica vai para o lado do chat. Em pé e no PC, embaixo da caixa.
		local side = corner.X + width + 20
		local room = gui.AbsoluteSize.X - side - 12
		if touch and window and room >= 200 then
			hint.Position = UDim2.fromOffset(side, window.AbsolutePosition.Y - gui.AbsolutePosition.Y)
			hint.Size = UDim2.fromOffset(math.min(room, 320), 0)
		else
			hint.Position = UDim2.fromOffset(corner.X, corner.Y + 46)
			hint.Size = UDim2.fromOffset(width, 0)
		end
	end

	-- Clara enquanto há conversa, discreta depois.
	local token = 0
	local function wake()
		token += 1
		local mine = token
		local info = TweenInfo.new(0.2)
		TweenService:Create(box, info, { BackgroundTransparency = if box:IsFocused() then 0.15 else 0.4 }):Play()
		if box:IsFocused() then
			return
		end
		task.delay(IDLE_SECONDS, function()
			if token == mine then
				TweenService:Create(box, TweenInfo.new(0.6), { BackgroundTransparency = 0.8 }):Play()
			end
		end)
	end

	local askedAt = 0
	local waiting = false
	local shownFor = ""
	local function updateHint()
		local typed = box.Text
		if not box:IsFocused() or string.sub(typed, 1, 1) ~= "/" then
			hint.Visible = false
			shownFor = ""
			return
		end
		if waiting or typed == shownFor then
			return
		end
		waiting = true
		task.spawn(function()
			local left = askedAt + ASK_SECONDS - os.clock()
			if left > 0 then
				task.wait(left)
			end
			askedAt = os.clock()
			typed = box.Text
			local answer = if string.sub(typed, 1, 1) == "/" then ctx.commands.suggestAsync(typed) else nil
			waiting = false
			if not box:IsFocused() then
				return
			end
			shownFor = typed
			local text = if answer then hintText(ctx, answer, typed, if touch then ROWS.touch else ROWS.pc) else nil
			hint.Text = text or ""
			hint.Visible = text ~= nil
			if box.Text ~= typed then
				updateHint()
			end
		end)
	end

	-- O botão de chat do topo fecha tudo, como na caixa do Roblox.
	local function chatOpen(): boolean
		local ok, active = pcall(StarterGui.GetCore, StarterGui, "ChatActive")
		return not ok or active ~= false
	end

	box:GetPropertyChangedSignal("Text"):Connect(updateHint)
	box.Focused:Connect(function()
		wake()
		updateHint()
	end)
	box.FocusLost:Connect(function()
		wake()
		updateHint()
	end)
	TextChatService.MessageReceived:Connect(function(message: TextChatMessage)
		-- As conversas do celular não aparecem no chat.
		if message.TextChannel == nil or not Rules.isPhone(message.TextChannel.Name) then
			wake()
		end
	end)
	bar:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	if window then
		-- Fechada (como o chat começa no celular), a janela não tem posição.
		window:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
		window:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	end
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	ctx.languageChanged:Connect(layout)

	gui.Parent = player:WaitForChild("PlayerGui")
	layout()
	wake()
	-- O Roblox põe o cursor na caixa ao recebê-la, e o jogador entraria no jogo digitando. Se
	-- ninguém pediu (tecla, clique ou toque), solta. Sem poder chamar ReleaseFocus nela, tirar e
	-- devolver a caixa faz isso. O cursor volta na primeira tecla, mesmo que ela demore minutos:
	-- por isso a vigia só termina depois dela.
	local asked, wanted = 0, false
	local first: number? = nil
	local watch = UserInputService.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if first == nil and input.KeyCode ~= Enum.KeyCode.None then
			first = os.clock()
		end
		if
			input.KeyCode == Enum.KeyCode.Slash
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch
		then
			asked = os.clock()
			wanted = wanted or box:IsFocused() -- o foco pode chegar antes da tecla
		end
	end)
	box.Focused:Connect(function()
		wanted = os.clock() - asked < 0.5
	end)
	bar.TextBox = box
	-- A janela de um módulo na frente (ctx.hud.cover) esconde a conversa; a caixa vai junto.
	local function show()
		gui.Enabled = box:IsFocused() or (chatOpen() and (window == nil or window.Enabled))
	end
	if window then
		window:GetPropertyChangedSignal("Enabled"):Connect(show)
	end
	local started = os.clock()
	while true do
		if watch.Connected then
			local now = os.clock()
			if first and now - first > FIRST_SECONDS and now - started > START_SECONDS then
				watch:Disconnect()
			elseif box:IsFocused() and not wanted and os.clock() - asked > 0.5 then
				box.Parent = nil
				box.Parent = gui
			end
		end
		show()
		task.wait(0.25)
	end
end

return InputBar
