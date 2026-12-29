--!strict
-- A HUD (VOX-121), o cliente: guarda quem é dono de cada encaixe, os valores e os avisos, e
-- redesenha quando a tela muda. O desenho fica em View; as regras, em Shared.Core.Hud.
--
--   H esconde e mostra a HUD. X abre e guarda o telefone (seta para cima no controle, botão
--   redondo no toque). Tudo pelo Input Action System.
--
-- Encaixe sem dono não aparece. A vida é a exceção: enquanto nenhum módulo cuida dela, a
-- barra mostra a vida do personagem.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Click = require(ReplicatedStorage.Shared.Core.Click)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Rules = require(ReplicatedStorage.Shared.Core.Hud)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)
local Topbar = require(ReplicatedStorage.Shared.Topbar)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hurt = require(script.Hurt)
local Sounds = require(script.Sounds)
local View = require(script.View)

local Hud = {}

-- O que o módulo recebe ao pegar um encaixe.
export type Slot = {
	set: (view: any) -> (), -- mostra (ou muda) os valores
	clear: () -> (), -- some da tela, mas o encaixe continua do módulo
	release: () -> (), -- devolve o encaixe
	content: any, -- mapa, celular e veiculo (só no toque): onde o módulo desenha
	box: Frame?, -- veiculo: o espaço embaixo das barras; o atributo "Toque" diz qual é a tela
	button: TextButton?, -- correr e inventario: o botão do toque, para um InputBinding
	open: (() -> ())?, -- celular
	close: (() -> ())?,
	isOpen: (() -> boolean)?,
	toggled: Signal.Signal?, -- celular: (aberto)
}

local REAPPLY_SECONDS = 0.1

local owners: { [string]: string } = {}
local values: { [string]: any } = {}
local clicks: { [string]: (index: number) -> () } = {} -- itens e cash
local labels = Rules.labels()
local fallbackLife: Rules.Bar? = nil
local phoneOpen = false
local phoneToggled = Signal.new()
local view: any = nil
local cover: { owner: string, close: () -> (), lock: boolean? }? = nil -- a janela de módulo aberta

local function content(name: string, corner: UDim): CanvasGroup
	local group = Instance.new("CanvasGroup")
	group.Name = name
	group.BorderSizePixel = 0
	group.BackgroundColor3 = Style.Colors.window
	group.Size = UDim2.fromScale(1, 1)
	Style.corner(group, corner)
	return group
end

local pads = Instance.new("Frame") -- os controles do carro, na tela toda
pads.Name = "Controles"
pads.BackgroundTransparency = 1
pads.Size = UDim2.fromScale(1, 1)
pads.Visible = false

-- Embaixo das barras do carro: o módulo desenha aqui a caixa dele (a da viatura).
local carBox = Instance.new("Frame")
carBox.Name = "CaixaDoVeiculo"
carBox.AutomaticSize = Enum.AutomaticSize.XY
carBox.BackgroundTransparency = 1
carBox.LayoutOrder = 2
carBox.Visible = false

local frames: { [string]: GuiObject } = {
	caixaDoVeiculo = carBox,
	veiculo = pads,
	mapa = content("Mapa", Style.Corner),
	celular = content("Tela", UDim.new(0, 38)),
}
frames.celular.AnchorPoint = Vector2.new(0.5, 0.5)
frames.celular.Position = UDim2.fromScale(0.5, 0.5)
frames.celular.Size = UDim2.new(1, -14, 1, -14)

local buttons: { [string]: TextButton } = {}
for _, name in { "correr", "inventario", "celular" } do
	local button = Instance.new("TextButton")
	button.Name = "Toque"
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromScale(1, 1)
	button.Text = ""
	button.ZIndex = 5
	-- Abrir o celular e o inventário já tem som.
	button:SetAttribute(Click.MUTE, name ~= "correr")
	buttons[name] = button
end

local function draw(name: string)
	if view then
		local value = values[name]
		if value == nil and name == "vida" and owners.vida == nil then
			value = fallbackLife
		end
		view.render(name, value)
	end
end

local function drawLabel(place: string)
	if view then
		view.label(place, labels.top(place))
	end
end

-- A conversa do Roblox fica por cima de qualquer tela nossa: some enquanto há uma janela aberta.
local function showChat(visible: boolean)
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if window then
		window.Enabled = visible
	end
end

-- Fecha a janela de módulo que estiver aberta.
local function closeCover()
	local current = cover
	if current then
		current.close()
	end
end

local function setPhone(open: boolean)
	if open == phoneOpen or (open and (values.celular == nil or (cover and cover.lock))) then
		return
	end
	if open then
		closeCover()
	end
	phoneOpen = open
	if view then
		view.phone(open, true)
	end
	Sounds.play(if open then "abrir" else "fechar")
	phoneToggled:Fire(open)
end

