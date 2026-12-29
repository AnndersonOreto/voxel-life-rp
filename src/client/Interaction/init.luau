--!strict
-- Pontos de interação (VOX-113), o cliente: desenha os pontos perto do jogador, mostra o
-- botão do mais próximo e abre o menu padrão. Só pede; quem decide é o servidor.
--
--   Teclado: E. Controle: X. Toque: o próprio botão. Tudo pelo Input Action System.
--   Atendente e placa também abrem com clique (esquerdo ou direito) ou toque neles.
--   Círculo no chão: basta entrar; sair fecha o menu.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Localization = require(ReplicatedStorage.Shared.Core.Localization)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Rules = require(ReplicatedStorage.Shared.Core.Interaction)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local MenuView = require(script.MenuView)
local Visuals = require(script.Visuals)

local Interaction = {}

-- Dispara (aberto) quando o menu abre ou fecha: a HUD abre espaço para ele.
Interaction.menuChanged = Signal.new()

-- O que um módulo oferece ao botão sem ser um ponto do mapa (ex.: a porta mais perto).
export type Offer = {
	key: any, -- quem é (a mesma key: o mesmo botão)
	position: Vector3, -- onde o botão aparece
	distance: number, -- até o jogador: ganha o mais perto
	text: string, -- o que está escrito no botão, já traduzido
	use: () -> (), -- apertou
}
type Source = (position: Vector3, humanoid: Humanoid) -> Offer?

-- O texto do botão de um ponto quando ele depende do jogador ou muda com o tempo (nil: o normal).
type Caption = (point: Rules.Point) -> string?

local sources: { Source } = {}
local captions: { [string]: Caption } = {} -- por chave do texto do botão
local idle: { run: () -> (), busy: () -> boolean }? = nil
local moduleWindow: (() -> ())? = nil -- fecha a janela que um módulo abriu num ponto
local showNotice: ((text: string) -> ())? = nil
local paused = false -- a staff está movendo os pontos
local setReach: (() -> ())? = nil -- liga e desliga o clique no atendente e na placa

-- ctx.interact dos módulos no cliente.
Interaction.api = {
	source = function(find: Source)
		table.insert(sources, find)
	end,
	-- Troca o texto do botão dos pontos com esta chave em `action` (ex.: o descanso que falta num
	-- aparelho da academia). find é chamado 10 vezes por segundo, com o ponto que está na tela.
	caption = function(actionKey: string, find: Caption)
		captions[actionKey] = find
	end,
	-- O que a tecla E faz quando não há nada com que interagir (o inventário). Enquanto busy()
	-- for verdade, o botão dos pontos some e a tecla é só de run. Um módulo só.
	idle = function(run: () -> (), busy: () -> boolean)
		if idle then
			error("a tecla E sem ponto por perto já tem dono", 2)
		end
		idle = { run = run, busy = busy }
	end,
	-- O módulo abriu uma janela própria num ponto (o caixa eletrônico). Enquanto ela estiver
	-- aberta, o botão dos pontos some e a tecla E chama close. window(nil) quando ela fechar.
	window = function(close: (() -> ())?)
		moduleWindow = close
	end,
	-- Enquanto a staff move os pontos: sem botão, sem círculo que abre sozinho.
	pause = function(on: boolean)
		paused = on
		if setReach then
			setReach()
		end
	end,
	notice = function(message: string)
		if showNotice then
			showNotice(message)
		end
	end,
}

local SHOW_DISTANCE = 160 -- monta o estilo do ponto
local HIDE_DISTANCE = 190 -- e tira
local STEP_DISTANCE = 60 -- anima
local VISUAL_SECONDS = 0.4
local SELECT_SECONDS = 0.1
local LEAVE_MARGIN = 2 -- folga para o menu não fechar com um passo
local CIRCLE_MARGIN = 0.6

type Item = {
	holder: StringValue,
	part: BasePart,
	point: Rules.Point,
	visual: Visuals.Visual?,
	inside: boolean, -- está dentro do círculo
}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

