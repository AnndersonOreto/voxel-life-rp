--!strict
-- Os sons de cada piso. Tudo do acervo gratuito do Roblox (Pro Sound Effects); o nome de cada
-- gravação está ao lado. Um passo junta uma gravação de cada camada: a pisada e a textura.
--
-- Cada gravação: número, onde a batida começa, quanto dura (em segundos) e a força dela, medida
-- com GetWaveformAsync. A força iguala o volume entre as gravações.
--
-- O dono escolheu cada som ouvindo, em 26/12/2026.

export type Take = { asset: number, from: number, to: number, volume: number }
export type Layer = { takes: { Take }, pitch: number }

local Sounds = {}

local LEVEL = 0.045 -- a força de um passo normal

local function layer(volume: number, pitch: number, list: { { number } }): Layer
	local takes = {}
	for index, raw in list do
		takes[index] = {
			asset = raw[1],
			from = raw[2],
			to = raw[2] + raw[3],
			volume = math.min(LEVEL / raw[4] * volume, 10),
		}
	end
	return { takes = takes, pitch = pitch }
end

-- "Foot Stomp": a pisada, grave e curta.
local STOMP = {
	{ 9114523161, 0, 0.1, 0.144 },
	{ 9114523345, 0, 0.12, 0.075 },
	{ 9114523351, 0, 0.12, 0.063 },
	{ 9114523358, 0, 0.12, 0.091 },
	{ 9114523612, 0, 0.1, 0.155 },
	{ 9114523629, 0, 0.1, 0.084 },
}
-- "Rocks Dirt Impacts In Ground": terra solta.
local SOIL = {
	{ 9118686201, 0.02, 0.12, 0.03 },
	{ 9118686853, 0.01, 0.16, 0.02 },
	{ 9118687440, 0, 0.13, 0.028 },
	{ 9118686408, 0, 0.1, 0.109 },
	{ 9118688017, 0.01, 0.1, 0.028 },
}

Sounds.LIST = {
	-- Folhagem: "Foliage Movement" e "Giant Leaves".
	grama = {
		layer(0.5, 0.95, STOMP),
		layer(0.8, 1, {
			{ 9114518070, 0.33, 0.28, 0.12 },
			{ 9114518070, 0.88, 0.3, 0.243 },
			{ 9114576499, 1.22, 0.3, 0.083 },
			{ 9114517229, 0, 0.16, 0.028 },
		}),
	},
	terra = { layer(0.6, 0.9, STOMP), layer(0.8, 0.9, SOIL) },
	-- "Sand Slide".
	areia = {
		layer(0.3, 0.8, STOMP),
		layer(0.9, 0.95, {
			{ 9118771206, 0.04, 0.32, 0.012 },
			{ 9118771226, 0.05, 0.24, 0.022 },
			{ 9118771226, 0.28, 0.25, 0.031 },
		}),
	},
	-- Pisada com um pouco de grão: "Gravel Hits" e "Rocks Dirt Impacts In Ground".
	asfalto = {
		layer(0.9, 1.1, STOMP),
		layer(0.2, 1.1, {
			{ 9114657439, 0, 0.12, 0.091 },
			{ 9114657434, 0, 0.12, 0.099 },
			{ 9118686201, 0.02, 0.12, 0.03 },
		}),
	},
	-- Pisada seca com um toque de pedra: "Rock Impacts".
	calcada = {
		layer(0.8, 1.2, STOMP),
		layer(0.35, 0.9, {
			{ 9118622780, 0, 0.08, 0.11 },
			{ 9118626089, 0, 0.08, 0.187 },
			{ 9118623491, 0, 0.08, 0.233 },
		}),
	},
	-- Assoalho abafado: "Wood Grab Muted Thuds".
	madeira = {
		layer(1.1, 1.05, {
			{ 9120880067, 0, 0.14, 0.048 },
			{ 9120880314, 0, 0.14, 0.04 },
			{ 9120880575, 0, 0.12, 0.072 },
			{ 9120880755, 0, 0.14, 0.084 },
			{ 9120880810, 0, 0.14, 0.062 },
		}),
	},
	-- "Robot Footsteps Metal Sparks" e "Metal Squeak Below".
	metal = {
		layer(0.3, 1, STOMP),
		layer(0.7, 0.95, {
			{ 9118246309, 0, 0.12, 0.26 },
			{ 9118246310, 0, 0.12, 0.233 },
			{ 9118247614, 0, 0.13, 0.161 },
			{ 9118247616, 0.07, 0.16, 0.102 },
		}),
	},
	-- Tênis: "Rubber Mat Hits Drops Impacts" e "Body Pat Muted".
	interno = {
		layer(0.8, 1.2, {
			{ 9118732410, 0, 0.1, 0.224 },
			{ 9118734229, 0.08, 0.1, 0.156 },
			{ 9113531981, 0, 0.08, 0.046 },
			{ 9113531986, 0, 0.09, 0.045 },
		}),
	},
	-- "Rock Hits Rock On Rock".
	pedra = {
		layer(0.5, 1, STOMP),
		layer(0.7, 0.8, {
			{ 9118608628, 0, 0.1, 0.316 },
			{ 9118608685, 0, 0.1, 0.311 },
			{ 9118608925, 0, 0.1, 0.27 },
			{ 9118608946, 0, 0.1, 0.245 },
			{ 9118609285, 0, 0.1, 0.226 },
		}),
	},
	-- Água na canela: "Water Wading Walking Through Shallow Pool".
	agua = {
		layer(0.9, 1, {
			{ 9120609652, 0.4, 0.55, 0.066 },
			{ 9120609628, 1.2, 0.6, 0.079 },
			{ 9120609739, 0.45, 0.55, 0.022 },
		}),
	},
	-- Quase só o abafado: "Body Pat Muted".
	tapete = {
		layer(0.4, 0.85, STOMP),
		layer(0.4, 0.9, {
			{ 9113531981, 0, 0.08, 0.046 },
			{ 9113531986, 0, 0.09, 0.045 },
		}),
	},
} :: { [string]: { Layer } }

return Sounds
