--!strict
-- Estúdios Voxel (VOX-29): o centro de gravações onde a staff faz os eventos. Portão na Rua
-- do Comércio, avenida de palmeiras com o morro e as letras no fundo, largo com a fonte, a
-- caixa-d'água, o pátio de serviço, a cidade cenográfica, a arena, o mirante e a mata densa
-- que separa um lugar do outro. Os prédios (estudio-1, estudio-2, casa-do-reality) são outros
-- lotes. Coordenadas do mundo; o terreno vem de EstudiosTerreno.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Cenarios = require(script.Parent.EstudiosCenarios)
local D = require(script.Parent.DelegaciaMoveis)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local Nomes = require(script.Parent.EstudiosNomes)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.EstudiosTerreno)

local World = Style.World
local Mat = Style.Material
local em = P.em

local Estudios = {}

Estudios.LOTE = CFrame.new(T.LOTE.x, 0, T.LOTE.z)
Estudios.LARGURA, Estudios.FUNDO = T.LOTE.largura, T.LOTE.fundo

local PISO = C.TIJOLO:Lerp(World.arenito, 0.45)
local BRANCO = World.quartzo

Estudios.ALEM = {}
for _, f in T.FAIXAS do
	table.insert(Estudios.ALEM, { f[1] - T.LOTE.x, f[2] - T.LOTE.x, f[3] - T.LOTE.z, f[4] - T.LOTE.z })
end

function Estudios.terreno(x: number, z: number): (number, Enum.Material, number?)
	return T.chao(x + T.LOTE.x, z + T.LOTE.z)
end

local function sorte(a: number, b: number, c: number): number
	local v = math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453
	return v - math.floor(v)
end

---------------------------------------------------------------------------------------------

local function portao(o: Kit.Obra)
	-- de frente para a rua (oeste); x negativo da obra = norte... aqui x = -z do mundo
	local g = em(o:grupo("Portao"), 238, 0, 2, 90)
	for _, s in { -1, 1 } do
		g:caixa("Pilar", s * 15 - 2.4, s * 15 + 2.4, -1, 19, -2.4, 2.4, E.CREME)
		g:caixa("Capitel", s * 15 - 2.9, s * 15 + 2.9, 19, 20, -2.9, 2.9, BRANCO)
		g:caixa("Rodape", s * 15 - 2.7, s * 15 + 2.7, -1, 2, -2.7, 2.7, C.TIJOLO)
		-- portões de ferro abertos
		for k = 0, 5 do
			local z = 3 + k * 1.1
			local x = s * 12.4
			g:enfeite("Grade", x - 0.12, x + 0.12, 0.4, 12 - k * 0.6, z - 0.12, z + 0.12, C.GRAFITE)
		end
		g:enfeite("Grade", s * 12.4 - 0.2, s * 12.4 + 0.2, 1, 1.3, 2.4, 9, C.GRAFITE)
		g:enfeite("Grade", s * 12.4 - 0.2, s * 12.4 + 0.2, 7.6, 7.9, 2.4, 9, C.GRAFITE)
	end
	-- arco em aduelas
	local n = 9
	for i = 0, n - 1 do
		local a, b = math.pi * i / n, math.pi * (i + 1) / n
		local pa = Vector3.new(math.cos(a) * 12.6, 13 + math.sin(a) * 7, 0)
		local pb = Vector3.new(math.cos(b) * 12.6, 13 + math.sin(b) * 7, 0)
		g:barra("Arco", pa, pb, 3, 1.4, E.CREME)
	end
	g:caixa("Friso", -17.4, 17.4, 20, 26, -1.6, 1.6, E.CREME)
	g:caixa("Friso", -18, 18, 26, 26.8, -2.2, 2.2, BRANCO)
	g:letreiroGrande(Nomes.estudios, 0, 23, -1.6, 31, 4.4, E.CREME, World.vermelho)
	em(g, 0, 0, 1.6, 180):letreiroGrande(Nomes.estudios, 0, 23, 0, 31, 4.4, E.CREME, World.vermelho)
	PatioPecas.entrada(em(o, 236, 0.01, 2, 90), 7, 14.5)
	-- guarita na calçada do sul, com a cancela que fecha a pista
	local c = em(o, 257, 0.3, 11.8)
	D.guarita(c)
	c:ponto("portaria_dos_estudios", 0, 3, -5, 180)
	D.cancela(em(o:comPortas({ Acesso = "estudio" }), 252.8, 0.3, 9.8, 90), 12)
	local l = o:grupo("LuzDoPortao")
	for _, z in { -9, 2, 13 } do
		PatioPecas.luz(em(l, 233, 0, z, 90):enfeite("Lampada", -0.8, 0.8, 19, 19.5, -1, -0.4, World.betula), 24, 0.7)
	end
	PatioPecas.noite(l)
