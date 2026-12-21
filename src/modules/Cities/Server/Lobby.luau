--!strict
-- O Lobby: mostra as cidades, manda o jogador para a cidade escolhida e cuida da fila.
--
--   Entrar: confere o requisito; se a cidade tem vaga e ninguém espera (ou ainda não
--   existe), teleporta já; senão entra na fila (VIP na frente).
--   Fila: a própria cidade chama quem é a vez (ingresso); o Lobby vê o ingresso e
--   teleporta. Se a cidade desligou, quem esperava vai direto (e cria o servidor).
--   Teleporte recusado por lotação: o jogador entra na fila sozinho.
--   Manutenção e cidade bloqueada: só staff e whitelist entram; quem esperava na fila e não
--   pode mais entrar sai dela com um aviso.

local Rules = require(game:GetService("ReplicatedStorage").Modules.Cities.Rules)

local Lobby = {}

export type Deps = {
	registry: any,
	config: { [string]: any },
	now: () -> number,
	players: () -> { any },
	-- O que o jogador tem para entrar (horas globais, VIP, staff, whitelist).
	facts: (player: any) -> Rules.Facts,
	-- O estado das cidades (lista, manutenção, whitelist).
	state: () -> Rules.State,
	-- Teleporta para a cidade. Devolve false e o motivo se nem começou.
	teleport: (player: any, cityId: string, reservedId: string) -> (boolean, string?),
	-- Envia a lista para a tela de um jogador.
	push: (player: any, payload: any) -> (),
	-- Texto no idioma do jogador.
	text: (player: any, key: string, args: { [string]: any }?) -> string,
	log: any,
}

type Waiting = { city: string, renewedAt: number }

