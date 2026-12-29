--!strict
-- As luzes de emergência e a sirene da viatura (pedido do dono em 29/12), iguais no servidor e no
-- cliente: as luzes piscam sem som, e a sirene tem três toques.

local Siren = {}

-- Os toques, do 1 ao 3. O nome é o mesmo nos dois idiomas; o som está em Client/Sounds.
Siren.TONES = { "WAIL", "YELP", "PRTY" }

-- Cada padrão: quanto dura um passo e os passos. Num passo, as 4 lâmpadas de cima e as 10 de baixo
-- do desenho da caixa; as 5 primeiras de baixo são o lado vermelho do carro, e as 5 últimas, o azul.
type Pattern = { beat: number, steps: { { string } } }
Siren.PATTERNS = {
	{
		beat = 0.28,
		steps = { { "1100", "1111100000" }, { "0011", "0000011111" } },
	},
	{
		beat = 0.11,
		steps = {
			{ "1010", "1111100000" },
			{ "0000", "0000000000" },
			{ "1010", "1111100000" },
			{ "0000", "0000000000" },
			{ "0101", "0000011111" },
			{ "0000", "0000000000" },
			{ "0101", "0000011111" },
			{ "0000", "0000000000" },
		},
	},
	{
		beat = 0.3,
		steps = { { "1111", "1111111111" }, { "0000", "0000000000" } },
	},
	{
		beat = 0.24,
		steps = {
			{ "1000", "1110000000" },
			{ "1100", "1111100000" },
			{ "0011", "0000011111" },
			{ "0001", "0000000111" },
		},
	},
} :: { Pattern }

-- O padrão guardado no carro, sempre válido.
function Siren.pattern(value: any): number
	return if type(value) == "number" and Siren.PATTERNS[value] then value else 1
end

-- O padrão vizinho; depois do último vem o primeiro.
function Siren.turn(value: any, direction: number): number
	return (Siren.pattern(value) - 1 + (if direction < 0 then -1 else 1)) % #Siren.PATTERNS + 1
end

-- O passo de agora: o número dele, as lâmpadas e se cada lado do carro está aceso.
function Siren.step(value: any, now: number): (number, string, string, boolean, boolean)
	local pattern = Siren.PATTERNS[Siren.pattern(value)]
	local index = math.floor(now / pattern.beat) % #pattern.steps + 1
	local top, low = pattern.steps[index][1], pattern.steps[index][2]
	return index, top, low, low:sub(1, 5):find("1") ~= nil, low:sub(6):find("1") ~= nil
end

return Siren
