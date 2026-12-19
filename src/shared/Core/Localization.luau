--!strict
-- Localização: o texto certo, no idioma de cada jogador.
--
-- De onde vem cada texto, nesta ordem:
--   1. Tabela de localização do Roblox (Creator Hub → Localization), se a chave estiver lá
--      naquele idioma. É onde o dono edita os textos sem mexer no código.
--   2. Locale do manifesto do módulo (o texto do código, versionado e testado).
--   3. O mesmo texto em pt-br (idioma de origem), se faltar no idioma pedido.
--   4. A própria chave, e um aviso no console (aparece no /lang missing).
--
-- Idioma de cada jogador: atributo "Language" no Player ("pt-br" ou "en"). O servidor
-- coloca o idioma da conta ao entrar, e o jogador troca pelo app de Configurações
-- (remote Core.SetLanguage). A troca vale na hora: ctx.languageChanged dispara.

local Players = game:GetService("Players")

local Logger = require(script.Parent.Logger)
local Net = require(script.Parent.Net)
local Signal = require(script.Parent.Signal)
local Text = require(script.Parent.Text)
local Types = require(script.Parent.Types)

type Manifest = Types.Manifest
type Logger = Types.Logger
type TextSource = Types.TextSource

local ATTRIBUTE = "Language"
local CORE_NET = "Core"
local CORE_REMOTES: { [string]: Types.RemoteSpec } = {
	SetLanguage = { kind = "event", from = "client", args = { "string" }, rateLimit = { limit = 5, per = 10 } },
}

local Localization = {}
Localization.ATTRIBUTE = ATTRIBUTE

export type Localizer = {
	catalog: Text.Catalog,
	owners: { [string]: string },
	problems: { string },
	-- Servidor: (player, idioma). Cliente: (idioma) do jogador local.
	changed: Signal.Signal,
	source: TextSource?,
	unknown: { [string]: boolean },
	log: Logger,

	resolve: (self: Localizer, language: string, key: string, args: { [string]: any }?) -> string?,
	format: (self: Localizer, language: string, key: string, args: { [string]: any }?) -> string,
	plural: (self: Localizer, language: string, key: string, count: number, args: { [string]: any }?) -> string,
	missing: (self: Localizer) -> { string },
	reload: (self: Localizer) -> (boolean, string?),
}

local LocalizerClass = {}
LocalizerClass.__index = LocalizerClass

-- Texto de uma chave num idioma, ou nil se nem a tabela nem o código têm.
function LocalizerClass.resolve(self: Localizer, language: string, key: string, args: { [string]: any }?): string?
	local source = self.source
	if source then
		local ok, fromTable = pcall(source.format, language, key, Text.stringArgs(args))
		if ok and type(fromTable) == "string" then
			return fromTable
		end
	end
	local template = self.catalog[language] and self.catalog[language][key]
	if template then
		return Text.fill(template, args)
	end
	return nil
end

function LocalizerClass.format(self: Localizer, language: string, key: string, args: { [string]: any }?): string
	local chosen = if Text.isSupported(language) then language else Text.DEFAULT_LANGUAGE
	local text = self:resolve(chosen, key, args)
	if text == nil and chosen ~= Text.DEFAULT_LANGUAGE then
		text = self:resolve(Text.DEFAULT_LANGUAGE, key, args)
	end
	if text then
		return text
	end
	if not self.unknown[key] then
		self.unknown[key] = true
		self.log:warn("texto sem chave: %s (aparece como a própria chave)", key)
	end
	return key
end

-- Plural: escolhe <chave>.zero / .one / .other pela quantidade, que vira a variável {count}.
function LocalizerClass.plural(
	self: Localizer,
	language: string,
	key: string,
	count: number,
	args: { [string]: any }?
): string
	local withCount: { [string]: any } = table.clone(args or {})
	withCount.count = count
	local chosen = if Text.isSupported(language) then language else Text.DEFAULT_LANGUAGE
	for _, candidate in Text.pluralKeys(key, count) do
		local text = self:resolve(chosen, candidate, withCount)
			or self:resolve(Text.DEFAULT_LANGUAGE, candidate, withCount)
		if text then
			return text
		end
	end
	return self:format(chosen, key .. ".other", withCount)
end

-- Chaves sem texto em algum idioma, e chaves usadas no código que não existem.
function LocalizerClass.missing(self: Localizer): { string }
	local lines = {}
	for _, key in Text.keys(self.catalog) do
		-- Variáveis de exemplo, para a tabela do Roblox aceitar o texto.
		local sample: { [string]: any } = {}
		for _, texts in self.catalog do
			if texts[key] then
				for _, name in Text.params(texts[key]) do
					sample[name] = `\{{name}\}`
				end
			end
		end
		for _, language in Text.LANGUAGES do
			if self:resolve(language, key, sample) == nil then
				table.insert(lines, `{language}: falta {key}`)
			end
		end
	end
	local unknown = {}
	for key in self.unknown do
		table.insert(unknown, key)
	end
	table.sort(unknown)
	for _, key in unknown do
		table.insert(lines, `chave usada no código sem texto: {key}`)
	end
	for _, problem in self.problems do
		table.insert(lines, problem)
	end
	return lines
