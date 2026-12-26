--!strict
-- Os itens no chão, no cliente: os que estão perto giram e balançam, e mostram o nome.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)
local Style = require(ReplicatedStorage.Shared.Style)

local Ground = {}

local MOVE_STUDS = 70
local NAME_STUDS = 16

type Drop = { model: Model, home: CFrame, label: TextLabel?, phase: number }

-- caption(id, quantidade): o texto em cima do item.
function Ground.start(caption: (id: string, amount: number) -> string)
	local drops: { [Model]: Drop } = {}

	local function write(drop: Drop)
		if drop.label then
			drop.label.Text =
				caption(drop.model:GetAttribute("Item") :: any, (drop.model:GetAttribute("Quantidade") :: any) or 1)
		end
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
		local drop: Drop = { model = model, home = model:GetPivot(), label = label, phase = math.random() * 6 }
		drops[model] = drop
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
		local camera = workspace.CurrentCamera
		if camera == nil or next(drops) == nil then
			return
		end
		local eye, clock = camera.CFrame.Position, os.clock()
		for model, drop in drops do
			if (drop.home.Position - eye).Magnitude < MOVE_STUDS then
				local lift = math.sin(clock * 2 + drop.phase) * 0.15
				model:PivotTo(drop.home * CFrame.new(0, lift, 0) * CFrame.Angles(0, clock + drop.phase, 0))
			end
		end
	end)
end

return Ground
