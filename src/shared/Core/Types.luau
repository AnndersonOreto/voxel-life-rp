--!strict
-- Tipos do contrato de módulo. Todo módulo do jogo segue este formato.
--
-- Um módulo tem até três partes (veja src/modules/README.md):
--   Shared/init.luau  -> o MANIFESTO (obrigatório): nome, dependências, Config,
--                        Permissions, Commands, Locale, DataSchema e Remotes.
--   Server/init.luau  -> o RUNTIME do servidor: init, start e a API pública.
--   Client/init.luau  -> o RUNTIME do cliente: init, start e a API pública.

export type LogLevel = "debug" | "info" | "warn" | "error"

export type Logger = {
	prefix: string,
	debug: (self: Logger, message: string, ...any) -> (),
	info: (self: Logger, message: string, ...any) -> (),
	warn: (self: Logger, message: string, ...any) -> (),
	error: (self: Logger, message: string, ...any) -> (),
	child: (self: Logger, name: string) -> Logger,
}

-- Tipos aceitos nos argumentos de um remote. Termine com "?" para opcional.
-- "string", "number" (finito), "integer", "boolean", "table", "Instance",
-- "Vector3", "CFrame", "Color3", "EnumItem", "any".
export type ArgType = string

export type RateLimit = {
	limit: number, -- quantas chamadas
	per: number, -- em quantos segundos
}

export type RemoteSpec = {
	-- "event": mensagem sem resposta. "function": o cliente pede e o servidor responde.
	kind: "event" | "function",
	-- Quem envia um "event": "client" (o servidor valida e ouve) ou "server" (só o servidor envia).
	-- Um "function" é sempre do cliente para o servidor.
	from: ("client" | "server")?,
	-- Tipos dos argumentos que o cliente envia. Argumentos a mais são recusados.
	args: { ArgType }?,
	-- Limite de chamadas por jogador. Padrão: 10 por segundo.
	rateLimit: RateLimit?,
}

export type CommandSpec = {
	description: string, -- chave de texto (Locale)
	permission: string, -- nó de permissão, ex.: "hello.use"
	usage: string?, -- ex.: "/hello [nome]"
	aliases: { string }?,
}

export type Manifest = {
	name: string,
	version: string?,
	-- Nomes dos módulos de que este depende. Carregam antes dele.
	dependencies: { string }?,
	-- Falso desliga o módulo por padrão (ModuleSwitches pode ligar).
	enabled: boolean?,
	-- Valores padrão de configuração. O ajuste ao vivo vem no VOX-6.
	Config: { [string]: any }?,
	-- Nó de permissão -> chave de texto que descreve o nó.
	Permissions: { [string]: string }?,
	-- Nome do comando -> definição. O motor de comandos vem no VOX-12.
	Commands: { [string]: CommandSpec }?,
	-- Idioma ("pt-br", "en") -> chave -> texto.
	Locale: { [string]: { [string]: string } }?,
	-- Formato do que o módulo salva. Usado pelos perfis de dados no VOX-8.
	DataSchema: { [string]: any }?,
	-- Nome -> definição dos remotes do módulo.
	Remotes: { [string]: RemoteSpec }?,
}

export type Side = "Server" | "Client"

-- Situação de cada módulo depois do carregamento.
export type Status =
	"loaded" -- carregou e está rodando
	| "disabled" -- desligado na configuração
	| "invalid" -- manifesto ausente ou mal formado
	| "missingDependency" -- depende de um módulo que não existe
	| "dependencyUnavailable" -- depende de um módulo desligado, com falha ou em ciclo
	| "cycle" -- faz parte de um ciclo de dependências
	| "failed" -- deu erro no require, no init ou no start

-- O que o núcleo entrega para o init e o start de cada módulo.
export type Context = {
	name: string,
	side: Side,
	manifest: Manifest,
	config: { [string]: any },
	log: Logger,
	net: any, -- Net.ServerEndpoint ou Net.ClientEndpoint
	-- Devolve a API pública de uma dependência declarada no manifesto.
	getModule: (name: string) -> any,
	-- Texto do módulo no idioma padrão (pt-br). A localização completa vem no VOX-7.
	text: (key: string, args: { [string]: any }?) -> string,
}

export type Runtime = {
	init: ((ctx: Context) -> ())?,
	start: ((ctx: Context) -> ())?,
	[string]: any,
}

return {}