-- Aviso de um dono. seconds: some sozinho (o do centro sempre some).
local function showLabel(place: string, owner: string, message: string, options: any)
	local seconds = options and options.seconds
	if seconds == nil and place == "centro" then
		seconds = Rules.CENTER_SECONDS
	end
	local id = labels.set(place, owner, message, options and options.sub, options and options.accent)
	drawLabel(place)
	if options and options.sound then
		Sounds.play(options.sound)
	end
	if seconds then
		task.delay(seconds, function()
			if labels.clear(place, owner, id) then
				drawLabel(place)
			end
		end)
	end
end

local function clearLabel(place: string, owner: string)
	if labels.clear(place, owner) then
		drawLabel(place)
	end
end

Hud.api = {
	-- ctx.hud de um módulo no cliente.
	forModule = function(moduleName: string): any
		return {
			slot = function(name: string): Slot
				if table.find(Rules.SLOTS, name) == nil then
					error(`{moduleName}: a HUD não tem o encaixe "{name}"`, 2)
				end
				local owner = owners[name]
				if owner ~= nil and owner ~= moduleName then
					error(`{moduleName}: o encaixe "{name}" da HUD já é do módulo {owner}`, 2)
				end
				owners[name] = moduleName
				local function put(value: any)
					if owners[name] ~= moduleName then
						return -- já devolveu
					end
					values[name] = value
					if name == "celular" and value == nil then
						setPhone(false)
					end
					if name == "itens" then
						clicks.itens = if value then value.onSelect else nil
					elseif name == "cash" then
						clicks.cash = if value then value.onClick else nil
					end
					draw(name)
				end
				local slot: Slot = {
					set = put,
					clear = function()
						put(nil)
					end,
					release = function()
						put(nil)
						if owners[name] == moduleName then
							owners[name] = nil
							draw(name)
						end
					end,
					content = frames[name],
					box = if name == "veiculo" then carBox else nil,
					button = if name == "celular" then nil else buttons[name],
				}
				if name == "celular" then
					slot.open = function()
						setPhone(true)
					end
					slot.close = function()
						setPhone(false)
					end
					slot.isOpen = function(): boolean
						return phoneOpen
					end
					slot.toggled = phoneToggled
				end
				return slot
			end,
			-- Aviso já traduzido. *Entre asteriscos* fica na cor de destaque.
			label = function(place: string, message: string, options: any)
				local problem = Rules.checkLabel(place, message, options)
				if problem then
					error(`{moduleName}: aviso da HUD: {problem}`, 2)
				end
				showLabel(place, moduleName, message, options)
			end,
			clear = function(place: string)
				clearLabel(place, moduleName)
			end,
			-- Um dos sons dos avisos, sozinho: a resposta de uma compra ou de um pedido.
			sound = function(name: string)
				if table.find(Rules.LABEL_SOUNDS, name) == nil then
					error(`{moduleName}: a HUD não tem o som "{name}"`, 2)
				end
				Sounds.play(name)
			end,
			-- O jogador se machucou: a borda da tela fica vermelha por um instante (força de 0 a 1).
			hurt = Hurt.show,
			-- O módulo abriu uma janela dele no meio da tela: a HUD e a conversa dão lugar (no PC,
			-- os avisos ficam). close: chamado quando o telefone, um atendimento ou
			-- outra janela precisa do espaço. cover(nil) quando a janela fechar. lock: o celular não
			-- abre por cima (o jogador está desmaiado).
			cover = function(close: (() -> ())?, lock: boolean?)
				local current = cover
				if close then
					if current and current.owner ~= moduleName then
						current.close()
					end
					setPhone(false)
					cover = { owner = moduleName, close = close, lock = lock }
				elseif current and current.owner == moduleName then
					cover = nil
				else
					return
				end
				showChat(cover == nil)
				if view then
					view.covered(cover ~= nil)
				end
			end,
		}
	end,
}

