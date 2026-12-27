--!strict
-- Tipos do contrato de módulo. Todo módulo do jogo segue este formato.
--
-- Um módulo tem até três partes (veja src/modules/README.md):
--   Shared/init.luau  -> o MANIFESTO (obrigatório): nome, dependências, Config,
--                        Permissions, Commands, DataSchema e Remotes.
--   Os textos do módulo ficam em src/shared/Lang (pt_br.txt e en_us.txt), com o prefixo
--   do módulo ("hello.").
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

-- Uma permissão declarada no manifesto.
export type PermissionSpec = {
	description: string, -- chave de texto (src/shared/Lang)
	-- Menor grupo que recebe a permissão (os de cima herdam): "default" (todo jogador),
	-- "vip", "ajudante", "moderador", "coordenador" ou "administrador". Sem default,
	-- só o dono tem.
	default: string?,
}

-- Um comando (e seus subcomandos). Formato completo em src/shared/Core/Commands.
export type CommandSpec = {
	description: string, -- chave de texto (src/shared/Lang)
	permission: string?, -- nó de permissão; sem ele, vale o do comando de cima
	aliases: { string }?,
	args: { any }?,
	subcommands: { [string]: CommandSpec }?,
	city: boolean?, -- aceita [-c cidade]
	log: boolean?, -- vai para o histórico da staff
}

-- Regra de um valor de configuração (ConfigRules no manifesto). O tipo vem do valor padrão.
export type ConfigRule = {
	description: string?, -- o que o valor faz, em português (aparece no painel do Roblox)
	min: number?, -- números: mínimo aceito
	max: number?, -- números: máximo aceito
	integer: boolean?, -- números: só inteiros
	oneOf: { any }?, -- só estes valores são aceitos
	private: boolean?, -- não vai para o cliente (ex.: limites do anti-trapaça)
	restart: boolean?, -- não muda ao vivo: vale no próximo início do servidor
}

export type Manifest = {
	name: string,
	version: string?,
	-- Nomes dos módulos de que este depende. Carregam antes dele.
	dependencies: { string }?,
	-- Falso desliga o módulo por padrão (ModuleSwitches pode ligar).
	enabled: boolean?,
	-- Em quais lugares o módulo roda: "lobby" e/ou "city" (padrão: só "city").
	Places: { Place }?,
	-- Valores padrão de configuração. Podem ser ajustados ao vivo (veja src/modules/README.md).
	Config: { [string]: any }?,
	-- Limites de cada valor de Config. Ajuste fora da regra é ignorado e logado.
	ConfigRules: { [string]: ConfigRule }?,
	-- Nó de permissão ("modulo.acao") -> descrição e grupo padrão. Veja src/server/Permissions.
	Permissions: { [string]: PermissionSpec }?,
	-- Nome do comando -> definição. O motor de comandos vem no VOX-12.
	Commands: { [string]: CommandSpec }?,
	-- O que o módulo salva, por escopo (global, player, city), com versão e migrações.
	-- Veja src/server/Data/Schema.luau.
	DataSchema: { [string]: any }?,
	-- Nome -> definição dos remotes do módulo.
	Remotes: { [string]: RemoteSpec }?,
	-- Tipos de ponto do mapa (entregas, vendas...) com os campos de cada um. Veja
	-- src/server/Markers/Rules.luau.
	Markers: { [string]: any }?,
}

export type Side = "Server" | "Client"

-- O lugar da experiência: o Lobby (lista de cidades e fila) ou uma Cidade (o jogo).
export type Place = "lobby" | "city"

