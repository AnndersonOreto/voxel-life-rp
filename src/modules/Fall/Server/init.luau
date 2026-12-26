--!strict
-- Runtime da queda no servidor: acompanha a altura de cada personagem, tira a vida ao bater no
-- chão e marca até quando ele manca. O cliente não informa nada.
--
-- Não conta: água, escada de mão, teleporte, voo da staff e o personagem que acabou de nascer.
-- Quem está sentado (veículo) também não; ao levantar no ar, a queda conta dali.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rules = require(ReplicatedStorage.Modules.Fall.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Fall = {}

local HEAR_STUDS = 90 -- quem está mais longe não ouve
local WATER_ABOVE = 12 -- de onde procura a água, acima do corpo
local WATER_BELOW = 4

local context: Types.Context
local tracks: { [any]: Rules.Track } = setmetatable({}, { __mode = "k" }) :: any -- por personagem

-- Caiu numa água rasa, sem chegar a nadar?
local function inWater(root: any, studs: number): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local above = math.min(studs, WATER_ABOVE)
	local hit = workspace:Raycast(root.Position + Vector3.yAxis * above, -Vector3.yAxis * (above + WATER_BELOW), params)
	return hit ~= nil and hit.Material == Enum.Material.Water
end

-- O que os testes trocam.
Fall.services = {
	inWater = inWater,
	time = time,
	players = function(): { any }
		return Players:GetPlayers()
	end,
}

local SAFE_STATES = {
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Seated] = true,
}

local function positionOf(player: any): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root then root.Position else nil
end

-- A queda terminou: tira a vida e avisa quem está perto.
function Fall.land(player: any, humanoid: any, root: any, studs: number)
	local config = context.config
	local damage = if config.enabled then Rules.damage(studs, config.safeStuds, config.lethalStuds) else 0
	if damage <= 0 or Fall.services.inWater(root, studs) then
		return
	end
	local before = humanoid.Health
	humanoid:TakeDamage(damage)
	if humanoid.Health >= before then
		return -- protegido (acabou de nascer)
	end
	if damage >= config.limpDamage and humanoid.Health > 0 and config.limpSeconds > 0 then
		root:SetAttribute(Rules.LIMP_UNTIL, Fall.services.time() + config.limpSeconds)
	end
	for _, other in Fall.services.players() do
		local position = positionOf(other)
		if other == player or (position and (position - root.Position).Magnitude < HEAR_STUDS) then
			context.net:fire("Impact", other, player, damage)
		end
	end
end

function Fall.step(player: any, dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or humanoid.Health <= 0 then
		return
	end
	local track = tracks[character]
	if track == nil then
		track = Rules.newTrack()
		tracks[character] = track
	end
	local studs = Rules.track(track, {
		position = root.Position,
		velocity = root.AssemblyLinearVelocity,
		dt = dt,
		gravity = workspace.Gravity,
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		safe = humanoid.Sit or SAFE_STATES[humanoid:GetState()] == true,
		held = root.Anchored,
	})
	if studs then
		Fall.land(player, humanoid, root, studs)
	end
end

function Fall.init(ctx: Types.Context)
	context = ctx
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)
end

function Fall.start()
	RunService.PostSimulation:Connect(function(dt: number)
		for _, player in Players:GetPlayers() do
			local ok, problem = pcall(Fall.step, player, dt)
			if not ok then
				context.log:error("%s: %s", player.Name, tostring(problem))
			end
		end
	end)
end

return Fall
