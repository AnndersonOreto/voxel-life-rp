--!strict
-- O que é um uniforme, e os que ainda não têm o módulo da profissão. Cores: os nomes de
-- Style.World. As peças (colete, quepe, jaleco...) são blocos presos ao corpo, no estilo dos
-- manequins da Agência; quem monta é Server/Pieces.
--
-- Quando o módulo da profissão existir, ele declara o seu com Outfit.define("medico", {...})
-- e o daqui sai.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)

local Uniforms = {}

export type Uniform = {
	title: string, -- chave de texto com o nome
	shirt: string,
	pants: string,
	shoes: string,
	shortSleeves: boolean?, -- antebraço de fora
	gloves: string?,
	belt: string?,
	vest: string?, -- colete com bolsos
	coat: string?, -- jaleco aberto na frente
	tie: string?,
	hat: string?, -- "quepe", "bone" ou "capacete"
	hatColor: string?,
	badge: boolean?, -- distintivo no peito
	radio: boolean?,
	stethoscope: boolean?,
}

Uniforms.HATS = { "quepe", "bone", "capacete" }
local COLORS = { "shirt", "pants", "shoes", "gloves", "belt", "vest", "coat", "tie", "hatColor" }
local REQUIRED = { shirt = true, pants = true, shoes = true }

-- O uniforme está bem descrito? Devolve o problema ou nil.
function Uniforms.check(uniform: any): string?
	if type(uniform) ~= "table" or type(uniform.title) ~= "string" then
		return "precisa de title (chave de texto)"
	end
	for _, field in COLORS do
		local color = uniform[field]
		if color == nil then
			if REQUIRED[field] then
				return `precisa de {field}`
			end
		elseif (Style.World :: any)[color] == nil then
			return `{field}: cor desconhecida: {tostring(color)}`
		end
	end
	if uniform.hat ~= nil and not table.find(Uniforms.HATS, uniform.hat) then
		return `hat: chapéu desconhecido: {tostring(uniform.hat)}`
	end
	return nil
end

Uniforms.LIST = {
	medico = {
		title = "outfit.uniform.medico",
		shirt = "ciano",
		pants = "ciano",
		shoes = "branco",
		coat = "branco",
		stethoscope = true,
	},
	policial = {
		title = "outfit.uniform.policial",
		shirt = "azul",
		pants = "preto",
		shoes = "preto",
		belt = "preto",
		vest = "preto",
		hat = "quepe",
		hatColor = "azul",
		badge = true,
		radio = true,
	},
} :: { [string]: Uniform }

return Uniforms
