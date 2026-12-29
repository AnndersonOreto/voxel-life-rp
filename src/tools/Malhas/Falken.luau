--!strict
-- Falken GT9: cupê esportivo de motor traseiro, faróis redondos e teto que desce até a cauda.

local Carroceria = require(script.Parent.Carroceria)
local Malha = require(script.Parent.Malha)

local Falken = {}

Falken.ESCALA = 3.35

local M = Enum.Material
Falken.TINTAS = {
	pintura = { cor = Color3.fromRGB(178, 22, 18), material = M.SmoothPlastic, brilho = 0.02 },
	preto = { cor = Color3.fromRGB(22, 23, 26), material = M.SmoothPlastic },
	vidro = { cor = Color3.fromRGB(28, 34, 42), material = M.SmoothPlastic, transparencia = 0.35, brilho = 0.12 },
	interior = { cor = Color3.fromRGB(38, 38, 42), material = M.SmoothPlastic },
	banco = { cor = Color3.fromRGB(120, 78, 50), material = M.SmoothPlastic },
	pneu = { cor = Color3.fromRGB(26, 26, 28), material = M.SmoothPlastic },
	aro = { cor = Color3.fromRGB(196, 200, 206), material = M.SmoothPlastic, brilho = 0.12 },
	disco = { cor = Color3.fromRGB(96, 98, 104), material = M.SmoothPlastic },
	farol = { cor = Color3.fromRGB(236, 243, 250), material = M.SmoothPlastic, brilho = 0.15 },
	luz = { cor = Color3.fromRGB(255, 250, 235), material = M.Neon },
	lanterna = { cor = Color3.fromRGB(220, 24, 28), material = M.Neon },
	placa = { cor = Color3.fromRGB(236, 236, 232), material = M.SmoothPlastic },
} :: { [string]: Malha.Tinta }

