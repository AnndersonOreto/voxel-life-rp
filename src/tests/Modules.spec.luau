--!strict
-- Contrato de TODOS os módulos do jogo: cada manifesto em ReplicatedStorage.Modules
-- precisa passar aqui. Vale para os módulos que ainda vão ser criados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfigLayer = require(ReplicatedStorage.Shared.Core.ConfigLayer)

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
