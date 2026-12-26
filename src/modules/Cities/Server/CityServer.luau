--!strict
-- O servidor de uma Cidade: avisa que está viva (lotação e fila), chama quem é a vez da
-- fila quando abre vaga, confere o requisito de quem chega e soma as horas globais.
--
-- Restart: restartHours depois de abrir (ou quando a staff pede), com avisos antes. Na hora,
-- troca o GUID da cidade no registro e leva todos para o servidor novo (deps.migrate). Um
-- servidor que não é mais o da cidade (stale) não avisa que está vivo e manda quem chega
-- para o atual.

local Rules = require(game:GetService("ReplicatedStorage").Modules.Cities.Rules)

local CityServer = {}

-- Quantos da fila vão no sinal de vida (para o Lobby mostrar a posição).
CityServer.SNAPSHOT = 50

export type Deps = {
	registry: any,
	config: { [string]: any },
	now: () -> number,
	players: () -> { any },
	jobId: string,
	-- Cidade deste servidor (nil enquanto não se sabe, como no Studio antes do primeiro jogador).
	cityId: string?,
	facts: (player: any) -> Rules.Facts,
	-- O estado das cidades (lista, manutenção, whitelist).
	state: () -> Rules.State,
	-- Manda o jogador de volta ao Lobby, com o aviso (chave de texto).
	toLobby: (player: any, notice: string?, args: { [string]: any }?) -> (),
	-- Dados globais do jogador (nil se ainda não carregaram).
	global: (player: any) -> any,
	log: any,
	-- Restart
	serverId: string, -- o GUID deste servidor ("" fora de um servidor reservado)
	newId: () -> string,
	announce: (key: string, args: { [string]: any }?, seconds: number?) -> (), -- aviso a todos
	setLocked: (on: boolean) -> (), -- último minuto: compras grandes bloqueadas
	migrate: (serverId: string) -> (), -- leva todos para o servidor com esse GUID
	redirect: (player: any, serverId: string) -> (), -- manda um jogador para o servidor atual
}

