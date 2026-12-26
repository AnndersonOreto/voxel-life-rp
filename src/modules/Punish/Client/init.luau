--!strict
-- Runtime do Punish no cliente: mostra no chat os avisos de punição e, para quem está na
-- prisão federal, o tempo que falta no topo da tela.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Punish = {}

local JAIL_ATTRIBUTE = "VoxelJailLeft"

local function systemMessage(text: string)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
	if channel and channel:IsA("TextChannel") then
		channel:DisplaySystemMessage(text)
	end
end

function Punish.init(ctx: Types.Context)
	ctx.net:on("Message", function(text: string)
		systemMessage(text)
	end)
end

function Punish.start(ctx: Types.Context)
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "VoxelJail"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	gui.DisplayOrder = 30
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Name = "Timer"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromScale(0.5, 0)
	label.Size = UDim2.fromOffset(320, 36)
	label.BackgroundColor3 = Style.Colors.alert
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.new(1, 1, 1)
	label.FontFace = Style.FontBold
	label.TextSize = 16
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	label.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local function update()
		local left = player:GetAttribute(JAIL_ATTRIBUTE)
		local jailed = type(left) == "number" and left > 0
		gui.Enabled = jailed
		if jailed then
			label.Text = ctx.text("punish.jail.hud", { left = ArgTypes.formatDuration(left :: number) })
		end
	end
	player:GetAttributeChangedSignal(JAIL_ATTRIBUTE):Connect(update)
	ctx.languageChanged:Connect(update)
	update()
end

return Punish
