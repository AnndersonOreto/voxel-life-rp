--!strict
-- Runtime do Eco no cliente: o banco e a carteira na HUD e a tela do caixa eletrônico e do atendente.
-- O servidor diz quanto há e confere cada pedido.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local App = require(script.App)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Treasury = require(script.Treasury)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Window = require(script.Window)

local Eco = {}

local LEAVE_STUDS = 5 -- andou isto desde que abriu: a tela fecha
local CHECK_SECONDS = 0.25

local state: Rules.Money? = nil
local place: Vector3? = nil -- onde o jogador estava ao abrir a tela
local refresh: () -> () = function() end
local refreshApp: () -> () = function() end
local open: (kind: string) -> () = function() end

function Eco.init(ctx: Types.Context)
	ctx.net:on("State", function(sent: any)
		state = sent
		refresh()
	end)
	ctx.net:on("Open", function(kind: string)
		open(kind)
	end)
end

function Eco.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local bankSlot, walletSlot = ctx.hud.slot("banco"), ctx.hud.slot("dinheiro")
	local window: any
	local keys = Keys.context("VoxelCaixa", { Enabled = false })

	local function money(amount: number): string
		return Text.money(ctx.language(), amount)
	end

	local function closeWindow()
		if window.isOpen() then
			place = nil
			window.close()
			keys.Enabled = false
			ctx.hud.cover(nil)
			ctx.interact.window(nil)
		end
	end

	window = Window.new({
		parent = me:WaitForChild("PlayerGui"),
		text = ctx.text,
		money = money,
		date = function(at: number): string
			local language = ctx.language()
			local format = if language == "en" then "MM/DD, h:mm A" else "DD/MM, HH:mm"
			return DateTime.fromUnixTimestamp(at):FormatLocalTime(format, "en-us")
		end,
		move = function(kind: string, amount: number)
			task.spawn(function()
				local ok, reply = pcall(function()
					return ctx.net:invoke("Move", kind, amount)
				end)
				local done = ok and type(reply) == "table"
				ctx.hud.sound(if done and reply.ok then "concluido" else "erro")
				if done then
					window.answer(reply.ok, reply.message)
				else
					window.answer(false, ctx.text("core.interact.error"))
				end
			end)
		end,
		onClose = closeWindow,
	})

	refresh = function()
		local now = state
		if now then
			bankSlot.set({ text = money(now.bank) })
			walletSlot.set({ text = money(now.wallet) })
			if window.isOpen() then
				window.render(now)
			end
			refreshApp()
		end
	end
	refreshApp = App.register(ctx, function(): Rules.Money?
		return state
	end)

	-- Onde o jogador está, ou nil se ele está morto ou sem personagem.
	local function standing(): Vector3?
		local character = me.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then root.Position else nil
	end

	open = function(kind: string)
		local now, here = state, standing()
		if now == nil or here == nil then
			return
		end
		ctx.hud.cover(closeWindow)
		ctx.interact.window(closeWindow)
		place = here
		keys.Enabled = true
		window.open(ctx.text(`eco.atm.title.{kind}`))
		window.render(now)
	end

	Keys.bind(keys, "FecharCaixa", { Enum.KeyCode.ButtonB }, closeWindow)
	Keys.mount(keys)
	ctx.languageChanged:Connect(refresh)
	refresh()
	Treasury.start({ text = ctx.text, money = money, languageChanged = ctx.languageChanged })

	-- Saiu de perto ou morreu: a tela fecha.
	while true do
		task.wait(CHECK_SECONDS)
		local at = place
		if at then
			local here = standing()
			if here == nil or (here - at).Magnitude > LEAVE_STUDS then
				closeWindow()
			end
		end
	end
end

return Eco
