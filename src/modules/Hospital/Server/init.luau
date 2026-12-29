--!strict
-- Runtime do Hospital no servidor: o caminho de quem morre (caído, maca, acordado), a conta, os planos
-- de saúde e os comandos deles.
--
-- Para os outros módulos:
--   Hospital.phase(player)   -- "" (bem), "down" (caído na rua) ou "bed" (desmaiado na maca)
--   Hospital.rescue(player)  -- reanima quem está caído, no lugar, sem conta nem perda (o Médico)
--   Hospital.wake(player)    -- acorda agora quem está na maca
--   Hospital.extend(player, segundos) -- mais (ou menos) tempo na maca

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Hospital.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hospital = {}

local STEP_SECONDS = 0.2
local SPARE_SECONDS = 15 -- se algo falhar aqui, o Roblox ainda faz o personagem nascer
local DESK_STUDS = 16 -- até onde o balcão atende
local BEDS = { "maca", "leito" } -- os leitos só quando não há maca livre

local context: Types.Context
local eco: any
local inventory: any
local cash: any
local vip: any
local jobs: any
local punish: any
local beds: { [any]: string } = {} -- jogador -> id do ponto
local jailed: { [any]: number } = {} -- preso que morreu -> quando ele nasce de novo, na cela

-- O que mexe no Roblox de verdade (os testes trocam).
Hospital.services = {
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	players = function(): { any }
		return Players:GetPlayers()
	end,
	find = function(userId: number): any
		return Players:GetPlayerByUserId(userId)
	end,
	position = function(player: any): Vector3?
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		return if root and humanoid.Health > 0 then root.Position else nil
	end,
	-- Personagem novo. at: onde ele aparece (nil: o nascimento normal).
	respawn = function(player: any, at: CFrame?)
		task.spawn(function()
			local ok, problem = pcall(player.LoadCharacterAsync, player)
			if not ok then
				context.log:warn("%s não nasceu de novo: %s", player.Name, tostring(problem))
			elseif at and player.Character then
				context.guard.allowTeleport(player)
				player.Character:PivotTo(at)
			end
		end)
	end,
	-- Deita (preso na maca) ou põe em pé. false: ainda sem personagem.
	put = function(player: any, at: CFrame, lying: boolean): boolean
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid == nil or root == nil or humanoid.Health <= 0 then
			return false
		end
		task.spawn(pcall, player.RequestStreamAroundAsync, player, at.Position, 5)
		context.guard.allowTeleport(player)
		humanoid.Sit = false
		humanoid:UnequipTools()
		humanoid.PlatformStand = lying -- deitado: sem a animação de cair ou de andar
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = lying
		root.CFrame = at
		return true
	end,
	floor = function(position: Vector3): number
		local ignore: { Instance } = {}
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.RespectCanCollide = true
		local hit = workspace:Raycast(position, Vector3.new(0, -12, 0), params)
		return if hit then hit.Position.Y else position.Y - 3.6
	end,
}

local function money(player: any, amount: number): string
	return Text.money(context.language(player), amount)
end

local function planName(id: string, reader: any): string
	return context.text(`hospital.plan.{id}`, nil, reader)
end

-- Estado ------------------------------------------------------------------------------------

-- O lugar de quem está na maca, ou nil.
local function bedOf(player: any): any
	local id = beds[player]
	if id then
		for _, kind in BEDS do
			for _, marker in context.markers.get(kind) do
				if marker.id == id then
					return marker
				end
			end
		end
	end
	return nil
end

local function send(player: any, section: Rules.Section)
	local bed = if section.phase == "bed" then bedOf(player) else nil
	context.net:fire("State", player, {
		phase = section.phase,
		till = section.till,
		report = section.report,
		bed = if bed then Rules.lying(bed.part.CFrame) else nil,
		plan = section.plan,
		uses = section.uses,
	})
end

function Hospital.phase(player: any): string
	local section = context.data.player(player)
	return if section then section.phase else ""
end

local function setPlan(player: any, section: Rules.Section, id: string, uses: number)
	section.plan, section.uses = if uses > 0 then id else "", uses
	send(player, section)
end

-- Da rua para a maca ------------------------------------------------------------------------

-- A maca livre mais perto do começo da lista; com tudo ocupado, a que tem menos gente.
local function chooseBed(player: any): any
	local used: { [string]: number } = {}
	for other, id in beds do
		if other ~= player then
			used[id] = (used[id] or 0) + 1
		end
	end
	local best, least = nil :: any, math.huge
	for _, kind in BEDS do
		for _, marker in context.markers.get(kind) do
			local count = used[marker.id] or 0
			if count < least then
				best, least = marker, count
			end
		end
	end
	return best
