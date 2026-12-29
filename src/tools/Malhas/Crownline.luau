--!strict
-- Vord Crownline: o sedã grande de três volumes das viaturas americanas, preto e branco.

local Carroceria = require(script.Parent.Carroceria)
local Malha = require(script.Parent.Malha)

local Crownline = {}

Crownline.ESCALA = 3.6

local M = Enum.Material
local BRANCO = Color3.fromRGB(232, 233, 232)
Crownline.TINTAS = {
	pintura = { cor = Color3.fromRGB(17, 18, 21), material = M.SmoothPlastic, brilho = 0.02 },
	branco = { cor = BRANCO, material = M.SmoothPlastic, brilho = 0.02 },
	preto = { cor = Color3.fromRGB(28, 29, 32), material = M.SmoothPlastic },
	vidro = { cor = Color3.fromRGB(24, 30, 38), material = M.SmoothPlastic, transparencia = 0.3, brilho = 0.12 },
	interior = { cor = Color3.fromRGB(44, 44, 48), material = M.SmoothPlastic },
	banco = { cor = Color3.fromRGB(62, 62, 68), material = M.SmoothPlastic },
	pneu = { cor = Color3.fromRGB(26, 26, 28), material = M.SmoothPlastic },
	aro = { cor = Color3.fromRGB(206, 209, 214), material = M.SmoothPlastic, brilho = 0.15 },
	aroAco = { cor = Color3.fromRGB(40, 41, 45), material = M.SmoothPlastic },
	disco = { cor = Color3.fromRGB(60, 61, 66), material = M.SmoothPlastic },
	farol = { cor = Color3.fromRGB(226, 234, 242), material = M.SmoothPlastic, brilho = 0.15 },
	pisca = { cor = Color3.fromRGB(235, 140, 30), material = M.SmoothPlastic },
	lanterna = { cor = Color3.fromRGB(176, 18, 22), material = M.SmoothPlastic, brilho = 0.08 },
	sirene1 = { cor = Color3.fromRGB(255, 30, 36), material = M.Neon },
	sirene2 = { cor = Color3.fromRGB(30, 80, 255), material = M.Neon },
	placa = { cor = Color3.fromRGB(236, 236, 232), material = M.SmoothPlastic },
} :: { [string]: Malha.Tinta }

local PORTA = { -0.66, 0.3, 1.2 }