-- Tecla, botão do controle e botão da tela numa ação só.
local function bind(context: InputContext, name: string, keys: { Enum.KeyCode }, button: GuiButton?): InputAction
	local action = make("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, context)
	for _, key in keys do
		make("InputBinding", { Name = key.Name, KeyCode = key }, action)
	end
	if button then
		make("InputBinding", { Name = "Toque", UIButton = button }, action)
	end
	return action
end

function Interaction.start(log: Types.Logger, localizer: Localization.Localizer)
	local player = Players.LocalPlayer
	local net = Net.client(Rules.NAME, Rules.REMOTES, log)
	local playerGui = player:WaitForChild("PlayerGui")
	local world = make("Folder", { Name = "PontosDeInteracao" }, workspace)

	local items: { [StringValue]: Item } = {}
	local moves: { [StringValue]: RBXScriptConnection } = {}
	local current: Item? = nil -- o ponto do botão na tela
	local offered: Offer? = nil -- ou a oferta de um módulo (nunca os dois)
	local offering = false -- esperando a resposta de uma oferta
	local opened: Item? = nil -- o ponto do menu aberto
	local asking = false -- esperando o servidor
	local holdStart: number? = nil
	-- Um ProximityPrompt do Roblox (botão do elevador) usa a mesma tecla: com um deles na
	-- tela, o nosso botão espera, para um toque não fazer duas coisas.
	local foreign: { [ProximityPrompt]: boolean } = {}

	local function text(key: string, args: { [string]: any }?): string
		return localizer:format(Localization.languageOf(player), key, args)
	end

	local function money(amount: number): string
		return Text.money(Localization.languageOf(player), amount)
	end

	local menu: any
	local function closeMenu(tell: boolean)
		local item = opened
		opened = nil
		menu.hide()
		if item then
			Interaction.menuChanged:Fire(false)
		end
		if tell and item then
			net:fire("Close", item.point.id)
		end
	end

	local function character(): (BasePart?, Humanoid?)
		local model = player.Character
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			return root, humanoid
		end
		return nil, nil
	end

	local function placeOf(item: Item): CFrame
		return Rules.place(item.part.CFrame, item.point.offset)
	end

	-- Mostra a resposta do servidor. item: o ponto que respondeu.
	local function answer(item: Item, reply: any)
		if type(reply) ~= "table" then
			menu.ready()
			return
		end
		if reply.notice then
			menu.notice(reply.notice)
		end
		if reply.menu then
			if opened == nil then
				Interaction.menuChanged:Fire(true)
			end
			opened = item
			menu.show(reply.menu, Style.Point[item.point.color])
		elseif reply.close then
			if opened == item then
				closeMenu(false)
			end
		else
			menu.ready()
		end
	end

	local function use(item: Item)
		if asking or not item.point.active then
			return
		end
		asking = true
		task.spawn(function()
			local ok, reply = pcall(function()
				return net:invoke("Use", item.point.id)
			end)
			asking = false
			if ok then
				answer(item, reply)
			else
				log:warn("ponto %s: %s", item.point.id, tostring(reply))
			end
		end)
	end

	menu = MenuView.new({
		parent = playerGui,
		text = text,
		money = money,
		onClose = function()
			closeMenu(true)
		end,
		onChoose = function(optionId: string)
			local item = opened
			if item == nil then
				return
			end
			task.spawn(function()
				local ok, reply = pcall(function()
					return net:invoke("Choose", item.point.id, optionId)
				end)
				-- Fechou (ou trocou de ponto) enquanto esperava: só o aviso interessa.
				if ok and opened ~= item then
					if type(reply) == "table" and reply.notice then
						menu.notice(reply.notice)
					end
					if type(reply) == "table" and reply.menu then
						net:fire("Close", item.point.id)
					end
					return
				end
				answer(item, if ok then reply else nil)
			end)
		end,
	})

	showNotice = menu.notice

	-- O botão do ponto mais perto -----------------------------------------------------------
	local prompt: BillboardGui = make("BillboardGui", {
		Name = "VoxelInteragir",
		ResetOnSpawn = false,
		AlwaysOnTop = true,
		Active = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(460, 64), -- cabe um texto comprido, como "Segure para vestir o uniforme"
		-- Em pixels, para ficar logo acima do nome em qualquer tela.
		SizeOffset = Vector2.new(0, 0.78),
		Enabled = false,
	}, playerGui)
	local pill: TextButton = make("TextButton", {
		Name = "Botao",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		AutoButtonColor = false,
		BackgroundColor3 = Style.Colors.window,
		BackgroundTransparency = 0.08,
		ClipsDescendants = true,
		Text = "",
	}, prompt)
	Style.corner(pill)
	Style.stroke(pill)
	local fill: Frame = make("Frame", {
		Name = "Progresso",
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 1,
	}, pill)
	Style.corner(fill)
	local row: Frame = make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 2,
	}, pill)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, row)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 16) }, row)
	local key: TextLabel = make("TextLabel", {
		Name = "Tecla",
		LayoutOrder = 1,
		BackgroundColor3 = Style.Colors.text,
		FontFace = Style.FontBold,
		TextColor3 = Style.Colors.window,
		TextSize = 18,
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 3,
	}, row)
	Style.corner(key, Style.CornerSmall)
	local keyImage: ImageLabel = make("ImageLabel", {
		Name = "BotaoDoControle",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(32, 32),
		Visible = false,
		ZIndex = 3,
	}, row)
	local caption: TextLabel = make("TextLabel", {
		Name = "Texto",
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		TextColor3 = Style.Colors.text,
		TextSize = 18,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 3,
	}, row)

	local context: InputContext = make("InputContext", { Name = "VoxelInteracao" }, nil)
	local interact = bind(context, "Interagir", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, pill)
	Keys.mount(context)
	-- Com o menu aberto, o B do controle fecha (e não faz mais nada).
	local menuContext: InputContext = make("InputContext", {
		Name = "VoxelMenu",
		Priority = 3000,
		Sink = true,
		Enabled = false,
	}, nil)
	local back = bind(menuContext, "Fechar", { Enum.KeyCode.ButtonB }, nil)
	Keys.mount(menuContext)
	Keys.pressed(back, function()
		closeMenu(true)
	end)

	-- Onde o botão de uma oferta se prende.
	local offerAnchor: Part = make("Part", {
		Name = "AncoraDaOferta",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one * 0.2,
	}, world)

	local function captionOf(item: Item): string
		local custom = captions[item.point.actionKey]
		local special = custom and custom(item.point)
		if special then
			return special
		end
		local args: { [string]: any } = {}
		for name, value in item.point.args or {} do
			args[name] = if type(value) == "string" and string.sub(value, 1, 1) == "@"
				then text(string.sub(value, 2))
				elseif name == "price" and type(value) == "number" then money(value)
				else value
		end
		local action = text(item.point.actionKey, args)
		if item.point.hold > 0 and not item.point.label then
			action =
				text("core.interact.hold", { action = string.lower(string.sub(action, 1, 1)) .. string.sub(action, 2) })
		end
		return action
	end

	local function drawPrompt()
		local item = current
		local offer = offered
		if item == nil and offer == nil then
			prompt.Enabled = false
			return
		end
		local input = UserInputService.PreferredInput
		local isTouch = input == Enum.PreferredInput.Touch
		local image = ""
		if input == Enum.PreferredInput.Gamepad then
			image = UserInputService:GetImageForKeyCode(Enum.KeyCode.ButtonX)
		end
		key.Visible = not isTouch and image == ""
		key.Text = if input == Enum.PreferredInput.Gamepad then "X" else "E"
		keyImage.Visible = image ~= ""
		keyImage.Image = image
		pill.Size = UDim2.fromOffset(0, if isTouch then 56 else 46)
		caption.TextSize = if isTouch then 20 else 18
		if offer then
			caption.Text = offer.text
			fill.Size = UDim2.fromScale(0, 1)
			offerAnchor.Position = offer.position
			prompt.SizeOffset = Vector2.new(0, 0.5)
			prompt.Adornee = offerAnchor
			prompt.Enabled = true
			return
		end
		if item == nil then
			return
		end
		prompt.SizeOffset = Vector2.new(0, 0.78)
		caption.Text = captionOf(item)
		fill.BackgroundColor3 = Style.Point[item.point.color]
		fill.Size = UDim2.fromScale(0, 1)
		prompt.Adornee = if item.visual then item.visual.anchor else item.part
		prompt.Enabled = true
	end

	local function setCurrent(item: Item?, offer: Offer?)
		local shown = offered
		local same = if shown and offer
			then shown.key == offer.key and shown.text == offer.text and shown.position == offer.position
			else shown == offer
		offered = offer
		if item ~= current or not same then
			current = item
			holdStart = nil
			drawPrompt()
		elseif item and captions[item.point.actionKey] then
			caption.Text = captionOf(item) -- o relógio anda
		end
	end

	Keys.pressed(interact, function()
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if opened then
			closeMenu(true) -- a mesma tecla que abre fecha
			return
		end
		local closeWindow = moduleWindow
		if closeWindow then
			closeWindow()
			return
		end
		-- O X do controle fica só para os pontos.
		local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		if idle and idle.busy() then
			if keyboard then
				idle.run()
			end
			return
		end
		local offer = offered
		if offer then
			if not offering then
				offering = true
				task.spawn(function()
					local ok, problem = pcall(offer.use)
					offering = false
					if not ok then
						log:warn("oferta: %s", tostring(problem))
					end
				end)
			end
			return
		end
		local item = current
		if item == nil then
			if idle and keyboard and not asking and next(foreign) == nil then
				idle.run()
			end
			return
		end
		if item.point.hold > 0 then
			holdStart = os.clock()
		else
			use(item)
		end
	end)
	interact.Released:Connect(function()
		holdStart = nil
		fill.Size = UDim2.fromScale(0, 1)
	end)

	-- Os pontos -----------------------------------------------------------------------------
	local function clearVisual(item: Item)
		if item.visual then
			item.visual.model:Destroy()
			item.visual = nil
		end
		if current == item then
			setCurrent(nil)
		end
	end

	local function clickReach(item: Item): number
		return if paused then 0 else item.point.reach + 2
	end
	setReach = function()
		for _, item in items do
			local detector = item.visual and item.visual.model:FindFirstChildOfClass("ClickDetector")
			if detector then
				detector.MaxActivationDistance = clickReach(item)
			end
		end
	end

	local function buildVisual(item: Item)
		local point = item.point
		local visual = Visuals.build(point, placeOf(item), {
			title = point.title or (if point.titleKey then text(point.titleKey) else ""),
			text = point.text or (if point.textKey then text(point.textKey) else ""),
			price = if point.price then money(point.price) else "",
		}, world)
		item.visual = visual
		-- Clicar (ou tocar) no atendente e na placa.
		if visual and point.active and point.hold == 0 and (point.style == "npc" or point.style == "placa") then
			local detector: ClickDetector =
				make("ClickDetector", { MaxActivationDistance = clickReach(item) }, visual.model)
			local function click()
				local _, humanoid = character()
				if not paused and opened ~= item and humanoid and Rules.seatAllows(point, humanoid.SeatPart) then
					use(item)
				end
			end
			detector.MouseClick:Connect(click)
			detector.RightMouseClick:Connect(click)
		end
	end

	local function forget(holder: Instance)
		local item = items[holder :: StringValue]
		if item then
			items[holder :: StringValue] = nil
			moves[holder :: StringValue]:Disconnect()
			moves[holder :: StringValue] = nil
			clearVisual(item)
			if opened == item then
				closeMenu(true)
			end
		end
	end

	local function read(holder: StringValue): Rules.Point?
		local ok, point = pcall(HttpService.JSONDecode, HttpService, holder.Value)
		return if ok and type(point) == "table" then point :: any else nil
	end

	local function add(holder: Instance)
		if not holder:IsA("StringValue") or items[holder] then
			return
		end
		local part = holder.Parent
		local point = read(holder)
		if part == nil or not part:IsA("BasePart") or point == nil then
			return
		end
		local item: Item = { holder = holder, part = part, point = point, visual = nil, inside = false }
		items[holder] = item
		-- O ponto mudou de lugar: o atendente, o círculo ou a placa vai junto.
		moves[holder] = part:GetPropertyChangedSignal("CFrame"):Connect(function()
			if items[holder] == item and item.visual then
				clearVisual(item)
				buildVisual(item)
			end
		end)
		-- A staff mudou um campo: redesenha na hora.
		holder.Changed:Connect(function()
			local changed = read(holder)
			if changed and items[holder] == item then
				item.point = changed
				item.inside = item.inside and changed.active
				local shown = item.visual ~= nil
				clearVisual(item)
				if shown then
					buildVisual(item)
				end
			end
		end)
	end

	CollectionService:GetInstanceAddedSignal(Rules.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Rules.TAG):Connect(forget)
	for _, holder in CollectionService:GetTagged(Rules.TAG) do
		add(holder)
	end

	-- Trocou o idioma: tudo de novo. Trocou o controle: só o botão.
	localizer.changed:Connect(function()
		for _, item in items do
			if item.visual then
				clearVisual(item)
				buildVisual(item)
			end
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(drawPrompt)

	net:on("Closed", function(id: string, notice: string?)
		if notice then
			menu.notice(notice)
		end
		if opened and opened.point.id == id then
			closeMenu(false)
		end
	end)

	ProximityPromptService.PromptShown:Connect(function(other: ProximityPrompt)
		foreign[other] = true
	end)
	ProximityPromptService.PromptHidden:Connect(function(other: ProximityPrompt)
		foreign[other] = nil
	end)

	-- Laços ---------------------------------------------------------------------------------
	local function updateVisuals()
		local camera = workspace.CurrentCamera
		local root = character()
		local eye = if root then root.Position elseif camera then camera.CFrame.Position else nil
		if eye == nil then
			return
		end
		for _, item in items do
			local distance = (item.part.Position - eye).Magnitude
			if item.visual == nil and distance < SHOW_DISTANCE then
				buildVisual(item)
			elseif item.visual and distance > HIDE_DISTANCE then
				clearVisual(item)
			end
		end
	end

	local function updateSelection()
		local root, humanoid = character()
		if root == nil or humanoid == nil or paused then
			setCurrent(nil)
			if opened then
				closeMenu(true)
			end
			return
		end
		local position = root.Position
		local best: Item?, bestDistance = nil, math.huge
		for _, item in items do
			local point = item.point
			if not point.active or not Rules.seatAllows(point, humanoid.SeatPart) then
				item.inside = false
				continue
			end
			local place = placeOf(item).Position
			if point.style == "circulo" then
				local inside =
					Rules.insideCircle(place, point.reach, position, if item.inside then CIRCLE_MARGIN else 0)
				if inside and not item.inside and opened == nil and not asking then
					item.inside = true
					use(item)
				elseif not inside then
					item.inside = false
				end
			elseif item.visual then
				local distance = (place - position).Magnitude
				if distance <= point.reach and distance < bestDistance then
					best, bestDistance = item, distance
				end
			end
		end
		local menuItem = opened
		if menuItem then
			local place = placeOf(menuItem).Position
			local far = if menuItem.point.style == "circulo"
				then not Rules.insideCircle(place, menuItem.point.reach, position, CIRCLE_MARGIN)
				else (place - position).Magnitude > menuItem.point.reach + LEAVE_MARGIN
			if far then
				closeMenu(true)
			end
		end
		menuContext.Enabled = opened ~= nil
		if opened or moduleWindow or next(foreign) or (idle and idle.busy()) then
			setCurrent(nil)
			return
		end
		local offer: Offer? = nil
		for _, find in sources do
			local ok, found = pcall(find, position, humanoid)
			if ok and found and found.distance < bestDistance then
				offer, bestDistance = found, found.distance
			end
		end
		setCurrent(if offer then nil else best, offer)
	end

	local sinceVisual, sinceSelect = math.huge, math.huge
	RunService.PreRender:Connect(function(delta: number)
		sinceVisual += delta
		sinceSelect += delta
		if sinceVisual >= VISUAL_SECONDS then
			sinceVisual = 0
			updateVisuals()
		end
		if sinceSelect >= SELECT_SECONDS then
			sinceSelect = 0
			updateSelection()
		end
		-- Segurando: enche a barra e, no fim, faz a ação uma vez.
		local item = current
		if holdStart and item then
			local progress = math.min(1, (os.clock() - holdStart) / item.point.hold)
			fill.Size = UDim2.fromScale(progress, 1)
			if progress >= 1 then
				holdStart = nil
				fill.Size = UDim2.fromScale(0, 1)
				use(item)
			end
		end
		-- O que se mexe, só perto.
		local camera = workspace.CurrentCamera
		if camera then
			local eye = camera.CFrame.Position
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local clock = os.clock()
			for _, near in items do
				local visual = near.visual
				if visual and visual.step and (visual.anchor.Position - eye).Magnitude < STEP_DISTANCE then
					visual.step(clock, delta, if root then root.Position else nil)
				end
			end
		end
	end)
end

return Interaction
