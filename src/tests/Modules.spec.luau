--!strict
-- Contrato de TODOS os módulos do jogo: cada manifesto em ReplicatedStorage.Modules
-- precisa passar aqui. Vale para os módulos que ainda vão ser criados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfigLayer = require(ReplicatedStorage.Shared.Core.ConfigLayer)
local Text = require(ReplicatedStorage.Shared.Core.Text)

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

	-- Nenhuma chave de texto repetida entre módulos, nenhum idioma estranho.
	t.test("textos sem conflito entre módulos", function()
		local _, _, problems = Text.catalog(manifests)
		expect.deepEqual(problems, {})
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

			-- Os textos existem nos dois idiomas.
			t.test("mesmos textos em pt-br e en", function()
				local locale = manifest.Locale or {}
				local ptBr = locale["pt-br"] or {}
				local en = locale.en or {}
				for key in ptBr do
					expect.truthy(en[key], `falta em en: {key}`)
				end
				for key in en do
					expect.truthy(ptBr[key], `falta em pt-br: {key}`)
				end
			end)

			-- Toda chave começa com o nome do módulo ("hello."), para não colidir com outro.
			t.test("chaves de texto com o prefixo do módulo", function()
				local prefix = Text.prefixFor(manifest.name)
				for _, texts in manifest.Locale or {} do
					for key in texts do
						expect.truthy(string.sub(key, 1, #prefix) == prefix, `{key} devia começar com {prefix}`)
					end
				end
			end)

			-- O mesmo texto tem as mesmas variáveis nos dois idiomas.
			t.test("mesmas variáveis em pt-br e en", function()
				local locale = manifest.Locale or {}
				local ptBr = locale["pt-br"] or {}
				local en = locale.en or {}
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
				for _, texts in manifest.Locale or {} do
					for key in texts do
						local base = string.match(key, "^(.+)%.one$") or string.match(key, "^(.+)%.zero$")
						if base then
							expect.truthy(texts[base .. ".other"], `{key} sem {base}.other`)
						end
					end
				end
			end)

			-- Descrições de permissões e comandos são chaves de texto que existem.
			t.test("permissões e comandos com texto", function()
				local ptBr = (manifest.Locale or {})["pt-br"] or {}
				for node, key in manifest.Permissions or {} do
					expect.truthy(ptBr[key], `permissão {node}: falta o texto {key}`)
				end
				for name, command in manifest.Commands or {} do
					expect.truthy(ptBr[command.description], `/{name}: falta o texto {command.description}`)
				end
			end)

			-- Todo comando usa uma permissão declarada.
			t.test("comandos usam permissões declaradas", function()
				local permissions = manifest.Permissions or {}
				for name, command in manifest.Commands or {} do
					expect.truthy(
						permissions[command.permission],
						`/{name} usa {command.permission}, que não foi declarada`
					)
				end
			end)
		end)
	end
end