end

local function avenida(o: Kit.Obra)
	local g = o:grupo("Avenida")
	-- a rua dos estúdios: pista de 14 e calçadas de 5
	g:caixa("Avenida", 236, 362, -1, 0.03, -5, 9, World.cinza, Mat.street)
	for x = 266, 352, 10 do
		g:enfeite("Linha", x, x + 5, 0.03, 0.07, 1.8, 2.2, World.amarelo)
	end
	for _, c in { { -10.5, -5 }, { 9, 14.5 } } do
		g:caixa("Calcada", 236, 362, -1, 0.3, c[1], c[2], PISO, Mat.plaza)
	end
	-- largo
	local l = em(o:grupo("Largo"), T.LARGO.x, 0, T.LARGO.z)
	l:coluna("Piso", 0, 0, -1.2, 0.05, T.LARGO.raio * 2, PISO).Material = Mat.plaza
	P.anel(l, 11.4, 0.04, 0.05, 1, 28, BRANCO)
	Moveis.fonte(l, 13)
	-- estrelas no chão, como numa calçada da fama
	for i = 0, 15 do
		local f = l:em(CFrame.Angles(0, i * math.pi / 8, 0) * CFrame.new(0, 0.05, -17.6))
		f:enfeite("Placa", -1.7, 1.7, 0, 0.05, -1.7, 1.7, World.preto:Lerp(World.cinza, 0.5))
		for k = 0, 4 do
			-- cada ponta são dois triângulos, do meio até a ponta
			local a = k * math.pi * 2 / 5
			local function ponto(angulo: number, r: number): Vector3
				return f.cf * Vector3.new(math.sin(angulo) * r, 0.09, -math.cos(angulo) * r)
			end
			for _, s in { -1, 1 } do
				Pecas.triangulo(
					f.pai,
					"Estrela",
					f.cf * Vector3.new(0, 0.09, 0),
					ponto(a + s * math.pi / 5, 0.6),
					ponto(a, 1.55),
					0.06,
					World.latao,
					Mat.built
				)
			end
		end
	end
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		Moveis.bancoDePraca(l:em(CFrame.Angles(0, a, 0) * CFrame.new(0, 0.05, 14)))
	end
	-- caminhos: trechos retos com discos nas dobras
	local k = 0
	local p = o:grupo("Caminhos")
	for _, caminho in T.CAMINHOS do
		local c = caminho.pontos
		for i = 1, #c do
			k += 1
			local y = 0.01 + k % 5 * 0.008
			p:coluna("Piso", c[i][1], c[i][2], -1.2, y + 0.004, caminho.meia * 2, PISO).Material = Mat.plaza
			if i < #c then
				local a, b = Vector3.new(c[i][1], 0, c[i][2]), Vector3.new(c[i + 1][1], 0, c[i + 1][2])
				local f = p:em(CFrame.lookAt(a, b))
				f:caixa("Piso", -caminho.meia, caminho.meia, -1.2, y, -(b - a).Magnitude, 0, PISO, Mat.plaza)
			end
		end
	end
	-- pátio de serviço: um trecho para cada estúdio, com a doca das portas grandes
	g:caixa("Patio", 346, 361, -1, 0.03, -92, -10.5, World.cinza, Mat.street)
	g:caixa("Patio", 346, 360, -1, 0.03, 14.5, 94, World.cinza, Mat.street)
	g:caixa("Adro", T.ADRO[1], T.ADRO[2], -1.2, 0.04, T.ADRO[3], T.ADRO[4], PISO, Mat.plaza)
end

-- Os traços de cada letra do morro: { x0, y0, x1, y1 }, em studs, com o meio em x = 0.
local TRACOS: { [string]: { { number } } } = {
	V = { { -4.4, 15, 0, 1 }, { 4.4, 15, 0, 1 } },
	O = { { -4, 0, -4, 16 }, { 4, 0, 4, 16 }, { -2.6, 1.4, 2.6, 1.4 }, { -2.6, 14.6, 2.6, 14.6 } },
	X = { { -4.4, 1, 4.4, 15 }, { -4.4, 15, 4.4, 1 } },
	E = { { -4, 0, -4, 16 }, { -2.6, 1.4, 5, 1.4 }, { -2.6, 8, 4, 8 }, { -2.6, 14.6, 5, 14.6 } },
	L = { { -4, 0, -4, 16 }, { -2.6, 1.4, 5, 1.4 } },
}

