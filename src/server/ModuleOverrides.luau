--!strict
-- Liga e desliga módulos pelo comando /module enable|disable|reset, sem republicar.
-- Fica salvo no banco (DataStore "Nucleo", chave "Modulos") e vale para os servidores que
-- iniciarem depois: um módulo não liga nem desliga no meio de um servidor rodando.

local DataStoreService = game:GetService("DataStoreService")

local ModuleOverrides = {}

ModuleOverrides.STORE = "Nucleo"
ModuleOverrides.KEY = "Modulos"

function ModuleOverrides.new(store: any?)
	local self = {}
	local cached: { [string]: boolean } = {}

	local function getStore(): any
		return store or DataStoreService:GetDataStore(ModuleOverrides.STORE)
	end

	-- Lê o que foi salvo (no início do servidor). Falha = segue sem mudanças.
	function self.loadAsync(): { [string]: boolean }
		local ok, value = pcall(function()
			return getStore():GetAsync(ModuleOverrides.KEY)
		end)
		cached = if ok and type(value) == "table" then value else {}
		return table.clone(cached)
	end

	function self.current(): { [string]: boolean }
		return table.clone(cached)
	end

	-- value: true (ligar), false (desligar) ou nil (voltar ao padrão do código).
	function self.setAsync(moduleName: string, value: boolean?): (boolean, string?)
		local ok, result = pcall(function()
			return getStore():UpdateAsync(ModuleOverrides.KEY, function(old: any)
				local map = if type(old) == "table" then old else {}
				map[moduleName] = value
				return map
			end)
		end)
		if not ok then
			return false, tostring(result)
		end
		cached = if type(result) == "table" then result else cached
		return true, nil
	end

	-- Junta as chaves do código (ModuleSwitches) com o que foi salvo.
	function self.merge(switches: { [string]: boolean }): { [string]: boolean }
		local merged = table.clone(switches)
		for name, value in cached do
			merged[name] = value
		end
		return merged
	end

	return self
end

return ModuleOverrides
