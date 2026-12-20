--!strict
-- Anti-trapaça básico: SINALIZA para a staff (não pune sozinho na v1).
--
--   remotes    chamadas recusadas pela rede (tipo errado, servidor-só, excesso) → "remote"/"spam"
--   movimento  velocidade, teleporte e atravessar paredes (noclip), por amostras no servidor
--   módulos    ctx.guard.near (distância), ctx.guard.cooldown e ctx.guard.flag para o resto
--              (dinheiro ou itens impossíveis, por exemplo)
--
-- As sinalizações ficam no perfil global do jogador (as últimas 50), para a staff ver de
-- qualquer servidor, mesmo com ele offline. Comandos /ac flags|clear no VOX-12.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Flags = require(script.Flags)
local Movement = require(script.Movement)

type Logger = Types.Logger

local AntiCheat = {}

AntiCheat.SECTION = "AntiCheat"
-- A cada quanto amostrar a posição de cada jogador (segundos).
AntiCheat.SAMPLE_INTERVAL = 0.25
-- Espessura mínima atravessada para contar como noclip (studs).
AntiCheat.NOCLIP_THICKNESS = 2
-- Folga depois de nascer, sentar ou levantar (segundos).
AntiCheat.GRACE = 3

AntiCheat.NODES = {
	["ac.flags"] = { description = "core.ac.flags", default = "moderador" },
	["ac.notify"] = { description = "core.ac.notify", default = "moderador" },
	["ac.clear"] = { description = "core.ac.clear", default = "administrador" },
} :: { [string]: Types.PermissionSpec }

export type Options = {
	data: any,
	permissions: any?,
	log: Logger?,
	players: any?,
	-- os.time (para o que é salvo) e os.clock (para as amostras). Os testes trocam.
	clock: (() -> number)?,
	monotonic: (() -> number)?,
	city: string?,
	-- false desliga o monitor de movimento (testes).
	monitor: boolean?,
}

type Track = {
	sample: Movement.Sample?,
	graceUntil: number,
	seated: boolean,
}

-- Quem não tem o movimento conferido agora, e por quê (ex.: "fly" da staff).
type Exemptions = { [any]: { [string]: boolean } }