end

function LocalizerClass.reload(self: Localizer): (boolean, string?)
	local source = self.source
	if source == nil then
		return false, "este servidor não usa a tabela de localização"
	end
	return source.reload()
end

export type Options = {
	-- A tabela de localização do Roblox (CloudText), ou um falso nos testes.
	source: TextSource?,
	log: Logger?,
}

function Localization.new(manifests: { Manifest }, options: Options?): Localizer
	local catalog, owners, problems = Text.catalog(manifests)
	local log = (options and options.log) or Logger.new("Lang")
	for _, problem in problems do
		log:warn("textos: %s", problem)
	end
	local self = {
		catalog = catalog,
		owners = owners,
		problems = problems,
		changed = Signal.new(),
		source = options and options.source,
		unknown = {},
		log = log,
	}
	return (setmetatable(self, LocalizerClass) :: any) :: Localizer
end

-- Idioma de um alvo: um idioma ("en"), um Player (atributo Language, senão o idioma
-- da conta) ou nil (padrão do lado: no cliente, o jogador local; no servidor, pt-br).
function Localization.languageOf(target: any): string
	if type(target) == "string" then
		return if Text.isSupported(target) then target else Text.normalize(target)
	end
	if target == nil then
		target = Players.LocalPlayer
		if target == nil then
			return Text.DEFAULT_LANGUAGE
		end
	end
	local ok, chosen = pcall(function()
		return target:GetAttribute(ATTRIBUTE)
	end)
	if ok and Text.isSupported(chosen) then
		return chosen
	end
	local okLocale, localeId = pcall(function()
		return target.LocaleId
	end)
	return Text.normalize(if okLocale and type(localeId) == "string" then localeId else nil)
end

-- As funções de texto que vão no ctx de cada módulo.
function Localization.contextFunctions(localizer: Localizer)
	return {
		text = function(key: string, args: { [string]: any }?, target: any?): string
			return localizer:format(Localization.languageOf(target), key, args)
		end,
		plural = function(key: string, count: number, args: { [string]: any }?, target: any?): string
			return localizer:plural(Localization.languageOf(target), key, count, args)
		end,
		language = function(target: any?): string
			return Localization.languageOf(target)
		end,
		languageChanged = localizer.changed,
	}
end

-- Controle do idioma no servidor (usado pelo app de Configurações e pelos comandos /lang).
export type LanguageControl = {
	-- Troca o idioma de um jogador. Devolve false e o motivo se for recusado.
	set: (player: Player, language: string) -> (boolean, string?),
	-- Chaves sem tradução e chaves usadas sem texto (/lang missing).
	missing: () -> { string },
	-- Busca de novo a tabela de localização (/lang reload). Pode esperar.
	reload: () -> (boolean, string?),
}

-- Servidor: põe o idioma da conta em quem entra e aceita a troca pelo cliente.
function Localization.serve(localizer: Localizer, log: Logger): LanguageControl
	local function set(player: Player, language: string): (boolean, string?)
		if not Text.isSupported(language) then
			return false, `idioma desconhecido: {language} (use {table.concat(Text.LANGUAGES, " ou ")})`
		end
		if player:GetAttribute(ATTRIBUTE) ~= language then
			player:SetAttribute(ATTRIBUTE, language)
			localizer.changed:Fire(player, language)
		end
		return true, nil
	end

	local function onPlayer(player: Player)
		if not Text.isSupported(player:GetAttribute(ATTRIBUTE)) then
			player:SetAttribute(ATTRIBUTE, Text.normalize(player.LocaleId))
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	local net = Net.server(CORE_NET, CORE_REMOTES, log)
	net:on("SetLanguage", function(player: Player, language: string)
		local ok, problem = set(player, language)
		if not ok then
			log:info("%s pediu um idioma recusado: %s", player.Name, tostring(problem))
		end
	end)

	return {
		set = set,
		missing = function(): { string }
			return localizer:missing()
		end,
		reload = function(): (boolean, string?)
			return localizer:reload()
		end,
	}
end

-- Cliente: avisa quando o idioma do jogador local muda e permite pedir a troca.
export type ClientLanguage = {
	-- Pede ao servidor para trocar o idioma (o app de Configurações usa isto).
	request: (language: string) -> (),
}

function Localization.follow(localizer: Localizer, log: Logger): ClientLanguage
	local player = Players.LocalPlayer
	local current = Localization.languageOf(player)
	player:GetAttributeChangedSignal(ATTRIBUTE):Connect(function()
		local language = Localization.languageOf(player)
		if language ~= current then
			current = language
			localizer.changed:Fire(language)
		end
	end)
	local net = Net.client(CORE_NET, CORE_REMOTES, log)
	return {
		request = function(language: string)
			net:fire("SetLanguage", language)
		end,
	}
end

return Localization
