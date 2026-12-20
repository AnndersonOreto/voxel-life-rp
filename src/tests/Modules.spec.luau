--!strict
-- Contrato de TODOS os módulos do jogo: cada manifesto em ReplicatedStorage.Modules
-- precisa passar aqui. Vale para os módulos que ainda vão ser criados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Commands = require(ReplicatedStorage.Shared.Core.Commands)
local ConfigLayer = require(ReplicatedStorage.Shared.Core.ConfigLayer)
local Text = require(ReplicatedStorage.Shared.Core.Text)

local Groups = require(ServerScriptService.Server.Permissions.Groups)
local Nodes = require(ServerScriptService.Server.Permissions.Nodes)

return function(t)
	local expect = t.expect

	local manifests = {}
	for _, child in ReplicatedStorage.Modules:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(manifests, require(child) :: any)
		end
	end
	table.sort(manifests, function(a, b)
		return a.name < b.name
	end)

	-- Textos de todos os módulos: src/shared/Lang/pt_br.txt e en_us.txt.
	local catalog, fileProblems = Text.load(ReplicatedStorage.Shared.Lang)
	local ptBr, en = catalog["pt-br"], catalog.en

	t.describe("textos", function()
		-- Formato certo, sem chave repetida e com os dois arquivos.
		t.test("arquivos de idioma sem erro", function()
			expect.deepEqual(fileProblems, {})
		end)

		-- Toda chave existe nos dois idiomas.
		t.test("mesmas chaves em pt-br e en", function()
			for key in ptBr do
				expect.truthy(en[key], `falta em en_us.txt: {key}`)
			end
			for key in en do
				expect.truthy(ptBr[key], `falta em pt_br.txt: {key}`)
			end
		end)

		-- O mesmo texto tem as mesmas variáveis nos dois idiomas.
		t.test("mesmas variáveis em pt-br e en", function()
			for key, text in ptBr do
				if en[key] then
					local a = table.concat(Text.params(text), ", ")
					local b = table.concat(Text.params(en[key]), ", ")
					expect.truthy(a == b, `{key}: pt-br usa [{a}] e en usa [{b}]`)
				end
			end
		end)

		-- Plural completo: quem tem .one ou .zero tem .other.
		t.test("plurais completos", function()
			for _, texts in catalog do
				for key in texts do
					local base = string.match(key, "^(.+)%.one$") or string.match(key, "^(.+)%.zero$")
					if base then
						expect.truthy(texts[base .. ".other"], `{key} sem {base}.other`)
					end
				end
			end
		end)

		-- Toda chave começa com o nome de um módulo ("hello.") ou com "core.".
		t.test("toda chave pertence a um módulo", function()
			local prefixes = { "core." }
			for _, manifest in manifests do
				table.insert(prefixes, Text.prefixFor(manifest.name))
			end
			for _, key in Text.keys(catalog) do
				local owned = false
				for _, prefix in prefixes do
					if string.sub(key, 1, #prefix) == prefix then
						owned = true
						break
					end
				end
				expect.truthy(owned, `{key} não começa com o nome de nenhum módulo`)
			end
		end)
	end)

	for _, manifest in manifests do
		t.describe(manifest.name, function()
			-- Regras de config coerentes com os padrões.
			t.test("ConfigRules válidas", function()
				expect.equal(ConfigLayer.validateRules(manifest.Config, manifest.ConfigRules), nil)
			end)

			-- Todo valor de config tem descrição: é o que o dono lê no painel do Roblox.
			t.test("todo valor de Config tem descrição", function()
				local rules = manifest.ConfigRules or {}
				for key in manifest.Config or {} do
					local rule = rules[key]
					expect.truthy(rule and rule.description, `{manifest.name}.{key} sem description em ConfigRules`)
				end
			end)

			-- Descrições de permissões e comandos são chaves de texto que existem.
			t.test("permissões e comandos com texto", function()
				for node, spec in manifest.Permissions or {} do
					expect.truthy(ptBr[spec.description], `permissão {node}: falta o texto {spec.description}`)
				end
				for name, command in manifest.Commands or {} do
					Commands.walk(name, command, function(names, chain)
						local node = chain[#chain]
						local label = "/" .. table.concat(names, " ")
						expect.truthy(ptBr[node.description], `{label}: falta o texto {node.description}`)
						for _, spec in node.args or {} do
							if spec.label then
								expect.truthy(ptBr[spec.label], `{label}: falta o texto {spec.label}`)
							end
						end
					end)
				end
			end)

			-- Nós no formato modulo.acao, do próprio módulo, com grupo padrão que existe.
			t.test("permissões bem declaradas", function()
				local prefix = string.lower(manifest.name) .. "."
				for node, spec in manifest.Permissions or {} do
					expect.truthy(Nodes.valid(node), `{node}: use letras minúsculas, números e _ separados por ponto`)
					expect.truthy(
						string.sub(node, 1, #prefix) == prefix,
						`{node}: os nós de {manifest.name} começam com {prefix}`
					)
					expect.equal(type(spec), "table")
					expect.truthy(
						spec.default == nil or (Groups.STANDARD[spec.default] ~= nil and spec.default ~= Groups.OWNER),
						`{node}: default {tostring(spec.default)} não é um grupo padrão (sem default = só o dono)`
					)
				end
			end)

			-- Comandos bem formados, todos com uma permissão declarada pelo módulo.
			t.test("comandos bem declarados", function()
				local permissions = manifest.Permissions or {}
				for name, command in manifest.Commands or {} do
					local problem = Commands.validate(name, command, permissions)
					expect.falsy(problem, problem)
				end
			end)
		end)
	end
end