end

-- Deita numa maca. Sem nenhuma no mapa, o jogador espera deitado onde nasceu.
local function lie(player: any, section: Rules.Section)
	local bed = bedOf(player) or chooseBed(player)
	if bed then
		beds[player] = bed.id
		Hospital.services.put(player, Rules.lying(bed.part.CFrame), true)
	end
	send(player, section)
end

-- O tempo acabou sem ninguém reanimar: as perdas, o plano ou a conta, e quanto tempo de maca.
local function admit(player: any, section: Rules.Section)
	local config: any = context.config
	local at = section.at
	local position = if #at == 3 then Vector3.new(at[1], at[2], at[3]) else nil
	section.phase = "bed" -- antes das perdas: cair duas vezes não cobra duas vezes
	local lost = eco.died(player, true)
	inventory.died(player, position)

	local cuts: { Rules.Cut } = {}
	local report: Rules.Report = { total = config.bedSeconds, cuts = cuts, seconds = 0, bill = 0, lost = lost }
	local plan = Rules.plan(section.plan)
	if plan and section.uses > 0 then
		table.insert(cuts, { id = plan.id, seconds = config[`{plan.id}Seconds`] })
		section.uses -= 1
		report.uses, report.most = section.uses, math.max(config[`{plan.id}Uses`], section.uses + 1)
		if section.uses == 0 then
			section.plan = ""
		end
	else
		local account = eco.get(player)
		if account then
			local bank, wallet = Rules.bill(config.bill, account.bank, account.wallet)
			if bank > 0 and eco.take(player, "bank", bank, "hospital.entry.bill") then
				report.bill += bank
			end
			if wallet > 0 and eco.take(player, "wallet", wallet, "hospital.entry.bill") then
				report.bill += wallet
			end
		end
	end
	if vip.is(player) and config.vipSeconds > 0 then
		table.insert(cuts, { id = "vip", seconds = config.vipSeconds })
	end
	if jobs.get(player) == "medico" and config.medicoSeconds > 0 then
		table.insert(cuts, { id = "medico", seconds = config.medicoSeconds })
	end
	report.seconds = Rules.seconds(config.bedSeconds, config.leastSeconds, cuts)
	section.report = report
	section.till = Hospital.services.now() + report.seconds
	context.data.saveNow(player)
end

-- O personagem morreu. position: onde ele caiu.
function Hospital.died(player: any, position: Vector3?)
	local section = context.data.player(player)
	local now = Hospital.services.now()
	if section == nil then
		return -- os dados ainda carregam: o Roblox faz ele nascer
	elseif punish.jailLeft(player) > 0 then
		jailed[player] = now + context.config.downSeconds -- volta para a cela, sem conta
		return
	elseif section.phase == "bed" then
		Hospital.services.respawn(player, nil) -- morreu na maca: volta para ela
		return
	elseif section.phase == "down" then
		return
	end
	section.phase = "down"
	section.till = now + context.config.downSeconds
	section.at = if position then { position.X, position.Y, position.Z } else {}
	section.report = {}
	send(player, section)
end

-- Personagem novo, ou os dados acabaram de carregar.
function Hospital.spawned(player: any)
	local section = context.data.player(player)
	if section == nil or Hospital.services.position(player) == nil then
		return
	end
	if section.phase == "down" then
		admit(player, section) -- saiu do jogo caído e voltou
	end
	if section.phase == "bed" then
		lie(player, section)
	end
end

local function clear(player: any, section: Rules.Section)
	section.phase, section.till = "", 0
	section.at, section.report = {}, {}
	beds[player] = nil
	send(player, section)
end

function Hospital.wake(player: any): boolean
	local section = context.data.player(player)
	if section == nil or section.phase ~= "bed" then
		return false
	end
	local bed = bedOf(player)
	local bill = (section.report :: any).bill or 0
	if bed then
		local look = bed.part.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
		local at = bed.part.Position + look * Rules.STAND
		local stand = Vector3.new(at.X, Hospital.services.floor(at) + 3, at.Z)
		Hospital.services.put(player, CFrame.lookAlong(stand, look), false)
	end
	clear(player, section)
	-- O sininho de quem acordou.
	context.hud.label(player, "baixo", if bill > 0 then "hospital.awake.bill" else "hospital.awake", {
		amount = money(player, bill),
	}, { seconds = 6, sound = "sininho" })
	return true
end