-- Letras do morro, cada uma na altura do chão dela, escoradas por trás.
local function letras(o: Kit.Obra)
	local g = o:grupo("LetrasDoMorro")
	local n = #Nomes.letras
	for i = 1, n do
		local z = T.MORRO.z + (i - (n + 1) / 2) * 13.6
		local x = T.MORRO.x - 4 + math.abs(i - (n + 1) / 2) * 0.8
		local y = T.altura(x, z) + 0.8
		-- quem vem pela avenida (oeste) lê da esquerda (norte) para a direita (sul)
		local l = em(g, x, y, z, 90)
		for _, r in TRACOS[string.sub(Nomes.letras, i, i)] or {} do
			-- quem olha de frente vê o x crescer para a esquerda
			local p, q = Vector3.new(-r[1], r[2], 0), Vector3.new(-r[3], r[4], 0)
			local d = q - p
			local f = l:em(CFrame.new((p + q) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)))
			local m = d.Magnitude / 2
			f:caixa("Letra", -m, m, -1.4, 1.4, -0.9, 0.9, World.branco)
			f:enfeite("Face", -m, m, -1.4, 1.4, -1, -0.9, World.branco):SetAttribute("Lampada", true)
		end
		for _, s in { -4, 4 } do
			l:barra("Escora", Vector3.new(s, 11, 1.2), Vector3.new(s, -4, 8), 0.45, 0.45, C.GRAFITE)
			l:enfeite("Escora", s - 0.25, s + 0.25, -4, 2, -0.4, 0.4, C.GRAFITE)
		end
	end
	PatioPecas.noite(g)
	local h = o:grupo("RefletoresDoMorro")
	for _, z in { -22, 2, 26 } do
		local x = T.MORRO.x - 20
		local f = em(h, x, T.altura(x, z), z, -90)
		f:caixa("Refletor", -1, 1, -1, 1, -0.6, 0.6, C.GRAFITE)
		PatioPecas.luz(f:enfeite("Lampada", -0.8, 0.8, 1, 1.2, -0.4, 0.4, World.branco), 34, 0.9)
	end
	PatioPecas.noite(h)
end

local function verde(o: Kit.Obra)
	local g = o:grupo("Verde")
	-- palmeiras dos dois lados da avenida, entre a calçada e os estúdios, e no largo
	-- (não na frente das marquises, que vão de 278 a 314)
	for _, x in { 250, 268, 324, 342 } do
		E.palmeira(em(g, x, 0, -8.6, x * 3), 25 + x % 3 * 1.5)
		E.palmeira(em(g, x, 0, 12.6, x * 5), 26 - x % 3 * 1.5)
	end
	for i = 0, 5 do
		-- nenhuma a leste, na frente das letras
		local a = math.rad(75 + i * 42)
		local x, z = T.LARGO.x + math.cos(a) * 27, T.LARGO.z + math.sin(a) * 27
		if T.calcado(x, z) > 1 then
			E.palmeira(em(g, x, T.altura(x, z), z, i * 50), 24 + i % 2 * 3)
		end
	end
	-- frente da rua: muro baixo com cerca-viva e grade
	for _, z in { { -94.5, -16 }, { 20, 99 } } do
		g:caixa("Mureta", 236, 237, -1.4, 2.4, z[1], z[2], E.CREME)
		g:enfeite("CercaViva", 237, 240.4, -1.2, 5, z[1], z[2], World.folha, Enum.Material.Grass)
		local n = math.floor((z[2] - z[1]) / 2)
		for i = 0, n do
			local a = z[1] + i * (z[2] - z[1]) / n
			g:enfeite("Grade", 236.4, 236.6, 2.4, 7, a - 0.1, a + 0.1, C.GRAFITE)
		end
		g:caixa("Grade", 236.35, 236.65, 6.6, 6.9, z[1], z[2], C.GRAFITE)
	end
	-- palmeiras na frente da rua, nos vãos entre os cartazes; altas, com a copa acima do
	-- telhado dos estúdios, senão as folhas atravessam a parede
	for _, z in { -89, -57.2, -39, -26, 30, 43, 61.2, 91 } do
		E.palmeira(em(g, 242.6, -0.4, z, z * 7), 37 + z % 3)
	end
	-- mata: árvores sorteadas numa grade, mais juntas longe dos caminhos
	local mata = o:grupo("Mata")
	local n = 0
	for x = 240, 664, 8 do
		for z = -166, 236, 8 do
			local px = x + (sorte(x, z, 1) - 0.5) * 6
			local pz = z + (sorte(x, z, 2) - 0.5) * 6
			if not T.mata(px, pz, 3.4) then
				continue
			end
			local r = sorte(x, z, 3)
			local y = T.altura(px, pz)
			local t = em(mata, px, y - 0.2, pz, r * 360)
			n += 1
			if r < 0.44 then
				C.pinheiro(t, 19 + sorte(x, z, 4) * 11, 4.6 + sorte(x, z, 5) * 1.6, n % 3)
			elseif r < 0.8 then
				C.frondosa(t, 13 + sorte(x, z, 4) * 7, 8 + sorte(x, z, 5) * 3, M.VERDES[n % 3 + 1])
			elseif r < 0.92 then
				C.hortensia(em(t, 0, 0.4, 0), n)
			else
				C.pedra(em(t, 0, 0.6, 0), n)
			end
		end
	end
	-- flores na frente das letras
	for i = 0, 17 do
		local z = -24 + i * 3
		local x = 412 + math.abs(i - 8.5) * 0.5 + i % 2 * 2.4
		if T.calcado(x, z) > 1.4 then
			C.hortensia(em(g, x, T.altura(x, z) + 0.4, z), i)
		end
	end
	-- postes ao longo dos caminhos, de um lado e do outro
	local lado = 1
	for _, caminho in T.CAMINHOS do
		local c = caminho.pontos
		for i = 1, #c - 1 do
			local a, b = Vector3.new(c[i][1], 0, c[i][2]), Vector3.new(c[i + 1][1], 0, c[i + 1][2])
			local d = b - a
			for s = 12, d.Magnitude - 4, 24 do
				local q = a + d.Unit * s + Vector3.new(-d.Unit.Z, 0, d.Unit.X) * lado * (caminho.meia + 1.2)
				if T.calcado(q.X, q.Z) > 0.6 and T.plano(q.X, q.Z) > 1 then
					C.poste(em(g, q.X, T.altura(q.X, q.Z) + 0.2, q.Z))
				end
				lado = -lado
			end
		end
	end
	for x = 260, 350, 30 do
		C.poste(em(g, x, 0.3, -6.4))
		C.poste(em(g, x, 0.3, 10.4))
	end
