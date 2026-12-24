--!strict
-- A rua de praia (VOX-27, pedido do dono em 24/12: uma avenida à beira-mar como a de Miami).
--
-- * Vias com `praia` no traçado: calçada de placas rosadas com meio-fio amarelo (a Rua do
--   Coqueiral e o trecho da Avenida da Praia).
-- * Vias do tipo "orla" (a Rua do Píer): além disso, entre a pista e a calçada, uma faixa de cada
--   lado. À esquerda de quem segue a via (o lado do mar), a ciclovia verde de mão dupla, com
--   separadores zebrados, que sobe para a calçada do balão e acaba no píer. À direita, recuos de
--   estacionamento entre ilhas de calçada (com os canteiros e coqueiros de Predios/Praia.luau).
--
-- Só peças e contas: quem chama é o init. `s` é a distância ao longo da via; `lateral` > 0 é a
-- esquerda.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Alcas)
local Altura = require(script.Parent.Parent.Ilha.Altura)
local Geometria = require(script.Parent.Geometria)
local Pecas = require(script.Parent.Pecas)
local Planta = require(script.Parent.Parent.Ilha.Planta)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Tracado = require(script.Parent.Tracado)

local World = Style.World
local Mat = Style.Material

local Orla = {}

Orla.CALCADA = World.rosa:Lerp(World.arenito, 0.52):Lerp(World.terracota, 0.18)
Orla.JUNTA = Orla.CALCADA:Lerp(World.marrom, 0.35)
Orla.GUIA = World.amarelo
Orla.VERDE = World.lima:Lerp(World.verde, 0.12):Lerp(World.ciano, 0.12)

Orla.BANDA = 9.5 -- ciclovia de um lado, vagas do outro
Orla.PASSEIO = 8 -- a calçada, por fora da faixa
Orla.CICLOVIA = 19 -- lateral do meio da ciclovia
Orla.LARGURA = 7
Orla.FIM = 56 -- antes do meio do balão, as duas faixas já viraram calçada
Orla.VAGA = 21 -- comprimento de uma vaga (carro de 16)
Orla.ILHA = 7

local ASFALTO = 0.56 -- topo da faixa, igual ao do asfalto
local CALCADA = 1.2
local RAMPA = 6

export type Trecho = { number }

-- Posição na via (com a altura do perfil), deslocada para a esquerda.
function Orla.ponto(via: any, s: number, lateral: number): Vector3
	local am, ys = via.am, via.ys
	local n = #am
	local passo = am[n].s / math.max(n - 1, 1)
	local function em(q: number): Vector3
		local f = math.clamp(q / passo, 0, n - 1)
		local i = math.clamp(math.floor(f) + 1, 1, n - 1)
		local t = f - (i - 1)
		local a, b = am[i], am[i + 1]
		return Vector3.new(a.x + (b.x - a.x) * t, ys[i] + (ys[i + 1] - ys[i]) * t, a.z + (b.z - a.z) * t)
	end
	local p = em(s)
	local a, b = em(math.max(s - 3, 0)), em(math.min(s + 3, via.comprimento))
	return p + Pecas.normalEm(b.X - a.X, b.Z - a.Z) * lateral
end

-- De s0 a s1, parando nos vértices da via: a peça comprida acompanha a curva.
local function paradas(via: any, s0: number, s1: number): { number }
	local lista = { s0 }
	for _, i in via.vertices do
		local s = via.am[i].s
		if s > s0 + 1 and s < s1 - 1 then
			table.insert(lista, s)
		end
	end
	table.insert(lista, s1)
	return lista
end

-- Tira ao longo da via, com o topo entre `t0` (no começo) e `t1` (no fim).
local function fita(
	pasta: Instance,
	nome: string,
	via: any,
	s0: number,
	s1: number,
	lateral: number,
	largura: number,
	espessura: number,
	t0: number,
	t1: number,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
)
	if s1 - s0 < 0.3 then
		return
	end
	local ps = paradas(via, s0, s1)
	for i = 1, #ps - 1 do
		local function em(s: number): Vector3
			local t = t0 + (t1 - t0) * (s - s0) / (s1 - s0)
			return Orla.ponto(via, s, lateral) + Vector3.yAxis * t
		end
		local e0, e1 = if i > 1 then 0.12 else 0, if i < #ps - 1 then 0.12 else 0
		Pecas.tira(pasta, nome, em(ps[i]), em(ps[i + 1]), largura, espessura, 0, 0, e0, e1, cor, material, colide)
	end