function CityServer.new(deps: Deps)
	local registry = deps.registry
	local config = deps.config
	local self = {
		cityId = deps.cityId,
		-- Chamados da fila que ainda não chegaram: userId -> prazo.
		pending = {} :: { [number]: number },
		-- Última contagem de horas de cada jogador.
		counted = {} :: { [any]: number },
		paused = {} :: { [any]: boolean }, -- ausentes: as horas não contam
		lastEntry = nil :: any,
		openedAt = deps.now(),
		restartAt = nil :: number?,
		warned = {} :: { [number]: boolean },
		locked = false,
		migrating = false,
		-- GUID do servidor que é a cidade agora, quando não é mais este.
		stale = nil :: string?,
		-- Manutenção: quando quem não tem acesso vai para o Lobby.
		closingAt = nil :: number?,
		sent = {} :: { [any]: boolean },
		-- A cidade foi apagada (/city delete): todos voltaram ao Lobby.
		deleted = false,
	}
	if (config.restartHours or 0) > 0 then
		self.restartAt = self.openedAt + config.restartHours * 3600
	end

	local function pendingCount(now: number): number
		local count = 0
		for userId, deadline in self.pending do
			if deadline <= now then
				self.pending[userId] = nil
			else
				count += 1
			end
		end
		return count
	end

	local function cities(): { Rules.CityDef }
		return deps.state().cities
	end

	-- No Studio a cidade é "studio": a de verdade vem do primeiro jogador que chegar pelo Lobby.
	function self.learnCity(cityId: any)
		if self.cityId == nil and type(cityId) == "string" and Rules.find(cities(), cityId) then
			self.cityId = cityId
			deps.log:info("esta cidade é %s (dado do teleporte)", cityId)
		end
	end

	-- Um sinal de vida: chama quem é a vez e publica lotação e fila.
	function self.beatAsync()
		local cityId = self.cityId
		if cityId == nil or self.migrating or self.stale or self.deleted then
			return
		end
		local now = deps.now()
		local players = #deps.players()
		local pending = pendingCount(now)
		local free = math.max(config.maxPlayers - players - pending, 0)
		local head = registry.headAsync(cityId, free + CityServer.SNAPSHOT)
		local snapshot: { number } = {}
		local queueSize = 0
		if head then
			for index, item in head do
				if index <= free then
					registry.dequeueAsync(cityId, item.userId)
					if registry.giveTicketAsync(item.userId, cityId, config.ticketSeconds) then
						self.pending[item.userId] = now + config.ticketSeconds
						pending += 1
					end
				else
					table.insert(snapshot, item.userId)
				end
			end
			queueSize = #snapshot
		elseif self.lastEntry then
			snapshot = self.lastEntry.queue or {}
			queueSize = self.lastEntry.queueSize or 0
		end
		local entry = {
			players = players,
			max = config.maxPlayers,
			at = now,
			pending = pending,
			queue = snapshot,
			queueSize = queueSize,
			jobId = deps.jobId,
			restartAt = self.restartAt,
		}
		self.lastEntry = entry
		registry.beatAsync(cityId, entry, config.offlineAfterSeconds * 3)
	end

	-- Quem chegou: sai dos chamados e precisa cumprir o requisito (senão volta ao Lobby).
	-- Quem veio no restart já estava na cidade: não confere de novo.
	function self.arrived(player: any, restart: boolean?)
		self.pending[player.UserId] = nil
		if self.stale then
			deps.redirect(player, self.stale)
			return
		end
		local cityId = self.cityId
		local city = cityId and Rules.find(cities(), cityId)
		if city == nil then
			if cityId and self.deleted then
				deps.toLobby(player, "cities.notice.deleted")
			end
			return
		end
		if restart then
			return
		end
		local maintenance = deps.state().maintenance ~= nil
		local reason, args = Rules.requirement(city, deps.facts(player), config.experiencedHours, maintenance)
		if reason then
			deps.log:info("%s não cumpre o requisito de %s: volta ao Lobby", tostring(player.Name), city.id)
			deps.toLobby(player, reason, args)
		end
	end

	-- Soma o tempo desde a última contagem nas horas globais do jogador.
	function self.count(player: any)
		local now = deps.now()
		local saved = deps.global(player)
		local last = self.counted[player]
		if saved == nil then
			return
		end
		if last and not self.paused[player] then
			saved.playSeconds += math.max(now - last, 0)
		end
		self.counted[player] = now
	end

	-- Ausente (AFK): as horas param, e voltam quando ele voltar.
	function self.pause(player: any, on: boolean)
		self.count(player)
		self.paused[player] = if on then true else nil
	end

	function self.countAll()
		for _, player in deps.players() do
			self.count(player)
		end
	end

	function self.removed(player: any)
		self.count(player)
		self.counted[player] = nil
		self.paused[player] = nil
		self.sent[player] = nil
	end

	-- Desligando: sai do registro (o Lobby vê na hora que a cidade fechou). Um servidor que
	-- já passou a cidade adiante não apaga o sinal de vida do novo.
	function self.closeAsync()
		if self.cityId and not self.migrating and not self.stale and not self.deleted then
			registry.dropAsync(self.cityId)
		end
	end

	-- Manutenção e cidade apagada (a cada sinal de vida) ---------------------------------

	function self.sweep()
		local cityId = self.cityId
		if cityId == nil or self.migrating or self.stale then
			return
		end
		local now = deps.now()
		if Rules.find(cities(), cityId) == nil then
			if not self.deleted then
				self.deleted = true
				deps.log:info("a cidade %s foi apagada: todos voltam ao Lobby", cityId)
				registry.dropAsync(cityId)
				for _, player in deps.players() do
					deps.toLobby(player, "cities.notice.deleted")
				end
			end
			return
		end
		if self.deleted then
			-- Criada de novo com o mesmo nome antes deste servidor fechar.
			self.deleted = false
		end
		if deps.state().maintenance == nil then
			self.closingAt = nil
			table.clear(self.sent)
			return
		end
		if self.closingAt == nil then
			self.closingAt = now + config.maintenanceKickSeconds
			deps.announce(
				"cities.maintenance.warn",
				{ time = config.maintenanceKickSeconds },
				config.maintenanceKickSeconds
			)
			return
		end
		if now < (self.closingAt :: number) then
			return
		end
		for _, player in deps.players() do
			if not self.sent[player] and not deps.facts(player).access then
				self.sent[player] = true
				deps.toLobby(player, "cities.need.maintenance")
			end
		end
	end

	-- Restart -----------------------------------------------------------------------------

	-- Quanto falta para o restart (nil = sem restart marcado).
	function self.restartIn(): number?
		return if self.restartAt then math.max(self.restartAt - deps.now(), 0) else nil
	end

	-- Marca o restart para daqui a seconds (staff) e avisa já.
	function self.schedule(seconds: number)
		self.restartAt = deps.now() + seconds
		self.warned = Rules.skipWarnings(Rules.warnings(config.restartWarnings), seconds)
		for _, warning in Rules.warnings(config.restartWarnings) do
			if seconds <= warning then
				self.warned[warning] = true
			end
		end
		deps.announce("cities.restart.warn", { time = seconds }, seconds)
	end

	-- Este servidor ainda é a cidade? Se o registro aponta para outro, passa a redirecionar.
	function self.checkStaleAsync()
		local cityId = self.cityId
		if cityId == nil or deps.serverId == "" then
			return
		end
		local current = registry.currentIdAsync(cityId)
		if current and current ~= deps.serverId then
			self.stale = current
			deps.log:warn("este servidor não é mais a %s: quem chegar vai para o atual", cityId)
		end
	end

	-- Troca o GUID e leva todos. Se o registro falhar, tenta de novo em 30 s.
	function self.migrateAsync()
		local cityId = self.cityId
		if cityId == nil or self.migrating then
			return
		end
		self.migrating = true
		if not self.locked then
			self.locked = true
			deps.setLocked(true)
		end
		local current, problem = registry.rotateAsync(cityId, deps.serverId, deps.newId())
		if current == nil then
			deps.log:warn("restart da %s adiado: o registro falhou (%s)", cityId, tostring(problem))
			self.migrating = false
			self.restartAt = deps.now() + 30
			return
		end
		self.stale = current
		registry.dropAsync(cityId)
		deps.log:info("restart da %s: levando %d jogadores", cityId, #deps.players())
		deps.migrate(current)
	end

	-- Um passo do relógio do restart (a cada sinal de vida): avisos, bloqueio e a troca.
	function self.tickRestart()
		if self.restartAt == nil or self.migrating or self.stale or self.cityId == nil then
			return
		end
		local left = self.restartAt - deps.now()
		if left > 0 and Rules.dueWarning(Rules.warnings(config.restartWarnings), left, self.warned) then
			deps.announce("cities.restart.warn", { time = left }, left)
		end
		local locked = left <= config.restartLockSeconds
		if locked ~= self.locked then
			self.locked = locked
			deps.setLocked(locked)
		end
		if left <= 0 then
			self.migrateAsync()
		end
	end

	return self
end

return CityServer
