--!strict
-- Carros de enfeite (sem motor) para a vitrine da Concessionária, a Oficina e o que mais
-- precisar: seis modelos inventados, montados pelas medidas da ficha, e o guincho.
-- A frente fica em -Z e as rodas tocam em y = 0. Sem marca nem logotipo de verdade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local ESCURO = World.preto:Lerp(World.cinza, 0.3)
local CROMO = World.cinzaClaro:Lerp(World.branco, 0.6)
local LUZ = World.quartzo

local Carros = {}

export type Ficha = {
	nome: string,
	tipo: string,
	classe: string, -- "popular" ou "luxo"
	cor: Color3,
	meia: number, -- meia largura
	comp: number, -- comprimento
	chao: number, -- vão livre
	roda: number, -- diâmetro
	aro: Color3,
	eixos: { number }, -- z do eixo da frente e do de trás
	nariz: number, -- altura do bico
	capo: number, -- altura do capô no para-brisa
	cintura: number, -- altura das portas
	mala: number, -- altura da traseira
	frente: number, -- z em que o para-brisa começa
	teto: { number }, -- z0, z1 do teto
	tras: number, -- z em que o vidro de trás acaba
	alto: number, -- altura do teto
	cacamba: boolean?,
	aerofolio: boolean?,
	bagageiro: boolean?,
}

Carros.FICHAS = {
	pixel = {
		nome = "Pixel",
		tipo = "Hatch",
		classe = "popular",
		cor = World.vermelho,
		meia = 3.1,
		comp = 13,
		chao = 0.9,
		roda = 2.4,
		aro = CROMO,
		eixos = { -4.1, 4.1 },
		nariz = 2.6,
		capo = 3.2,
		cintura = 3.4,
		mala = 3.4,
		frente = -3.2,
		teto = { -1, 4.6 },
		tras = 6.1,
		alto = 5.7,
	},
	aurora = {
		nome = "Aurora",
		tipo = "Sedã",
		classe = "popular",
		cor = World.cinzaClaro:Lerp(World.branco, 0.45),
		meia = 3.3,
		comp = 15.6,
		chao = 0.9,
		roda = 2.5,
		aro = CROMO,
		eixos = { -4.9, 4.8 },
		nariz = 2.6,
		capo = 3.2,
		cintura = 3.4,
		mala = 3.45,
		frente = -3.2,
		teto = { -0.8, 3.2 },
		tras = 5.4,
		alto = 5.6,
	},
	serrano = {
		nome = "Serrano",
		tipo = "SUV",
		classe = "popular",
		cor = World.verde:Lerp(World.cinza, 0.35),
		meia = 3.5,
		comp = 15.2,
		chao = 1.3,
		roda = 3,
		aro = World.cinzaClaro,
		eixos = { -4.8, 4.7 },
		nariz = 3.5,
		capo = 4,
		cintura = 4.2,
		mala = 4.2,
		frente = -3.4,
		teto = { -1.6, 6.4 },
		tras = 7.3,
		alto = 7,
		bagageiro = true,
	},
	rancho = {
		nome = "Rancho",
		tipo = "Picape",
		classe = "popular",
		cor = World.azul:Lerp(World.azulClaro, 0.3),
		meia = 3.6,
		comp = 17,
		chao = 1.4,
		roda = 3.1,
		aro = World.cinza,
		eixos = { -5.5, 5.2 },
		nariz = 3.6,
		capo = 4.1,
		cintura = 4.3,
		mala = 4.3,
		frente = -3.9,
		teto = { -2.2, 1.6 },
		tras = 2.3,
		alto = 7,
		cacamba = true,
	},
	imperador = {
		nome = "Imperador",
		tipo = "Sedã de luxo",
		classe = "luxo",
		cor = World.preto:Lerp(World.azul, 0.12),
		meia = 3.6,
		comp = 17.2,
		chao = 0.8,
		roda = 2.8,
		aro = World.latao:Lerp(World.branco, 0.25),
		eixos = { -5.7, 5.3 },
		nariz = 3,
		capo = 3.5,
		cintura = 3.65,
		mala = 3.6,
		frente = -3.5,
		teto = { -0.8, 3.7 },
		tras = 6.2,
		alto = 5.8,
	},
	relampago = {
		nome = "Relâmpago GT",
		tipo = "Esportivo",
		classe = "luxo",
		cor = World.amarelo,
		meia = 3.6,
		comp = 15,
		chao = 0.55,
		roda = 2.7,
		aro = ESCURO,
		eixos = { -4.8, 4.7 },
		nariz = 1.7,
		capo = 2.8,
		cintura = 3,
		mala = 3.1,
		frente = -2.8,
		teto = { 0.2, 2.4 },
		tras = 5.8,
		alto = 4.6,
		aerofolio = true,
	},
} :: { [string]: Ficha }