end

-- Raio do balão com a calçada em volta.
function Orla.balao(via: any): number
	return via.asfalto / 2 + 12 + via.t.calcada
end

-- Trechos de [0, L] fora dos cruzamentos e do balão.
local function livres(via: any, folga: number?): { Trecho }
	local cortes = { { via.comprimento - Orla.FIM, math.huge } }
	for _, c in via.cortes do
		if c.tipo == "no" then
			table.insert(cortes, { c.de - (folga or 0), c.ate + (folga or 0) })
		end
	end
	return Geometria.recortar(0, via.comprimento, cortes, 4)
end

-- O que tem no lado das vagas: { vagas = { de, ate, quantas }, ilhas = { de, ate } }. Na frente de
-- cada entrada de prédio (Tracado.ENTRADAS) fica uma ilha, para ninguém estacionar ali.
function Orla.recuos(via: any): { vagas: { Trecho }, ilhas: { Trecho } }
	local entradas: { Trecho } = {}
	for _, e in Tracado.ENTRADAS do
		local x, z = Altura.mundo(Planta, e[1], e[2])
		local s, d = Alcas.projetar(via.am, x, z)
		if d < via.total / 2 + 6 and d > via.asfalto / 2 then
			local p = Orla.ponto(via, s, -d)
			if Geometria.dist(p.X, p.Z, x, z) < 4 then
				table.insert(entradas, { s - Orla.ILHA, s + Orla.ILHA })
			end
		end
	end
	local vagas: { Trecho }, ilhas: { Trecho } = {}, {}
	for _, livre in livres(via) do
		local de = livre[1]
		for _, r in Geometria.recortar(livre[1] + Orla.ILHA, livre[2] - Orla.ILHA, entradas, Orla.VAGA) do
			-- grupos de até 3 vagas, com uma ilha entre eles
			local len = r[2] - r[1]
			local n = math.floor(len / Orla.VAGA)
			while n > 0 and n * Orla.VAGA + (math.ceil(n / 3) - 1) * Orla.ILHA > len do
				n -= 1
			end
			local grupos = math.ceil(n / 3)
			local s = r[1] + (len - n * Orla.VAGA - math.max(grupos - 1, 0) * Orla.ILHA) / 2
			while n > 0 do
				local k = math.min(3, n)
				local fim = s + k * Orla.VAGA
				table.insert(vagas, { s, fim, k })
				table.insert(ilhas, { de, s })
				de = fim
				s = fim + Orla.ILHA
				n -= k
			end
		end
		table.insert(ilhas, { de, livre[2] })
	end
	return { vagas = vagas, ilhas = ilhas }
end

-- Trecho da via que é de praia ([0, 0] se não for).
function Orla.praia(via: any): (number, number)
	local p = via.praia
	if p then
		return p[1], p[2]
	end
	return 0, 0
end

-- Reparte [u, v] em pedaços de praia e comuns: { de, ate, ehPraia }.
function Orla.partir(via: any, u: number, v: number): { any }
	local a, b = Orla.praia(via)
	local lista = {}
	for _, q in { { u, math.min(v, a), false }, { math.max(u, a), math.min(v, b), true }, { math.max(u, b), v, false } } do
		if (q[2] :: number) - (q[1] :: number) > 0.05 then
			table.insert(lista, q)
		end
	end
	return lista
end

-- Juntas entre as placas da calçada.
local function juntas(pasta: Instance, via: any, s0: number, s1: number, lateral: number, largura: number)
	local s = math.ceil(s0 / 6) * 6
	while s < s1 do
		local a = Orla.ponto(via, s, lateral - largura / 2) + Vector3.yAxis * (CALCADA + 0.02)
		local b = Orla.ponto(via, s, lateral + largura / 2) + Vector3.yAxis * (CALCADA + 0.02)
		Pecas.tira(pasta, "Junta", a, b, 0.16, 0.1, 0, 0, 0, 0, Orla.JUNTA, Mat.sidewalk, false)
		s += 6
	end
end

local function guia(pasta: Instance, via: any, s0: number, s1: number, lateral: number)
	fita(pasta, "Guia", via, s0, s1, lateral, 0.8, 0.7, CALCADA + 0.05, CALCADA + 0.05, Orla.GUIA, Mat.sidewalk, true)
