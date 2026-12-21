--!strict
-- Executor de testes (ServerStorage.Tests).
--
-- Acha todo ModuleScript terminado em ".spec" (arquivos *.spec.luau) no código do jogo,
-- roda cada teste isolado e mostra um relatório no Output.
--
-- Como rodar:
--   * No Studio, marque o atributo RunOnPlay de ServerStorage.Tests e dê Play.
--   * Ou, com o jogo rodando, na Command Bar do lado do servidor:
--       require(game.ServerStorage.Tests).run()
--   * Só alguns: require(game.ServerStorage.Tests).run({ filter = "Loader" })
--
-- Formato de um arquivo de teste (Exemplo.spec.luau):
--   return function(t)
--       t.describe("grupo", function()
--           t.test("faz tal coisa", function()
--               t.expect.equal(1 + 1, 2)
--           end)
--       end)
--   end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Expect = require(script.Expect)

export type Totals = {
	run: number,
	passed: number,
	failed: number,
	failures: { string },
	seconds: number,
}

export type Context = {
	test: (name: string, fn: () -> ()) -> (),
	describe: (name: string, fn: () -> ()) -> (),
	expect: typeof(Expect),
}

export type Options = {
	filter: string?, -- só arquivos cujo nome contém este trecho
	timeout: number?, -- segundos por teste (padrão 5)
	verbose: boolean?, -- mostra também os testes que passaram
}

local DEFAULT_TIMEOUT = 5
local SPEC_SUFFIX = ".spec"

local function roots(): { Instance }
	local list: { Instance } = {}
	for _, root in
		{
			ReplicatedStorage:FindFirstChild("Shared"),
			ReplicatedStorage:FindFirstChild("Modules"),
			ServerScriptService:FindFirstChild("Server"),
			ServerScriptService:FindFirstChild("Modules"),
			ServerStorage:FindFirstChild("Tests"),
			ServerStorage:FindFirstChild("Ferramentas"),
		} :: { Instance? }
	do
		if root then
			table.insert(list, root)
		end
	end
	return list
end

local function findSpecs(filter: string?): { ModuleScript }
	local specs: { ModuleScript } = {}
	for _, root in roots() do
		for _, item in root:GetDescendants() do
			if item:IsA("ModuleScript") and string.sub(item.Name, -#SPEC_SUFFIX) == SPEC_SUFFIX then
				if filter == nil or string.find(item.Name, filter, 1, true) then
					table.insert(specs, item)
				end
			end
		end
	end
	table.sort(specs, function(a, b)
		return a:GetFullName() < b:GetFullName()
	end)
	return specs
end

-- Roda um teste numa thread própria, com tempo limite para testes que esperam (yield).
local function runOne(fn: () -> (), timeout: number): (boolean, string?)
	local done, ok, err = false, false, nil :: any
	task.spawn(function()
		ok, err = pcall(fn)
		done = true
	end)
	local waited = 0
	while not done and waited < timeout do
		waited += task.wait()
	end
	if not done then
		return false, `passou de {timeout}s`
	end
	return ok, if ok then nil else tostring(err)
end

local Tests = {}

function Tests.run(options: Options?): Totals
	local opts: Options = options or {}
	local timeout = opts.timeout or DEFAULT_TIMEOUT
	local started = os.clock()
	local totals: Totals = { run = 0, passed = 0, failed = 0, failures = {}, seconds = 0 }

	-- Silencia os logs do jogo durante os testes, para o relatório ficar legível.
	local Logger = require(ReplicatedStorage.Shared.Core.Logger)
	local previousLevel = Logger.getLevel()
	Logger.setLevel("off")

	local function fail(line: string)
		totals.failed += 1
		table.insert(totals.failures, line)
		warn(`[TESTES] FALHOU {line}`)
	end

	for _, spec in findSpecs(opts.filter) do
		local file = string.sub(spec.Name, 1, -#SPEC_SUFFIX - 1)
		local okRequire, builder = pcall(require, spec)
		if not okRequire or type(builder) ~= "function" then
			totals.run += 1
			fail(`{file}: o arquivo de teste não devolveu uma função ({tostring(builder)})`)
			continue
		end

		local prefixes: { string } = {}
		local context: Context = {
			expect = Expect,
			describe = function(name: string, fn: () -> ())
				table.insert(prefixes, name)
				fn()
				table.remove(prefixes)
			end,
			test = function(name: string, fn: () -> ())
				local fullName = table.concat(prefixes, " › ")
				fullName = if fullName == "" then name else `{fullName} › {name}`
				totals.run += 1
				local ok, message = runOne(fn, timeout)
				if ok then
					totals.passed += 1
					if opts.verbose then
						print(`[TESTES] ok {file} › {fullName}`)
					end
				else
					fail(`{file} › {fullName}: {message}`)
				end
			end,
		}

		local okBuild, buildError = pcall(builder, context)
		if not okBuild then
			totals.run += 1
			fail(`{file}: erro ao montar os testes: {tostring(buildError)}`)
		end
	end

	Logger.setLevel(previousLevel)

	totals.seconds = os.clock() - started
	local summary = string.format(
		"[TESTES] %d rodados, %d passaram, %d falharam (%.2fs)",
		totals.run,
		totals.passed,
		totals.failed,
		totals.seconds
	)
	if totals.failed == 0 then
		print(`{summary} ✅`)
	else
		warn(`{summary} ❌`)
	end
	return totals
end

return Tests