function AntiCheat.new(options: Options)
	local log = options.log or Logger.new("AntiCheat")
	local clock = options.clock or os.time
	local monotonic = options.monotonic or os.clock
	local playerService = options.players or Players

	local self = {
		log = log,
		-- (player, entry) a cada sinalização.
		flagged = Signal.new(),
	}

	local storage = options.data.forModule(AntiCheat.SECTION, { version = 1, global = { flags = {} } })
	local perms = options.permissions and options.permissions.forModule(AntiCheat.SECTION, AntiCheat.NODES)
	-- Sinalizações de quem ainda não tem os dados carregados (vão para o perfil quando carregar).
	local pending: { [any]: { Flags.Entry } } = {}
	local tracks: { [any]: Track } = {}
	local cooldowns: { [any]: { [string]: number } } = {}
	local exemptions: Exemptions = {}
	local connections: { RBXScriptConnection } = {}

	function self.flag(player: any, kind: string, detail: string, module: string?): Flags.Entry
		local section = storage.global(player)
		local list = if section then section.flags else nil
		if list == nil then
			pending[player] = pending[player] or {}
			list = pending[player]
		end
		local entry = Flags.add(list :: { Flags.Entry }, kind, detail, clock(), options.city, module)
		if entry.count == 1 or entry.count % 10 == 0 then
			log:warn(
				"%s (%d): %s — %s%s",
				tostring(player.Name),
				player.UserId,
				kind,
				entry.detail,
				if entry.count > 1 then ` (x{entry.count})` else ""
			)
		end
		self.flagged:Fire(player, entry)
		return entry
	end

	-- Staff online aqui que recebe os avisos (ac.notify).
	function self.watchers(): { any }
		local list = {}
		if perms == nil then
			return list
		end
		for _, player in playerService:GetPlayers() do
			if perms.has(player, "ac.notify") then
				table.insert(list, player)
			end
		end
		return list
	end

	-- Um teleporte de verdade (pelo jogo) não conta como trapaça por alguns segundos.
	function self.allowTeleport(player: any, seconds: number?)
		local track = tracks[player]
		if track then
			track.graceUntil = monotonic() + (seconds or AntiCheat.GRACE)
			track.sample = nil
		end
	end

	-- Liga ou desliga a dispensa da conferência de movimento (ex.: fly e speed da staff).
	-- Cada motivo vale até ser desligado; ao sair de todos, ganha a folga de um teleporte.
	function self.exempt(player: any, reason: string, on: boolean)
		local reasons = exemptions[player] or {}
		reasons[reason] = if on then true else nil
		exemptions[player] = if next(reasons) then reasons else nil
		if not on then
			self.allowTeleport(player)
		end
	end

	-- O jogador está dispensado agora?
	function self.isExempt(player: any): boolean
		return exemptions[player] ~= nil
	end

	storage.onPlayerReady(function(player: any)
		local waiting = pending[player]
		pending[player] = nil
		local section = storage.global(player)
		if waiting and section then
			for _, entry in waiting do
				table.insert(section.flags, entry)
			end
			while #section.flags > Flags.MAX do
				table.remove(section.flags, 1)
			end
		end
	end)

	storage.onMessage(function(_player: any, section: any, body: any): boolean
		if type(body) == "table" and body.op == "clear" then
			section.flags = {}
		end
		return true
	end)

	-- Chamadas recusadas pela rede.
	table.insert(
		connections,
		Net.Rejected:Connect(function(player: any, module: string, remote: string, reason: string)
			local kind = if reason == "rateLimit" then "spam" else "remote"
			self.flag(player, kind, `{module}.{remote}: {reason}`, module)
		end)
	)

	-- Guardas para os módulos (ctx.guard).
	function self.forModule(moduleName: string)
		local api = {}

		-- O jogador está perto o bastante do alvo? Se não, sinaliza "distance" e devolve false.
		-- target: Vector3, BasePart ou Model.
		function api.near(player: any, target: any, maxDistance: number): boolean
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root == nil then
				return false
			end
			local position: Vector3
			if typeof(target) == "Vector3" then
				position = target
			elseif typeof(target) == "Instance" and target:IsA("BasePart") then
				position = target.Position
			elseif typeof(target) == "Instance" and target:IsA("Model") then
				position = target:GetPivot().Position
			else
				error("near: alvo precisa ser Vector3, BasePart ou Model", 2)
			end
			local distance = (root.Position - position).Magnitude
			if distance > maxDistance then
				self.flag(
					player,
					"distance",
					string.format("%.0f studs (limite %.0f)", distance, maxDistance),
					moduleName
				)
				return false
			end
			return true
		end

		-- Libera uma ação no máximo a cada `seconds`. Devolve false (sem sinalizar) se cedo demais.
		function api.cooldown(player: any, key: string, seconds: number): boolean
			local now = monotonic()
			local byPlayer = cooldowns[player] or {}
			cooldowns[player] = byPlayer
			local fullKey = `{moduleName}.{key}`
			local readyAt = byPlayer[fullKey]
			if readyAt and now < readyAt then
				return false
			end
			byPlayer[fullKey] = now + seconds
			return true
		end

		-- Sinaliza algo que só o módulo sabe conferir (ex.: "money", "item").
		function api.flag(player: any, kind: string, detail: string)
			self.flag(player, kind, detail, moduleName)
		end

		function api.allowTeleport(player: any, seconds: number?)
			self.allowTeleport(player, seconds)
		end

		-- Dispensa o jogador da conferência de movimento enquanto `on` (motivo: "fly", "speed"...).
		function api.exempt(player: any, reason: string, on: boolean)
			self.exempt(player, `{moduleName}.{reason}`, on)
		end

		return table.freeze(api)
	end

	-- Noclip: o trecho entre as duas amostras atravessa uma parte sólida e fixa?
	local function crossedWall(character: Model, from: Vector3, to: Vector3): BasePart?
		local direction = to - from
		if direction.Magnitude < AntiCheat.NOCLIP_THICKNESS then
			return nil
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		params.RespectCanCollide = true
		local forward = workspace:Raycast(from, direction, params)
		if forward == nil or not forward.Instance.Anchored then
			return nil
		end
		local back = workspace:Raycast(to, -direction, params)
		if back == nil or back.Instance ~= forward.Instance then
			return nil
		end
		if (back.Position - forward.Position).Magnitude < AntiCheat.NOCLIP_THICKNESS then
			return nil
		end
		return forward.Instance
	end

	local function sample(player: any)
		local track = tracks[player]
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if track == nil or root == nil or humanoid == nil or humanoid.Health <= 0 then
			return
		end
		if exemptions[player] then
			track.sample = nil
			return
		end
		local now = monotonic()
		local seated = humanoid.SeatPart ~= nil
		if seated ~= track.seated then
			track.seated = seated
			track.graceUntil = now + AntiCheat.GRACE
		end
		local current = { position = root.Position, time = now }
		local previous = track.sample
		track.sample = current
		if previous == nil or now < track.graceUntil then
			return
		end
		local kind, detail = Movement.check(previous, current, Movement.limits(humanoid.WalkSpeed, seated))
		if kind and detail then
			self.flag(player, kind, detail)
			return
		end
		if not seated then
			local wall = crossedWall(character :: Model, previous.position, current.position)
			if wall then
				self.flag(player, "noclip", `atravessou {wall:GetFullName()}`)
			end
		end
	end

	local function watch(player: any)
		local track: Track = { sample = nil, graceUntil = monotonic() + AntiCheat.GRACE, seated = false }
		tracks[player] = track
		if typeof(player) == "Instance" then
			table.insert(
				connections,
				player.CharacterAdded:Connect(function()
					track.sample = nil
					track.graceUntil = monotonic() + AntiCheat.GRACE
				end)
			)
		end
	end

	-- Ferramentas da staff (comandos /ac no VOX-12).
	local admin = {}

	-- Sinalizações de um jogador online aqui (cópia).
	function admin.flagsOf(player: any): { Flags.Entry }
		local section = storage.global(player)
		local list = if section then section.flags else pending[player] or {}
		return table.clone(list)
	end

	-- Sinalizações de qualquer jogador, online ou offline.
	function admin.flagsAsync(userId: number): { Flags.Entry }
		for _, player in playerService:GetPlayers() do
			if player.UserId == userId then
				return admin.flagsOf(player)
			end
		end
		local info = options.data.admin.inspectAsync("global", userId)
		local section = info and info.data and info.data.modules and info.data.modules[AntiCheat.SECTION]
		return if type(section) == "table" and type(section.flags) == "table" then section.flags else {}
	end

	-- Quem tem sinalizações neste servidor: { player, total, last }.
	function admin.online(): { { player: any, total: number, last: Flags.Entry } }
		local list = {}
		for _, player in playerService:GetPlayers() do
			local flags = admin.flagsOf(player)
			if #flags > 0 then
				local total = 0
				for _, entry in flags do
					total += entry.count
				end
				table.insert(list, { player = player, total = total, last = flags[#flags] })
			end
		end
		table.sort(list, function(a, b)
			return a.total > b.total
		end)
		return list
	end

	-- Apaga as sinalizações de um jogador (online, em outro servidor ou offline).
	function admin.clearAsync(userId: number): (boolean, string?)
		for player in pending do
			if player.UserId == userId then
				pending[player] = nil
			end
		end
		return storage.sendAsync("global", userId, { op = "clear" })
	end

	self.admin = table.freeze(admin)

	function self.start()
		playerService.PlayerAdded:Connect(watch)
		playerService.PlayerRemoving:Connect(function(player: any)
			tracks[player] = nil
			cooldowns[player] = nil
			exemptions[player] = nil
			pending[player] = nil
		end)
		for _, player in playerService:GetPlayers() do
			watch(player)
		end
		if options.monitor ~= false then
			local elapsed = 0
			table.insert(
				connections,
				RunService.Heartbeat:Connect(function(deltaTime: number)
					elapsed += deltaTime
					if elapsed < AntiCheat.SAMPLE_INTERVAL then
						return
					end
					elapsed = 0
					for _, player in playerService:GetPlayers() do
						sample(player)
					end
				end)
			)
		end
	end

	function self.stop()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	-- Para os testes: uma amostra agora.
	self.sampleNow = sample

	return self
end

return AntiCheat
