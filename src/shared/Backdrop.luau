--!strict
-- O fundo das janelas de tela cheia (inventário, caixa eletrônico): o jogo escurece e desfoca.
-- Fica embaixo da HUD, para os avisos continuarem legíveis.
--
--   local backdrop = Backdrop.new(playerGui, "VoxelInventarioFundo")
--   backdrop.show()
--   backdrop.hide()

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Backdrop = {}

local COLOR = Color3.fromRGB(13, 22, 31)
local CLEAR = 0.2
local BLUR = 16
local FADE = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Backdrop.new(parent: Instance, name: string)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = 4
	gui.Enabled = false
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	local frame = Instance.new("Frame")
	frame.Name = "Fundo"
	frame.Active = true -- o clique não passa para o jogo
	frame.BackgroundColor3 = COLOR
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = gui
	gui.Parent = parent
	local blur = Instance.new("BlurEffect")
	blur.Name = name
	blur.Enabled = false
	blur.Parent = Lighting

	local self = {}

	function self.show()
		gui.Enabled, blur.Enabled = true, true
		frame.BackgroundTransparency, blur.Size = 1, 0
		TweenService:Create(frame, FADE, { BackgroundTransparency = CLEAR }):Play()
		TweenService:Create(blur, FADE, { Size = BLUR }):Play()
	end

	function self.hide()
		gui.Enabled, blur.Enabled = false, false
	end

	return self
end

return Backdrop
