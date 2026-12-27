--!strict
-- Runtime do Phone no cliente: o que aparece na tela do aparelho (a carcaça e a tecla X são da HUD),
-- as notificações e as configurações do jogador. Os apps vêm do Core.Phone, onde cada módulo
-- registra o seu.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Apps = require(script.Apps)
local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Core = require(ReplicatedStorage.Shared.Core.Phone)
local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Hand = require(script.Hand)
local Home = require(script.Home)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Kit = require(script.Kit)
local Rules = require(ReplicatedStorage.Modules.Phone.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Tap = require(script.Tap)
local Toast = require(script.Toast)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Wallpaper = require(script.Wallpaper)

local Phone = {}

local C = Style.Phone
local WHITE = Color3.new(1, 1, 1)
local ENTER = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CLOSE_SECONDS = 0.3 -- depois que o aparelho desceu, a tela é apagada
local CLOCK_SECONDS = 0.5

local settings: any = table.clone(Rules.DEFAULTS)

function Phone.init(ctx: Types.Context)
	ctx.net:on("State", function(sent: any)
		for name in Rules.DEFAULTS :: any do
			if sent[name] ~= nil then
				settings[name] = sent[name]
			end
		end
		Audio.set(settings.sound / 100)
		ctx.phone.refresh("ajustes")
	end)
	if ctx.place ~= "lobby" then
		Apps.register(ctx, function()
			return settings
		end, function(name: string, value: any, save: boolean)
			settings[name] = value
			if name == "sound" then
				Audio.set(value / 100)
			end
			if save then
				ctx.net:fire("Set", name, value)
			end
		end)
	end
end

function Phone.start(ctx: Types.Context)
	if ctx.place == "lobby" then
		return -- lá só valem o idioma e o volume
	end
	local me = Players.LocalPlayer
	local slot = ctx.hud.slot("celular")
	local canvas: CanvasGroup = slot.content

	-- O que fica por cima de qualquer app: relógio, sinal, a câmera e a barrinha de baixo.
	local over = Kit.box({ Name = "Barra", Size = UDim2.fromScale(1, 1), ZIndex = 10 }, canvas)
	local clock = Kit.text(over, "", 13, {
		Position = UDim2.fromOffset(26, 0),
		Size = UDim2.fromOffset(60, Kit.STATUS),
	})
	local function corner(name: string, x: number, size: number): Icons.Icon
		return Icons.draw(
			Kit.box({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, x, 0, Kit.STATUS / 2),
				Size = UDim2.fromOffset(size, size),
			}, over),
			name,
			C.ink
		)
	end
	local signal = corner("sinal", -52, 14)
	local battery = Kit.box({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -28, 0, Kit.STATUS / 2 + 1),
		Size = UDim2.fromOffset(17, 9),
	}, over)
	Style.corner(battery, UDim.new(0, 3))
	local shell: UIStroke = Kit.make("UIStroke", { Thickness = 1.5 }, battery)
	local charge = Kit.box({
		BackgroundTransparency = 0,
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -5, 1, -4),
	}, battery)
	local island = Kit.box({
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.island,
		BackgroundTransparency = 0,
		Position = UDim2.new(0.5, 0, 0, 11),
		Size = UDim2.fromOffset(74, 20),
	}, over)
	Style.corner(island, UDim.new(1, 0))
	local homeButton: TextButton = Kit.make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Modal = true, -- em primeira pessoa, solta o mouse
		Name = "Inicio",
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(150, 20),
		Text = "",
	}, over)
	local pill = Kit.box({
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 0,
		Position = UDim2.new(0.5, 0, 1, -7),
		Size = UDim2.fromOffset(92, 4),
	}, homeButton)
	Style.corner(pill, UDim.new(1, 0))

	local function tint(top: Color3, bottom: Color3)
		clock.TextColor3 = top
		signal.color(top)
		shell.Color = top
		charge.BackgroundColor3 = top
		pill.BackgroundColor3 = bottom
	end

	local current: string? = nil -- o app aberto; nil é a tela inicial
	local page: any = nil
	local home: Home.Home? = nil
	local height = 0
	local show: (id: string?, enter: boolean) -> ()

	local function wipe()
		if page then
			page.close()
			page = nil
		end
		if home then
			home.root:Destroy()
			home = nil
		end
	end

	local function hour(): number
		return if Core.clock then Core.clock() else Lighting.ClockTime
	end
	local function tick()
		local now = hour()
		local time = string.format("%02d:%02d", now // 1, (now % 1) * 60 // 1)
		clock.Text = time
		if home then
			home.clock(time, Rules.date(DateTime.now(), ctx.language()), Wallpaper.period(now))
		end
	end

	show = function(id: string?, enter: boolean)
		local scale = canvas.AbsoluteSize.X / Kit.WIDTH
		if scale <= 0 then
			return
		end
		height = canvas.AbsoluteSize.Y / scale
		local last: any = nil
		if page and current == id then
			last = { at = page.scrolled(), step = page.step, home = page.homeAt }
		end
		wipe()
		local app = Core.find(id)
		current = if app then id else nil
		local root: GuiObject
		if app == nil then
			local built = Home.build(canvas, height, ctx.text, function(chosen: string)
				show(chosen, true)
			end)
			home = built
			root = built.root
			tint(WHITE, WHITE)
		else
			local own: any = Kit.page(canvas, app.id, function()
				if current == app.id then
					show(app.id, false)
				end
			end, last)
			page = own
			own.entered = enter -- veio de fora do app, e não de um redesenho
			own.height = height
			root = own.root
			tint(C.ink, C.ink)
			local groups = Core.groups(app.id)
			local used: { [string]: boolean } = {}
			-- Os pedaços de um grupo, dentro de uma peça que o app já fez.
			own.fill = function(name: string, parent: any)
				used[name] = true
				for _, group in groups do
					if group[1].group == name then
						for _, section in group do
							section.draw(own, parent)
						end
					end
				end
			end
			own.hero = (function(hero: any)
				return function(...: any)
					tint(WHITE, C.ink)
					hero(...)
				end
			end)(own.hero)
			local ok, problem = pcall(function()
				if app.draw then
					app.draw(own)
				end
				for _, group in groups do
					local name = group[1].group
					if not used[name] then
						own.fill(name, own.card())
					end
				end
			end)
			if not ok then
				ctx.log:error("o app %s não abriu: %s", app.id, tostring(problem))
			end
		end
		tick()
		if enter then
			root.Position = UDim2.fromScale(0, 0.08)
			TweenService:Create(root, ENTER, { Position = UDim2.new() }):Play()
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = if home then home.first else root:FindFirstChildWhichIsA("GuiButton", true)
		end
	end

	-- A barrinha (e o B do controle): do app para a tela inicial, e dela para o bolso.
	local function back()
		if current then
			show(nil, true)
		else
			slot.close()
		end
	end
	Kit.press(homeButton, back)
	local keys = Keys.context("VoxelCelular", { Enabled = false })
	Keys.bind(keys, "Voltar", { Enum.KeyCode.ButtonB }, function()
		if page and page.up then
			page.up()
		else
			back()
		end
	end)
	Keys.mount(keys)

	local token = 0
	slot.toggled:Connect(function(open: boolean)
		token += 1
		local mine = token
		keys.Enabled = open
		Core.setOpen(open)
		if open then
			show(current, current ~= nil)
			while token == mine do
				task.wait(CLOCK_SECONDS)
				if token == mine then
					tick()
				end
			end
		else
			current = nil -- ao voltar, a tela inicial
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = nil
			end
			task.wait(CLOSE_SECONDS)
			if token == mine then
				wipe()
			end
		end
	end)

	Core.changed:Connect(function(id: string?)
		if Core.isOpen and (id == nil or id == current) then
			show(current, false)
		end
	end)
	Core.badged:Connect(function()
		if home then
			home.badges()
		end
	end)
	-- Um módulo pediu para abrir num app, ou para guardar o aparelho.
	local function openAt(id: string)
		if slot.isOpen() then
			show(id, true)
		else
			current = id
			slot.open()
		end
	end
	Core.asked:Connect(function(id: string?)
		if id then
			openAt(id)
		else
			slot.close()
		end
	end)
	ctx.languageChanged:Connect(function()
		if Core.isOpen then
			show(current, false)
		end
	end)
	-- Girou o aparelho: a tela tem outra altura.
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local wide = canvas.AbsoluteSize.X
		if Core.isOpen and wide > 0 and math.abs(canvas.AbsoluteSize.Y / wide * Kit.WIDTH - height) > 2 then
			show(current, false)
		end
	end)

	-- Machucou-se: o celular vai para o bolso.
	local function follow(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 15)
		if humanoid == nil or not humanoid:IsA("Humanoid") then
			return
		end
		local last = humanoid.Health
		humanoid.HealthChanged:Connect(function(now: number)
			if now < last - 0.5 then
				slot.close()
			end
			last = now
		end)
	end
	me.CharacterAdded:Connect(follow)
	if me.Character then
		task.spawn(follow, me.Character)
	end

	-- Notificações.
	local toast = Toast.new(me:WaitForChild("PlayerGui"), function(): number
		return ctx.config.noticeSeconds
	end)
	Core.noticed:Connect(function(notice: Core.Notice)
		if not settings.notify then
			return
		end
		local app = Core.find(notice.app) or Core.ofModule(notice.module)
		toast({
			title = if app then ctx.text(app.name) else GameInfo.name,
			now = ctx.text("phone.notice.now"),
			text = notice.text,
			icon = if app then app.icon else "sino",
			colors = if app then app.colors else C.system,
			open = if app
				then function()
					openAt(app.id)
					if notice.run then
						notice.run()
					end
				end
				else nil,
		}, settings.notifySound)
	end)
	task.spawn(Toast.load)
	task.spawn(Tap.load)
	Hand.start(ctx)

	slot.set({})
end

return Phone
