--!strict
-- Exemplo da HUD (VOX-121): enche os encaixes com valores de mentira, para ver a HUD inteira
-- antes das mecânicas existirem. É também o modelo de como um módulo usa ctx.hud:
--   slot(nome) pega o encaixe, set({...}) mostra, clear() some, release() devolve.
-- Cada mecânica, quando ficar pronta, toma conta do encaixe dela com o valor de verdade.
--
-- Liga com /hudexemplo <cena> e desliga com /hudexemplo off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local HudExample = {}

HudExample.SCENES = { "pe", "correndo", "procurado", "dirigindo", "fome", "off" }

local MAP_RADIUS = 190 -- studs em volta do jogador
local MAP_SCALE = 0.55 -- pixels por stud
local MAP_SECONDS = 0.5
local CORNER = 42 -- studs: até onde vai uma esquina
local ROAD = Color3.fromRGB(92, 100, 120)
local APPS = {
	{ "💬", "mensagens", "4bcf6a" },
	{ "👥", "contatos", "8a93a8" },
	{ "🏦", "banco", "2f9e63" },
	{ "🗺️", "mapa", "e8ebf2" },
	{ "🚗", "veiculos", "4c8dff" },
	{ "🛠️", "servicos", "ff9f43" },
	{ "👤", "perfil", "6c5ce7" },
	{ "💪", "fitness", "ff6b81" },
	{ "📸", "fotos", "d9569b" },
}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

-- As ruas em volta, vistas de cima. É só um exemplo: o mini-mapa de verdade é do VOX-114.
local function drawMap(canvas: CanvasGroup): (position: Vector3, heading: number, redraw: boolean) -> ()
	canvas.BackgroundColor3 = Color3.fromRGB(58, 74, 66)
	local size = MAP_RADIUS * 2 * MAP_SCALE
	local board: Frame = make("Frame", {
		Name = "Ruas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromOffset(size, size),
	}, canvas)
	local layer: Frame = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, board)
	local origin = Vector3.zero
	return function(position: Vector3, heading: number, redraw: boolean)
		if redraw then
			origin = position
			layer:ClearAllChildren()
			local streets = workspace:FindFirstChild("Ruas")
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = if streets then { streets } else {}
			params.MaxParts = 1500
			-- Esquinas são feitas de muitos triângulos: um disco no lugar de cada grupo deles.
			local corners: { { center: Vector3, reach: number } } = {}
			for _, part in workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(420, 60, 420), params) do
				if part.Material ~= Enum.Material.Asphalt then
					continue
				end
				if part:IsA("WedgePart") then
					local group: any = nil
					for _, corner in corners do
						if (corner.center - part.Position).Magnitude < CORNER then
							group = corner
							break
						end
					end
					if group == nil then
						group = { center = part.Position, reach = 0, parts = 0 }
						table.insert(corners, group)
					end
					group.parts += 1
					group.center += (part.Position - group.center) / group.parts
					group.reach = math.max(group.reach, (part.Position - group.center).Magnitude)
				elseif part.Size.Y < 6 then
					local spot = (part.Position - position) * MAP_SCALE
					local look = part.CFrame.LookVector
					make("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundColor3 = ROAD,
						BorderSizePixel = 0,
						Position = UDim2.new(0.5, spot.X, 0.5, spot.Z),
						Rotation = math.deg(math.atan2(look.X, -look.Z)),
						Size = UDim2.fromOffset(part.Size.X * MAP_SCALE + 1, part.Size.Z * MAP_SCALE + 1),
					}, layer)
				end
			end
			for _, corner in corners do
				local spot = (corner.center - position) * MAP_SCALE
				local wide = (corner.reach * 2 + 6) * MAP_SCALE
				local dot = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = ROAD,
					BorderSizePixel = 0,
					Position = UDim2.new(0.5, spot.X, 0.5, spot.Z),
					Size = UDim2.fromOffset(wide, wide),
				}, layer)
				Style.corner(dot, UDim.new(1, 0))
			end
		end
		-- O mapa gira com a câmera; o jogador fica parado no meio.
		local moved = (position - origin) * MAP_SCALE
		layer.Position = UDim2.fromOffset(-moved.X, -moved.Z)
		board.Rotation = -heading
	end
end

