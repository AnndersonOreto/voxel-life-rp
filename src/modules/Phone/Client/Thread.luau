--!strict
-- Uma conversa na tela do celular: cabeçalho branco fixo, os balões e, embaixo, o campo de escrever.
-- Quem usa é o page.thread do Kit:
--
--   local thread = page.thread({
--       name = "Bia", note = "Nesta cidade", userId = 1, second = nil, online = true,
--       messages = lista, -- { mine, text, name?, time, system? }; name: quem falou, nos grupos;
--                         -- system: um aviso no meio, sem balão
--       hint = "Mensagem", value = rascunho, limit = 200, blocked = nil, -- blocked: por que não dá
--       colors = C.messages,
--       back = fn, more = fn, changed = fn(texto), send = fn(texto),
--   })
--   thread.push(mensagem)
--   thread.rewrite(mensagem) -- o texto dela mudou (o filtro do Roblox)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Style = require(ReplicatedStorage.Shared.Style)

local Thread = {}

export type Message = { mine: boolean, text: string, name: string?, time: string, system: boolean? }

local C = Style.Phone
local WHITE = Color3.new(1, 1, 1)
local HEADER = 96
local COMPOSER, LOW = 48, 28 -- o campo, e a barrinha embaixo dele
local WIDE = 188 -- largura máxima de um balão
local PAD_X, PAD_Y = 12, 8
local SIZE = 13

