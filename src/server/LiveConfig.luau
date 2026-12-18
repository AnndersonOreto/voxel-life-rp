--!strict
-- Fonte dos ajustes ao vivo no servidor.
--
-- No painel do Roblox (Creator Hub → Configs), cada módulo tem UMA chave com o nome dele
-- (ex.: "Hello") e um objeto JSON só com o que muda: { "maxNameLength": 5 }.
-- Uma chave por módulo porque o Roblox aceita no máximo 100 chaves por experiência.
--
-- Os ajustes feitos por comando (/config set) valem só neste servidor, até ele reiniciar,
-- e vencem o valor publicado. Para valer em todos os servidores, mude no painel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local RETRY_SECONDS = 60

export type Options = {
	-- O ConfigService (ou um falso nos testes).
	service: any?,
	-- Espera entre tentativas quando o Roblox não responde. 0 desliga as novas tentativas.
	retrySeconds: number?,
}

local LiveConfig = {}

function LiveConfig.new(options: Options?): Types.ConfigSource
	local opts = options or {}
	local service = opts.service or game:GetService("ConfigService")
	local retrySeconds = opts.retrySeconds or RETRY_SECONDS
	local log = Logger.new("Config")

	local snapshot: any = nil
	local localOverrides: { [string]: { [string]: any } } = {}
	local changed = Signal.new()

	local function load(): boolean
		local ok, result = pcall(function()
			return service:GetConfigAsync()
		end)
		if not ok then
			log:warn("não foi possível ler as configurações do Roblox (%s); usando os padrões", tostring(result))
			return false
		end
		snapshot = result
		result.UpdateAvailable:Connect(function()
			local refreshed = pcall(function()
				result:Refresh()
			end)
			if refreshed then
				log:info("configurações novas recebidas do Roblox")
				changed:Fire()
			end
		end)
		return true
	end

	local function loadWithRetry()
		if load() then
			changed:Fire()
		elseif retrySeconds > 0 then
			task.delay(retrySeconds, loadWithRetry)
		end
	end

	if not load() and retrySeconds > 0 then
		task.delay(retrySeconds, loadWithRetry)
	end

	local source = {} :: Types.ConfigSource
	source.changed = changed

	function source.read(moduleName: string): any
		local published: any = nil
		if snapshot then
			local ok, value = pcall(function()
				return snapshot:GetValue(moduleName)
			end)
			if ok then
				published = value
			end
		end
		local mine = localOverrides[moduleName]
		if mine == nil then
			return published
		end
		-- Ajuste local por cima do publicado. Se o publicado não for um objeto, só o local vale.
		local merged = if type(published) == "table" then table.clone(published) else {}
		for key, value in mine do
			merged[key] = value
		end
		return merged
	end

	function source.setLocal(moduleName: string, key: string, value: any)
		localOverrides[moduleName] = localOverrides[moduleName] or {}
		localOverrides[moduleName][key] = value
		changed:Fire()
	end

	function source.clearLocal(moduleName: string, key: string?)
		local mine = localOverrides[moduleName]
		if mine == nil then
			return
		end
		if key then
			mine[key] = nil
			if next(mine) == nil then
				localOverrides[moduleName] = nil
			end
		else
			localOverrides[moduleName] = nil
		end
		changed:Fire()
	end

	function source.refresh()
		if snapshot == nil then
			loadWithRetry()
			return
		end
		local ok, problem = pcall(function()
			snapshot:Refresh()
		end)
		if not ok then
			log:warn("não foi possível atualizar as configurações (%s)", tostring(problem))
		end
		changed:Fire()
	end

	return source
end

return LiveConfig
