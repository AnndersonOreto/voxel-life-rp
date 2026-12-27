--!strict
-- Formulários do painel de admin (funções puras): transformam o que foi preenchido no
-- texto do comando, que roda pelo mesmo caminho do chat. Usado pela tela
-- (src/client/Panel) e pelos testes.

local PanelForm = {}

-- A ordem das palavras e dos argumentos do comando. Sem action.steps (formato antigo):
-- as palavras do caminho e depois os argumentos.
local function stepsOf(action: any): { any }
	if action.steps then
		return action.steps
	end
	local steps = {}
	for _, word in string.split(action.path, " ") do
		table.insert(steps, { word = word })
	end
	for index in action.args do
		table.insert(steps, { arg = index })
	end
	return steps
end

-- Monta o texto do comando a partir dos valores do formulário. Devolve (texto, nil) ou
-- (nil, chave da tela, campo) quando falta algo. Função pura.
function PanelForm.buildCommand(action: any, values: { string }, city: string?): (string?, string?, string?)
	local function valueOf(index: number): string
		local value = string.gsub(values[index] or "", "^%s+", "")
		return (string.gsub(value, "%s+$", ""))
	end
	-- Último argumento preenchido (os opcionais vazios antes dele são um buraco).
	local last = 0
	for index, spec in action.args do
		if valueOf(index) ~= "" then
			last = index
		end
		if spec.type == "text" then
			break
		end
	end
	local parts = {}
	for _, step in stepsOf(action) do
		if step.word then
			table.insert(parts, if #parts == 0 then "/" .. step.word else step.word)
			continue
		end
		local index = step.arg
		local spec = action.args[index]
		local value = valueOf(index)
		if value == "" then
			if not spec.optional then
				return nil, "required", spec.label
			elseif index < last and spec.type == "choice" then
				continue -- o comando entende sem ela
			elseif index < last then
				return nil, "gap", spec.label
			end
			break
		end
		if spec.type == "text" then
			table.insert(parts, value)
			break
		end
		value = string.gsub(value, '"', "")
		table.insert(parts, if string.find(value, "%s") then `"{value}"` else value)
	end
	local cityValue = if city then string.gsub(city, "%s", "") else ""
	if action.city and cityValue ~= "" then
		table.insert(parts, "-c")
		table.insert(parts, cityValue)
	end
	return table.concat(parts, " "), nil, nil
end

-- Primeiro argumento <jogador> de um comando (para as ações rápidas da ficha), ou nil.
function PanelForm.playerArg(action: any): number?
	for index, spec in action.args do
		if spec.type == "player" then
			return index
		end
	end
	return nil
end

return PanelForm