end

local function servicos(o: Kit.Obra)
	local g = o:grupo("Servicos")
	E.caixaDagua(em(g, 372, 0, -40, 20), Nomes.letras)
	-- trailers do elenco na ponta do pátio e carrinhos de set
	E.trailer(em(g, 354, 0.03, -36, 90), World.azulClaro)
	E.trailer(em(g, 354, 0.03, 42, 90), World.vermelho)
	E.carrinho(em(g, 350, 0.03, -16.4, 20), World.vermelho)
	E.carrinho(em(g, 350, 0.03, 20, 170), World.amarelo)
	E.caixas(em(g, 349, 0.03, -56, 90))
	E.caixas(em(g, 349, 0.03, 60, -90))
	-- placas de direção no largo
	local p = em(g, 403.4, 0, 22.6, -30)
	p:caixa("Poste", -0.3, 0.3, -1, 10, -0.3, 0.3, C.GRAFITE)
	for i, t in { "CASA E ARENA", "CIDADE CENOGRÁFICA", "ESTÚDIOS 1 E 2" } do
		for _, r in { 0, 180 } do
			em(p, 0, 0, 0, r):letreiro(
				t,
				0,
				9.4 - i * 1.7,
				-0.3,
				8.4,
				1.4,
				({ World.azul, World.verde, World.vermelho })[i],
				BRANCO
			)
		end
	end
	-- mirante da enseada
	local d = em(o:grupo("Mirante"), 480, 0, 92)
	d:caixa("Deque", -10, 10, -0.8, 0.1, -8.6, 6, World.carvalho, Enum.Material.WoodPlanks)
	for _, x in { -9, 0, 9 } do
		for _, z in { -7, 5 } do
			d:coluna("Estaca", x, z, -14, -0.8, 1, World.marrom)
		end
	end
	d:guarda("x", 5.7, -9.8, 9.8, 0.1, World.abeto)
	d:guarda("z", -9.7, -4, 5.6, 0.1, World.abeto)
	d:guarda("z", 9.7, -8.4, 5.6, 0.1, World.abeto)
	Moveis.bancoDePraca(em(d, -4, 0.1, 0, 0))
	Moveis.bancoDePraca(em(d, 5, 0.1, 0, 0))
	-- pátio na frente da casa
	for _, z in { 16, 68 } do
		M.jardineira(em(g, 516, 0.04, z), 5, 11, 6.4)
	end
end

function Estudios.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * Estudios.LOTE:Inverse())
	portao(o)
	avenida(o)
	letras(o)
	servicos(o)
	verde(o)
	Cenarios.cidade(em(o:grupo("CidadeCenografica"), 330, 0, 150))
	Cenarios.arena(em(o:grupo("Arena"), 618, 0, 160))
end

return Estudios
