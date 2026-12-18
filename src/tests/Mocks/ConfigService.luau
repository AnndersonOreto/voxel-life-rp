--!strict
-- ConfigService falso: valores publicados que o teste controla.
--
--   local service = FakeConfigService.new({ Hello = { maxNameLength = 5 } })
--   service:publish("Hello", { maxNameLength = 8 })  -- como publicar no painel: avisa os snapshots
--   service:failNext("GetConfigAsync")              -- o próximo GetConfigAsync falha
--
-- Como no Roblox, o snapshot só vê o valor novo depois de Refresh().

local Signal = require(game:GetService("ReplicatedStorage").Shared.Core.Signal)

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

local FakeConfigService = {}

function FakeConfigService.new(initial: { [string]: any }?)
	local published: { [string]: any } = copy(initial or {})
	local snapshots: { any } = {}
	local failures: { [string]: number } = {}

	local service = { calls = { GetConfigAsync = 0, Refresh = 0 } }

	function service.failNext(_: any, method: string)
		failures[method] = (failures[method] or 0) + 1
	end

	local function consume(method: string)
		if (failures[method] or 0) > 0 then
			failures[method] -= 1
			error(`ConfigService falso: falha simulada em {method}`, 3)
		end
	end

	function service.GetConfigAsync(_: any)
		service.calls.GetConfigAsync += 1
		consume("GetConfigAsync")
		local view = copy(published)
		local snapshot = { UpdateAvailable = Signal.new() }
		function snapshot.GetValue(_: any, key: string): any
			return copy(view[key])
		end
		function snapshot.Refresh(_: any)
			service.calls.Refresh += 1
			consume("Refresh")
			view = copy(published)
		end
		table.insert(snapshots, snapshot)
		return snapshot
	end

	-- Publica um valor (nil apaga) e avisa todos os snapshots, como o painel do Roblox.
	function service.publish(_: any, key: string, value: any)
		published[key] = copy(value)
		for _, snapshot in snapshots do
			snapshot.UpdateAvailable:Fire()
		end
	end

	return service
end

return FakeConfigService
