--!strict
-- Taurano V12: superesportivo em cunha, de chapas dobradas e motor atrás dos bancos.

local Carroceria = require(script.Parent.Carroceria)
local Malha = require(script.Parent.Malha)

local Taurano = {}

Taurano.ESCALA = 3.6

local M = Enum.Material
Taurano.TINTAS = {
	pintura = { cor = Color3.fromRGB(244, 168, 12), material = M.SmoothPlastic, brilho = 0.03 },
	preto = { cor = Color3.fromRGB(20, 21, 24), material = M.SmoothPlastic },
	vidro = { cor = Color3.fromRGB(18, 22, 28), material = M.SmoothPlastic, transparencia = 0.22, brilho = 0.14 },
	interior = { cor = Color3.fromRGB(30, 30, 34), material = M.SmoothPlastic },
	banco = { cor = Color3.fromRGB(44, 44, 50), material = M.SmoothPlastic },
	pneu = { cor = Color3.fromRGB(24, 24, 26), material = M.SmoothPlastic },
	aro = { cor = Color3.fromRGB(52, 54, 60), material = M.SmoothPlastic, brilho = 0.12 },
	disco = { cor = Color3.fromRGB(110, 112, 118), material = M.SmoothPlastic },
	cinza = { cor = Color3.fromRGB(62, 64, 70), material = M.SmoothPlastic },
	luz = { cor = Color3.fromRGB(255, 252, 240), material = M.Neon },
	lanterna = { cor = Color3.fromRGB(255, 26, 30), material = M.Neon },
	placa = { cor = Color3.fromRGB(236, 236, 232), material = M.SmoothPlastic },
} :: { [string]: Malha.Tinta }