local function drawPhone(ctx: Types.Context, canvas: CanvasGroup)
	-- Num quadro à parte: um UIGradient direto no CanvasGroup pinta também o que está dentro.
	local wall = make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
	}, canvas)
	make("UIGradient", {
		Rotation = 70,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("3b2f63")),
			ColorSequenceKeypoint.new(0.55, Color3.fromHex("7b4c8b")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("e58c8a")),
		}),
	}, wall)
	make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.fromOffset(80, 16),
		Text = "15:24",
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, canvas)
	local grid = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 46),
		Size = UDim2.new(1, -24, 1, -80),
	}, canvas)
	make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(4, 12),
		CellSize = UDim2.fromOffset(56, 66),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	for index, app in APPS do
		local cell = make("Frame", { BackgroundTransparency = 1, LayoutOrder = index }, grid)
		local tile = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromHex(app[3]),
			FontFace = Style.Font,
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(48, 48),
			Text = app[1],
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 25,
		}, cell)
		Style.corner(tile, UDim.new(0, 13))
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
			FontFace = Style.Font,
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, 8, 0, 14),
			Text = ctx.text(`hello.hud.app.{app[2]}`),
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 9,
		}, cell)
	end
end

-- Devolve a função que troca a cena.
function HudExample.new(ctx: Types.Context): (scene: string) -> ()
	local slots: { [string]: any } = {}
	local loop: RBXScriptConnection? = nil

	-- Um encaixe que já tem módulo de verdade fica com ele.
	local function slot(name: string): any
		if slots[name] == nil then
			local ok, found = pcall(ctx.hud.slot, name)
			slots[name] = if ok then found else false
		end
		return slots[name]
	end
	local function put(name: string, view: any)
		local target = slot(name)
		if target then
			target.set(view)
		end
	end

	local function stop()
		if loop then
			loop:Disconnect()
			loop = nil
		end
		for name, target in slots do
			if target then
				if target.content then
					target.content:ClearAllChildren()
					Style.corner(target.content, if name == "mapa" then Style.Corner else UDim.new(0, 23))
				end
				target.release()
			end
		end
		table.clear(slots)
	end

	return function(scene: string)
		stop()
		if scene == "off" then
			return
		end
		local driving, running = scene == "dirigindo", scene == "correndo" or scene == "procurado"
		local hungry = scene == "fome"
		local wanted = scene == "procurado"

		put("vida", if hungry then { value = 50, mark = 50 } else { value = if wanted then 86 else 100 })
		put("fome", { value = if hungry then 14 else 72, alert = hungry })
		put("sede", { value = if hungry then 11 else 55, alert = hungry })
		put("cash", { text = "350" })
		put("banco", { text = if ctx.language() == "en" then "$4,850" else "$4.850" })
		put("dinheiro", { text = if ctx.language() == "en" then "$12,450" else "$12.450" })
		put("nivel", { xp = "3/6", level = "12" })
		local job = if driving or wanted then "taxista" else "desempregado"
		put("profissao", { text = ctx.text(`hello.hud.job.{job}`) })
		put("procurado", if wanted then { stars = 3 } else nil)
		put("correr", {})
		put("inventario", {})
		put("celular", {})
		if slots.celular then
			drawPhone(ctx, slots.celular.content)
		end

		local items: { [number]: any } = {
			{ icon = "🥪", amount = 2 },
			{ icon = "🧃", amount = 3 },
			{ icon = "🔦" },
		}
		if wanted then
			items = { { icon = "pistola" }, { icon = "🥪", amount = 2 }, { icon = "🩹" } }
			put("arma", { name = ctx.text("hello.hud.gun"), ammo = 12, reserve = 48 })
		end
		local function bag(selected: number?)
			put("itens", {
				items = items,
				selected = selected,
				onSelect = function(index: number)
					bag(if index == selected then nil else index)
				end,
			})
		end
		bag(if wanted then 1 elseif driving then nil else 3)

		local map = slot("mapa")
		local draw = if map then drawMap(map.content) else nil
		local since, clock = math.huge, 0
		loop = RunService.Heartbeat:Connect(function(delta: number)
			clock += delta
			since += delta
			if running then
				-- Corre 6 s, descansa 4 s. A barra some quando enche.
				local phase = clock % 10
				local stamina = if phase < 6 then 100 - phase * 14 else math.min(100, 16 + (phase - 6) * 28)
				put("sprint", if stamina < 100 then { value = stamina } else nil)
			end
			if driving then
				put("veiculo", { speed = 58 + math.sin(clock) * 12, fuel = 58, condition = 85 })
			end
			local camera = workspace.CurrentCamera
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if draw and camera and root and root:IsA("BasePart") then
				local look = camera.CFrame.LookVector
				local heading = math.deg(math.atan2(look.X, -look.Z))
				local redraw = since >= MAP_SECONDS
				if redraw then
					since = 0
				end
				draw(root.Position, heading, redraw)
				map.set({ heading = heading, distance = "180 m" })
			end
		end)
	end
end

return HudExample