local function roda(o: Kit.Obra, f: Ficha, s: number, z: number)
	local x = s * (f.meia - 0.42)
	local r = o.cf * CFrame.new(x, f.roda / 2, z)
	Pecas.cilindro(o.pai, "Pneu", f.roda, 1.05, r, ESCURO, Mat.built, false)
	Pecas.cilindro(o.pai, "Calota", f.roda * 0.64, 1.12, r, f.aro, Mat.built, false)
	Pecas.cilindro(o.pai, "Cubo", f.roda * 0.2, 1.18, r, ESCURO, Mat.built, false)
	for i = 0, 2 do
		local raio = o:em(CFrame.new(x + s * 0.57, f.roda / 2, z) * CFrame.Angles(i * math.pi / 3, 0, 0))
		raio:enfeite("Raio", -0.03, 0.03, -f.roda * 0.3, f.roda * 0.3, -0.09, 0.09, World.cinza)
	end
end

-- Carroceria do para-lama ao para-lama, com o vão das rodas aberto embaixo.
local function lataria(o: Kit.Obra, f: Ficha, cor: Color3)
	local m, z0, z1 = f.meia, -f.comp / 2, f.comp / 2
	local topo = f.roda + 0.2 -- em cima da caixa de roda
	local v = f.roda / 2 + 0.25
	local a, b = f.eixos[1], f.eixos[2]
	-- assoalho escuro por dentro das rodas
	o:caixa("Assoalho", -m + 1.05, m - 1.05, f.chao, topo, z0 + 0.6, z1 - 0.6, ESCURO)
	for _, q in { { z0 + 0.2, a - v }, { a + v, b - v }, { b + v, z1 - 0.2 } } do
		o:caixa("Lataria", -m, m, f.chao + 0.15, topo, q[1], q[2], cor)
	end
	-- capô: base e a parte que desce até o bico
	local bico = math.max(f.nariz, topo + 0.1)
	o:caixa("Lataria", -m, m, topo, bico, z0 + 0.2, f.frente, cor)
	if f.capo > bico + 0.05 then
		Pecas.cunha(
			o.pai,
			"Capo",
			Vector3.new(m * 2 - 0.3, f.capo - bico, f.frente - z0 - 0.4),
			o.cf * CFrame.new(0, (bico + f.capo) / 2, (z0 + 0.4 + f.frente) / 2),
			cor,
			Mat.built,
			true
		)
	end
	o:caixa("Lataria", -m, m, topo, f.cintura, f.frente, f.tras, cor)
	if not f.cacamba then
		o:caixa("Lataria", -m + 0.05, m - 0.05, topo, f.mala, f.tras, z1 - 0.2, cor)
	else
		-- caçamba aberta, com protetor
		for _, s in { -1, 1 } do
			local x0, x1 = math.min(s * m, s * (m - 0.45)), math.max(s * m, s * (m - 0.45))
			o:caixa("Lataria", x0, x1, topo, f.mala, f.tras, z1 - 0.2, cor)
			o:enfeite("Protetor", x0 - 0.03, x1 + 0.03, f.mala, f.mala + 0.12, f.tras, z1 - 0.2, ESCURO)
		end
		o:caixa("Lataria", -m, m, topo, f.mala, z1 - 0.6, z1 - 0.2, cor)
		o:enfeite("Protetor", -m + 0.45, m - 0.45, topo, topo + 0.08, f.tras, z1 - 0.6, ESCURO)
	end
	-- para-choques e saias
	o:enfeite("ParaChoque", -m - 0.06, m + 0.06, f.chao, f.chao + 0.9, z0, z0 + 0.5, ESCURO)
	o:enfeite("ParaChoque", -m - 0.06, m + 0.06, f.chao, f.chao + 0.9, z1 - 0.5, z1, ESCURO)
	o:enfeite("Saia", -m - 0.05, m + 0.05, f.chao, f.chao + 0.35, a + v, b - v, ESCURO)
