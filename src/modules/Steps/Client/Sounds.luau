--!strict
-- Os sons de cada piso. Tudo do acervo gratuito do Roblox (Pro Sound Effects); o nome de cada
-- gravação está ao lado. Um passo junta uma gravação de cada camada: a pisada e a textura.
--
-- Cada gravação: número, onde a batida começa, quanto dura (em segundos) e a força dela, medida
-- com GetWaveformAsync. A força iguala o volume entre as gravações.
--
-- Os pisos com número no fim (grama2, grama3…) são as opções da pista de teste.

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
-- "Moviola Brake Hit Impacts With Shoe": sola em superfície dura.
local SHOE = {
	{ 9117022316, 0, 0.1, 0.113 },
	{ 9117022532, 0, 0.12, 0.093 },
	{ 9117022533, 0, 0.1, 0.117 },
	{ 9117022542, 0, 0.1, 0.096 },
	{ 9117022721, 0, 0.12, 0.123 },
	{ 9117022723, 0, 0.1, 0.179 },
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
	-- Grama alta e crocante: "Snow Scrape" e "Sand Slide".
	grama2 = {
		layer(0.45, 0.95, STOMP),
		layer(0.8, 0.9, {
			{ 9119316977, 0.12, 0.2, 0.076 },
			{ 9119316983, 0.13, 0.2, 0.11 },
			{ 9118771206, 0.06, 0.28, 0.012 },
		}),
	},
	-- Grama baixa sobre a terra.
	grama3 = {
		layer(0.5, 0.95, STOMP),
		layer(0.5, 0.9, SOIL),
		layer(0.45, 1.1, {
			{ 9114518070, 0.33, 0.28, 0.12 },
			{ 9114576499, 1.22, 0.3, 0.083 },
			{ 9114517229, 0, 0.16, 0.028 },
		}),
	},

	terra = { layer(0.6, 0.9, STOMP), layer(0.8, 0.9, SOIL) },
	-- Terra batida: "Rock Hit Dirt Impact".
	terra2 = {
		layer(0.4, 0.9, STOMP),
		layer(0.9, 0.8, {
			{ 9118597103, 0, 0.1, 0.301 },
			{ 9118597117, 0, 0.1, 0.167 },
			{ 9118597462, 0, 0.1, 0.32 },
			{ 9118598469, 0, 0.08, 0.378 },
			{ 9118598470, 0, 0.08, 0.195 },
		}),
	},
	-- Terra com pedrinhas: "Gravel Hits".
	terra3 = {
		layer(0.6, 0.9, STOMP),
		layer(0.7, 0.9, {
			{ 9114657439, 0, 0.12, 0.091 },
			{ 9114657434, 0, 0.12, 0.099 },
			{ 9114657456, 0.08, 0.16, 0.093 },
		}),
	},

	-- "Sand Slide".
	areia = {
		layer(0.3, 0.8, STOMP),
		layer(0.9, 0.95, {
			{ 9118771206, 0.04, 0.32, 0.012 },
			{ 9118771226, 0.05, 0.24, 0.022 },
			{ 9118771226, 0.28, 0.25, 0.031 },
		}),
	},
	-- Areia fofa: "Snowball Hits Lands Semi-Deep Snow".
	areia2 = {
		layer(0.3, 0.8, STOMP),
		layer(0.8, 0.85, {
			{ 9119310649, 0, 0.14, 0.051 },
			{ 9119310903, 0, 0.12, 0.105 },
			{ 9119310905, 0, 0.12, 0.057 },
			{ 9119310917, 0, 0.14, 0.155 },
		}),
	},
	-- Areia firme: "Sand Impacts".
	areia3 = {
		layer(0.3, 0.8, STOMP),
		layer(0.9, 0.9, {
			{ 9118768193, 0.37, 0.16, 0.045 },
			{ 9118768535, 0.38, 0.12, 0.019 },
			{ 9118768537, 0.55, 0.14, 0.185 },
		}),
	},

	-- Pisada com um pouco de grão.
	asfalto = {
		layer(0.9, 1.1, STOMP),
		layer(0.2, 1.1, {
			{ 9114657439, 0, 0.12, 0.091 },
			{ 9114657434, 0, 0.12, 0.099 },
			{ 9118686201, 0.02, 0.12, 0.03 },
		}),
	},
	-- Sola de sapato, mais grave.
	asfalto2 = { layer(0.5, 1, STOMP), layer(0.7, 0.8, SHOE) },

	calcada = { layer(0.3, 1.1, STOMP), layer(0.9, 1, SHOE) },
	-- "Robot Footsteps On Concrete": mais pesado.
	calcada2 = {
		layer(0.9, 1.15, {
			{ 9118248886, 0, 0.14, 0.208 },
			{ 9118249853, 0, 0.14, 0.248 },
			{ 9118250616, 0, 0.12, 0.205 },
			{ 9118250959, 0, 0.12, 0.254 },
		}),
	},
	-- Pisada seca com um toque de pedra: "Rock Impacts".
	calcada3 = {
		layer(0.8, 1.2, STOMP),
		layer(0.35, 0.9, {
			{ 9118622780, 0, 0.08, 0.11 },
			{ 9118626089, 0, 0.08, 0.187 },
			{ 9118623491, 0, 0.08, 0.233 },
		}),
	},

	-- "Robot Footsteps On Wood".
	madeira = {
		layer(0.9, 1, {
			{ 9125814487, 0, 0.14, 0.321 },
			{ 9125815585, 0.02, 0.12, 0.462 },
			{ 9125816969, 0, 0.16, 0.26 },
			{ 9125818083, 0, 0.14, 0.304 },
			{ 9125818080, 0.02, 0.16, 0.309 },
		}),
	},
	-- Assoalho abafado: "Wood Grab Muted Thuds".
	madeira2 = {
		layer(1.1, 1.05, {
			{ 9120880067, 0, 0.14, 0.048 },
			{ 9120880314, 0, 0.14, 0.04 },
			{ 9120880575, 0, 0.12, 0.072 },
			{ 9120880755, 0, 0.14, 0.084 },
			{ 9120880810, 0, 0.14, 0.062 },
		}),
	},
	-- Deque oco: "Wood Hit Giant Wood Beam".
	madeira3 = {
		layer(0.9, 1.3, {
			{ 9120885460, 0, 0.18, 0.206 },
			{ 9126267420, 0, 0.2, 0.185 },
			{ 9126267607, 0, 0.18, 0.255 },
		}),
		layer(0.3, 1.1, SHOE),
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
	-- Chapa fina: "Metal Thunk".
	metal2 = {
		layer(0.6, 1, STOMP),
		layer(0.7, 0.9, {
			{ 9116895367, 0, 0.14, 0.04 },
			{ 9116895615, 0, 0.12, 0.065 },
		}),
	},
	-- Passarela que balança: "Robot Footsteps Walking Slowly Metal Surface".
	metal3 = {
		layer(0.8, 1, {
			{ 9125818616, 0, 0.26, 0.243 },
			{ 9125818607, 0.06, 0.3, 0.411 },
			{ 9118263651, 0, 0.28, 0.173 },
		}),
	},

	-- Sola macia em piso liso.
	interno = { layer(0.8, 1.3, STOMP), layer(0.25, 1.3, SHOE) },
	-- Sapato social.
	interno2 = { layer(0.8, 1.35, SHOE) },
	-- Tênis: "Rubber Mat Hits Drops Impacts" e "Body Pat Muted".
	interno3 = {
		layer(0.8, 1.2, {
			{ 9118732410, 0, 0.1, 0.224 },
			{ 9118734229, 0.08, 0.1, 0.156 },
			{ 9113531981, 0, 0.08, 0.046 },
			{ 9113531986, 0, 0.09, 0.045 },
		}),
	},

	-- "Rock Impacts".
	pedra = {
		layer(0.5, 1, STOMP),
		layer(0.7, 0.85, {
			{ 9118622780, 0, 0.1, 0.11 },
			{ 9118623491, 0, 0.1, 0.233 },
			{ 9118625584, 0.04, 0.1, 0.14 },
			{ 9118626089, 0, 0.1, 0.187 },
			{ 9118628592, 0.05, 0.1, 0.314 },
		}),
	},
	-- "Rock Hits Rock On Rock".
	pedra2 = {
		layer(0.5, 1, STOMP),
		layer(0.7, 0.8, {
			{ 9118608628, 0, 0.1, 0.316 },
			{ 9118608685, 0, 0.1, 0.311 },
			{ 9118608925, 0, 0.1, 0.27 },
			{ 9118608946, 0, 0.1, 0.245 },
			{ 9118609285, 0, 0.1, 0.226 },
		}),
	},

	-- "Puddle Impact Small Footsteps".
	agua = {
		layer(0.8, 1, {
			{ 9117943083, 0, 0.3, 0.014 },
			{ 9117943121, 0, 0.3, 0.021 },
			{ 9117943735, 0, 0.3, 0.02 },
			{ 9117943981, 0, 0.3, 0.042 },
			{ 9117942768, 0, 0.3, 0.041 },
		}),
	},
	-- "Puddle Impact Big Puddle Splash Footsteps".
	agua2 = {
		layer(0.8, 1, {
			{ 9117941269, 0, 0.35, 0.019 },
			{ 9117941991, 0, 0.4, 0.027 },
			{ 9117940486, 0, 0.45, 0.029 },
			{ 9117941618, 0, 0.45, 0.022 },
			{ 9117941569, 0, 0.45, 0.044 },
		}),
	},
	-- Água na canela: "Water Wading Walking Through Shallow Pool".
	agua3 = {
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
