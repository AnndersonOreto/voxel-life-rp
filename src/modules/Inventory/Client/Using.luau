--!strict
-- Quem está comendo ou bebendo leva o item à boca, com o som. O servidor diz quem (atributo
-- Shape.USING no personagem) e cada cliente anima os que estão perto dele. O braço é movido
-- com IKControl, por isso não depende de uma animação enviada ao Roblox.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Hands = require(ReplicatedStorage.Modules.Inventory.Hands)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)

local Using = {}

local FAR = 80 -- studs da câmera: mais longe que isto não anima
local BLEND_SECONDS = 0.18

type Active = {
	stop: () -> (),
}
local active: { [Model]: Active } = {}

local function begin(character: Model, way: Hands.Way): Active?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	local hand, arm = character:FindFirstChild("RightHand"), character:FindFirstChild("RightUpperArm")
	local camera = workspace.CurrentCamera
	if not (humanoid and head and head:IsA("BasePart") and hand and arm and camera) then
		return nil
	end
	if (camera.CFrame.Position - head.Position).Magnitude > FAR then
		return nil
	end
	local target = Instance.new("Attachment")
	target.Name = "AlvoDaMao"
	target.CFrame = way.hand
	target.Parent = head
	local ik = Instance.new("IKControl")
	ik.Name = "UsandoItem"
	ik.Type = Enum.IKControlType.Transform
	ik.EndEffector = hand
	ik.ChainRoot = arm
	ik.Target = target
	ik.Weight = 0
	ik.SmoothTime = 0
	ik.Parent = humanoid

	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{way.sound}`
	sound.Volume = way.volume
	sound.SoundGroup = Audio.group()
	sound.Looped = true
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 8, 45
	sound.Parent = target
	sound:Play()

	local started = os.clock()
	local ending: number? = nil
	local connection: RBXScriptConnection
	local function clean()
		connection:Disconnect()
		ik:Destroy()
		target:Destroy()
	end
	connection = RunService.PreAnimation:Connect(function()
		local now = os.clock()
		local elapsed = now - started
		if ending then
			local left = 1 - (now - ending) / BLEND_SECONDS
			if left <= 0 or character.Parent == nil then
				clean()
			else
				ik.Weight = math.min(ik.Weight, left)
			end
			return
		end
		ik.Weight = math.min(1, elapsed / BLEND_SECONDS)
		target.CFrame = way.move(elapsed) * way.hand
	end)
	return {
		stop = function()
			ending = os.clock()
		end,
	}
end

function Using.start()
	local function update(character: Model)
		local current = active[character]
		if current then
			current.stop()
			active[character] = nil
		end
		local how = character:GetAttribute(Shape.USING)
		local way = if type(how) == "string" then Hands.ways[how] else nil
		if way then
			active[character] = begin(character, way)
		end
	end
	local function follow(player: Player)
		local function spawned(character: Model)
			character:GetAttributeChangedSignal(Shape.USING):Connect(function()
				update(character)
			end)
			update(character)
		end
		player.CharacterAdded:Connect(spawned)
		player.CharacterRemoving:Connect(function(character)
			local current = active[character]
			if current then
				current.stop()
				active[character] = nil
			end
		end)
		if player.Character then
			spawned(player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in Players:GetPlayers() do
		follow(player)
	end
end

return Using
