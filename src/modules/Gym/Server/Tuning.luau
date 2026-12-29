--!strict
-- Quanto tempo sem treinar tira 1 treino (/gym loss). Vale para todas as cidades: fica no DataStore
-- "Academia", e cada servidor olha de novo de tempos em tempos.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Gym.Rules)

local Tuning = {}

Tuning.STORE = "Academia"
Tuning.KEY = "ajustes"

local function clean(value: any): number?
	local minutes = if type(value) == "table" then value.loseMinutes else nil
	if type(minutes) == "number" and minutes >= 0 and minutes <= Rules.MAX_LOSE_MINUTES then
		return minutes
	end
	return nil
end

-- store: os testes trocam.
function Tuning.new(store: any?)
	local self = {}
	local minutes: number? = nil

	local function getStore(): any
		return store or DataStoreService:GetDataStore(Tuning.STORE)
	end

	-- nil: ninguém mudou, vale a config.
	function self.loseMinutes(): number?
		return minutes
	end

	-- Lê de novo. Se o banco falhar, continua como estava e devolve o problema.
	function self.loadAsync(): string?
		local ok, value = pcall(function()
			return getStore():GetAsync(Tuning.KEY)
		end)
		if not ok then
			return tostring(value)
		end
		minutes = clean(value)
		return nil
	end

	function self.setAsync(new: number): string?
		local ok, value = pcall(function()
			return getStore():UpdateAsync(Tuning.KEY, function(old: any)
				local map = if type(old) == "table" then old else {}
				map.loseMinutes = new
				return map
			end)
		end)
		if not ok then
			return tostring(value)
		end
		minutes = clean(value)
		return nil
	end

	return self
end

return Tuning
