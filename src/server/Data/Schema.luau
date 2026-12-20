--!strict
-- Esquemas de dados dos módulos: padrões, migrações e conferência (funções puras).
--
-- Cada módulo declara no manifesto o que salva, por escopo:
--   DataSchema = {
--       version = 2,                         -- sobe a cada mudança de formato
--       player = { greetings = 0 },          -- jogador na cidade (por cidade e temporada)
--       global = { ... },                    -- global do jogador (vale em todas as cidades)
--       city = { ... },                      -- estado da cidade
--       migrations = {                       -- de (versão - 1) para a versão da chave
--           [2] = function(section, scope) section.greetings = section.count or 0; return section end,
--       },
--   }
--
-- Dentro de cada perfil salvo, cada módulo tem a sua seção, e só ele escreve nela:
--   { versions = { Hello = 2 }, modules = { Hello = { greetings = 3 } } }

local Schema = {}

export type Scope = "global" | "player" | "city"

export type DataSchema = {
	version: number?,
	global: { [string]: any }?,
	player: { [string]: any }?,
	city: { [string]: any }?,
	migrations: { [number]: (section: any, scope: Scope) -> any }?,
}

export type Root = {
	versions: { [string]: number },
	modules: { [string]: any },
	-- Operações já aplicadas neste perfil: id → os.time() (para repetir não duplicar).
	ops: { [string]: number },
	-- Avisos esperando o jogador entrar: { key, args, at }.
	notices: { any },
}

export type Outcome = {
	-- Módulos cuja seção não pode ser usada (migração falhou): o módulo recebe nil.
	failed: { [string]: string },
	-- Avisos para o console (dados de versão mais nova que o código, etc.).
	notes: { string },
}

Schema.SCOPES = { "global", "player", "city" } :: { Scope }

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value :: any do
		copy[key] = deepCopy(inner)
	end
	return (copy :: any) :: T
end
Schema.deepCopy = deepCopy

-- Preenche o que falta (chaves de texto) com os padrões, sem mexer no que já existe.
local function reconcile(target: { [any]: any }, defaults: { [any]: any })
	for key, value in defaults do
		if type(key) == "string" then
			if target[key] == nil then
				target[key] = deepCopy(value)
			elseif type(target[key]) == "table" and type(value) == "table" then
				reconcile(target[key], value)
			end
		end
	end
end
Schema.reconcile = reconcile

-- Um valor pode ser salvo? Devolve o problema (com o caminho) ou nil.
-- Aceita: texto, número finito, booleano, buffer e tabelas que são lista sem buracos
-- ou dicionário com chaves de texto.
function Schema.jsonProblem(value: any, path: string?): string?
	local where = path or "dados"
	local kind = type(value)
	if kind == "string" or kind == "boolean" or kind == "buffer" then
		return nil
	elseif kind == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return `{where}: número inválido (NaN ou infinito)`
		end
		return nil
	elseif kind ~= "table" then
		return `{where}: {typeof(value)} não pode ser salvo`
	end
	local count, stringKeys, numberKeys = 0, 0, 0
	for key, inner in value do
		count += 1
		if type(key) == "string" then
			stringKeys += 1
		elseif type(key) == "number" then
			numberKeys += 1
		else
			return `{where}: chave {typeof(key)} não pode ser salva`
		end
		local problem = Schema.jsonProblem(inner, `{where}.{tostring(key)}`)
		if problem then
			return problem
		end
	end
	if stringKeys > 0 and numberKeys > 0 then
		return `{where}: mistura lista e dicionário`
	end
	if numberKeys > 0 and #value ~= count then
		return `{where}: lista com buracos`
	end
	return nil
end

-- Confere o DataSchema de um manifesto. Devolve o problema ou nil.
function Schema.validate(schema: any): string?
	if schema == nil then
		return nil
	end
	if type(schema) ~= "table" then
		return "DataSchema precisa ser uma tabela"
	end
	local version = schema.version or 1
	if type(version) ~= "number" or version < 1 or version % 1 ~= 0 then
		return "DataSchema.version precisa ser um inteiro a partir de 1"
	end
	for key in schema do
		if key ~= "version" and key ~= "migrations" and not table.find(Schema.SCOPES, key) then
			return `DataSchema.{tostring(key)} não existe (use global, player, city, version e migrations)`
		end
	end
	for _, scope in Schema.SCOPES do
		local defaults = schema[scope]
		if defaults ~= nil then
			if type(defaults) ~= "table" then
				return `DataSchema.{scope} precisa ser uma tabela`
			end
			local problem = Schema.jsonProblem(defaults, `DataSchema.{scope}`)
			if problem then
				return problem
			end
		end
	end
	local migrations = schema.migrations
	if migrations ~= nil then
		if type(migrations) ~= "table" then
			return "DataSchema.migrations precisa ser uma tabela"
		end
		for target, migrate in migrations do
			if type(target) ~= "number" or target < 2 or target > version or target % 1 ~= 0 then
				return `DataSchema.migrations[{tostring(target)}]: a chave é a versão de destino (2 até {version})`
			end
			if type(migrate) ~= "function" then
				return `DataSchema.migrations[{target}] precisa ser uma função`
			end
		end
	end
	return nil
end

-- Garante a estrutura { versions, modules } de um perfil.
function Schema.root(data: any): Root
	local root = if type(data) == "table" then data else {}
	if type(root.versions) ~= "table" then
		root.versions = {}
	end
	if type(root.modules) ~= "table" then
		root.modules = {}
	end
	if type(root.ops) ~= "table" then
		root.ops = {}
	end
	if type(root.notices) ~= "table" then
		root.notices = {}
	end
	return root :: Root
end

-- Prepara as seções de um perfil para os módulos: cria com os padrões, migra o que
-- é de versão antiga e completa o que falta. Seções de módulos desligados ou que
-- não usam este escopo ficam intactas. Uma migração com erro deixa a seção como
-- estava e marca o módulo em outcome.failed.
function Schema.prepare(data: any, scope: Scope, schemas: { [string]: DataSchema }): (Root, Outcome)
	local root = Schema.root(data)
	local outcome: Outcome = { failed = {}, notes = {} }
	local names = {}
	for name in schemas do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local schema = schemas[name]
		local defaults = schema[scope]
		if defaults == nil then
			continue
		end
		local version = schema.version or 1
		local section = root.modules[name]
		local stored = root.versions[name]
		if type(section) ~= "table" then
			root.modules[name] = deepCopy(defaults)
			root.versions[name] = version
			continue
		end
		if type(stored) ~= "number" then
			stored = 1
		end
		if stored > version then
			table.insert(
				outcome.notes,
				`{name}: dados na versão {stored}, mas o código está na {version} (nada foi migrado)`
			)
			reconcile(section, defaults)
			continue
		end
		if stored < version then
			-- Migra numa cópia: se algo der errado, o original fica intacto.
			local working = deepCopy(section)
			local ok, problem = pcall(function()
				for target = stored + 1, version do
					local migrate = schema.migrations and schema.migrations[target]
					if migrate then
						local result = migrate(working, scope)
						if result ~= nil then
							working = result
						end
					end
				end
			end)
			if ok and type(working) ~= "table" then
				ok, problem = false, "a migração não devolveu uma tabela"
			end
			if not ok then
				outcome.failed[name] = `migração de {stored} para {version} falhou: {tostring(problem)}`
				continue
			end
			section = working
			root.modules[name] = section
			root.versions[name] = version
			table.insert(outcome.notes, `{name}: dados migrados da versão {stored} para a {version}`)
		end
		reconcile(section, defaults)
	end
	return root, outcome
end

return Schema
