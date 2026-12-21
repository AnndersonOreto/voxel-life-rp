--!strict
-- Runtime do Staff no cliente: o aviso grande do /announce, as linhas de chat (broadcast e
-- chat da staff), a câmera do /spectate e uma etiqueta para a staff em vanish ou voando.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Staff = {}

local VANISH_ATTRIBUTE = "VoxelVanish"

local function systemMessage(text: string)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
	if channel and channel:IsA("TextChannel") then
		channel:DisplaySystemMessage(text)
	end
end

local function label(parent: Instance, name: string, color: Color3): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundColor3 = color
	item.BackgroundTransparency = 0.15
	item.TextColor3 = Color3.new(1, 1, 1)
	item.FontFace = Style.Font
	item.TextWrapped = true
	item.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = item
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = item
	item.Parent = parent
	return item
end

local gui: ScreenGui
local banner: TextLabel
local status: TextLabel
local bannerToken = 0
-- Quem está sendo assistido (UserId) e a conexão que segue o personagem novo dele.
local spectated = 0
local spectateConnection: RBXScriptConnection? = nil

local function showBanner(ctx: Types.Context, text: string, by: string)
	bannerToken += 1
	local token = bannerToken
	banner.Text = ctx.text("staff.announce.banner", { text = text, by = by })
	banner.Visible = true
	task.delay(ctx.config.announceSeconds, function()
		if bannerToken == token then
			banner.Visible = false
		end
	end)
end

local function setCamera(subject: Instance?)
	local camera = workspace.CurrentCamera
	if camera and subject then
		camera.CameraSubject = subject
	end
end

local function spectate(userId: number)
	if spectateConnection then
		spectateConnection:Disconnect()
		spectateConnection = nil
	end
	spectated = userId
	local me = Players.LocalPlayer
	if userId == 0 then
		setCamera(me.Character and me.Character:FindFirstChildOfClass("Humanoid"))
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	if target == nil then
		spectate(0)
		return
	end
	local function follow(character: Model?)
		if character and spectated == userId then
			setCamera(character:WaitForChild("Humanoid", 10))
		end
	end
	follow(target.Character)
	spectateConnection = target.CharacterAdded:Connect(follow)
end

function Staff.init(ctx: Types.Context)
	ctx.net:on("Announce", function(text: string, by: string)
		showBanner(ctx, text, by)
		systemMessage(ctx.text("staff.announce.line", { text = text, by = by }))
	end)
	ctx.net:on("Chat", function(text: string)
		systemMessage(text)
	end)
	ctx.net:on("Spectate", function(userId: number)
		spectate(userId)
	end)
end

function Staff.start(ctx: Types.Context)
	local player = Players.LocalPlayer
	gui = Instance.new("ScreenGui")
	gui.Name = "VoxelStaff"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	gui.DisplayOrder = 40

	banner = label(gui, "Announce", Style.Colors.announce)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 48)
	banner.Size = UDim2.new(0.6, 0, 0, 64)
	banner.TextSize = 20
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(640, 120)
	limit.Parent = banner

	status = label(gui, "Status", Style.Colors.header)
	status.AnchorPoint = Vector2.new(1, 0)
	status.Position = UDim2.new(1, -8, 0, 4)
	status.Size = UDim2.fromOffset(260, 28)
	status.TextSize = 14
	gui.Parent = player:WaitForChild("PlayerGui")

	local rootConnection: RBXScriptConnection? = nil
	local function update()
		local parts = {}
		if player:GetAttribute(VANISH_ATTRIBUTE) == true then
			table.insert(parts, ctx.text("staff.hud.vanish"))
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:GetAttribute("StaffFly") == true then
			table.insert(parts, ctx.text("staff.hud.fly"))
		end
		if root and root:GetAttribute("StaffFrozen") == true then
			table.insert(parts, ctx.text("staff.hud.frozen"))
		end
		status.Text = table.concat(parts, " · ")
		status.Visible = #parts > 0
	end
	local function watchCharacter(character: Model)
		if rootConnection then
			rootConnection:Disconnect()
			rootConnection = nil
		end
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root then
			rootConnection = root.AttributeChanged:Connect(update)
		end
		update()
		-- Quem estava assistindo alguém e morreu continua assistindo.
		if spectated ~= 0 then
			spectate(spectated)
		end
	end
	player:GetAttributeChangedSignal(VANISH_ATTRIBUTE):Connect(update)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
	ctx.languageChanged:Connect(update)
	update()
end

return Staff