local FICHA: Carroceria.Ficha = {
	frente = -2.4,
	tras = 2.36,
	eixos = { -1.35, 1.35 },
	roda = { 0.345, 0.36 },
	pneu = { 0.26, 0.34 },
	arco = 0.04,
	facetas = true,
	crista = 0,
	alturas = { 0, 0.22, 0.55, 0.8, 1 },
	meios = { 0.72, 0.4, 0 },
	saia = { { -2.4, 0.16 }, { -2.1, 0.13 }, { 2, 0.16 }, { 2.36, 0.32 } },
	ombro = {
		{ -2.4, 0.37 },
		{ -2.05, 0.55 },
		{ -1.5, 0.765 },
		{ -1, 0.77 },
		{ 0.3, 0.79 },
		{ 0.95, 0.86 },
		{ 1.5, 0.9 },
		{ 2.1, 0.89 },
		{ 2.36, 0.86 },
	},
	centro = {
		{ -2.4, 0.35 },
		{ -2.05, 0.49 },
		{ -1.5, 0.61 },
		{ -1.05, 0.71 },
		{ 0.3, 0.76 },
		{ 1.5, 0.9 },
		{ 2.1, 0.87 },
		{ 2.36, 0.84 },
	},
	largura = {
		{ -2.4, 0.34 },
		{ -2.24, 0.78 },
		{ -2.05, 0.9 },
		{ -1.6, 0.98 },
		{ -1.1, 0.98 },
		{ -0.4, 0.95 },
		{ 0.4, 0.96 },
		{ 0.95, 1.005 },
		{ 1.5, 1.015 },
		{ 2, 1 },
		{ 2.28, 0.94 },
		{ 2.36, 0.9 },
	},
	perfil = { { 0, 0.93 }, { 0.22, 0.985 }, { 0.55, 1 }, { 0.8, 0.955 }, { 1, 0.83 } },
	estacoes = { -2.4, -0.7, 0.62, 2.36 },
	pinta = function(lugar, z, j)
		-- a parte de baixo da traseira é preta, como o difusor
		return if lugar == "lado" and j == 1 and z > 2 then "preto" else nil
	end,
	cabine = {
		buraco = { -0.85, 0.6 },
		dentro = 0.58,
		piso = 0.24,
		bancos = { -0.02 },
		cinta = 0.02,
		friso = 0.05,
		teto = {
			{ -1.15, 0.7 },
			{ -0.2, 1.1 },
			{ 0.12, 1.136 },
			{ 0.5, 1.12 },
			{ 1, 1.035 },
			{ 1.75, 0.94 },
			{ 2.1, 0.885 },
		},
		alto = {
			{ -1.15, 0.665 },
			{ -0.2, 1.04 },
			{ 0.12, 1.075 },
			{ 0.5, 1.05 },
			{ 1, 0.965 },
			{ 1.75, 0.91 },
			{ 2.1, 0.86 },
		},
		base = { { -1.15, 0.68 }, { -0.2, 0.77 }, { 0.5, 0.75 }, { 1, 0.62 }, { 1.75, 0.54 }, { 2.1, 0.52 } },
		canto = { { -1.15, 0.66 }, { -0.2, 0.55 }, { 0.5, 0.53 }, { 1, 0.48 }, { 1.75, 0.46 }, { 2.1, 0.45 } },
		puxa = { { -1.15, 0.36 }, { -0.2, 0.14 }, { 0.12, 0 }, { 2.1, 0 } },
		estacoes = { -1.15, -1.08, -0.86, -0.26, 0.42, 0.62, 1.66, 2.1 },
		parabrisa = { -1.08, -0.2 },
		janelas = { { -0.86, 0.5 } },
		coluna = { 9, 9 },
		vigia = { 9, 9 },
		grade = { 0.62, 1.66 },
	},
	detalhes = function(c)
		local o = c.obra
		-- frente: bico em flecha com duas bocas grandes
		c.painelPonta("preto", { { 0.16, 0.2 }, { 0.8, 0.2 }, { 0.84, 0.36 }, { 0.3, 0.32 } }, -1)
		c.painelPonta("preto", { { -0.16, 0.2 }, { -0.8, 0.2 }, { -0.84, 0.36 }, { -0.3, 0.32 } }, -1)
		c.painelPonta("pintura", { { 0.5, 0.2 }, { 0.55, 0.2 }, { 0.64, 0.35 }, { 0.58, 0.345 } }, -1, 0.024)
		c.painelPonta("pintura", { { -0.5, 0.2 }, { -0.55, 0.2 }, { -0.64, 0.35 }, { -0.58, 0.345 } }, -1, 0.024)
		c.barra("preto", 0.74, 0.165, 0.2, -1, 0.06, -1.78)
		-- faróis: recorte escuro com um Y de luz
		c.painelCapo("preto", { { 0.44, -2.17 }, { 0.75, -2.12 }, { 0.75, -1.62 }, { 0.66, -1.72 } })
		c.painelCapo("luz", { { 0.5, -2.13 }, { 0.53, -2.13 }, { 0.68, -1.92 }, { 0.65, -1.92 } }, 0.022)
		c.painelCapo("luz", { { 0.72, -2.08 }, { 0.745, -2.08 }, { 0.68, -1.92 }, { 0.655, -1.92 } }, 0.022)
		c.painelCapo("luz", { { 0.655, -1.94 }, { 0.68, -1.94 }, { 0.72, -1.72 }, { 0.7, -1.72 } }, 0.022)
		-- lateral: a boca de ar atrás da porta, a saia preta e a porta
		c.painelLado("preto", { { 0.3, 0.3 }, { 0.93, 0.42 }, { 0.95, 0.78 }, { 0.66, 0.68 } })
		c.painelLado("pintura", { { 0.52, 0.42 }, { 0.93, 0.56 }, { 0.93, 0.6 }, { 0.54, 0.46 } }, 0.028)
		c.painelLado("preto", { { -0.94, 0.15 }, { 0.93, 0.17 }, { 0.93, 0.25 }, { -0.94, 0.21 } })
		c.painelLado("preto", { { -0.92, 0.46 }, { -0.66, 0.42 }, { -0.7, 0.5 }, { -0.92, 0.6 } })
		c.risco(
			"cinza",
			{ { -0.72, 0.72 }, { -0.8, 0.5 }, { -0.6, 0.27 }, { 0.24, 0.29 }, { 0.6, 0.66 }, { 0.52, 0.77 } },
			0.012
		)
		-- traseira: painel escuro, três setas de luz por lado, difusor e escape hexagonal
		c.placa("preto", -0.86, 0.86, 0.5, 0.78, 1, 0.006)
		c.painelPonta("preto", { { -0.78, 0.345 }, { 0.78, 0.345 }, { 0.84, 0.51 }, { -0.84, 0.51 } }, 1)
		for _, s in { -1, 1 } do
			for k = 0, 2 do
				local x = 0.4 + k * 0.15
				c.painelPonta(
					"lanterna",
					{ { s * x, 0.7 }, { s * (x + 0.1), 0.655 }, { s * (x + 0.1), 0.63 }, { s * x, 0.675 } },
					1,
					0.02
				)
				c.painelPonta(
					"lanterna",
					{ { s * x, 0.6 }, { s * (x + 0.1), 0.645 }, { s * (x + 0.1), 0.62 }, { s * x, 0.575 } },
					1,
					0.02
				)
			end
			-- retrovisor
			Malha.elipsoide(
				o,
				"pintura",
				CFrame.new(s * 0.99, 0.88, -0.68) * CFrame.Angles(0, s * -0.25, s * 0.12),
				Vector3.new(0.13, 0.06, 0.09),
				6,
				4
			)
			Malha.caixa(
				o,
				"preto",
				CFrame.new(s * 0.86, 0.82, -0.68) * CFrame.Angles(0, 0, s * 0.5),
				Vector3.new(0.2, 0.025, 0.06)
			)
		end
		for i = -3, 3 do
			Malha.caixa(o, "preto", CFrame.new(i * 0.2, 0.27, 2.3), Vector3.new(0.022, 0.2, 0.34))
		end
		Malha.caixa(o, "preto", CFrame.new(0, 0.2, 2.25), Vector3.new(1.5, 0.03, 0.4))
		local escape = CFrame.new(0, 0.42, 2.36) * CFrame.Angles(0, math.rad(-90), 0)
		Malha.torno(o, "cinza", escape, { { -0.1, 0.12 }, { 0.08, 0.12 }, { 0.08, 0.095 } }, 6)
		Malha.torno(o, "preto", escape, { { 0.07, 0.1 }, { 0.07, 0 } }, 6, Vector3.xAxis)
		Malha.caixa(o, "placa", CFrame.new(0, 0.66, 2.375), Vector3.new(0.36, 0.11, 0.02))
		-- lâminas em cima do motor
		for k = 0, 4 do
			local z = 0.78 + k * 0.2
			local y = 1.105 - (z - 0.5) * 0.15
			Malha.caixa(
				o,
				"pintura",
				CFrame.new(0, y, z) * CFrame.Angles(math.rad(10), 0, 0),
				Vector3.new(0.84 - k * 0.025, 0.022, 0.12)
			)
		end
		-- lâmina traseira
		Malha.caixa(
			o,
			"preto",
			CFrame.new(0, 0.9, 2.3) * CFrame.Angles(math.rad(-8), 0, 0),
			Vector3.new(1.5, 0.025, 0.2)
		)
	end,
}

function Taurano.obra(): Malha.Obra
	return Carroceria.fazer(FICHA)
end

function Taurano.montar(cf: CFrame): (Model, number)
	local o = Taurano.obra()
	local modelo = Malha.montar(o, Taurano.TINTAS, Taurano.ESCALA, cf)
	modelo.Name = "TauranoV12"
	return modelo, Malha.triangulos(o)
end

return Taurano
