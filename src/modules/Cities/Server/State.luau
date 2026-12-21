--!strict
-- O estado das cidades que a staff muda pelo jogo (lista com o bloqueio, manutenção e
-- whitelist), guardado no banco Cidades (chave "estado") e lembrado aqui.
--
-- Cada servidor lê ao iniciar e de novo a cada refreshSeconds. Quem muda avisa os outros
-- (deps.publish), que leem na hora. Sem lista no banco, vale a do painel de Configs (a lista
-- inicial); ela só é gravada no banco na primeira mudança.

local Rules = require(game:GetService("ReplicatedStorage").Modules.Cities.Rules)

local State = {}

export type Deps = {
	registry: any,
	-- As cidades do painel de Configs (a lista inicial).
	configCities: () -> any,
	-- Avisa os outros servidores que o estado mudou (pode falhar sem problema).
	publish: (() -> ())?,
	log: any,
}

function State.new(deps: Deps)
	local self = {
		current = Rules.state(nil, deps.configCities()),
		loaded = false,
	}
	local listeners: { (Rules.State) -> () } = {}

	local function set(raw: any)
		self.current = Rules.state(raw, deps.configCities())
		self.loaded = true
		for _, listener in listeners do
			task.spawn(listener, self.current)
		end
	end

	-- Chama fn sempre que o estado muda (lido do banco ou mudado aqui).
	function self.onChanged(fn: (Rules.State) -> ())
		table.insert(listeners, fn)
	end

	-- Lê do banco. false se a leitura falhou (fica o que já tinha).
	function self.refreshAsync(): boolean
		local raw = deps.registry.readStateAsync()
		if raw == nil then
			deps.log:warn("não consegui ler o estado das cidades; fica o último que li")
			return false
		end
		set(raw)
		return true
	end

	-- Muda o estado. change recebe uma cópia conferida e devolve o novo estado, ou
	-- (nil, chave do motivo) para recusar. Devolve (true) ou (false, chave do motivo).
	function self.updateAsync(change: (Rules.State) -> (Rules.State?, string?)): (boolean, string?)
		local refused: string? = nil
		local ok, result = deps.registry.updateStateAsync(function(raw: any): any
			local state = Rules.state(raw, deps.configCities())
			local changed, reason = change(state)
			if changed == nil then
				refused = reason or "cities.err.registry"
				return nil
			end
			refused = nil
			return Rules.pack(changed)
		end)
		if not ok then
			deps.log:warn("não consegui gravar o estado das cidades: %s", tostring(result))
			return false, "cities.err.registry"
		end
		if refused then
			return false, refused
		end
		set(result)
		if deps.publish then
			deps.publish()
		end
		return true, nil
	end

	function self.cities(): { Rules.CityDef }
		return self.current.cities
	end

	function self.find(cityId: string): Rules.CityDef?
		return Rules.find(self.current.cities, cityId)
	end

	function self.whitelisted(userId: number): boolean
		return self.current.whitelist[tostring(userId)] ~= nil
	end

	return self
end

return State