end

local function cabine(o: Kit.Obra, f: Ficha, cor: Color3)
	local m = f.meia - 0.35
	local y0, y1 = f.cintura, f.alto - 0.25
	local alt = y1 - y0
	local t0, t1 = f.teto[1], f.teto[2]
	local tam = Vector3.new(m * 2, alt, t0 - f.frente)
	Pecas.cunha(
		o.pai,
		"ParaBrisa",
		tam,
		o.cf * CFrame.new(0, (y0 + y1) / 2, (f.frente + t0) / 2),
		World.vidroEscuro,
		Mat.glass,
		true
	)
	o:caixa("Cabine", -m, m, y0, y1, t0, t1, World.vidroEscuro, Mat.glass)
	Pecas.cunha(
		o.pai,
		"VidroDeTras",
		Vector3.new(m * 2, alt, f.tras - t1),
		o.cf * CFrame.new(0, (y0 + y1) / 2, (t1 + f.tras) / 2) * CFrame.Angles(0, math.pi, 0),
		World.vidroEscuro,
		Mat.glass,
		true
	)
	o:caixa("Teto", -m - 0.05, m + 0.05, y1, f.alto, t0 - 0.25, t1 + 0.25, cor)
	-- colunas: na frente e atrás inclinadas; no meio, em pé
	for _, s in { -1, 1 } do
		local x = s * (m + 0.02)
		o:barra("Coluna", Vector3.new(x, y0, f.frente + 0.1), Vector3.new(x, y1, t0), 0.18, 0.3, cor)
		o:barra("Coluna", Vector3.new(x, y1, t1), Vector3.new(x, y0, f.tras - 0.1), 0.18, 0.4, cor)
		local meio = (t0 + t1) / 2 + 0.2
		o:enfeite("Coluna", x - 0.09, x + 0.09, y0, y1, meio - 0.18, meio + 0.18, cor)
		if f.bagageiro then
			o:enfeite("Bagageiro", x - 0.3, x - 0.1, f.alto, f.alto + 0.35, t0 + 0.6, t1 - 0.6, CROMO)
		end
	end
	if f.bagageiro then
		for _, z in { t0 + 1.6, t1 - 1.6 } do
			o:enfeite("Bagageiro", -m, m, f.alto + 0.35, f.alto + 0.5, z - 0.15, z + 0.15, ESCURO)
		end
	end
end

