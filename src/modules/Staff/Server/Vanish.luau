--!strict
-- Aparência do /vanish: deixa o personagem invisível (partes, decalques, efeitos) e esconde
-- o nome acima da cabeça. Guarda a transparência de cada peça para devolver depois.
-- Peças que chegam depois (acessórios carregando) também somem enquanto durar.

local Vanish = {}

-- Atributo no Player: os outros módulos (tags, chat, lista) olham para esconder a staff.
Vanish.ATTRIBUTE = "VoxelVanish"
local SAVED = "VoxelVanishSaved"

local watchers: { [Model]: RBXScriptConnection } = {}

local function hide(item: Instance)
	if item:IsA("BasePart") or item:IsA("Decal") or item:IsA("Texture") then
		local thing = item :: any
		if item:GetAttribute(SAVED) == nil then
			item:SetAttribute(SAVED, thing.Transparency)
		end
		thing.Transparency = 1
	elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
		local thing = item :: any
		if item:GetAttribute(SAVED) == nil then
			item:SetAttribute(SAVED, if thing.Enabled then 1 else 0)
		end
		thing.Enabled = false
	elseif item:IsA("BillboardGui") then
		if item:GetAttribute(SAVED) == nil then
			item:SetAttribute(SAVED, if item.Enabled then 1 else 0)
		end
		item.Enabled = false
	end
end

local function show(item: Instance)
	local saved = item:GetAttribute(SAVED)
	if saved == nil then
		return
	end
	item:SetAttribute(SAVED, nil)
	if item:IsA("BasePart") or item:IsA("Decal") or item:IsA("Texture") then
		(item :: any).Transparency = saved
	elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("BillboardGui") then
		(item :: any).Enabled = saved == 1
	end
end

-- Aplica ou tira a invisibilidade de um personagem.
function Vanish.apply(character: Model, on: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if watchers[character] then
		watchers[character]:Disconnect()
		watchers[character] = nil
	end
	for _, item in character:GetDescendants() do
		if on then
			hide(item)
		else
			show(item)
		end
	end
	if humanoid then
		humanoid.DisplayDistanceType = if on
			then Enum.HumanoidDisplayDistanceType.None
			else Enum.HumanoidDisplayDistanceType.Viewer
	end
	if on then
		watchers[character] = character.DescendantAdded:Connect(hide)
		character.Destroying:Once(function()
			local connection = watchers[character]
			if connection then
				connection:Disconnect()
				watchers[character] = nil
			end
		end)
	end
end

return Vanish
