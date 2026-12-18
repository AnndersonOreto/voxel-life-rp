--!strict
-- Rede entre cliente e servidor. Cada módulo declara seus remotes no manifesto (Remotes)
-- e recebe um "endpoint" pronto no ctx.net:
--
--   Servidor: ctx.net:on("Evento", fn(player, ...))      ouve um evento do cliente
--             ctx.net:handle("Funcao", fn(player, ...))  responde a um pedido do cliente
--             ctx.net:fire("Evento", player, ...)         envia para um jogador
--             ctx.net:fireAll("Evento", ...)              envia para todos
--   Cliente:  ctx.net:fire("Evento", ...)  ctx.net:invoke("Funcao", ...)  ctx.net:on("Evento", fn(...))
--
-- Tudo o que chega do cliente passa pelo limite de chamadas e pela conferência de tipos
-- antes de chegar ao módulo. O que for recusado dispara Net.Rejected (para o anti-trapaça).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RateLimiter = require(script.Parent.RateLimiter)
local Signal = require(script.Parent.Signal)
local Types = require(script.Parent.Types)
local Validators = require(script.Parent.Validators)

type Logger = Types.Logger
type RemoteSpec = Types.RemoteSpec

local ROOT_NAME = "Net"
local DEFAULT_RATE_LIMIT = { limit = 10, per = 1 }
local CLIENT_WAIT_SECONDS = 30

export type ServerEndpoint = {
	on: (self: ServerEndpoint, name: string, handler: (player: Player, ...any) -> ()) -> RBXScriptConnection,
	handle: (self: ServerEndpoint, name: string, handler: (player: Player, ...any) -> ...any) -> (),
	fire: (self: ServerEndpoint, name: string, player: Player, ...any) -> (),
	fireAll: (self: ServerEndpoint, name: string, ...any) -> (),
}

export type ClientEndpoint = {
	fire: (self: ClientEndpoint, name: string, ...any) -> (),
	invoke: (self: ClientEndpoint, name: string, ...any) -> ...any,
	on: (self: ClientEndpoint, name: string, handler: (...any) -> ()) -> RBXScriptConnection,
}

local Net = {}

-- Disparado quando uma chamada do cliente é recusada: (player, módulo, remote, motivo).
Net.Rejected = Signal.new()

local allLimiters: { RateLimiter.RateLimiter } = {}

if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(player)
		for _, limiter in allLimiters do
			limiter:forget(player)
		end
	end)
end

-- Confere a definição de um remote. Erro aqui = manifesto inválido.
function Net.validateSpec(moduleName: string, remoteName: string, spec: RemoteSpec)
	local where = `{moduleName}.Remotes.{remoteName}`
	assert(spec.kind == "event" or spec.kind == "function", `{where}: kind precisa ser "event" ou "function"`)
	if spec.from ~= nil then
		assert(spec.from == "client" or spec.from == "server", `{where}: from precisa ser "client" ou "server"`)
		assert(spec.kind == "event" or spec.from == "client", `{where}: um "function" é sempre do cliente`)
	end
	for _, argType in spec.args or {} do
		assert(Validators.isKnownType(argType), `{where}: tipo desconhecido "{argType}"`)
	end
	if spec.rateLimit then
		assert(spec.rateLimit.limit > 0 and spec.rateLimit.per > 0, `{where}: rateLimit precisa ser positivo`)
	end
end

local function getSpec(specs: { [string]: RemoteSpec }, moduleName: string, name: string): RemoteSpec
	local spec = specs[name]
	if spec == nil then
		error(`{moduleName}: o remote "{name}" não está declarado no manifesto`, 3)
	end
	return spec
end

local function isFromClient(spec: RemoteSpec): boolean
	return spec.kind == "function" or spec.from ~= "server"
end