-- A cidade que este servidor roda (nil no Lobby).
export type CityInfo = { id: string, season: number }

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
	-- Lugar deste servidor ("lobby" ou "city"). nil nos testes que não informam.
	place: Place?,
	-- Cidade deste servidor (nil no Lobby e no cliente).
	city: CityInfo?,
	manifest: Manifest,
	-- Valores atuais (padrões + ajustes ao vivo). Leia na hora de usar; a tabela é atualizada no lugar.
	config: { [string]: any },
	-- Dispara (chaves: { string }) quando algum valor de config muda ao vivo.
	configChanged: any, -- Signal.Signal
	log: Logger,
	net: any, -- Net.ServerEndpoint ou Net.ClientEndpoint
	-- Devolve a API pública de uma dependência declarada no manifesto.
	getModule: (name: string) -> any,
	-- Texto de uma chave. target: um Player (idioma dele), um idioma ("en") ou nil
	-- (cliente: o jogador local; servidor: pt-br). {nome} em args é trocado pelo valor.
	text: (key: string, args: { [string]: any }?, target: any?) -> string,
	-- Plural: usa <key>.one / <key>.other (e <key>.zero, se existir) e põe count em {count}.
	plural: (key: string, count: number, args: { [string]: any }?, target: any?) -> string,
	-- Idioma de um alvo ("pt-br" ou "en"), com as mesmas regras do text.
	language: (target: any?) -> string,
	-- Dispara quando um idioma muda. Servidor: (player, idioma). Cliente: (idioma).
	languageChanged: any, -- Signal.Signal
	-- Troca o idioma. Servidor: (player, idioma). Cliente: (idioma), o do próprio jogador.
	setLanguage: (...any) -> (),
	-- Servidor: permissões. has(player, nó), limit(player, chave), rankAsync(player ou userId),
	-- outranksAsync(quem age, alvo), defineRole(nome, def), setRole(player, nome, ligado) e changed.
	-- Grupo com data para acabar (ex.: vip): expiresAt(player, grupo), expiresAtAsync(userId, grupo) e
	-- extendAsync(userId, grupo, segundos, { id, notice }). Veja src/server/Permissions.
	-- nil no cliente.
	perms: any?,
	-- Servidor: guardas contra trapaça. near(player, alvo, distância), cooldown(player, chave,
	-- segundos), flag(player, tipo, detalhe), allowTeleport(player) e exempt(player, motivo,
	-- ligado) (sem conferir o movimento, ex.: fly da staff). Veja src/server/AntiCheat.
	guard: any?,
	-- Servidor: histórico permanente (só leitura para a staff). record(ação, { player?, target?,
	-- amount?, detail? }) grava um evento importante (venda de imóvel, transação grande...).
	-- Veja src/server/Audit. nil no cliente.
	audit: any?,
	-- Servidor: painel de admin. profile(fn(alvo, quem pediu) -> { { label, value } }) acrescenta
	-- linhas à ficha do jogador; profileAsync(quem pede, nome ou ID) monta a ficha inteira (a
	-- mesma do painel). Veja src/server/Panel. nil no cliente.
	panel: any?,
	-- Servidor: o chat. canDeliver(fn(senderId, recipientId, mensagem) -> false para não
	-- entregar) e onMessage(fn(player, texto, canal)), uma vez por mensagem, com o texto SEM
	-- filtro. Veja src/server/Chat. nil no cliente.
	chat: any?,
	-- Servidor: comandos "/" do módulo. on("caminho", fn(call)) e notify(permissão, chave, args)
	-- (aviso no chat de todos neste servidor com a permissão). resolveAsync(texto) acha um jogador
	-- pelo nome ou ID, também fora do jogo: { userId, name, player? }, ou nil, a chave do erro e os
	-- argumentos. Veja src/server/Commands.
	-- Cliente: suggestAsync(texto), a dica do que falta escrever num comando, e line(texto,
	-- tipo), uma linha do sistema no chat.
	commands: any?,
	-- Servidor: os pontos do mapa do módulo (Markers do manifesto). get(tipo), all(), find(id),
	-- of(módulo, tipo), onAdded(fn), onRemoved(fn), onChanged(fn(ponto, campo)). Prontos no
	-- start. Veja src/server/Markers. nil no cliente.
	markers: any?,
	-- Servidor: o que acontece quando o jogador usa um ponto do módulo. on(tipo, { style, use,
	-- choose... }) e close(player). O núcleo mostra o NPC, o círculo, a placa ou o botão, abre o
	-- menu e confere a distância. used: sinal com o jogador a cada ação aceita, de qualquer
	-- módulo. Veja src/server/Interaction.
	-- Cliente: o botão de interação para o que não é ponto do mapa (ex.: portas).
	-- source(fn(posição, humanoid) -> oferta ou nil) e notice(texto). Veja src/client/Interaction.
	interact: any?,
	-- A HUD. Cliente: slot(encaixe) -> { set, clear, release... }, label(lugar, texto, { sub,
	-- seconds }) e clear(lugar). Servidor: label(player ou nil, lugar, chave, args, { sub,
	-- seconds }) e clear(player ou nil, lugar). Veja src/client/Hud e src/server/Hud.
	hud: any?,
	-- O celular. Cliente: app({...}), section({...}), refresh(app) e notify(texto, app). Servidor:
	-- notify(player, chave, args). Veja src/shared/Core/Phone e Notices.
	phone: any?,
	-- Servidor: compras com Robux. product(chave, { name, grant(player, recibo) -> entregou? }) diz
	-- quem entrega um produto de src/shared/Products.luau, e available(chave), se ele já existe
	-- nesta experiência. Veja src/server/Purchases. nil no cliente.
	purchases: any?,
	-- Servidor: dados salvos do módulo (só a seção dele, conforme o DataSchema).
	-- player(p), global(p), city(), onPlayerReady(fn), onCityReady(fn), saveNow(p),
	-- savedAsync(p, escopo, conferir) (grava e espera a prova),
	-- sendAsync/transactAsync (operações) e peekAsync (ler o perfil de outro jogador)...
	-- Veja src/server/Data. nil no cliente e nos servidores sem serviço de dados.
	data: any?,
}

