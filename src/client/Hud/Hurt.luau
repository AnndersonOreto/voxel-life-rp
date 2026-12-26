--!strict
-- A borda da tela fica vermelha por um instante quando o jogador se machuca (queda, tiro).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage.Shared.Style)

local Hurt = {}

local REACH = 0.18 -- quanto da tela cada borda pega
local HOLD_SECONDS = 0.12
local FADE_SECONDS = 0.9

local group: CanvasGroup? = nil
local fading: Tween? = nil

function Hurt.build(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "VoxelMachucado"
	gui.DisplayOrder = 3 -- embaixo da HUD
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	local canvas = Instance.new("CanvasGroup")
	canvas.BackgroundTransparency = 1
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.GroupTransparency = 1
	canvas.Visible = false
	canvas.Parent = gui
	for _, side in
		{
			{ rotation = 0, size = UDim2.fromScale(REACH, 1), position = UDim2.new() },
			{ rotation = 180, size = UDim2.fromScale(REACH, 1), position = UDim2.fromScale(1 - REACH, 0) },
			{ rotation = 90, size = UDim2.fromScale(1, REACH), position = UDim2.new() },
			{ rotation = 270, size = UDim2.fromScale(1, REACH), position = UDim2.fromScale(0, 1 - REACH) },
		}
	do
		local edge = Instance.new("Frame")
		edge.BorderSizePixel = 0
		edge.BackgroundColor3 = Style.Colors.critico
		edge.Size = side.size
		edge.Position = side.position
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side.rotation
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.4, 0.82),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = edge
		edge.Parent = canvas
	end
	gui.Parent = parent
	group = canvas
end

-- strength: 0 (quase nada) a 1 (forte).
function Hurt.show(strength: number)
	local canvas = group
	if canvas == nil then
		return
	end
	if fading then
		fading:Cancel()
	end
	canvas.Visible = true
	canvas.GroupTransparency = 0.6 - 0.6 * math.clamp(strength, 0, 1)
	local tween = TweenService:Create(
		canvas,
		TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, HOLD_SECONDS),
		{ GroupTransparency = 1 }
	)
	fading = tween
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			canvas.Visible = false
		end
	end)
	tween:Play()
end

return Hurt