end

-- Meio-fio e juntas da calçada comum de uma via de praia, nos trechos em que ela existe.
function Orla.acabamento(pasta: Instance, via: any, trechos: { Trecho }, lado: number)
	local cal, meia = via.t.calcada, via.asfalto / 2
	for _, r in trechos do
		for _, q in Orla.partir(via, r[1], r[2]) do
			if q[3] then
				guia(pasta, via, q[1], q[2], lado * (meia + 0.4))
				juntas(pasta, via, q[1], q[2], lado * (meia + 0.4 + cal / 2), cal - 0.8)
			end
		end
	end
end

-- Meio-fio amarelo de uma esquina.
function Orla.esquina(pasta: Instance, pontos: { Vector3 })
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		Pecas.tira(pasta, "Guia", a, b, 0.8, 0.7, CALCADA + 0.08, 0, 0.15, 0.15, Orla.GUIA, Mat.sidewalk, true)
	end
end

---------------------------------------------------------------------------------------
-- Ciclovia

local function inicioDaCiclovia(via: any): number
	for _, c in via.cortes do
		if c.tipo == "no" and c.de <= 1 then
			return c.ate
		end
	end
	return 0
end

-- O eixo da ciclovia, um ponto a cada ~3 studs, já com a altura da pintura: rampa no começo, a
-- faixa ao lado da pista, rampa no fim e a volta pela calçada do balão até o píer.
function Orla.ciclovia(via: any): { Vector3 }
	local pontos: { Vector3 } = {}
	local s0, s1 = inicioDaCiclovia(via), via.comprimento - Orla.FIM
	local n = math.floor((s1 - s0) / 3)
	for i = 0, n do
		local s = s0 + (s1 - s0) * i / n
		local perto = math.clamp(math.min(s - s0, s1 - s) / RAMPA, 0, 1)
		local y = (CALCADA + 0.07) + (ASFALTO + 0.11 - CALCADA - 0.07) * perto
		table.insert(pontos, Orla.ponto(via, s, Orla.CICLOVIA) + Vector3.yAxis * y)
	end
	if not via.retorno then
		return pontos
	end
	local L = via.comprimento
	local centro = Orla.ponto(via, L, 0) + Vector3.yAxis * (CALCADA + 0.1)
	local antes = Orla.ponto(via, L - 4, 0)
	local frente = (Vector3.new(centro.X, 0, centro.Z) - Vector3.new(antes.X, 0, antes.Z)).Unit
	local esquerda = Pecas.normalEm(frente.X, frente.Z)
	local r = via.asfalto / 2 + 12 + 5
	local function anel(f: number): Vector3
		return centro + (frente * math.cos(f) + esquerda * math.sin(f)) * r
	end
	-- curva suave da reta até o anel
	local p0 = Orla.ponto(via, s1 + 3, Orla.CICLOVIA)
	p0 = Vector3.new(p0.X, centro.Y, p0.Z)
	local p2 = anel(1.85)
	local lat = (p2 - centro):Dot(esquerda)
	local recuo = (p2 - centro):Dot(frente)
	local t = (lat - Orla.CICLOVIA) / math.cos(math.pi - 1.85)
	local p1 = centro + frente * (recuo - t * math.sin(1.85)) + esquerda * Orla.CICLOVIA
	local passos = math.floor((p2 - p0).Magnitude / 3)
	for i = 0, passos do
		local w = i / passos
		local m = 1 - w
		table.insert(pontos, p0 * (m * m) + p1 * (2 * m * w) + p2 * (w * w))
	end
	local partes = math.floor(1.85 * r / 3)
	for i = 1, partes do
		table.insert(pontos, anel(1.85 * (1 - i / partes)))
	end
	return pontos
end

