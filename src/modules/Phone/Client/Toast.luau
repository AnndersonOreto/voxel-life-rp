--!strict
-- As notificações do celular: um cartão no alto da tela, mesmo com o aparelho guardado. Uma por
-- vez; as outras esperam. Tocar nela abre o app.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage.Shared.Style)

local Toast = {}

local C = Style.Phone
local WIDTH = 360
local QUEUE = 6 -- quantas esperam; além disso, a mais velha sai
local WAITING_SECONDS = 2.5 -- com outra na fila, fica menos tempo
local MOVE = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
-- Duas notas com um som que já vem no Roblox.
local NOTE = "rbxasset://sounds/electronicpingshort.wav"
local NOTES = { { at = 0, speed = 1.5 }, { at = 0.12, speed = 2 } }
local VOLUME = 0.35

export type Card = { title: string, now: string, text: string, icon: string, colors: { Color3 }, open: (() -> ())? }

local players: { AudioPlayer } = {}

function Toast.load()
	for index, note in NOTES do
		if players[index] == nil then
			local player = Instance.new("AudioPlayer")
			player.Name = `Notificacao_{index}`
			player.Asset = NOTE
			player.Volume = VOLUME
			player.PlaybackSpeed = note.speed
			Audio.wire(player)
			player.Parent = SoundService
			players[index] = player
		end
	end
end

function Toast.sound()
	Toast.load()
	for index, note in NOTES do
		task.delay(note.at, function()
			players[index].TimePosition = 0
			players[index]:Play()
		end)
	end
end

-- seconds: quanto cada uma fica na tela.
function Toast.new(playerGui: Instance, seconds: () -> number): (card: Card, sound: boolean) -> ()
	local gui: ScreenGui = Kit.make("ScreenGui", {
		DisplayOrder = 28, -- em cima das janelas dos módulos, embaixo dos avisos da staff
		Name = "VoxelNotificacao",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	local waiting: { { card: Card, sound: boolean } } = {}
	local running = false

	local function show(card: Card, sound: boolean)
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local area = gui.AbsoluteSize
		local scale = if touch then math.min(0.92, (area.X - 16) / WIDTH) else math.clamp(area.Y / 779, 0.9, 1.6)
		-- No celular deitado o meio do alto é livre; no PC, abaixo da barra do Roblox.
		local top = if touch and area.X > area.Y then 8 else GuiService.TopbarInset.Max.Y + 8
		local box: TextButton = Kit.make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0),
			AutoButtonColor = false,
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0.04,
			Name = "Cartao",
			Position = UDim2.new(0.5, 0, 0, -140),
			Size = UDim2.fromOffset(WIDTH, 0),
			Text = "",
		}, gui)
		Kit.make("UIScale", { Scale = scale }, box)
		Style.corner(box, UDim.new(0, 22))
		Kit.make("UIStroke", { Color = C.shadow, Thickness = 1, Transparency = 0.88 }, box)
		Kit.make("UIPadding", {
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 12),
		}, box)
		Kit.tile(box, card.icon, card.colors, 40)
		Kit.text(box, card.title, 13.5, {
			Position = UDim2.fromOffset(52, 1),
			Size = UDim2.new(1, -110, 0, 18),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Kit.text(box, card.now, 11.5, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(52, 1),
			Size = UDim2.new(1, -52, 0, 18),
			TextColor3 = C.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		Kit.text(box, card.text, 13, {
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = Style.Font,
			Position = UDim2.fromOffset(52, 21),
			Size = UDim2.new(1, -52, 0, 19),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local done = false
		box.Activated:Connect(function()
			done = true
			if card.open then
				card.open()
			end
		end)
		TweenService:Create(box, MOVE, { Position = UDim2.new(0.5, 0, 0, top) }):Play()
		if sound then
			Toast.sound()
		end
		local since = os.clock()
		repeat
			task.wait(0.1)
			local limit = if #waiting > 0 then math.min(WAITING_SECONDS, seconds()) else seconds()
		until done or os.clock() - since >= limit
		TweenService:Create(box, MOVE, { Position = UDim2.new(0.5, 0, 0, -box.AbsoluteSize.Y - 80) }):Play()
		task.wait(MOVE.Time)
		box:Destroy()
	end

	return function(card: Card, sound: boolean)
		table.insert(waiting, { card = card, sound = sound })
		if #waiting > QUEUE then
			table.remove(waiting, 1)
		end
		if running then
			return
		end
		running = true
		task.spawn(function()
			while #waiting > 0 do
				local nextOne = table.remove(waiting, 1) :: any
				show(nextOne.card, nextOne.sound)
			end
			running = false
		end)
	end
end

return Toast
