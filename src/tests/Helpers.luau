--!strict
-- Ajudantes para os testes dos módulos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Localization = require(ReplicatedStorage.Shared.Core.Localization)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Helpers = {}

-- Carrega uma cópia nova de um ModuleScript. Use para módulos com estado (como os runtimes),
-- para o teste não mexer no módulo que o jogo está usando nem herdar estado de outro teste.
function Helpers.requireFresh(moduleScript: ModuleScript): any
	local copy = moduleScript:Clone()
	copy.Name = `{moduleScript.Name}__teste`
	copy.Parent = moduleScript.Parent -- mantém os require relativos (script.Parent) funcionando
	local ok, result = pcall(require, copy)
	copy:Destroy()
	if not ok then
		error(result, 2)
	end
	return result
end

export type FakeNet = {
	handlers: { [string]: (...any) -> ...any },
	listeners: { [string]: (...any) -> () },
	fired: { { any } }, -- { nome, jogador, ... } de fire()
	firedAll: { { any } }, -- { nome, ... } de fireAll()
	handle: (self: FakeNet, name: string, handler: (...any) -> ...any) -> (),
	on: (self: FakeNet, name: string, handler: (...any) -> ()) -> (),
	fire: (self: FakeNet, name: string, ...any) -> (),
	fireAll: (self: FakeNet, name: string, ...any) -> (),
	invoke: (self: FakeNet, name: string, ...any) -> ...any,
}

-- Um ctx.net falso: guarda os handlers registrados e o que o módulo enviou.
-- Para simular o cliente: net.handlers.NomeDoRemote(jogadorFalso, ...).
function Helpers.makeNet(): FakeNet
	local net = {
		handlers = {},
		listeners = {},
		fired = {},
		firedAll = {},
	} :: FakeNet
	function net.handle(self: FakeNet, name: string, handler: (...any) -> ...any)
		self.handlers[name] = handler
	end
	function net.on(self: FakeNet, name: string, handler: (...any) -> ())
		self.listeners[name] = handler
	end
	function net.fire(self: FakeNet, name: string, ...: any)
		table.insert(self.fired, { name, ... })
	end
	function net.fireAll(self: FakeNet, name: string, ...: any)
		table.insert(self.firedAll, { name, ... })
	end
	function net.invoke(self: FakeNet, name: string, ...: any): ...any
		local handler = self.handlers[name]
		assert(handler, `FakeNet: nenhum handler para {name}`)
		return handler(...)
	end
	return net
end

-- Um ctx completo para chamar init/start de um módulo nos testes.
-- overrides troca qualquer campo (ex.: { config = {...}, getModule = function(nome) ... end }).
-- Os textos vêm só do Locale do manifesto (sem a tabela do Roblox).
function Helpers.makeContext(manifest: Types.Manifest, overrides: { [string]: any }?): Types.Context & { net: FakeNet }
	local config = table.clone(manifest.Config or {})
	local texts = Localization.contextFunctions(Localization.new({ manifest }))
	local ctx = {
		name = manifest.name,
		side = "Server",
		manifest = manifest,
		config = config,
		configChanged = Signal.new(),
		log = Logger.new(manifest.name),
		net = Helpers.makeNet(),
		getModule = function(name: string): any
			error(`getModule("{name}") não foi preparado neste teste`)
		end,
		text = texts.text,
		plural = texts.plural,
		language = texts.language,
		languageChanged = texts.languageChanged,
	}
	local writable: any = ctx
	for key, value in overrides or {} do
		writable[key] = value
	end
	return writable
end

-- Uma fonte de configuração falsa para o Loader (no lugar do LiveConfig).
--   local source = Helpers.fakeConfigSource({ Economy = { salary = 200 } })
--   source.data.Economy = { salary = 300 }; source.changed:Fire()   -- "publicou" um ajuste
function Helpers.fakeConfigSource(initial: { [string]: any }?): any
	local source = { data = initial or {}, changed = Signal.new(), refreshes = 0 }
	function source.read(name: string): any
		return source.data[name]
	end
	function source.setLocal(name: string, key: string, value: any)
		source.data[name] = source.data[name] or {}
		source.data[name][key] = value
		source.changed:Fire()
	end
	function source.clearLocal(name: string, key: string?)
		if key and source.data[name] then
			source.data[name][key] = nil
		else
			source.data[name] = nil
		end
		source.changed:Fire()
	end
	function source.refresh()
		source.refreshes += 1
		source.changed:Fire()
	end
	return source
end

-- Um jogador falso, para testar handlers sem um jogador de verdade.
-- Um jogador falso. Language e LocaleId decidem o idioma (padrão: pt-br).
function Helpers.fakePlayer(fields: { [string]: any }?): any
	local player = { Name = "Testador", DisplayName = "Testador", UserId = 1, LocaleId = "pt-br" }
	for key, value in fields or {} do
		player[key] = value
	end
	function player.GetAttribute(self: any, name: string): any
		return if name == Localization.ATTRIBUTE then self.Language else nil
	end
	return player
end

-- Uma tabela de localização falsa: { [idioma] = { [chave] = texto } }. Conta os reloads.
function Helpers.fakeTextSource(entries: { [string]: { [string]: string } }?): any
	local source = { entries = entries or {}, reloads = 0 }
	function source.format(language: string, key: string, args: { [string]: string }): string?
		local texts = source.entries[language]
		local template = texts and texts[key]
		if template == nil then
			return nil
		end
		-- Como o tradutor do Roblox: variável sem valor é erro.
		local filled = string.gsub(template, "{([%w_]+)}", function(name: string): string
			local value = args[name]
			if value == nil then
				error(`falta o valor de {name}`)
			end
			return value
		end)
		return filled
	end
	function source.reload(): (boolean, string?)
		source.reloads += 1
		return true, nil
	end
	return source
end

return Helpers