function Net.server(moduleName: string, specs: { [string]: RemoteSpec }, log: Logger): ServerEndpoint
	assert(RunService:IsServer(), "Net.server só roda no servidor")

	local root = ReplicatedStorage:FindFirstChild(ROOT_NAME)
	if root == nil then
		local folder = Instance.new("Folder")
		folder.Name = ROOT_NAME
		folder.Parent = ReplicatedStorage
		root = folder
	end
	assert(root:FindFirstChild(moduleName) == nil, `Net: já existem remotes para o módulo {moduleName}`)

	local moduleFolder = Instance.new("Folder")
	moduleFolder.Name = moduleName

	local remotes: { [string]: Instance } = {}
	local limiters: { [string]: RateLimiter.RateLimiter } = {}

	for name, spec in specs do
		Net.validateSpec(moduleName, name, spec)
		local remote: Instance = if spec.kind == "function"
			then Instance.new("RemoteFunction")
			else Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = moduleFolder
		remotes[name] = remote
		if isFromClient(spec) then
			local rate = spec.rateLimit or DEFAULT_RATE_LIMIT
			local limiter = RateLimiter.new(rate.limit, rate.per)
			limiters[name] = limiter
			table.insert(allLimiters, limiter)
		else
			-- Evento só do servidor: o cliente disparar é sinal de trapaça. Ignora e avisa.
			local serverOnly = remote :: RemoteEvent
			serverOnly.OnServerEvent:Connect(function(player: Player)
				log:debug("%s disparou %s, que só o servidor envia", player.Name, name)
				Net.Rejected:Fire(player, moduleName, name, "serverOnly")
			end)
		end
	end
	moduleFolder.Parent = root

	-- Devolve true se a chamada pode seguir.
	local function guard(name: string, spec: RemoteSpec, player: Player, ...: any): boolean
		if not limiters[name]:allow(player) then
			log:debug("chamada de %s em %s recusada: limite de chamadas", player.Name, name)
			Net.Rejected:Fire(player, moduleName, name, "rateLimit")
			return false
		end
		local ok, reason = Validators.check(spec.args or {}, { ... }, select("#", ...))
		if not ok then
			log:warn("chamada de %s em %s recusada: %s", player.Name, name, reason or "?")
			Net.Rejected:Fire(player, moduleName, name, reason)
			return false
		end
		return true
	end

	local endpoint = {} :: ServerEndpoint

	function endpoint.on(_: ServerEndpoint, name: string, handler: (Player, ...any) -> ()): RBXScriptConnection
		local spec = getSpec(specs, moduleName, name)
		assert(spec.kind == "event" and isFromClient(spec), `{moduleName}.{name}: on() é para eventos do cliente`)
		local remote = remotes[name] :: RemoteEvent
		return remote.OnServerEvent:Connect(function(player: Player, ...: any)
			if guard(name, spec, player, ...) then
				handler(player, ...)
			end
		end)
	end

	function endpoint.handle(_: ServerEndpoint, name: string, handler: (Player, ...any) -> ...any)
		local spec = getSpec(specs, moduleName, name)
		assert(spec.kind == "function", `{moduleName}.{name}: handle() é para remotes do tipo "function"`)
		local remote = remotes[name] :: RemoteFunction
		remote.OnServerInvoke = function(player: Player, ...: any): ...any
			if not guard(name, spec, player, ...) then
				return nil
			end
			local results = table.pack(pcall(handler, player, ...))
			if not results[1] then
				log:error("erro ao responder %s para %s: %s", name, player.Name, tostring(results[2]))
				return nil
			end
			return table.unpack(results, 2, results.n)
		end
	end

	function endpoint.fire(_: ServerEndpoint, name: string, player: Player, ...: any)
		local spec = getSpec(specs, moduleName, name)
		assert(spec.kind == "event", `{moduleName}.{name}: fire() é para eventos`)
		local remote = remotes[name] :: RemoteEvent
		remote:FireClient(player, ...)
	end

	function endpoint.fireAll(_: ServerEndpoint, name: string, ...: any)
		local spec = getSpec(specs, moduleName, name)
		assert(spec.kind == "event", `{moduleName}.{name}: fireAll() é para eventos`)
		local remote = remotes[name] :: RemoteEvent
		remote:FireAllClients(...)
	end

	return endpoint
end

function Net.client(moduleName: string, specs: { [string]: RemoteSpec }, _log: Logger): ClientEndpoint
	assert(RunService:IsClient(), "Net.client só roda no cliente")

	local root = ReplicatedStorage:WaitForChild(ROOT_NAME, CLIENT_WAIT_SECONDS)
	assert(root, "Net: a pasta de remotes não apareceu (o servidor carregou o núcleo?)")
	local moduleFolder = root:WaitForChild(moduleName, CLIENT_WAIT_SECONDS)
	assert(moduleFolder, `Net: os remotes do módulo {moduleName} não apareceram`)

	local remotes: { [string]: Instance } = {}
	for name in specs do
		local remote = moduleFolder:WaitForChild(name, CLIENT_WAIT_SECONDS)
		assert(remote, `Net: o remote {moduleName}.{name} não apareceu`)
		remotes[name] = remote
	end

	local endpoint = {} :: ClientEndpoint

	function endpoint.fire(_: ClientEndpoint, name: string, ...: any)
		local spec = getSpec(specs, moduleName, name)
		assert(
			spec.kind == "event" and isFromClient(spec),
			`{moduleName}.{name}: fire() no cliente é para eventos do cliente`
		)
		local remote = remotes[name] :: RemoteEvent
		remote:FireServer(...)
	end

	function endpoint.invoke(_: ClientEndpoint, name: string, ...: any): ...any
		local spec = getSpec(specs, moduleName, name)
		assert(spec.kind == "function", `{moduleName}.{name}: invoke() é para remotes do tipo "function"`)
		return (remotes[name] :: RemoteFunction):InvokeServer(...)
	end

	function endpoint.on(_: ClientEndpoint, name: string, handler: (...any) -> ()): RBXScriptConnection
		local spec = getSpec(specs, moduleName, name)
		assert(
			spec.kind == "event" and spec.from == "server",
			`{moduleName}.{name}: on() no cliente é para eventos do servidor`
		)
		return (remotes[name] :: RemoteEvent).OnClientEvent:Connect(handler)
	end

	return endpoint
end

return Net
