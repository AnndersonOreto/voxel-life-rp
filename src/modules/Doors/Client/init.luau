--!strict
-- Runtime do Doors no cliente: gira as folhas, toca o som e oferece a porta mais perto ao
-- botão de interação. Só mostra e pede; quem abre é o servidor.
--
-- O servidor deixa as peças paradas na posição fechada e troca o atributo EstaAberta. Cada
-- peça que chega (streaming) entra com a posição fechada: dela sai o lugar na folha.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Modules.Doors.Layout)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Sounds = require(script.Sounds)

local Doors = {}

local CELL = 32
local ANIMATE_DISTANCE = 220 -- mais longe que isto, a folha pula direto para a posição
local HEIGHT = 6

type Leaf = {
	model: Model,
	hinge: CFrame,
	side: number,
	degrees: number,
	axis: string?,
	speed: number,
	alpha: number, -- 0 fechada, 1 aberta
	target: number,
	offsets: { [BasePart]: CFrame },
}

function Doors.start(ctx: Types.Context)
	local leaves: { [Model]: Leaf } = {}
	local moving: { [Leaf]: boolean } = {}
	local grid = Layout.grid(CELL)

	local function apply(leaf: Leaf)
		local frame = Layout.pose(leaf.hinge, leaf.side, leaf.degrees, leaf.axis, Layout.ease(leaf.alpha))
		local parts, frames = {}, {}
		for part, offset in leaf.offsets do
			table.insert(parts, part)
			table.insert(frames, frame * offset)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local function eye(): Vector3
		local camera = workspace.CurrentCamera
		return if camera then camera.CFrame.Position else Vector3.zero
	end

	local function add(model: Instance)
		if not model:IsA("Model") or leaves[model] or not model:IsDescendantOf(workspace) then
			return
		end
		-- sem PortaId, o servidor ainda não cuida dela
		local hinge = model:GetAttribute(Layout.HINGE)
		local center = model:GetAttribute(Layout.CENTER)
		if model:GetAttribute(Layout.ID) == nil or typeof(hinge) ~= "CFrame" or typeof(center) ~= "Vector3" then
			return
		end
		local open = model:GetAttribute(Layout.OPEN) == true
		local kind = Layout.kindOf(model)
		local leaf: Leaf = {
			model = model,
			hinge = hinge,
			side = tonumber(model:GetAttribute(Layout.SIDE)) or 1,
			degrees = tonumber(model:GetAttribute(Layout.DEGREES)) or 0,
			axis = model:GetAttribute(Layout.AXIS) :: string?,
			speed = 1 / (Layout.SWING[kind] or 0.5),
			alpha = if open then 1 else 0,
			target = if open then 1 else 0,
			offsets = {},
		}
		leaves[model] = leaf
		Layout.insert(grid, model, center)

		local function addPart(part: Instance)
			if part:IsA("BasePart") and leaf.offsets[part] == nil then
				leaf.offsets[part] = leaf.hinge:ToObjectSpace(part.CFrame)
				if leaf.alpha > 0 then
					moving[leaf] = true
				end
			end
		end
		for _, part in model:GetDescendants() do
			addPart(part)
		end
		model.DescendantAdded:Connect(addPart)
		model.DescendantRemoving:Connect(function(part)
			leaf.offsets[part :: BasePart] = nil
		end)
		model:GetAttributeChangedSignal(Layout.OPEN):Connect(function()
			if leaves[model] ~= leaf then
				return
			end
			local now = model:GetAttribute(Layout.OPEN) == true
			leaf.target = if now then 1 else 0
			moving[leaf] = true
			-- a porta de duas folhas toca uma vez só
			local where = model:GetAttribute(Layout.CENTER)
			if typeof(where) == "Vector3" and (where - eye()).Magnitude < Sounds.RANGE then
				Sounds.play(Layout.kindOf(model), if now then "open" else "close", where, model:GetAttribute(Layout.ID))
			end
		end)
	end

	local function remove(model: Instance)
		local leaf = leaves[model :: Model]
		if leaf then
			leaves[model :: Model] = nil
			moving[leaf] = nil
			local center = model:GetAttribute(Layout.CENTER)
			if typeof(center) == "Vector3" then
				Layout.remove(grid, model, center)
			end
		end
	end

	local function consider(model: Instance)
		if model:GetAttribute(Layout.ID) then
			add(model)
		else
			local connection: RBXScriptConnection
			connection = model:GetAttributeChangedSignal(Layout.ID):Connect(function()
				connection:Disconnect()
				-- os outros atributos chegam no mesmo pacote
				task.defer(add, model)
			end)
		end
	end
	CollectionService:GetInstanceAddedSignal(Layout.TAG):Connect(consider)
	CollectionService:GetInstanceRemovedSignal(Layout.TAG):Connect(remove)
	for _, model in CollectionService:GetTagged(Layout.TAG) do
		consider(model)
	end

	RunService.PreRender:Connect(function(delta: number)
		if next(moving) == nil then
			return
		end
		local from = eye()
		for leaf in table.clone(moving) do
			local step = delta * leaf.speed
			if (leaf.hinge.Position - from).Magnitude > ANIMATE_DISTANCE then
				step = 1
			end
			if leaf.target > leaf.alpha then
				leaf.alpha = math.min(leaf.target, leaf.alpha + step)
			else
				leaf.alpha = math.max(leaf.target, leaf.alpha - step)
			end
			apply(leaf)
			if leaf.alpha == leaf.target then
				moving[leaf] = nil
			end
		end
	end)

	-- O botão: a porta mais perto que não abre sozinha.
	local interact = ctx.interact
	if interact == nil then
		return
	end
	interact.source(function(position: Vector3, humanoid: Humanoid): any
		if humanoid.SeatPart then
			return nil
		end
		local best: Model?, bestAt, bestDistance = nil, Vector3.zero, ctx.config.reach
		Layout.near(grid, position, function(model: Model, center: Vector3)
			if math.abs(center.Y - position.Y) > HEIGHT or Layout.kindOf(model) == "cancela" then
				return
			end
			if model:GetAttribute(Layout.AUTO) and not model:GetAttribute(Layout.LOCKED) then
				return
			end
			local distance = (center - position).Magnitude
			if distance < bestDistance then
				best, bestAt, bestDistance = model, center, distance
			end
		end)
		local model = best
		if model == nil then
			return nil
		end
		local open = model:GetAttribute(Layout.OPEN) == true
		local label = ctx.text(if open then "doors.prompt.close" else "doors.prompt.open")
		if not open and model:GetAttribute(Layout.LOCKED) then
			label = `🔒 {label}`
		end
		return {
			key = model,
			position = bestAt,
			distance = bestDistance,
			text = label,
			use = function()
				local ok, reply = pcall(function()
					return ctx.net:invoke("Use", model)
				end)
				if ok and type(reply) == "table" and reply.notice then
					Sounds.play(Layout.kindOf(model), "locked", bestAt, nil)
					interact.notice(reply.notice)
				end
			end,
		}
	end)
end

return Doors