local function detalhes(o: Kit.Obra, f: Ficha, cor: Color3)
	local m, z0, z1 = f.meia, -f.comp / 2, f.comp / 2
	local bico = math.max(f.nariz, f.roda + 0.3)
	local luxo = f.classe == "luxo"
	local friso = if luxo and not f.aerofolio then World.latao else CROMO
	-- grade, faróis, lanternas e placas
	o:enfeite("Grade", -m * 0.45, m * 0.45, f.chao + 0.95, bico - 0.3, z0 + 0.1, z0 + 0.22, ESCURO)
	if not f.aerofolio then
		for i = 0, 2 do
			local y = f.chao + 1.15 + i * (bico - f.chao - 1.6) / 2.4
			o:enfeite("Grade", -m * 0.42, m * 0.42, y, y + 0.09, z0 + 0.04, z0 + 0.12, friso)
		end
	end
	o:enfeite("Placa", -0.85, 0.85, f.chao + 0.25, f.chao + 0.75, z0 - 0.04, z0, LUZ)
	o:enfeite("Placa", -0.85, 0.85, f.mala - 1.3, f.mala - 0.8, z1 - 0.2, z1 - 0.14, LUZ)
	for _, s in { -1, 1 } do
		local a, b = s * (m - 0.1), s * m * 0.52
		local x0, x1 = math.min(a, b), math.max(a, b)
		local fino = if luxo then 0.28 else 0.6
		o:enfeite("Farol", x0, x1, bico - 0.2 - fino, bico - 0.2, z0 + 0.08, z0 + 0.24, LUZ)
		o:enfeite("Lanterna", x0, x1, f.mala - 0.25 - fino, f.mala - 0.25, z1 - 0.22, z1 - 0.1, World.vermelho)
		-- retrovisor, portas e maçanetas
		local xr = s * (m + 0.25)
		o:enfeite("Retrovisor", xr - 0.3, xr + 0.3, f.cintura, f.cintura + 0.5, f.frente + 0.9, f.frente + 1.3, cor)
		local meio = (f.teto[1] + f.teto[2]) / 2 + 0.2
		local portas = if f.aerofolio
			then { f.frente + 0.8, f.teto[2] + 0.4 }
			else { f.frente + 0.8, meio, f.tras - 0.7 }
		for _, z in portas do
			o:enfeite("Fresta", s * m - 0.03, s * m + 0.03, f.chao + 0.5, f.cintura, z - 0.04, z + 0.04, ESCURO)
		end
		for i = 2, #portas do
			local z = portas[i] - 0.6
			o:enfeite(
				"Macaneta",
				s * m - 0.07,
				s * m + 0.07,
				f.cintura - 0.55,
				f.cintura - 0.4,
				z - 0.35,
				z + 0.35,
				friso
			)
		end
		if luxo then
			o:enfeite("Friso", s * m - 0.05, s * m + 0.05, f.cintura - 0.1, f.cintura, f.frente, f.tras, friso)
			local xe = s * m * 0.6
			local escape = o.cf * CFrame.new(xe, f.chao + 0.35, z1) * CFrame.Angles(0, math.pi / 2, 0)
			Pecas.cilindro(o.pai, "Escapamento", 0.55, 0.5, escape, CROMO, Mat.built, false)
		end
	end
	if f.aerofolio then
		for _, s in { -1, 1 } do
			o:enfeite("Suporte", s * 2 - 0.12, s * 2 + 0.12, f.mala, f.mala + 0.8, z1 - 1.3, z1 - 0.8, ESCURO)
		end
		o:caixa("Aerofolio", -m, m, f.mala + 0.8, f.mala + 0.95, z1 - 1.7, z1 - 0.4, ESCURO)
		for _, x in { -0.7, 0.7 } do
			o:enfeite("Listra", x - 0.35, x + 0.35, f.alto, f.alto + 0.03, f.teto[1] - 0.2, f.teto[2] + 0.2, ESCURO)
		end
	end
end

-- Um carro parado. `cor` troca a cor da ficha.
function Carros.carro(o: Kit.Obra, modelo: string, cor: Color3?): Kit.Obra
	local f = Carros.FICHAS[modelo]
	local g = o:grupo("Carro")
	g.pai:SetAttribute("modelo", modelo)
	local c = cor or f.cor
	lataria(g, f, c)
	cabine(g, f, c)
	detalhes(g, f, c)
	for _, z in f.eixos do
		roda(g, f, -1, z)
		roda(g, f, 1, z)
	end
	return g
