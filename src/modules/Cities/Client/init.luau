--!strict
-- Runtime do Cities no cliente: a tela do Lobby com as cidades (lotação, requisito, fila,
-- botão Entrar). Na Cidade: os avisos de restart (chat e uma faixa com a contagem).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local Cities = {}

local COLORS = {
	panel = Color3.fromRGB(24, 28, 36),
	card = Color3.fromRGB(36, 42, 54),
	text = Color3.fromRGB(236, 239, 244),
	muted = Color3.fromRGB(160, 168, 184),
	enter = Color3.fromRGB(76, 175, 80),
	queue = Color3.fromRGB(255, 167, 38),
	leave = Color3.fromRGB(229, 115, 115),
	off = Color3.fromRGB(84, 90, 104),
}

local CARD_SIZE = Vector2.new(260, 236)

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	return instance
end

local function label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		TextColor3 = COLORS.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 16,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		defaults[key] = value
	end
	return make("TextLabel", defaults)
end

-- Aviso de restart: linha no chat e uma faixa no alto da tela, contando até a hora.
local function setupRestart(ctx: Types.Context)
	local gui = make("ScreenGui", {
		Name = "VoxelRestart",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
		DisplayOrder = 45,
	})
	local banner = label({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.5, 0, 0, 44),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Color3.fromRGB(150, 60, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
		Visible = false,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = banner })
	make("UISizeConstraint", { MaxSize = Vector2.new(560, 80), Parent = banner })
	banner.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local token = 0
	ctx.net:on("Restart", function(text: string, seconds: number)
		local channels = TextChatService:FindFirstChild("TextChannels")
		local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
		if channel and channel:IsA("TextChannel") then
			channel:DisplaySystemMessage(text)
		end
		token += 1
		local mine = token
		banner.Text = text
		banner.Visible = true
		-- Fica na tela 10 s; no último minuto (ou na hora), até o fim.
		local shown = if seconds > 0 and seconds <= 60 then seconds + 5 else 10
		task.delay(shown, function()
			if token == mine then
				banner.Visible = false
			end
		end)
	end)
end

