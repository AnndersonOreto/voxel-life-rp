--!strict
-- Runtime do Jobs no servidor: quem está em qual profissão, a troca na Agência de Empregos, a
-- experiência, os cargos e os comandos.
--
-- Para o módulo de cada profissão (dependencies = { "Jobs" }):
--   Jobs.define("medico", { ranks = { { id = "enfermeiro", xp = 0 }, { id = "doutor", xp = 500, salary = 2000 } } })
--       abre a vaga, no init. O nome do cargo vem do texto jobs.rank.<profissão>.<cargo>
--   Jobs.Changed:Connect(fn(player, nova, anterior))  -- entrou ou saiu (uniforme, itens...)
--   Jobs.RankChanged:Connect(fn(player, cargo))
--   Jobs.addXp(player, 10)     -- experiência na profissão atual; sobe de cargo sozinho
--   Jobs.setRank(player, "doutor")
--   Jobs.leave(player)         -- demite (vira Desempregado)
-- Para qualquer módulo:
--   Jobs.get(player)           -- "medico", ou nil se os dados ainda não carregaram
--   Jobs.rankOf(player), Jobs.xpOf(player), Jobs.salaryOf(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Catalog = require(ReplicatedStorage.Modules.Jobs.Catalog)
local Rules = require(ReplicatedStorage.Modules.Jobs.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Jobs = {}

Jobs.Changed = Signal.new()
Jobs.RankChanged = Signal.new()

local KIND = "vaga"

-- O que mexe no Roblox de verdade (os testes trocam).
Jobs.services = {
	now = os.time,
	players = function(): { any }
		return Players:GetPlayers()
	end,
	-- Onde o jogador está, ou nil se ele está morto ou sem personagem.
	position = function(player: any): Vector3?
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		return if root and humanoid.Health > 0 then root.Position else nil
	end,
}

export type Definition = { ranks: { Rules.Rank }? }

local context: Types.Context
local defined: { [string]: Definition } = {}

local function sectionOf(player: any): Rules.Section?
	return context.data.player(player)
end

local function openJobs(): { [string]: boolean }
	local open = {}
	for id in defined do
		open[id] = true
	end
	return open
end

local function send(player: any, section: Rules.Section)
	context.net:fire("State", player, {
		job = section.job,
		takenAt = section.takenAt,
		bans = section.bans,
		open = openJobs(),
		xp = section.xp[section.job] or 0,
		rank = section.rank[section.job],
	})
end

-- A profissão, o cargo ou outra coisa da seção mudou: conta para todo mundo.
local function changed(player: any, section: Rules.Section, before: string, rankBefore: string?)
	context.getModule("Chat").setJob(player, if section.job ~= Rules.NONE then section.job else nil)
	send(player, section)
	if section.job ~= before then
		Jobs.Changed:Fire(player, section.job, before)
	end
	local rank = section.rank[section.job]
	if section.job ~= before or rank ~= rankBefore then
		Jobs.RankChanged:Fire(player, rank)
	end
end

local function ranksOf(id: string): { Rules.Rank }
	local definition = defined[id]
	return definition and definition.ranks or {}
end

-- Sobe de cargo o que a experiência já alcança.
local function promote(section: Rules.Section)
	local id = section.job
	section.rank[id] = Rules.rankFor(ranksOf(id), section.rank[id], section.xp[id] or 0)
end

-- Faz uma mudança na seção e avisa. Devolve o problema, ou nil.
local function mutate(player: any, section: Rules.Section, operation: Rules.Operation): string?
	local before, rankBefore = section.job, section.rank[section.job]
	local problem = Rules.apply(section, operation)
	if problem then
		return problem
	end
	promote(section)
	-- Ainda abrindo: o onPlayerReady avisa logo depois.
	if context.data.player(player) then
		changed(player, section, before, rankBefore)
	end
	return nil
end

function Jobs.define(id: string, definition: Definition?)
	assert(Catalog.get(id), `Jobs: profissão desconhecida: {id}`)
	assert(defined[id] == nil, `Jobs: a profissão {id} já foi definida`)
	defined[id] = definition or {}
end

function Jobs.get(player: any): string?
	local section = sectionOf(player)
	return if section then section.job else nil
end

function Jobs.rankOf(player: any): string?
	local section = sectionOf(player)
	return if section then section.rank[section.job] else nil
end

function Jobs.xpOf(player: any): number
	local section = sectionOf(player)
	return if section then section.xp[section.job] or 0 else 0
end

-- O salário por hora: o do cargo, se ele tem um, senão o da profissão.
function Jobs.salaryOf(player: any): number
	local section = sectionOf(player)
	if section == nil then
		return 0
	end
	for _, rank in ranksOf(section.job) do
		if rank.id == section.rank[section.job] and rank.salary then
			return rank.salary
		end
	end
	return context.config[Catalog.configKey("salary", section.job)]
end

function Jobs.addXp(player: any, amount: number)
	local section = sectionOf(player)
	if section then
		mutate(player, section, { xp = amount, add = true })
	end
end

function Jobs.setRank(player: any, rank: string)
	local section = sectionOf(player)
	if section then
		mutate(player, section, { rank = rank })
	end
end

function Jobs.leave(player: any)
	local section = sectionOf(player)
	if section and section.job ~= Rules.NONE then
		mutate(player, section, { job = Rules.NONE })
	end
end

-- Está na frente do expositor desta profissão?
local function atStand(player: any, id: string): boolean
	local position = Jobs.services.position(player)
	if position == nil then
		return false
	end
	for _, point in context.markers.get(KIND) do
		if point.fields.profissao == id and point.fields.ativo then
			if (point.part.Position - position).Magnitude <= context.config.reach then
				return true
			end
		end
	end
	return false
end

local function jobName(id: string, target: any): string
	return context.text(`core.job.{id}`, nil, target)
end

-- O jogador pede uma vaga (ou demissão). Devolve se deu certo, a chave do texto e os argumentos.
function Jobs.take(player: any, id: string): (boolean, string, { [string]: any }?)
	local section = sectionOf(player)
	local level = context.getModule("Level").get(player)
	if section == nil or level == nil then
		return false, "jobs.err.loading"
	elseif Catalog.get(id) == nil then
		return false, "jobs.err.unknown"
	end
	local now = Jobs.services.now()
	local why, number = Rules.refusal(id, {
		job = section.job,
		takenAt = section.takenAt,
		bans = section.bans,
		open = openJobs(),
		level = level.level,
		needed = context.config[Catalog.configKey("level", id)],
		vip = context.getModule("Vip").is(player),
		now = now,
		cooldown = context.config.cooldownMinutes * 60,
	})
	local args: { [string]: any } = { job = jobName(id, player) }
	if why then
		args.level = number
		args.time = if number then ArgTypes.formatDuration(math.ceil(number)) else nil
		return false, `jobs.err.{why}`, args
	elseif id == Rules.NONE then
		args.job = jobName(section.job, player)
		mutate(player, section, { job = id })
		return true, "jobs.quit", args
	elseif not atStand(player, id) then
		return false, "jobs.err.far", args
	end
	section.takenAt = now
	mutate(player, section, { job = id })
	context.hud.label(player, "centro", "jobs.taken", args, { sub = "jobs.taken.sub" })
	return true, "jobs.taken.ok", args
end

-- Comandos ----------------------------------------------------------------------------

-- A staff só mexe em quem tem cargo abaixo (em si mesma pode).
local function allowedAsync(call: any): boolean
	local target = call.args.target
	if target.userId == call.player.UserId then
		return true
	end
	local above = context.perms.outranksAsync(call.player, target.player or target.userId)
	if above == nil then
		call.fail("jobs.err.read")
	elseif not above then
		call.fail("jobs.err.rank", { name = target.name })
	end
	return above == true
end

-- Como o jogador está, também fora do jogo: a seção, já com o que espera ele entrar, e se está
-- aqui. nil: a resposta de erro já foi dada.
local function readAsync(call: any): (Rules.Section?, boolean?)
	local target = call.args.target
	local ok, section, pending, online = pcall(context.data.peekAsync, "player", target.userId)
	if not ok then
		context.log:warn("não deu para ler a profissão de %s: %s", target.name, tostring(section))
		call.fail("jobs.err.read")
		return nil
	elseif section == nil then
		call.fail("jobs.err.stranger", { name = target.name })
		return nil
	end
	for _, operation in pending do
		Rules.apply(section, operation)
	end
	return section, online
end

local function changeAsync(call: any, operation: Rules.Operation, key: string, args: any, notice: any)
	local target = call.args.target
	args.name = target.name
	local ok, problem = context.data.sendAsync("player", target.userId, operation, { notice = notice })
	if not ok then
		context.log:warn("/%s em %s não foi feito: %s", call.path, target.name, tostring(problem))
		call.fail("jobs.err.staff")
		return
	end
	call.ok(key, args)
end

local function rankIn(id: string, rank: string): boolean
	for _, entry in ranksOf(id) do
		if entry.id == rank then
			return true
		end
	end
	return false
end

local function registerCommands(commands: any)
	commands.on("job", function(call)
		local section = sectionOf(call.player)
		if section == nil then
			call.fail("jobs.err.loading")
			return
		end
		call.reply("jobs.mine", {
			job = jobName(section.job, call.player),
			salary = Text.money(context.language(call.player), Jobs.salaryOf(call.player)),
		})
		local rank = section.rank[section.job]
		if rank then
			call.reply("jobs.mine.rank", {
				rank = context.text(`jobs.rank.{section.job}.{rank}`, nil, call.player),
				xp = section.xp[section.job] or 0,
			})
		end
	end)
	commands.on("job quit", function(call)
		local ok, key, args = Jobs.take(call.player, Rules.NONE)
		if ok then
			call.ok(key, args)
		else
			call.fail(key, args)
		end
	end)
	commands.on("job list", function(call)
		local count: { [string]: number } = {}
		for _, player in Jobs.services.players() do
			local id = Jobs.get(player)
			if id then
				count[id] = (count[id] or 0) + 1
			end
		end
		call.reply("jobs.list")
		for _, job in Catalog.LIST do
			call.reply(if defined[job.id] then "jobs.list.open" else "jobs.list.soon", {
				job = jobName(job.id, call.player),
				id = job.id,
				count = count[job.id] or 0,
				level = context.config[Catalog.configKey("level", job.id)],
			})
		end
	end)
	commands.on("job set", function(call)
		local id, rank = call.args.job, call.args.rank
		if rank and not rankIn(id, rank) then
			call.fail("jobs.err.noRank", { rank = rank, job = jobName(id, call.player) })
			return
		elseif not allowedAsync(call) then
			return
		end
		changeAsync(
			call,
			{ job = id, rank = rank },
			if defined[id] then "jobs.staff.set" else "jobs.staff.set.soon",
			{ job = jobName(id, call.player) },
			{ key = "jobs.notice.set", args = { job = { text = `core.job.{id}` } } }
		)
	end)
	commands.on("job remove", function(call)
		local section = allowedAsync(call) and readAsync(call) or nil
		if section == nil then
			return
		elseif section.job == Rules.NONE then
			call.fail("jobs.err.none", { name = call.args.target.name })
			return
		end
		changeAsync(
			call,
			{ job = Rules.NONE },
			"jobs.staff.remove",
			{ job = jobName(section.job, call.player) },
			{ key = "jobs.notice.remove", args = { job = { text = `core.job.{section.job}` } } }
		)
	end)
	for _, way in { "set", "add" } do
		commands.on(`job xp {way}`, function(call)
			local section = allowedAsync(call) and readAsync(call) or nil
			if section == nil then
				return
			end
			local operation: Rules.Operation = { xp = call.args.value, add = way == "add" }
			Rules.apply(section, operation) -- uma cópia: mostra como fica
			changeAsync(
				call,
				operation,
				"jobs.staff.xp",
				{ job = jobName(section.job, call.player), xp = section.xp[section.job] }
			)
		end)
	end
	commands.on("job rank set", function(call)
		local section = allowedAsync(call) and readAsync(call) or nil
		if section == nil then
			return
		end
		local id, rank = section.job, string.lower(call.args.rank)
		if not rankIn(id, rank) then
			call.fail("jobs.err.noRank", { rank = rank, job = jobName(id, call.player) })
			return
		end
		changeAsync(
			call,
			{ rank = rank },
			"jobs.staff.rank",
			{ rank = context.text(`jobs.rank.{id}.{rank}`, nil, call.player) },
			{ key = "jobs.notice.rank", args = { rank = { text = `jobs.rank.{id}.{rank}` } } }
		)
	end)
	commands.on("job cooldown reset", function(call)
		if allowedAsync(call) then
			changeAsync(call, { cooldown = true }, "jobs.staff.cooldown", {}, { key = "jobs.notice.cooldown" })
		end
	end)
	commands.on("job ban", function(call)
		local id = call.args.job
		if id == Rules.NONE then
			call.fail("jobs.err.banNone")
			return
		elseif not allowedAsync(call) then
			return
		end
		local time = ArgTypes.formatDuration(call.args.duration)
		changeAsync(
			call,
			{ ban = id, till = Jobs.services.now() + call.args.duration },
			"jobs.staff.ban",
			{ job = jobName(id, call.player), time = time },
			{ key = "jobs.notice.ban", args = { job = { text = `core.job.{id}` }, time = time } }
		)
	end)
	commands.on("job unban", function(call)
		local id = call.args.job
		local section = allowedAsync(call) and readAsync(call) or nil
		if section == nil then
			return
		elseif (section.bans[id] or 0) <= Jobs.services.now() then
			call.fail("jobs.err.notBanned", { name = call.args.target.name, job = jobName(id, call.player) })
			return
		end
		changeAsync(
			call,
			{ ban = id, till = 0 },
			"jobs.staff.unban",
			{ job = jobName(id, call.player) },
			{ key = "jobs.notice.unban", args = { job = { text = `core.job.{id}` } } }
		)
	end)
end

function Jobs.init(ctx: Types.Context)
	context = ctx
	Jobs.define(Rules.NONE)
	Jobs.define("aposentado")

	ctx.data.onMessage(function(player: any, section: any, operation: any): any
		return mutate(player, section, operation) or true
	end)
	ctx.data.onPlayerReady(function(player: any)
		local section = sectionOf(player)
		if section == nil then
			return
		end
		-- A profissão saiu do jogo.
		if Catalog.get(section.job) == nil then
			section.job = Rules.NONE
		end
		promote(section)
		changed(player, section, Rules.NONE, nil)
	end)
	ctx.net:handle("Take", function(player: any, id: string)
		if not ctx.perms.has(player, "jobs.use") then
			return { ok = false, message = ctx.text("core.cmd.err.noPermission", nil, player) }
		end
		local ok, key, args = Jobs.take(player, id)
		return { ok = ok, message = ctx.text(key, args, player) }
	end)
	registerCommands(ctx.commands)
	if ctx.panel then
		ctx.panel.profile(function(target: any, viewer: any): any
			local ok, section = pcall(ctx.data.peekAsync, "player", target.userId)
			if not ok or section == nil then
				return {}
			end
			return { { label = ctx.text("chat.phone.job", nil, viewer), value = jobName(section.job, viewer) } }
		end)
	end
end

function Jobs.start(ctx: Types.Context)
	ctx.interact.on(KIND, {
		style = "botao",
		action = "jobs.point.see",
		icon = "💼",
		offset = CFrame.new(0, 1.5, 0),
		use = function(player: any, point: any): any
			local id = point.fields.profissao
			if Catalog.get(id) == nil then
				return ctx.text("jobs.err.unknown", nil, player)
			elseif sectionOf(player) == nil then
				return ctx.text("jobs.err.loading", nil, player)
			end
			ctx.net:fire("Open", player, id)
			return nil
		end,
	})
end

return Jobs
