--!strict
-- Os botões do jogo na barra do topo, ao lado dos do Roblox (o Painel da staff, a lista de
-- jogadores no toque). Ficam em fila, e quem desenha perto do topo pergunta quanto eles ocupam.
--
--   local button = Topbar.button("Lista", 1) -- um TextButton escondido; o texto ou ícone é seu
--   button.Visible = true
--   Topbar.width()  -- pixels ocupados (0 sem nenhum botão)
--   Topbar.changed  -- dispara quando a largura muda

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)

local Topbar = {}

Topbar.COLOR = Style.Colors.header
Topbar.changed = Signal.new()

local EDGE = 4
local gui: ScreenGui? = nil
local strip: Frame? = nil
local resting = false

local function holder(): Frame
	if strip then
		return strip
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "VoxelTopo"
	screen.DisplayOrder = 27 -- embaixo da notificação do celular
	screen.Enabled = not resting
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	local frame = Instance.new("Frame")
	frame.Name = "Botoes"
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.fromOffset(EDGE, 4)
	frame.Size = UDim2.new(0, 0, 1, -8)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	frame.Parent = screen
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		Topbar.changed:Fire()
	end)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui, strip = screen, frame
	return frame
end

-- order: da esquerda para a direita.
function Topbar.button(name: string, order: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoLocalize = false
	button.AutomaticSize = Enum.AutomaticSize.X
	button.BackgroundColor3 = Topbar.COLOR
	button.BackgroundTransparency = 0.2
	button.FontFace = Style.FontBold
	button.LayoutOrder = order
	button.Size = UDim2.fromScale(0, 1)
	button.Text = ""
	button.TextColor3 = Style.Colors.text
	button.TextSize = 14
	button.Visible = false
	Style.corner(button, UDim.new(1, 0))
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	padding.Parent = button
	button.Parent = holder()
	return button
end

function Topbar.width(): number
	return if strip and not resting then strip.AbsoluteSize.X else 0
end

-- Outra tela (mover pontos) usa o topo: os botões somem enquanto isso.
function Topbar.rest(on: boolean)
	resting = on
	if gui then
		gui.Enabled = not on
	end
	Topbar.changed:Fire()
end

function Topbar.resting(): boolean
	return resting
end

return Topbar