-- Muda quanto falta para quem está na maca. Devolve quantos segundos ficaram (0: já acordou), ou nil
-- se ele não está numa.
function Hospital.extend(player: any, seconds: number): number?
	local section = context.data.player(player)
	if section == nil or section.phase ~= "bed" then
		return nil
	end
	local now = Hospital.services.now()
	local left = math.clamp(section.till - now + seconds, 0, Rules.MOST)
	section.till = now + left
	if left > 0 or not Hospital.wake(player) then
		send(player, section)
	end
	context.data.saveNow(player)
	return left
end

function Hospital.rescue(player: any): boolean
	local section = context.data.player(player)
	if section == nil or section.phase ~= "down" then
		return false
	end
	local at = section.at
	clear(player, section)
	Hospital.services.respawn(player, if #at == 3 then CFrame.new(at[1], at[2] + 3, at[3]) else nil)
	return true
end

function Hospital.step(player: any)
	local now = Hospital.services.now()
	local cell = jailed[player]
	if cell and now >= cell then
		jailed[player] = nil
		Hospital.services.respawn(player, nil)
	end
	local section = context.data.player(player)
	if section == nil or section.phase == "" or now < section.till then
		return
	elseif section.phase == "down" then
		admit(player, section)
		send(player, section)
		Hospital.services.respawn(player, nil) -- ao nascer, ele deita (Hospital.spawned)
	elseif Hospital.services.position(player) then
		Hospital.wake(player)
	end
end

function Hospital.left(player: any)
	beds[player], jailed[player] = nil, nil
end

-- Os planos ---------------------------------------------------------------------------------

local function atDesk(player: any): boolean
	local position = Hospital.services.position(player)
	if position then
		for _, desk in context.markers.get("balcao") do
			if (desk.part.Position - position).Magnitude <= DESK_STUDS then
				return true
			end
		end
	end
	return false
end

-- Contrata um plano. price: o que o jogador viu. Devolve (deu certo, chave de texto, valores).
function Hospital.buy(player: any, id: string, price: number): (boolean, string, { [string]: any }?)
	local plan = Rules.plan(id)
	local section = context.data.player(player)
	local account = eco.get(player)
	if plan == nil then
		return false, "hospital.err.price"
	elseif section == nil or account == nil then
		return false, "hospital.err.loading"
	elseif section.phase ~= "" or not atDesk(player) then
		return false, "hospital.err.desk"
	end
	local config: any = context.config
	local reason = Rules.refusal(section.plan, id)
	if reason then
		return false, reason
	elseif price ~= config[`{id}Price`] then
		return false, "hospital.err.price"
	end
	local entry = `hospital.entry.{id}`
	if plan.pays == "cash" then
		local ok, problem, args = cash.spend(player, price, entry)
		if not ok then
			return false, problem, args
		end
	elseif eco.frozen(player) then
		return false, "hospital.err.frozen"
	elseif account.bank < price then
		return false, "hospital.err.poor", { price = money(player, price) }
	elseif price > 0 and not eco.take(player, "bank", price, entry) then
		return false, "hospital.err.loading"
	end
	setPlan(player, section, id, config[`{id}Uses`])
	context.data.saveNow(player)
	return true, "hospital.bought", { plan = planName(id, player), uses = section.uses }
end

-- Staff --------------------------------------------------------------------------------------

local function registerCommands(commands: any)
	local function show(call: any, section: any, key: string, args: { [string]: any })
		if section.plan == "" then
			call.reply(`{key}.none`, args)
		else
			args.plan = planName(section.plan, call.player)
			args.uses = section.uses
			call.reply(key, args)
		end
	end
	commands.on("healthplan", function(call)
		local section = context.data.player(call.player)
		if section then
			show(call, section, "hospital.mine", {})
		else
			call.fail("hospital.err.loading")
		end
	end)
	commands.on("healthplan check", function(call)
		local target = call.args.target
		local player = Hospital.services.find(target.userId)
		local section = player and context.data.player(player)
		if section then
			show(call, section, "hospital.of", { name = target.name })
		else
			call.fail("hospital.err.notHere", { name = target.name })
		end
	end)
	local function change(call: any, id: string, key: string)
		local target = call.args.target
		local args = { name = target.name, plan = if id ~= "" then planName(id, call.player) else nil }
		local ok, problem = context.data.sendAsync("player", target.userId, { plan = id })
		if not ok then
			context.log:warn("plano de %s: %s", target.name, tostring(problem))
			call.fail("hospital.err.save", args)
		else
			call.ok(if Hospital.services.find(target.userId) then key else "hospital.later", args)
		end
	end
	commands.on("healthplan give", function(call)
		change(call, call.args.plan, "hospital.given")
	end)
	commands.on("healthplan remove", function(call)
		change(call, "", "hospital.removed")
	end)

	commands.on("hospital", function(call)
		local found = 0
		for _, player in Hospital.services.players() do
			local section = context.data.player(player)
			if section and section.phase == "bed" then
				found += 1
				call.reply("hospital.bed.who", {
					name = player.Name,
					time = Text.clock(section.till - Hospital.services.now()),
				})
			end
		end
		if found == 0 then
			call.reply("hospital.bed.none")
		end
	end)
	-- Quem está na maca, ou nil (e a resposta já foi dada).
	local function patient(call: any): any
		local target = call.args.target
		local player = Hospital.services.find(target.userId)
		if player == nil then
			call.fail("hospital.err.notHere", { name = target.name })
		elseif Hospital.phase(player) ~= "bed" then
			call.fail("hospital.err.notInBed", { name = target.name })
		else
			return player
		end
		return nil
	end
	commands.on("hospital release", function(call)
		local player = patient(call)
		if player and Hospital.wake(player) then
			call.ok("hospital.bed.released", { name = call.args.target.name })
		end
	end)
	commands.on("hospital time", function(call)
		local player = patient(call)
		local left = player and Hospital.extend(player, call.args.seconds)
		if left then
			local args = { name = call.args.target.name, time = Text.clock(left) }
			call.ok(if left > 0 then "hospital.bed.time" else "hospital.bed.released", args)
		end
	end)
end

-- Início -------------------------------------------------------------------------------------

function Hospital.init(ctx: Types.Context)
	context = ctx
	eco, inventory, cash = ctx.getModule("Eco"), ctx.getModule("Inventory"), ctx.getModule("Cash")
	vip, jobs, punish = ctx.getModule("Vip"), ctx.getModule("Jobs"), ctx.getModule("Punish")
	-- As perdas esperam os segundos caído: quem é reanimado não perde nada.
	eco.deferDeath()
	inventory.deferDeath()
	ctx.getModule("Staff").onRevive(function(player: any): boolean
		return Hospital.rescue(player) or Hospital.wake(player)
	end)
	-- Também para quem está offline (vale quando ele entrar).
	ctx.data.onMessage(function(player: any, section: any, body: any): any
		if body.plan == "" then
			setPlan(player, section, "", 0)
		elseif Rules.plan(body.plan) then
			setPlan(player, section, body.plan, (ctx.config :: any)[`{body.plan}Uses`])
		else
			return "plano desconhecido"
		end
		return nil
	end)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.player(player)
		if section then
			send(player, section)
			Hospital.spawned(player)
		end
	end)
	ctx.net:handle("Buy", function(player: any, id: string, price: number)
		local ok, key, args = Hospital.buy(player, id, price)
		return { ok = ok, message = ctx.text(key, args, player) }
	end)
	ctx.interact.on("balcao", {
		style = "npc",
		color = "comercio",
		title = "hospital.desk",
		action = "hospital.desk.action",
		icon = "🩺",
		reach = 8,
		offset = CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0), -- do outro lado do balcão
		look = { camisa = "branco", calca = "azul" },
		use = function(player)
			ctx.net:fire("Desk", player)
			return nil
		end,
	})
	registerCommands(ctx.commands)
end

function Hospital.start(ctx: Types.Context)
	local function wait()
		Players.RespawnTime = ctx.config.downSeconds + SPARE_SECONDS
	end
	wait()
	ctx.configChanged:Connect(wait)

	local function follow(player: Player)
		local function spawned(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 15)
			character:WaitForChild("HumanoidRootPart", 15)
			if humanoid == nil or not humanoid:IsA("Humanoid") or player.Character ~= character then
				return
			end
			humanoid.BreakJointsOnDeath = false -- o corpo fica inteiro no chão
			humanoid.Died:Once(function()
				local root = humanoid.RootPart
				Hospital.died(player, if root then root.Position - Vector3.new(0, 2.5, 0) else nil)
			end)
			Hospital.spawned(player)
		end
		player.CharacterAdded:Connect(spawned)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	Players.PlayerRemoving:Connect(Hospital.left)
	for _, player in Players:GetPlayers() do
		task.spawn(follow, player)
	end
	while true do
		task.wait(STEP_SECONDS)
		for _, player in Hospital.services.players() do
			local ok, problem = pcall(Hospital.step, player)
			if not ok then
				ctx.log:error("%s: %s", player.Name, tostring(problem))
			end
		end
	end
end

return Hospital