local FICHA: Carroceria.Ficha = {
	frente = -2.5,
	tras = 2.86,
	eixos = { -1.455, 1.455 },
	roda = { 0.35, 0.35 },
	pneu = { 0.235, 0.235 },
	arco = 0.05,
	aro = "aco",
	crista = 0.008,
	saia = { { -2.5, 0.34 }, { -2.42, 0.25 }, { -2.1, 0.21 }, { 2.2, 0.22 }, { 2.7, 0.3 }, { 2.86, 0.38 } },
	ombro = {
		{ -2.5, 0.72 },
		{ -2.46, 0.77 },
		{ -2.32, 0.815 },
		{ -1.9, 0.86 },
		{ -1.3, 0.9 },
		{ -0.7, 0.93 },
		{ 0, 0.955 },
		{ 1, 0.975 },
		{ 1.8, 0.985 },
		{ 2.5, 0.965 },
		{ 2.74, 0.935 },
		{ 2.82, 0.9 },
		{ 2.86, 0.85 },
	},
	centro = {
		{ -2.5, 0.73 },
		{ -2.46, 0.785 },
		{ -2.32, 0.845 },
		{ -1.9, 0.9 },
		{ -1.3, 0.94 },
		{ -0.8, 0.965 },
		{ 1.7, 1.01 },
		{ 2.5, 1 },
		{ 2.74, 0.965 },
		{ 2.82, 0.92 },
		{ 2.86, 0.86 },
	},
	largura = {
		{ -2.5, 0.8 },
		{ -2.46, 0.885 },
		{ -2.34, 0.945 },
		{ -2, 0.98 },
		{ -1.2, 0.995 },
		{ 1.2, 0.995 },
		{ 2, 0.98 },
		{ 2.55, 0.945 },
		{ 2.76, 0.9 },
		{ 2.86, 0.82 },
	},
	perfil = { { 0, 0.945 }, { 0.12, 0.98 }, { 0.45, 1 }, { 0.75, 0.985 }, { 0.92, 0.95 }, { 1, 0.9 } },
	estacoes = {
		-2.5,
		-2.49,
		-2.46,
		-2.4,
		-2.32,
		-2.2,
		-2.05,
		-1.9,
		-1,
		-0.82,
		-0.66,
		-0.4,
		-0.15,
		0.1,
		0.3,
		0.55,
		0.8,
		1,
		1.9,
		2.1,
		2.3,
		2.5,
		2.64,
		2.74,
		2.8,
		2.84,
		2.86,
	},
	pinta = function(lugar, z, j)
		if lugar == "cabine" then
			return if j >= 3 or z < 1.36 then "branco" else nil
		elseif lugar == "lado" and z > PORTA[1] and z < PORTA[3] - 0.02 then
			return "branco"
		end
		return nil
	end,
	cabine = {
		buraco = { -0.75, 1.55 },
		dentro = 0.72,
		piso = 0.4,
		bancos = { 0, 0.95 },
		cinta = 0.03,
		friso = 0.05,
		teto = {
			{ -0.98, 0.955 },
			{ -0.6, 1.14 },
			{ -0.25, 1.315 },
			{ -0.02, 1.405 },
			{ 0.25, 1.45 },
			{ 0.7, 1.46 },
			{ 1.02, 1.425 },
			{ 1.25, 1.335 },
			{ 1.6, 1.13 },
			{ 1.84, 1 },
		},
		alto = {
			{ -0.98, 0.93 },
			{ -0.6, 1.1 },
			{ -0.25, 1.27 },
			{ -0.02, 1.355 },
			{ 0.25, 1.4 },
			{ 0.7, 1.408 },
			{ 1.02, 1.375 },
			{ 1.25, 1.285 },
			{ 1.6, 1.09 },
			{ 1.84, 0.97 },
		},
		base = { { -0.98, 0.79 }, { -0.4, 0.84 }, { 0.5, 0.85 }, { 1.3, 0.82 }, { 1.84, 0.76 } },
		canto = {
			{ -0.98, 0.77 },
			{ -0.4, 0.68 },
			{ -0.02, 0.635 },
			{ 0.5, 0.63 },
			{ 1, 0.625 },
			{ 1.4, 0.66 },
			{ 1.84, 0.73 },
		},
		puxa = { { -0.98, 0.2 }, { -0.02, 0.08 }, { 0.25, 0 }, { 1.05, 0 }, { 1.84, -0.1 } },
		estacoes = {
			-0.98,
			-0.92,
			-0.74,
			-0.56,
			-0.38,
			-0.2,
			-0.05,
			0.06,
			0.2,
			0.28,
			0.36,
			0.6,
			0.85,
			1.04,
			1.1,
			1.14,
			1.24,
			1.34,
			1.48,
			1.62,
			1.72,
			1.84,
		},
		parabrisa = { -0.92, -0.05 },
		janelas = { { -0.74, 0.28 }, { 0.36, 1.04 }, { 1.1, 1.34 } },
		coluna = { 0.28, 1.1 },
		vigia = { 1.1, 1.72 },
	},
	detalhes = function(c)
		local o = c.obra
		-- frente: grade colmeia, faróis grandes e piscas nos cantos
		c.placa("preto", -0.44, 0.44, 0.54, 0.7, -1, 0.012)
		for i = -5, 5 do
			c.placa("aroAco", i * 0.078 - 0.007, i * 0.078 + 0.007, 0.545, 0.695, -1, 0.018)
		end
		for _, y in { 0.585, 0.635 } do
			c.placa("aroAco", -0.435, 0.435, y, y + 0.01, -1, 0.02)
		end
		for _, s in { -1, 1 } do
			local function par(a: number, b: number): (number, number)
				return math.min(s * a, s * b), math.max(s * a, s * b)
			end
			local a, b = par(0.47, 0.78)
			c.placa("farol", a, b, 0.55, 0.7, -1, 0.012)
			a, b = par(0.79, 0.9)
			c.placa("pisca", a, b, 0.55, 0.69, -1, 0.01)
			-- lanternas que abraçam o canto
			a, b = par(0.5, 0.88)
			c.placa("lanterna", a, b, 0.62, 0.84, 1, 0.012)
			a, b = par(0.52, 0.66)
			c.placa("farol", a, b, 0.64, 0.7, 1, 0.018)
			-- retrovisor, maçanetas e farol de busca
			Malha.elipsoide(o, "preto", CFrame.new(s * 1.06, 1.03, -0.6), Vector3.new(0.12, 0.075, 0.06), 12, 6)
			Malha.caixa(o, "preto", CFrame.new(s * 0.94, 0.985, -0.58), Vector3.new(0.16, 0.04, 0.06))
			for _, z in { 0.16, 1.02 } do
				Malha.caixa(
					o,
					"preto",
					CFrame.new(s * (c.lado(z, 0.82) + 0.008), 0.82, z),
					Vector3.new(0.024, 0.032, 0.17)
				)
			end
			Malha.elipsoide(o, "aro", CFrame.new(s * 0.87, 1.1, -0.82), Vector3.new(0.065, 0.065, 0.075), 12, 6)
			Malha.elipsoide(o, "farol", CFrame.new(s * 0.87, 1.1, -0.87), Vector3.new(0.055, 0.055, 0.04), 12, 6)
			-- quebra-mato
			Malha.caixa(o, "preto", CFrame.new(s * 0.22, 0.52, -2.64), Vector3.new(0.06, 0.5, 0.06))
			Malha.caixa(o, "preto", CFrame.new(s * 0.22, 0.4, -2.56), Vector3.new(0.05, 0.06, 0.18))
			Malha.caixa(
				o,
				"sirene" .. (if s < 0 then 1 else 2),
				CFrame.new(s * 0.33, 1.56, 0.32),
				Vector3.new(0.46, 0.085, 0.2)
			)
			Malha.caixa(o, "preto", CFrame.new(s * 0.52, 1.47, 0.32), Vector3.new(0.05, 0.1, 0.16))
			local texto = CFrame.lookAlong(Vector3.new(s * 1.012, 0.63, -0.18), Vector3.new(s, 0, 0))
			table.insert(
				o.letreiros,
				{ cf = texto, tamanho = Vector2.new(0.88, 0.2), texto = "POLICE", cor = Color3.fromRGB(20, 22, 30) }
			)
			local baixo = CFrame.lookAlong(Vector3.new(s * 1.01, 0.47, -0.18), Vector3.new(s, 0, 0))
			table.insert(o.letreiros, {
				cf = baixo,
				tamanho = Vector2.new(0.86, 0.065),
				texto = "VOXEL LIFE CITY",
				cor = Color3.fromRGB(20, 22, 30),
			})
		end
		for _, y in { 0.62, 0.42 } do
			Malha.caixa(o, "preto", CFrame.new(0, y, -2.645), Vector3.new(0.5, 0.05, 0.05))
		end
		Malha.caixa(o, "preto", CFrame.new(0, 1.505, 0.32), Vector3.new(1.16, 0.035, 0.24))
		Malha.caixa(o, "aro", CFrame.new(0, 1.56, 0.32), Vector3.new(0.18, 0.08, 0.19))
		c.barra("pintura", 0.84, 0.33, 0.5, -1, 0.05, -1.9)
		c.barra("pintura", 0.84, 0.36, 0.56, 1, 0.05, 1.9)
		c.placa("preto", -0.49, 0.49, 0.64, 0.82, 1, 0.006)
		Malha.caixa(o, "placa", CFrame.new(0, 0.73, 2.885), Vector3.new(0.36, 0.13, 0.02))
		Malha.caixa(o, "preto", CFrame.new(0.35, 1.18, 2.1), Vector3.new(0.012, 0.42, 0.012))
		c.risco("preto", { { -0.66, 0.92 }, { -0.66, 0.27 } }, 0.014)
		c.risco("preto", { { 0.3, 0.94 }, { 0.3, 0.27 } }, 0.014)
		c.risco("preto", { { 1.18, 0.96 }, { 1.18, 0.66 }, { 0.98, 0.42 }, { 0.98, 0.27 } }, 0.014)
		c.risco("preto", { { -0.66, 0.27 }, { 0.98, 0.27 } }, 0.014)
	end,
}

function Crownline.obra(): Malha.Obra
	return Carroceria.fazer(FICHA)
end

function Crownline.montar(cf: CFrame): (Model, number)
	local o = Crownline.obra()
	local modelo = Malha.montar(o, Crownline.TINTAS, Crownline.ESCALA, cf)
	modelo.Name = "VordCrownline"
	return modelo, Malha.triangulos(o)
end

return Crownline