local function pintarCiclovia(pasta: Instance, via: any)
	local ps = Orla.ciclovia(via)
	local m = Orla.LARGURA / 2
	local function risco(i: number, j: number, lateral: number, largura: number, sobe: number, cor: Color3)
		Pecas.tira(pasta, "Ciclovia", ps[i], ps[j], largura, 0.1, sobe, lateral, 0.1, 0.1, cor, Mat.built, false)
	end
	for i = 1, #ps - 1 do
		risco(i, i + 1, 0, Orla.LARGURA, 0, Orla.VERDE)
		risco(i, i + 1, -m, 0.4, 0.02, World.quartzo)
		risco(i, i + 1, m, 0.4, 0.02, World.quartzo)
		if i % 2 == 0 then
			risco(i, i + 1, 0, 0.45, 0.03, World.amarelo)
		end
		-- setas brancas nos dois sentidos
		if i % 16 == 8 then
			local a, b = ps[i], ps[i + 1]
			local d = (b - a).Unit
			local n = Pecas.normalEm(d.X, d.Z)
			for _, lado in { 1, -1 } do
				local meio = a + n * lado * 1.75
				local ponta = meio - d * lado * 1.6 -- mão direita: o lado esquerdo vem na contramão
				for _, k in { 1, -1 } do
					Pecas.tira(
						pasta,
						"Ciclovia",
						ponta + d * lado * 1.3 + n * k * 0.9,
						ponta,
						0.35,
						0.1,
						0.04,
						0,
						0,
						0.1,
						World.quartzo,
						Mat.built,
						false
					)
				end
				Pecas.tira(
					pasta,
					"Ciclovia",
					ponta,
					ponta + d * lado * 3.4,
					0.35,
					0.1,
					0.04,
					0,
					0,
					0,
					World.quartzo,
					Mat.built,
					false
				)
			end
		end
	end
end

-- Separador zebrado entre a pista e a ciclovia (meio cilindro deitado).
local function separador(pasta: Instance, via: any, s: number)
	local a, b = Orla.ponto(via, s - 1, 14.9), Orla.ponto(via, s + 1, 14.9)
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, ASFALTO, 0) * CFrame.Angles(0, math.pi / 2, 0)
	Pecas.cilindro(pasta, "Separador", 1.1, 2.4, cf, World.preto, Mat.built, false)
	for _, x in { -0.72, 0, 0.72 } do
		Pecas.cilindro(pasta, "Separador", 1.16, 0.32, cf * CFrame.new(x, 0, 0), World.quartzo, Mat.built, false)
	end
end

local function ladoDoMar(pasta: Instance, via: any)
	local meia = via.asfalto / 2
	local fora = meia + Orla.BANDA
	local s0, s1 = inicioDaCiclovia(via), via.comprimento - Orla.FIM
	-- o asfalto da faixa entra um pouco por baixo da pista, para não ficar fresta nas curvas
	fita(
		pasta,
		"Acostamento",
		via,
		s0 + RAMPA,
		s1 - RAMPA,
		meia + (Orla.BANDA - 1.6) / 2,
		Orla.BANDA + 1.6,
		1.6,
		ASFALTO - 0.02,
		ASFALTO - 0.02,
		World.cinza,
		Mat.street,
		true
	)
	local meio = meia + Orla.BANDA / 2
	local cor, mat = Orla.CALCADA, Mat.sidewalk
	fita(pasta, "Rampa", via, s0, s0 + RAMPA, meio, Orla.BANDA, 1.6, CALCADA, ASFALTO, cor, mat, true)
	fita(pasta, "Rampa", via, s1 - RAMPA, s1, meio, Orla.BANDA, 1.6, ASFALTO, CALCADA, cor, mat, true)
	local topo = CALCADA
	local balao = via.comprimento - 20
	fita(pasta, "Calcada", via, s1, balao, meio, Orla.BANDA, 2.4, topo, topo, cor, mat, true)
	-- a calçada passa direto pelas esquinas, que são todas do outro lado
	local largura = Orla.PASSEIO
	fita(pasta, "Calcada", via, s0 - 1, balao, fora + largura / 2, largura, 2.4, topo, topo, cor, mat, true)
	guia(pasta, via, s0 + RAMPA, s1 - RAMPA, fora + 0.4)
	guia(pasta, via, s1, balao, meia + 0.4)
	juntas(pasta, via, s0, balao, fora + 0.4 + largura / 2, largura - 0.8)

	-- faixas brancas, separadores e a travessia de pedestres de cada esquina
	local travessias: { Trecho } = {}
	for _, c in via.cortes do
		if c.tipo == "no" and c.de > 1 then
			table.insert(travessias, { c.de - 5.5, c.de - 0.5 })
			table.insert(travessias, { c.ate + 0.5, c.ate + 5.5 })
		end
	end
	local tinta = ASFALTO + 0.1
	for _, r in Geometria.recortar(s0 + RAMPA, s1 - RAMPA, travessias, 1) do
		fita(pasta, "Faixa", via, r[1], r[2], 14.1, 0.35, 0.1, tinta, tinta, World.branco, Mat.built, false)
		local n = math.max(1, math.floor((r[2] - r[1]) / 7))
		for i = 1, n do
			separador(pasta, via, r[1] + (i - 0.5) * (r[2] - r[1]) / n)
		end
	end
	for _, r in travessias do
		for i = 0, 2 do
			local lateral = Orla.CICLOVIA - 2.3 + i * 2.3
			fita(
				pasta,
				"FaixaDePedestre",
				via,
				r[1],
				r[2],
				lateral,
				1.2,
				0.1,
				tinta + 0.06,
				tinta + 0.06,
				World.branco,
				Mat.built,
				false
			)
		end
	end
	pintarCiclovia(pasta, via)