function Thread.build(Kit: any, page: any, connections: { any }, options: any): any
	local root: Frame = page.root

	local scroll: ScrollingFrame = Kit.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		Name = "Conversa",
		Position = UDim2.fromOffset(0, HEADER),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
		Size = UDim2.new(1, 0, 1, -HEADER - COMPOSER - LOW),
	}, root)
	local list = Kit.box({
		Name = "Baloes",
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.new(1, -24, 0, 0),
	}, scroll)
	local layout: UIListLayout =
		Kit.make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local stick = true -- no fim da conversa, a mensagem nova rola a tela
	local function fit()
		local scale = root.AbsoluteSize.X / Kit.WIDTH
		if scale > 0 then
			local height = layout.AbsoluteContentSize.Y / scale + 20
			scroll.CanvasSize = UDim2.fromOffset(0, height)
			if stick then
				scroll.CanvasPosition = Vector2.new(0, math.max(0, height * scale - scroll.AbsoluteSize.Y) + 1)
			end
		end
	end
	table.insert(connections, layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit))
	table.insert(connections, scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	table.insert(
		connections,
		scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			stick = scroll.CanvasPosition.Y + scroll.AbsoluteSize.Y >= scroll.AbsoluteCanvasSize.Y - 30
		end)
	)

	-- Cabeçalho.
	local header = Kit.box({
		BackgroundColor3 = C.card,
		BackgroundTransparency = 0,
		Name = "Cabecalho",
		Size = UDim2.new(1, 0, 0, HEADER),
		ZIndex = 5,
	}, root)
	Kit.box({
		BackgroundColor3 = C.track,
		BackgroundTransparency = 0,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
	}, header)
	local line = Kit.box({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 48) }, header)
	Kit.text(line, "‹", 30, {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(0, 20, 1, -4),
		TextColor3 = C.messages[2],
	})
	local back = Kit.hit(line, options.back)
	back.Name = "Voltar"
	back.Size = UDim2.new(0, 38, 1, 0)
	page.up = options.back
	if options.second then
		local behind = Kit.face(line, options.second, 25)
		behind.Position = UDim2.new(0, 38, 0.5, -5)
		local front = Kit.face(line, options.userId, 25)
		front.Position = UDim2.new(0, 48, 0.5, 5)
		Kit.make("UIStroke", { Color = C.card, Thickness = 2 }, front)
	else
		Kit.face(line, options.userId, 34, options.online).Position = UDim2.new(0, 39, 0.5, 0)
	end
	Kit.text(line, options.name, 14, {
		Position = UDim2.fromOffset(82, 7),
		Size = UDim2.new(1, -120, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Kit.text(line, options.note, 11, {
		FontFace = Style.Font,
		Position = UDim2.fromOffset(82, 25),
		Size = UDim2.new(1, -120, 0, 15),
		TextColor3 = if options.online then C.good else C.muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	if options.more then
		local dots = Kit.box({ Position = UDim2.new(1, -32, 0.5, -8), Size = UDim2.fromOffset(16, 16) }, line)
		Icons.draw(dots, "pontos", C.muted, C.card)
		local more = Kit.hit(line, options.more)
		more.Name = "Mais"
		more.Position = UDim2.new(1, -46, 0, 0)
		more.Size = UDim2.new(0, 46, 1, 0)
	end

	-- Balões.
	local count, lastTime, lastName = 0, "", nil :: string?
	local shown: { [any]: { text: string, set: (string) -> () } } = {}
	local function push(message: Message)
		count += 1
		if message.system then
			lastName = nil
			local note = Kit.text(list, message.text, 10.5, {
				FontFace = Style.Font,
				LayoutOrder = count * 3,
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			Kit.grow(note, Kit.WIDTH - 40, 8)
			return
		end
		if message.time ~= lastTime then
			lastTime = message.time
			lastName = nil
			Kit.text(list, message.time, 10.5, {
				FontFace = Style.Font,
				LayoutOrder = count * 3,
				Size = UDim2.new(1, 0, 0, 20),
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end
		if message.name and message.name ~= lastName then
			Kit.text(list, message.name, 10.5, {
				LayoutOrder = count * 3 + 1,
				Position = UDim2.fromOffset(6, 0),
				Size = UDim2.new(1, 0, 0, 17),
				TextColor3 = C.muted,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextYAlignment = Enum.TextYAlignment.Bottom,
			})
		end
		lastName = message.name
		local row = Kit.box({ LayoutOrder = count * 3 + 2, Size = UDim2.new(1, 0, 0, SIZE + PAD_Y * 2 + 4) }, list)
		local bubble: Frame = Kit.box({
			AnchorPoint = Vector2.new(if message.mine then 1 else 0, 0),
			BackgroundColor3 = if message.mine then options.colors[2] else C.card,
			BackgroundTransparency = 0,
			Name = if message.mine then "Minha" else "Dele",
			Position = UDim2.fromScale(if message.mine then 1 else 0, 0),
			Size = UDim2.fromOffset(40, SIZE + PAD_Y * 2 + 4),
		}, row)
		-- O canto de quem fala é quase reto.
		local corner = Kit.make("UICorner", { CornerRadius = UDim.new(0, 16) }, bubble)
		local small = UDim.new(0, 5)
		if message.mine then
			corner.BottomRightRadius = small
		else
			corner.BottomLeftRadius = small
		end
		local label = Kit.text(bubble, message.text, SIZE, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(PAD_X, PAD_Y),
			Size = UDim2.new(1, -PAD_X * 2 + 2, 1, -PAD_Y * 2),
			TextColor3 = if message.mine then WHITE else C.ink,
			TextWrapped = true,
		})
		local entry = { text = "", set = nil :: any }
		entry.set = function(value: string)
			entry.text = value
			label.Text = value
			task.spawn(function()
				local size = Kit.measureAsync(value, SIZE, WIDE - PAD_X * 2)
				if entry.text == value then
					bubble.Size = UDim2.fromOffset(math.max(34, size.X + PAD_X * 2), size.Y + PAD_Y * 2)
					row.Size = UDim2.new(1, 0, 0, size.Y + PAD_Y * 2)
				end
			end)
		end
		entry.set(message.text)
		shown[message] = entry
	end
	for _, message in options.messages do
		push(message)
	end

	-- O campo de escrever.
	local composer = Kit.box({
		Name = "Escrever",
		Position = UDim2.new(0, 0, 1, -COMPOSER - LOW),
		Size = UDim2.new(1, 0, 0, COMPOSER),
		ZIndex = 5,
	}, root)
	local field: TextBox? = nil
	if options.blocked then
		local why = Kit.text(composer, options.blocked, 11.5, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(18, 0),
			Size = UDim2.new(1, -36, 1, 0),
			TextColor3 = C.muted,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		why.Name = "Aviso"
	else
		local shell = Kit.box({
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0,
			Position = UDim2.fromOffset(11, 5),
			Size = UDim2.new(1, -65, 0, 36),
		}, composer)
		Style.corner(shell, UDim.new(1, 0))
		Kit.make("UIStroke", { Color = C.track, Thickness = 1 }, shell)
		local input: TextBox = Kit.make("TextBox", {
			AutoLocalize = false,
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			FontFace = Style.Font,
			Name = "Texto",
			PlaceholderColor3 = C.muted,
			PlaceholderText = options.hint,
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -28, 1, 0),
			Text = options.value or "",
			TextColor3 = C.ink,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, shell)
		field = input
		input:GetPropertyChangedSignal("Text"):Connect(function()
			local clean = string.gsub(input.Text, "[\r\n]", " ")
			local length = utf8.len(clean)
			if length and length > options.limit then
				clean = string.sub(clean, 1, (utf8.offset(clean, options.limit + 1) or #clean + 1) - 1)
			end
			if clean ~= input.Text then
				input.Text = clean
				return
			end
			options.changed(clean)
		end)
		local function send()
			local text = string.match(input.Text, "^%s*(.-)%s*$") or ""
			if text == "" then
				return
			end
			input.Text = ""
			stick = true
			options.send(text)
		end
		local button = Kit.round(composer, "enviar", 36, { options.colors[2] }, WHITE, send)
		button.Position = UDim2.new(1, -46, 0, 5)
		input.FocusLost:Connect(function(enter: boolean)
			if enter then
				send()
				if UserInputService.KeyboardEnabled then
					task.defer(function()
						if input:IsDescendantOf(game) then
							input:CaptureFocus() -- no PC, dá para mandar outra em seguida
						end
					end)
				end
			end
		end)
	end

	-- O teclado do celular de verdade cobre a parte de baixo: o campo sobe para cima dele.
	local function lift()
		local up = 0
		if field and field:IsFocused() and UserInputService.OnScreenKeyboardVisible then
			local scale = root.AbsoluteSize.X / Kit.WIDTH
			local bottom = root.AbsolutePosition.Y + root.AbsoluteSize.Y
			local over = bottom - UserInputService.OnScreenKeyboardPosition.Y
			if scale > 0 and over > 0 then
				up = math.clamp(over / scale - LOW + 4, 0, root.AbsoluteSize.Y / scale - HEADER - COMPOSER - LOW - 20)
			end
		end
		composer.Position = UDim2.new(0, 0, 1, -COMPOSER - LOW - up)
		scroll.Size = UDim2.new(1, 0, 1, -HEADER - COMPOSER - LOW - up)
	end
	for _, name in { "OnScreenKeyboardVisible", "OnScreenKeyboardPosition" } do
		table.insert(connections, UserInputService:GetPropertyChangedSignal(name):Connect(lift))
	end
	if field then
		field.Focused:Connect(lift)
		field.FocusLost:Connect(lift)
	end

	return {
		push = push,
		rewrite = function(message: Message)
			local entry = shown[message]
			if entry and entry.text ~= message.text then
				entry.set(message.text)
			end
		end,
	}
end

return Thread
