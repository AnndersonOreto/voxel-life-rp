--!strict
-- Os itens no chão, no cliente: os que estão perto giram e balançam, e mostram o nome. O que
-- alguém larga sai do corpo dele num arco; o que alguém pega voa até o corpo dele. É só
-- desenho: para o servidor o item já está no destino.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)
local Style = require(ReplicatedStorage.Shared.Style)

local Ground = {}

local MOVE_STUDS = 70
local NAME_STUDS = 16
local ARC_STUDS = 2.6 -- quanto o arco sobe no meio do caminho: passa por cima do braço
local TAKE_SECONDS = 0.35
local TAKE_ARC_STUDS = 1.2 -- sobe um pouco: quem corre já está quase em cima do item
local LATE_SECONDS = 2 -- largado há mais tempo que isso: já aparece no chão

type Drop = {
	model: Model,
	home: CFrame,
	tag: BillboardGui,
	label: TextLabel,
	phase: number,
	from: Vector3?, -- no ar, vindo daqui
	since: number,
}
-- Uma cópia que só existe durante o voo.
type Flight = { model: Model, since: number, seconds: number, path: (t: number) -> CFrame? }

-- O meio do corpo de um jogador, se ele estiver carregado aqui.
local function bodyOf(userId: any): Vector3?
	local player = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function arc(from: Vector3, to: CFrame, t: number, height: number): CFrame
	local lift = Vector3.yAxis * (height * 4 * t * (1 - t))
	return CFrame.new(from:Lerp(to.Position, t) + lift) * to.Rotation
end

-- Onde o item está parado neste instante: girando e balançando.
local function rest(drop: Drop, clock: number): CFrame
	local lift = math.sin(clock * 2 + drop.phase) * 0.15
	return drop.home * CFrame.new(0, lift, 0) * CFrame.Angles(0, clock + drop.phase, 0)
end

-- caption(id, quantidade): o texto em cima do item. Devolve a função que mostra o item indo
-- até quem pegou: (UserId, id, onde estava).
function Ground.start(
	caption: (id: string, amount: number) -> string,
	itemOf: (id: string) -> Items.Item
): (userId: number, id: string, position: Vector3) -> ()
	local drops: { [Model]: Drop } = {}
	local flights: { Flight } = {}

	local function write(drop: Drop)
		drop.label.Text =
			caption(drop.model:GetAttribute("Item") :: any, (drop.model:GetAttribute("Quantidade") :: any) or 1)
	end
	local function near(position: Vector3): boolean
		local camera = workspace.CurrentCamera
		return camera ~= nil and (camera.CFrame.Position - position).Magnitude < MOVE_STUDS
	end
	local function fly(id: string, from: CFrame, seconds: number, path: (t: number) -> CFrame?)
		local model = Shape.build(itemOf(id), Shape.GROUND_SCALE)
		model.Name = "ItemVoando"
		model:PivotTo(from)
		model.Parent = workspace
		table.insert(flights, { model = model, since = os.clock(), seconds = seconds, path = path })
	end
	-- De onde sai o que acabou de ser largado. nil: foi há tempo, ou não dá para ver quem foi.
	local function thrownFrom(model: Model): Vector3?
		local at = model:GetAttribute("Largado")
		if type(at) ~= "number" or workspace:GetServerTimeNow() - at > LATE_SECONDS then
			return nil
		end
		return if near(model:GetPivot().Position) then bodyOf(model:GetAttribute("Quem")) else nil
	end
	local function add(model: Instance)
		if not model:IsA("Model") or not model:IsDescendantOf(workspace) then
			return
		end
		local base = model:WaitForChild("Base", 5)
		if base == nil or drops[model] then
			return
		end
		local tag = Instance.new("BillboardGui")
		tag.Name = "Nome"
		tag.LightInfluence = 0
		tag.MaxDistance = NAME_STUDS
		tag.Size = UDim2.fromOffset(180, 22)
		tag.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
		local label = Instance.new("TextLabel")
		label.AutoLocalize = false
		label.BackgroundTransparency = 1
		label.FontFace = Style.FontBold
		label.Size = UDim2.fromScale(1, 1)
		label.TextColor3 = Style.Colors.text
		label.TextSize = 15
		label.Parent = tag
		local stroke = Instance.new("UIStroke")
		stroke.Color = Style.Colors.outline
		stroke.Thickness = 1.5
		stroke.Transparency = 0.1
		stroke.Parent = label
		tag.Adornee = base :: any
		tag.Parent = model
		local from = thrownFrom(model)
		tag.Enabled = from == nil
		local drop: Drop = {
			model = model,
			home = model:GetPivot(),
			tag = tag,
			label = label,
			phase = math.random() * 6,
			from = from,
			since = os.clock(),
		}
		drops[model] = drop
		-- Largaram mais um igual aqui: ele vem voando e se junta à pilha.
		model:GetAttributeChangedSignal("Largado"):Connect(function()
			local start = thrownFrom(model)
			if start then
				fly(model:GetAttribute("Item") :: any, CFrame.new(start), Shape.DROP_SECONDS, function(t)
					return arc(start, rest(drop, os.clock()), t, ARC_STUDS)
				end)
			end
		end)
		model:GetAttributeChangedSignal("Quantidade"):Connect(function()
			write(drop)
		end)
		write(drop)
	end
	CollectionService:GetInstanceAddedSignal(Shape.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Shape.TAG):Connect(function(model)
		drops[model :: any] = nil
	end)
	for _, model in CollectionService:GetTagged(Shape.TAG) do
		task.spawn(add, model)
	end

	RunService.PreRender:Connect(function()
		local clock = os.clock()
		for model, drop in drops do
			if drop.from then
				local t = (clock - drop.since) / Shape.DROP_SECONDS
				if t < 1 then
					model:PivotTo(arc(drop.from, rest(drop, clock), t, ARC_STUDS))
					continue
				end
				drop.from = nil
				drop.tag.Enabled = true
			end
			if near(drop.home.Position) then
				model:PivotTo(rest(drop, clock))
			end
		end
		for index = #flights, 1, -1 do
			local flight = flights[index]
			local t = (clock - flight.since) / flight.seconds
			local at = if t < 1 then flight.path(t) else nil
			if at then
				flight.model:PivotTo(at)
			else
				flight.model:Destroy()
				table.remove(flights, index)
			end
		end
	end)

	return function(userId, id, position)
		if not near(position) or bodyOf(userId) == nil then
			return
		end
		-- Parte de onde o item está na tela, para não dar um pulo.
		local from = CFrame.new(position)
		for model, drop in drops do
			if model:GetAttribute("Item") == id and (drop.home.Position - position).Magnitude < 1 then
				from = model:GetPivot()
				break
			end
		end
		fly(id, from, TAKE_SECONDS, function(t)
			local body = bodyOf(userId) -- segue quem está correndo
			return if body then arc(from.Position, from.Rotation + body, t, TAKE_ARC_STUDS) else nil
		end)
	end
end

return Ground