end

---------------------------------------------------------------------------------------
-- Vagas

local function atravessar(pasta: Instance, nome: string, via: any, s: number, l: number, topo: number, cor: Color3)
	local meia = via.asfalto / 2
	local a = Orla.ponto(via, s, -meia - 0.2) + Vector3.yAxis * topo
	local b = Orla.ponto(via, s, -meia - Orla.BANDA) + Vector3.yAxis * topo
	Pecas.tira(pasta, nome, a, b, l, if l > 0.5 then 0.7 else 0.1, 0, 0, 0, 0, cor, Mat.built, l > 0.5)
end

local function ladoDasVagas(pasta: Instance, via: any)
	local meia = via.asfalto / 2
	local fora, meio = meia + Orla.BANDA, meia + Orla.BANDA / 2
	local cor, mat = Orla.CALCADA, Mat.sidewalk
	local tinta = ASFALTO + 0.1
	local recuos = Orla.recuos(via)
	for _, q in recuos.vagas do
		fita(
			pasta,
			"Acostamento",
			via,
			q[1],
			q[2],
			-(meia + (Orla.BANDA - 1.6) / 2),
			Orla.BANDA + 1.6,
			1.6,
			ASFALTO - 0.02,
			ASFALTO - 0.02,
			World.cinza,
			Mat.street,
			true
		)
		for i = 0, q[3] do
			local s = q[1] + (q[2] - q[1]) * i / q[3]
			if i > 0 and i < q[3] then
				atravessar(pasta, "Faixa", via, s, 0.4, tinta, World.branco)
			end
		end
		fita(pasta, "Faixa", via, q[1], q[2], -meia - 0.2, 0.4, 0.1, tinta, tinta, World.branco, Mat.built, false)
		guia(pasta, via, q[1], q[2], -fora - 0.4)
	end
	for _, q in recuos.ilhas do
		fita(pasta, "Calcada", via, q[1], q[2], -meio, Orla.BANDA, 2.4, CALCADA, CALCADA, cor, mat, true)
		guia(pasta, via, q[1], q[2], -meia - 0.4)
	end
	for _, q in recuos.vagas do
		atravessar(pasta, "Guia", via, q[1] - 0.4, 0.8, CALCADA + 0.05, Orla.GUIA)
		atravessar(pasta, "Guia", via, q[2] + 0.4, 0.8, CALCADA + 0.05, Orla.GUIA)
	end
	-- calçada por fora, dos dois lados das esquinas, e o que falta até o balão
	local L = via.comprimento
	local balao = L - 20
	fita(pasta, "Calcada", via, L - Orla.FIM, balao, -meio, Orla.BANDA, 2.4, CALCADA, CALCADA, cor, mat, true)
	guia(pasta, via, L - Orla.FIM, balao, -meia - 0.4)
	for _, r in livres(via) do
		local ate = if r[2] > L - Orla.FIM - 1 then balao else r[2] + 1
		local lateral = -(fora + Orla.PASSEIO / 2)
		fita(pasta, "Calcada", via, r[1] - 1, ate, lateral, Orla.PASSEIO, 2.4, CALCADA, CALCADA, cor, mat, true)
		juntas(pasta, via, r[1], ate, lateral - 0.4, Orla.PASSEIO - 0.8)
	end
end

-- As duas faixas e as calçadas de uma via do tipo "orla".
function Orla.construir(pasta: Instance, via: any)
	ladoDoMar(pasta, via)
	ladoDasVagas(pasta, via)
end

return Orla