function Cities.init(ctx: Types.Context)
	if ctx.place ~= "lobby" then
		setupRestart(ctx)
		return
	end
	local player = Players.LocalPlayer
	local latest: any = nil
	local busy = false

	local panel = make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CARD_SIZE.X * 3 + 64, CARD_SIZE.Y + 150),
		BackgroundColor3 = COLORS.panel,
		BackgroundTransparency = 0.08,
	}, {
		make("UICorner", { CornerRadius = UDim.new(0, 14) }),
		make("UIPadding", {
			PaddingTop = UDim.new(0, 16),
			PaddingBottom = UDim.new(0, 16),
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, 16),
		}),
	})
	local scale = make("UIScale", { Parent = panel })
	local title = label({
		Parent = panel,
		Font = Enum.Font.GothamBold,
		TextSize = 26,
		Size = UDim2.new(1, 0, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local list = make("Frame", {
		Parent = panel,
		Name = "Cards",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 0, CARD_SIZE.Y),
	}, {
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 16),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	-- Manutenção: a mensagem da staff, entre os cartões e o aviso.
	local closed = label({
		Parent = panel,
		Name = "Maintenance",
		Position = UDim2.fromOffset(0, 48 + CARD_SIZE.Y + 6),
		Size = UDim2.new(1, 0, 0, 50),
		TextColor3 = COLORS.leave,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		Visible = false,
	})
	local message = label({
		Parent = panel,
		Position = UDim2.new(0, 0, 1, -40),
		Size = UDim2.new(1, 0, 0, 40),
		TextColor3 = COLORS.queue,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
	})
	make("ScreenGui", {
		Name = "CitiesLobby",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		Parent = player:WaitForChild("PlayerGui"),
	}, { panel })

	-- Telas pequenas (celular): diminui o painel inteiro.
	local function fit()
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		local viewport = camera.ViewportSize
		local size = panel.Size
		scale.Scale = math.min(1, (viewport.X - 24) / size.X.Offset, (viewport.Y - 24) / size.Y.Offset)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	local cards: { [string]: any } = {}

	local function cardFor(id: string, order: number): any
		local existing = cards[id]
		if existing then
			return existing
		end
		local frame = make("Frame", {
			Name = id,
			LayoutOrder = order,
			Size = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y),
			BackgroundColor3 = COLORS.card,
			Parent = list,
		}, {
			make("UICorner", { CornerRadius = UDim.new(0, 12) }),
			make("UIPadding", {
				PaddingTop = UDim.new(0, 12),
				PaddingBottom = UDim.new(0, 12),
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
			}),
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local card = {
			name = label({
				Parent = frame,
				LayoutOrder = 1,
				Font = Enum.Font.GothamBold,
				TextSize = 22,
				Size = UDim2.new(1, 0, 0, 28),
			}),
			requirement = label({
				Parent = frame,
				LayoutOrder = 2,
				TextColor3 = COLORS.muted,
				TextSize = 14,
				Size = UDim2.new(1, 0, 0, 36),
			}),
			players = label({ Parent = frame, LayoutOrder = 3, TextSize = 20, Size = UDim2.new(1, 0, 0, 26) }),
			status = label({
				Parent = frame,
				LayoutOrder = 4,
				TextColor3 = COLORS.muted,
				TextSize = 14,
				Size = UDim2.new(1, 0, 0, 36),
			}),
			button = make("TextButton", {
				Parent = frame,
				LayoutOrder = 5,
				Size = UDim2.new(1, 0, 0, 44),
				Font = Enum.Font.GothamBold,
				TextSize = 18,
				TextColor3 = COLORS.text,
				AutoButtonColor = true,
			}, { make("UICorner", { CornerRadius = UDim.new(0, 10) }) }),
			id = id,
			frame = frame,
			view = nil :: any,
		}
		card.button.Activated:Connect(function()
			local view = card.view
			if view == nil or busy or view.blocked or (latest and latest.moving) then
				return
			end
			if view.queued then
				ctx.net:fire("LeaveQueue")
				return
			end
			busy = true
			card.button.Text = ctx.text("cities.ui.entering")
			local ok, reply = pcall(function()
				return ctx.net:invoke("Join", id)
			end)
			busy = false
			message.Text = if ok and type(reply) == "table"
				then tostring(reply.text)
				else ctx.text("cities.err.teleport")
		end)
		cards[id] = card
		return card
	end

	local function render()
		title.Text = ctx.text("cities.ui.title")
		if latest == nil then
			return
		end
		closed.Visible = type(latest.maintenance) == "string"
		closed.Text = if closed.Visible then "🛠️ " .. latest.maintenance else ""
		-- Cidades apagadas somem; o painel acompanha quantas há.
		local present = {}
		for _, view in latest.cities do
			present[view.id] = true
		end
		for id, card in cards do
			if not present[id] then
				card.frame:Destroy()
				cards[id] = nil
			end
		end
		local count = math.max(#latest.cities, 1)
		local width = CARD_SIZE.X * count + 16 * (count - 1) + 32
		if panel.Size.X.Offset ~= width then
			panel.Size = UDim2.fromOffset(math.max(width, 420), CARD_SIZE.Y + 150)
			fit()
		end
		for order, view in latest.cities do
			local card = cardFor(view.id, order)
			card.frame.LayoutOrder = order
			card.view = view
			card.name.Text = (if view.locked then "🔒 " else "")
				.. ctx.text(`cities.kind.{view.kind}`, { number = string.match(view.id, "%-(%d+)$") or "" })
			card.requirement.Text = ctx.text(`cities.req.{view.kind}`, { hours = ctx.config.experiencedHours })
			card.players.Text = ctx.text("cities.ui.players", { players = view.players, max = view.max })
			if view.queued then
				card.status.Text = if view.position
					then ctx.text("cities.ui.position", { position = view.position })
					else ctx.text("cities.ui.waiting")
			elseif not view.online then
				card.status.Text = ctx.text("cities.ui.offline")
			elseif view.queueSize > 0 then
				card.status.Text = ctx.text("cities.ui.queueSize", { count = view.queueSize })
			else
				card.status.Text = ctx.text("cities.ui.open")
			end
			local full = view.online and view.players + view.queueSize >= view.max
			if latest.moving == view.id then
				card.button.Text = ctx.text("cities.ui.entering")
				card.button.BackgroundColor3 = COLORS.off
			elseif view.blocked then
				card.button.Text = ctx.text(view.blocked, view.blockedArgs)
				card.button.BackgroundColor3 = COLORS.off
			elseif view.queued then
				card.button.Text = ctx.text("cities.ui.leave")
				card.button.BackgroundColor3 = COLORS.leave
			elseif full then
				card.button.Text = ctx.text("cities.ui.enterQueue")
				card.button.BackgroundColor3 = COLORS.queue
			else
				card.button.Text = ctx.text("cities.ui.enter")
				card.button.BackgroundColor3 = COLORS.enter
			end
			card.button.AutoButtonColor = view.blocked == nil
		end
	end

	ctx.net:on("Cities", function(payload: any)
		latest = payload
		if type(payload.notice) == "string" then
			message.Text = payload.notice
		end
		render()
	end)
	ctx.languageChanged:Connect(render)
	render()
end

return Cities