-- Quem entrega as permissões dos módulos (o serviço de permissões do servidor).
export type PermissionProvider = {
	-- Registra as permissões do manifesto e devolve o que vai em ctx.perms. Erro se forem inválidas.
	forModule: (name: string, permissions: { [string]: PermissionSpec }?) -> any,
}

-- Quem entrega os comandos dos módulos (o motor de comandos do servidor).
export type CommandProvider = {
	forModule: (name: string, commands: { [string]: CommandSpec }?, declared: { [string]: any }?) -> any,
}

-- Quem entrega o histórico aos módulos (o serviço de histórico do servidor).
export type AuditProvider = {
	forModule: (name: string) -> any,
}

-- Quem entrega o painel de admin aos módulos (o serviço do painel no servidor).
export type PanelProvider = {
	forModule: (name: string) -> any,
}

-- O chat do servidor (src/server/Chat), visto pelo Loader.
export type ChatProvider = {
	forModule: (name: string) -> any,
}

-- Quem entrega as guardas contra trapaça (o anti-trapaça do servidor).
export type GuardProvider = {
	forModule: (name: string) -> any,
}

-- Quem entrega os dados dos módulos (o serviço de dados do servidor).
export type DataProvider = {
	-- Registra o DataSchema do módulo e devolve o que vai em ctx.data. Erro se o esquema for inválido.
	forModule: (name: string, schema: any) -> any,
}

-- De onde o servidor lê os ajustes ao vivo (LiveConfig, ou um falso nos testes).
export type ConfigSource = {
	-- Ajustes do módulo (objeto nome -> valor), ou nil se não há nenhum.
	read: (moduleName: string) -> any,
	-- Dispara quando os ajustes podem ter mudado.
	changed: any, -- Signal.Signal
	-- Ajuste só neste servidor, até ele reiniciar (usado pelo /config set).
	setLocal: (moduleName: string, key: string, value: any) -> (),
	-- Remove ajustes locais (de uma chave ou do módulo inteiro).
	clearLocal: (moduleName: string, key: string?) -> (),
	-- Busca de novo os valores publicados no Roblox (usado pelo /reload config).
	refresh: () -> (),
}

export type Runtime = {
	init: ((ctx: Context) -> ())?,
	start: ((ctx: Context) -> ())?,
	[string]: any,
}

return {}
