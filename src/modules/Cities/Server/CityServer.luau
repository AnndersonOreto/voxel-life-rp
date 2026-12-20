--!strict
-- O servidor de uma Cidade: avisa que está viva (lotação e fila), chama quem é a vez da
-- fila quando abre vaga, confere o requisito de quem chega e soma as horas globais.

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
	-- Manda o jogador de volta ao Lobby, com o aviso (chave de texto).
	toLobby: (player: any, notice: string?, args: { [string]: any }?) -> (),
	-- Dados globais do jogador (nil se ainda não carregaram).
	global: (player: any) -> any,
	log: any,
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
		lastEntry = nil :: any,
	}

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

	-- No Studio a cidade é "studio": a de verdade vem do primeiro jogador que chegar pelo Lobby.
	function self.learnCity(cityId: any)
		if self.cityId == nil and type(cityId) == "string" and Rules.find((Rules.cityList(config.cities)), cityId) then
			self.cityId = cityId
			deps.log:info("esta cidade é %s (dado do teleporte)", cityId)
		end
	end

	-- Um sinal de vida: chama quem é a vez e publica lotação e fila.
	function self.beatAsync()
		local cityId = self.cityId
		if cityId == nil then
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
		}
		self.lastEntry = entry
		registry.beatAsync(cityId, entry, config.offlineAfterSeconds * 3)
	end

	-- Quem chegou: sai dos chamados e precisa cumprir o requisito (senão volta ao Lobby).
	function self.arrived(player: any)
		self.pending[player.UserId] = nil
		local cityId = self.cityId
		local city = cityId and Rules.find((Rules.cityList(config.cities)), cityId)
		if city == nil then
			return
		end
		local reason, args = Rules.requirement(city, deps.facts(player), config.experiencedHours)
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
		if last then
			saved.playSeconds += math.max(now - last, 0)
		end
		self.counted[player] = now
	end

	function self.countAll()
		for _, player in deps.players() do
			self.count(player)
		end
	end

	function self.removed(player: any)
		self.count(player)
		self.counted[player] = nil
	end

	-- Desligando: sai do registro (o Lobby vê na hora que a cidade fechou).
	function self.closeAsync()
		if self.cityId then
			registry.dropAsync(self.cityId)
		end
	end

	return self
end

return CityServer