function Lobby.new(deps: Deps)
	local registry = deps.registry
	local config = deps.config
	local self = {
		entries = {} :: { [string]: any },
		waiting = {} :: { [any]: Waiting },
		moving = {} :: { [any]: string },
		notices = {} :: { [any]: string },
	}

	local function cities(): { Rules.CityDef }
		return deps.state().cities
	end

	local function maintenance(): string?
		return deps.state().maintenance
	end

	local function queueTtl(): number
		return config.queueMinutes * 60
	end

	local function payloadFor(player: any): any
		local facts = deps.facts(player)
		local views = {}
		local waiting = self.waiting[player]
		for _, city in cities() do
			table.insert(
				views,
				Rules.view(
					city,
					self.entries[city.id],
					deps.now(),
					config :: any,
					facts,
					waiting ~= nil and waiting.city == city.id,
					player.UserId,
					maintenance() ~= nil
				)
			)
		end
		local notice = self.notices[player]
		self.notices[player] = nil
		local closed = maintenance()
		if closed == Rules.MAINTENANCE_DEFAULT then
			closed = deps.text(player, "cities.maintenance.default")
		end
		return { cities = views, moving = self.moving[player], notice = notice, maintenance = closed }
	end

	function self.pushTo(player: any)
		deps.push(player, payloadFor(player))
	end

	function self.pushAll()
		for _, player in deps.players() do
			self.pushTo(player)
		end
	end

	-- Aviso para a tela (ex.: voltou da cidade porque não cumpria o requisito).
	function self.notice(player: any, text: string)
		self.notices[player] = text
	end

	-- Teleporta já (sai da fila, se estava).
	function self.sendAsync(player: any, cityId: string): boolean
		local waiting = self.waiting[player]
		self.waiting[player] = nil
		self.moving[player] = cityId
		if waiting then
			registry.dequeueAsync(waiting.city, player.UserId)
		end
		local reservedId, problem = registry.reservedIdAsync(cityId)
		local ok = false
		if reservedId then
			ok, problem = deps.teleport(player, cityId, reservedId :: string)
		end
		if not ok then
			self.moving[player] = nil
			deps.log:warn("não consegui mandar %s para %s: %s", tostring(player.Name), cityId, tostring(problem))
			self.notice(player, deps.text(player, "cities.err.teleport"))
			self.pushTo(player)
			return false
		end
		return true
	end

	function self.enqueueAsync(player: any, cityId: string): boolean
		local facts = deps.facts(player)
		local now = deps.now()
		local ok =
			registry.enqueueAsync(cityId, player.UserId, facts.vip, now, queueTtl(), Rules.sortKey(facts.vip, now))
		if ok then
			self.waiting[player] = { city = cityId, renewedAt = now }
		end
		return ok
	end

	-- Entrar numa cidade. Devolve o estado ("moving", "queued", "blocked", "error") e o texto.
	function self.joinAsync(player: any, cityId: string): (string, string)
		local city = Rules.find(cities(), cityId)
		if city == nil then
			return "error", deps.text(player, "cities.err.unknown", { city = cityId })
		end
		if self.moving[player] then
			return "error", deps.text(player, "cities.err.moving")
		end
		local reason, args = Rules.requirement(city, deps.facts(player), config.experiencedHours, maintenance() ~= nil)
		if reason then
			return "blocked", deps.text(player, reason, args)
		end
		local waiting = self.waiting[player]
		if waiting and waiting.city == cityId then
			return "queued", deps.text(player, "cities.queue.already")
		end
		if waiting then
			self.leaveAsync(player)
		end
		if Rules.decide(self.entries[cityId], deps.now(), config.offlineAfterSeconds) == "direct" then
			self.moving[player] = cityId
			task.spawn(self.sendAsync, player, cityId)
			return "moving", deps.text(player, "cities.moving")
		end
		if not self.enqueueAsync(player, cityId) then
			return "error", deps.text(player, "cities.err.queue")
		end
		self.pushTo(player)
		return "queued", deps.text(player, "cities.queue.joined")
	end

	function self.leaveAsync(player: any)
		local waiting = self.waiting[player]
		if waiting then
			self.waiting[player] = nil
			registry.dequeueAsync(waiting.city, player.UserId)
		end
	end

	-- O teleporte começou mas falhou no fim. Cidade cheia: entra na fila.
	function self.teleportFailed(player: any, result: Enum.TeleportResult, message: string)
		local cityId = self.moving[player]
		if cityId == nil then
			return
		end
		self.moving[player] = nil
		deps.log:warn("teleporte de %s para %s falhou: %s %s", tostring(player.Name), cityId, result.Name, message)
		if result == Enum.TeleportResult.GameFull and self.enqueueAsync(player, cityId) then
			self.notice(player, deps.text(player, "cities.queue.full"))
		else
			self.notice(player, deps.text(player, "cities.err.teleport"))
		end
		self.pushTo(player)
	end

	function self.removed(player: any)
		if self.moving[player] == nil then
			self.leaveAsync(player)
		end
		self.waiting[player] = nil
		self.moving[player] = nil
		self.notices[player] = nil
	end

	-- Uma volta: lê as cidades, chama quem tem ingresso, renova a fila e atualiza as telas.
	function self.refreshAsync()
		local entries = registry.readAllAsync()
		if entries then
			self.entries = entries
		end
		local now = deps.now()
		for player, waiting in self.waiting do
			-- Não pode mais entrar (manutenção, cidade bloqueada ou apagada): sai da fila.
			local city = Rules.find(cities(), waiting.city)
			local reason, args = nil, nil
			if city == nil then
				reason = "cities.notice.deleted"
			else
				reason, args =
					Rules.requirement(city, deps.facts(player), config.experiencedHours, maintenance() ~= nil)
			end
			if reason then
				self.leaveAsync(player)
				self.notice(player, deps.text(player, reason, args))
				continue
			end
			-- Cidade desligada (vai direto e cria) ou chegou a vez (ingresso da cidade).
			local offline = not Rules.online(self.entries[waiting.city], now, config.offlineAfterSeconds)
			if offline or registry.takeTicketAsync(player.UserId) == waiting.city then
				task.spawn(self.sendAsync, player, waiting.city)
			elseif now - waiting.renewedAt >= queueTtl() / 2 then
				if registry.renewAsync(waiting.city, player.UserId, queueTtl()) then
					waiting.renewedAt = now
				end
			end
		end
		self.pushAll()
	end

	return self
end

return Lobby