local FICHA: Carroceria.Ficha = {
	frente = -2.2,
	tras = 2.3,
	eixos = { -1.22, 1.24 },
	roda = { 0.335, 0.35 },
	pneu = { 0.25, 0.31 },
	arco = 0.045,
	saia = {
		{ -2.2, 0.29 },
		{ -2.1, 0.2 },
		{ -1.9, 0.165 },
		{ -1, 0.165 },
		{ 1.6, 0.18 },
		{ 2.05, 0.22 },
		{ 2.3, 0.36 },
	},
	ombro = {
		{ -2.2, 0.5 },
		{ -2.16, 0.6 },
		{ -2.06, 0.71 },
		{ -1.9, 0.79 },
		{ -1.65, 0.83 },
		{ -1.25, 0.845 },
		{ -0.75, 0.845 },
		{ 0, 0.86 },
		{ 0.75, 0.895 },
		{ 1.25, 0.925 },
		{ 1.7, 0.905 },
		{ 2.02, 0.84 },
		{ 2.2, 0.77 },
		{ 2.3, 0.7 },
	},
	centro = {
		{ -2.2, 0.49 },
		{ -2.12, 0.57 },
		{ -1.95, 0.64 },
		{ -1.65, 0.705 },
		{ -1.25, 0.77 },
		{ -0.85, 0.84 },
		{ 0, 0.86 },
		{ 1.2, 0.93 },
		{ 1.7, 0.93 },
		{ 2.02, 0.87 },
		{ 2.2, 0.785 },
		{ 2.3, 0.71 },
	},
	largura = {
		{ -2.2, 0.5 },
		{ -2.14, 0.67 },
		{ -2, 0.8 },
		{ -1.7, 0.885 },
		{ -1.2, 0.915 },
		{ -0.6, 0.9 },
		{ 0, 0.895 },
		{ 0.5, 0.905 },
		{ 0.9, 0.93 },
		{ 1.25, 0.945 },
		{ 1.7, 0.92 },
		{ 2, 0.855 },
		{ 2.2, 0.73 },
		{ 2.3, 0.6 },
	},
	perfil = { { 0, 0.94 }, { 0.15, 0.975 }, { 0.45, 1 }, { 0.7, 0.985 }, { 0.88, 0.94 }, { 1, 0.865 } },
	estacoes = {
		-2.2,
		-2.17,
		-2.12,
		-2.05,
		-1.95,
		-1.82,
		-1.7,
		-0.75,
		-0.6,
		-0.4,
		-0.2,
		0,
		0.2,
		0.4,
		0.55,
		0.7,
		1.72,
		1.82,
		1.92,
		2.02,
		2.1,
		2.17,
		2.23,
		2.27,
		2.3,
	},
	cabine = {
		buraco = { -0.7, 1.05 },
		cinta = 0.03,
		friso = 0.055,
		teto = {
			{ -0.88, 0.835 },
			{ -0.6, 0.985 },
			{ -0.3, 1.14 },
			{ -0.04, 1.25 },
			{ 0.12, 1.288 },
			{ 0.32, 1.3 },
			{ 0.6, 1.28 },
			{ 0.95, 1.205 },
			{ 1.35, 1.075 },
			{ 1.75, 0.95 },
			{ 2, 0.875 },
		},
		alto = {
			{ -0.88, 0.8 },
			{ -0.6, 0.945 },
			{ -0.3, 1.095 },
			{ -0.04, 1.2 },
			{ 0.12, 1.236 },
			{ 0.32, 1.246 },
			{ 0.6, 1.222 },
			{ 0.95, 1.14 },
			{ 1.35, 1.02 },
			{ 1.75, 0.905 },
			{ 2, 0.84 },
		},
		base = {
			{ -0.88, 0.72 },
			{ -0.4, 0.755 },
			{ 0.1, 0.765 },
			{ 0.6, 0.74 },
			{ 1, 0.67 },
			{ 1.4, 0.58 },
			{ 2, 0.5 },
		},
		canto = {
			{ -0.88, 0.7 },
			{ -0.4, 0.61 },
			{ -0.04, 0.565 },
			{ 0.3, 0.555 },
			{ 0.8, 0.53 },
			{ 1.4, 0.49 },
			{ 2, 0.46 },
		},
		puxa = { { -0.88, 0.26 }, { -0.04, 0.12 }, { 0.3, 0 }, { 2, 0 } },
		estacoes = {
			-0.88,
			-0.82,
			-0.66,
			-0.5,
			-0.34,
			-0.18,
			-0.06,
			0.04,
			0.18,
			0.32,
			0.46,
			0.52,
			0.66,
			0.78,
			0.92,
			1.06,
			1.2,
			1.34,
			1.42,
			1.5,
			1.56,
			1.62,
			1.68,
			1.74,
			1.8,
			1.9,
			2,
		},
		parabrisa = { -0.82, -0.06 },
		janelas = { { -0.66, 0.46 }, { 0.52, 1.2 } },
		coluna = { 0.46, 0.52 },
		vigia = { 0.78, 1.42 },
		grade = { 1.5, 1.74 },
	},
	detalhes = function(c)
		local o = c.obra
		for _, s in { -1, 1 } do
			-- farol oval deitado no para-lama
			local z = -1.99
			local p = c.capo(z, 0.8)
			local sobe = (c.capo(z + 0.1, 0.8) - c.capo(z - 0.1, 0.8)).Unit
			local frente = Vector3.new(s * 0.14, sobe.Z, -sobe.Y - 0.1).Unit
			local cf = CFrame.lookAlong(Vector3.new(s * p.X, p.Y, p.Z), frente)
			Malha.elipsoide(o, "preto", cf, Vector3.new(0.128, 0.158, 0.02), 24, 6)
			Malha.elipsoide(o, "farol", cf * CFrame.new(0, 0, -0.008), Vector3.new(0.114, 0.143, 0.032), 24, 6)
			for _, q in { { -0.045, 0.05 }, { 0.045, 0.05 }, { -0.045, -0.05 }, { 0.045, -0.05 } } do
				Malha.elipsoide(o, "luz", cf * CFrame.new(q[1], q[2], -0.026), Vector3.new(0.024, 0.026, 0.02), 8, 4)
			end
			-- retrovisor
			Malha.elipsoide(o, "pintura", CFrame.new(s * 0.95, 0.95, -0.44), Vector3.new(0.11, 0.062, 0.05), 12, 6)
			Malha.caixa(o, "preto", CFrame.new(s * 0.85, 0.895, -0.42), Vector3.new(0.14, 0.03, 0.05))
			-- maçaneta
			local x = c.lado(0.32, 0.74)
			Malha.caixa(o, "pintura", CFrame.new(s * (x + 0.006), 0.74, 0.32), Vector3.new(0.02, 0.028, 0.17))
			-- escapamento
			local tubo = CFrame.new(s * 0.3, 0.33, 2.29) * CFrame.Angles(0, math.rad(-90), 0)
			Malha.torno(o, "aro", tubo, { { -0.05, 0.055 }, { 0.05, 0.055 }, { 0.05, 0.043 } }, 14)
			Malha.torno(o, "preto", tubo, { { 0.045, 0.045 }, { 0.045, 0 } }, 14, Vector3.xAxis)
			-- entradas de ar laterais e luz do dia
			local a, b = s * 0.42, s * 0.74
			c.placa("preto", math.min(a, b), math.max(a, b), 0.29, 0.42, -1)
			c.placa("luz", math.min(a, b), math.max(a, b), 0.45, 0.468, -1, 0.012)
		end
		c.placa("preto", -0.34, 0.34, 0.31, 0.38, -1)
		-- barra de luz de ponta a ponta
		c.placa("preto", -0.77, 0.77, 0.655, 0.735, 1, 0.006)
		c.placa("lanterna", -0.76, 0.76, 0.68, 0.71, 1, 0.014)
		c.placa("preto", -0.56, 0.56, 0.38, 0.46, 1)
		Malha.caixa(o, "placa", CFrame.new(0, 0.56, 2.31), Vector3.new(0.4, 0.12, 0.02))
		c.risco(
			"preto",
			{ { -0.6, 0.83 }, { -0.62, 0.6 }, { -0.52, 0.27 }, { 0.42, 0.27 }, { 0.6, 0.55 }, { 0.56, 0.86 } },
			0.012
		)
	end,
}

function Falken.obra(): Malha.Obra
	return Carroceria.fazer(FICHA)
end

function Falken.montar(cf: CFrame): (Model, number)
	local o = Falken.obra()
	local modelo = Malha.montar(o, Falken.TINTAS, Falken.ESCALA, cf)
	modelo.Name = "FalkenGT9"
	return modelo, Malha.triangulos(o)
end

return Falken