end

-- Guincho de plataforma, com a rampa recolhida e o giroflex. 8 x 24 studs.
function Carros.guincho(o: Kit.Obra, cor: Color3)
	local g = o:grupo("Guincho")
	g:caixa("Chassi", -2.8, 2.8, 1.5, 2.3, -11.4, 11.4, ESCURO)
	-- cabine
	g:caixa("Cabine", -3.8, 3.8, 1.6, 4.8, -12, -5, cor)
	g:caixa("Cabine", -3.7, 3.7, 4.8, 8, -9.6, -5, cor)
	Pecas.cunha(
		g.pai,
		"ParaBrisa",
		Vector3.new(7.2, 3, 1.9),
		g.cf * CFrame.new(0, 6.3, -10.55),
		World.vidroEscuro,
		Mat.glass,
		true
	)
	g:enfeite("Janela", -3.76, 3.76, 5.2, 7.4, -8.9, -6, World.vidroEscuro, Mat.glass)
	g:enfeite("Grade", -2.3, 2.3, 2.4, 4.2, -12.1, -12, ESCURO)
	g:caixa("ParaChoque", -3.9, 3.9, 1.1, 2.1, -12.5, -11.8, World.cinza)
	g:enfeite("Giroflex", -2.6, 2.6, 8, 8.2, -8, -7, ESCURO)
	for i = -1, 1 do
		g:enfeite("Giroflex", i * 1.7 - 0.7, i * 1.7 + 0.7, 8.2, 8.8, -7.9, -7.1, World.laranja)
	end
	-- plataforma, trilhos e o guincho de cabo
	g:caixa("Plataforma", -4, 4, 3.1, 3.6, -4.4, 12, World.cinzaClaro)
	g:caixa("Quadro", -4, 4, 3.6, 7.2, -4.6, -4.2, World.cinza)
	for _, s in { -1, 1 } do
		g:caixa("Beira", s * 4 - 0.15, s * 4 + 0.15, 3.3, 4.1, -4.4, 12, cor)
		g:enfeite("Trilho", s * 2.4 - 0.7, s * 2.4 + 0.7, 3.6, 3.7, -3, 12, World.cinza)
		g:enfeite("Farol", s * 3 - 0.55, s * 3 + 0.55, 2.8, 3.7, -12.08, -12, LUZ)
		g:enfeite("Lanterna", s * 3.3 - 0.45, s * 3.3 + 0.45, 2.4, 3, 12, 12.1, World.vermelho)
		g:enfeite("Retrovisor", s * 4.2 - 0.25, s * 4.2 + 0.25, 5.2, 7, -10, -9.6, ESCURO)
		for i = 0, 5 do
			local tom = if i % 2 == 0 then World.preto else World.amarelo
			g:enfeite("Faixa", s * 4.16 - 0.03, s * 4.16 + 0.03, 3.35, 4.05, -4 + i * 2.6, -2.7 + i * 2.6, tom)
		end
		for _, z in { -8.4, 5.4, 8.8 } do
			local r = g.cf * CFrame.new(s * 3.2, 1.6, z)
			Pecas.cilindro(g.pai, "Pneu", 3.2, 1.3, r, ESCURO, Mat.built, false)
			Pecas.cilindro(g.pai, "Calota", 1.7, 1.4, r, World.cinzaClaro, Mat.built, false)
		end
	end
	Pecas.cilindro(g.pai, "Tambor", 1.3, 2.4, g.cf * CFrame.new(0, 4.4, -3.4), World.cinza, Mat.built, false)
	g:barra("Cabo", Vector3.new(0, 4.4, -2.8), Vector3.new(0, 3.8, 3), 0.12, 0.12, ESCURO)
	g:enfeite("Gancho", -0.3, 0.3, 3.65, 4, 3, 3.8, World.amarelo)
end

return Carros