-- A vida do personagem, para a barra que ainda não tem módulo.
local function watchLife(player: Player)
	local connection: RBXScriptConnection? = nil
	local function follow(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid == nil or not humanoid:IsA("Humanoid") or player.Character ~= character then
			return
		end
		local function update()
			fallbackLife = { value = humanoid.Health, max = humanoid.MaxHealth }
			draw("vida")
		end
		if connection then
			connection:Disconnect()
		end
		connection = humanoid.HealthChanged:Connect(update)
		update()
	end
	player.CharacterAdded:Connect(follow)
	if player.Character then
		task.spawn(follow, player.Character)
	end
end

-- menuChanged: dispara (aberto) quando um menu de atendimento abre ou fecha.
function Hud.start(log: Types.Logger, menuChanged: Signal.Signal)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- As partes do Roblox que a HUD substitui. A lista de jogadores nasce aberta em cima do dinheiro;
	-- a do jogo é o módulo PlayerList (Tab).
	for _, core in { Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList } do
		StarterGui:SetCoreGuiEnabled(core, false)
	end

	view = View.new({
		parent = playerGui,
		frames = frames,
		buttons = buttons,
		onItem = function(index: number)
			local pick = clicks.itens
			if pick then
				pick(index)
			end
		end,
		onCash = function()
			local pick = clicks.cash
			if pick then
				pick(1)
			end
		end,
	})
	local gui: ScreenGui = view.gui
	Hurt.build(playerGui)

	-- O botão de pular do Roblox, que muda de lugar e tamanho conforme o aparelho.
	local function jumpButton(): GuiObject?
		local touchGui = playerGui:FindFirstChild("TouchGui")
		local button = touchGui and touchGui:FindFirstChild("JumpButton", true)
		return if button and button:IsA("GuiObject") then button else nil
	end

	-- A janela do chat e a caixa de digitar, que fica embaixo dela.
	local function chatParts(): { any }
		local found: { any } = {}
		for _, className in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
			local part = TextChatService:FindFirstChildOfClass(className)
			if part then
				table.insert(found, part)
			end
		end
		return found
	end

	local crowded = false
	local last = ""
	local function layout()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local jump: any = nil
		local left = 0
		if touch then
			local button = jumpButton()
			if button and button.AbsoluteSize.X > 1 then
				local corner = button.AbsolutePosition - gui.AbsolutePosition
				jump = { center = corner + button.AbsoluteSize / 2, radius = button.AbsoluteSize.X / 2 }
			end
			left = GuiService.TopbarInset.Min.X - gui.AbsolutePosition.X
			-- Os botões do jogo (Painel, lista de jogadores) ficam ali também.
			local buttonsWidth = Topbar.width()
			if buttonsWidth > 0 then
				left += buttonsWidth + 8
			end
		end
		local top = GuiService.TopbarInset.Max.Y
		-- PC: o aviso da esquerda fica embaixo do chat.
		local sideTop = top + 10
		for _, part in chatParts() do
			if part.Enabled and part.AbsoluteSize.Y > 0 then
				sideTop = math.max(sideTop, part.AbsolutePosition.Y + part.AbsoluteSize.Y - gui.AbsolutePosition.Y + 12)
			end
		end
		sideTop = math.min(sideTop, size.Y * 0.5)
		local screen: View.Screen = {
			touch = touch,
			size = size,
			scale = Rules.scale(if touch then Rules.TOUCH else Rules.PC, size),
			left = math.max(0, left),
			top = top,
			sideTop = sideTop,
			jump = jump,
		}
		local signature = `{touch} {size} {left // 1} {top // 1} {sideTop // 1} `
			.. (if jump then `{jump.center} {jump.radius}` else "-")
		if signature == last then
			return
		end
		last = signature
		view.build(screen)
		for _, name in Rules.SLOTS do
			draw(name)
		end
		for _, place in Rules.LABELS do
			drawLabel(place)
		end
		view.phone(phoneOpen, false)
		view.crowded(crowded)
		view.covered(cover ~= nil)
	end

	-- Várias mudanças juntas (girar o aparelho mexe em tudo) viram um desenho só.
	local waiting = false
	local function refresh()
		if not waiting then
			waiting = true
			task.delay(REAPPLY_SECONDS, function()
				waiting = false
				local ok, problem = pcall(layout)
				if not ok then
					log:error("não deu para montar: %s", tostring(problem))
				end
			end)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refresh)
	Topbar.changed:Connect(refresh)
	for _, part in chatParts() do
		part:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
		part:GetPropertyChangedSignal("AbsolutePosition"):Connect(refresh)
	end
	local function watch(item: Instance)
		if item.Name == "JumpButton" then
			(item :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh);
			(item :: GuiObject):GetPropertyChangedSignal("AbsolutePosition"):Connect(refresh)
			refresh()
		end
	end
	playerGui.DescendantAdded:Connect(watch)
	for _, item in playerGui:GetDescendants() do
		watch(item)
	end
	layout()

	watchLife(player)
	task.spawn(Sounds.load)

	local context = Keys.context("VoxelHud")
	Keys.bind(context, "EsconderHud", { Enum.KeyCode.H }, function()
		gui.Enabled = not gui.Enabled
	end)
	Keys.bind(context, "Celular", { Enum.KeyCode.X, Enum.KeyCode.DPadUp }, function()
		if gui.Enabled and not crowded then
			setPhone(not phoneOpen)
		end
	end, buttons.celular)
	Keys.mount(context)

	-- O menu de atendimento usa o mesmo lado da tela: o telefone se guarda.
	menuChanged:Connect(function(open: boolean)
		crowded = open
		if open then
			setPhone(false)
			closeCover()
		end
		view.crowded(open)
	end)

	local net = Net.client(Rules.NAME, Rules.REMOTES, log)
	net:on("Label", function(place: string, owner: string, message: string, options: any)
		-- O dono do servidor não apaga o aviso que o mesmo módulo pôs no cliente.
		showLabel(place, "servidor:" .. owner, message, options)
	end)
	net:on("ClearLabel", function(place: string, owner: string)
		clearLabel(place, "servidor:" .. owner)
	end)
end

return Hud
