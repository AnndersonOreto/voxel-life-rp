--!strict
-- Visual do céu e da luz ao longo do dia (funções puras, sem mexer no jogo).
-- As horas daqui são as do SOL (Clock.sunHour: nasce às 6h e se põe às 18h), não as do
-- jogo. Cada momento-chave (KEYS) diz como a luz está naquela hora; entre dois momentos a
-- cor e a intensidade mudam suavemente. O cliente aplica a cada quadro (Client/init).
-- Para mudar o visual: ajuste os valores aqui e veja no Studio com /time set <hora>.

local Look = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

export type Frame = {
	Brightness: number, -- força do sol (ou da lua)
	Ambient: Color3, -- luz em todo lugar, inclusive dentro de casa
	OutdoorAmbient: Color3, -- luz ao ar livre (à noite, quanto se enxerga longe dos postes)
	ColorShift_Top: Color3, -- cor nas superfícies viradas para o sol
	ExposureCompensation: number,
	AtmosphereColor: Color3, -- cor do horizonte
	AtmosphereDecay: Color3,
	AtmosphereGlare: number,
}

-- Momentos do dia. A noite é "escura, mas dá para ver" (decisão de 21/12): céu escuro,
-- mas a luz azulada de fora deixa andar sem lanterna, inclusive no celular.
Look.KEYS = {
	{
		hour = 0,
		frame = {
			Brightness = 0.6,
			Ambient = rgb(70, 74, 96),
			OutdoorAmbient = rgb(108, 116, 158),
			ColorShift_Top = rgb(120, 140, 200),
			ExposureCompensation = 0.35,
			AtmosphereColor = rgb(40, 52, 88),
			AtmosphereDecay = rgb(30, 36, 70),
			AtmosphereGlare = 0,
		},
	},
	{
		hour = 5.2,
		frame = {
			Brightness = 0.6,
			Ambient = rgb(70, 74, 96),
			OutdoorAmbient = rgb(108, 116, 158),
			ColorShift_Top = rgb(120, 140, 200),
			ExposureCompensation = 0.35,
			AtmosphereColor = rgb(40, 52, 88),
			AtmosphereDecay = rgb(30, 36, 70),
			AtmosphereGlare = 0,
		},
	},
	{ -- amanhecer rosado
		hour = 6.2,
		frame = {
			Brightness = 1.6,
			Ambient = rgb(110, 98, 108),
			OutdoorAmbient = rgb(170, 140, 150),
			ColorShift_Top = rgb(255, 160, 140),
			ExposureCompensation = 0.1,
			AtmosphereColor = rgb(250, 180, 170),
			AtmosphereDecay = rgb(170, 120, 150),
			AtmosphereGlare = 0.4,
		},
	},
	{
		hour = 8,
		frame = {
			Brightness = 2.6,
			Ambient = rgb(120, 120, 130),
			OutdoorAmbient = rgb(150, 152, 165),
			ColorShift_Top = rgb(255, 240, 215),
			ExposureCompensation = 0,
			AtmosphereColor = rgb(200, 225, 245),
			AtmosphereDecay = rgb(120, 160, 200),
			AtmosphereGlare = 0,
		},
	},
	{
		hour = 16.6,
		frame = {
			Brightness = 2.6,
			Ambient = rgb(120, 120, 130),
			OutdoorAmbient = rgb(150, 152, 165),
			ColorShift_Top = rgb(255, 240, 215),
			ExposureCompensation = 0,
			AtmosphereColor = rgb(200, 225, 245),
			AtmosphereDecay = rgb(120, 160, 200),
			AtmosphereGlare = 0,
		},
	},
	{ -- pôr do sol laranja
		hour = 17.9,
		frame = {
			Brightness = 1.6,
			Ambient = rgb(115, 96, 96),
			OutdoorAmbient = rgb(185, 135, 115),
			ColorShift_Top = rgb(255, 140, 70),
			ExposureCompensation = 0.1,
			AtmosphereColor = rgb(255, 170, 120),
			AtmosphereDecay = rgb(190, 100, 110),
			AtmosphereGlare = 0.5,
		},
	},
	{
		hour = 18.7,
		frame = {
			Brightness = 0.6,
			Ambient = rgb(70, 74, 96),
			OutdoorAmbient = rgb(108, 116, 158),
			ColorShift_Top = rgb(120, 140, 200),
			ExposureCompensation = 0.35,
			AtmosphereColor = rgb(40, 52, 88),
			AtmosphereDecay = rgb(30, 36, 70),
			AtmosphereGlare = 0,
		},
	},
}

-- Configuração do lugar: o script do jogo não pode mudar estas (só o Studio). Ficam
-- salvas no lugar; o servidor confere no começo e avisa no console se estiverem diferentes.
-- Na oficial: Lighting → LightingStyle = Soft e PrioritizeLightingQuality ligado (checklist).
Look.PLACE = {
	LightingStyle = Enum.LightingStyle.Soft, -- visual achatado, combina com o low poly
	PrioritizeLightingQuality = true,
}

-- O que não muda com a hora. O servidor aplica no começo (vale igual na DEV e na oficial).
Look.LIGHTING = {
	GlobalShadows = true,
	ShadowSoftness = 0.2,
	GeographicLatitude = 23, -- o sol passa um pouco inclinado: sombras mais bonitas ao meio-dia
	EnvironmentDiffuseScale = 0.6,
	EnvironmentSpecularScale = 0.15, -- quase sem reflexo: cores lisas
}

-- Névoa leve: a ilha (~3.200 studs) aparece inteira do alto da montanha.
Look.ATMOSPHERE = { Density = 0.18, Offset = 0.05, Haze = 0.6 }
Look.CLOUDS = { Cover = 0.55, Density = 0.7, Color = rgb(255, 255, 255) }
-- Efeitos que vêm no lugar novo do Studio e borravam o longe.
Look.DISABLE = { "DepthOfField" }

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

local function mix(a: Frame, b: Frame, t: number): Frame
	local out = {} :: any
	for key, value in a :: any do
		local other = (b :: any)[key]
		if typeof(value) == "Color3" then
			out[key] = (value :: Color3):Lerp(other, t)
		else
			out[key] = value + (other - value) * t
		end
	end
	return out :: Frame
end

-- Como a luz fica com o sol nessa hora (0–24, hora do sol).
function Look.at(hour: number): Frame
	local keys = Look.KEYS
	hour = hour % 24
	for index = #keys, 1, -1 do
		local key = keys[index]
		if hour >= key.hour then
			local nextKey = keys[index + 1] or { hour = keys[1].hour + 24, frame = keys[1].frame }
			local t = (hour - key.hour) / (nextKey.hour - key.hour)
			return mix(key.frame, nextKey.frame, smooth(t))
		end
	end
	return keys[1].frame
end

return Look
