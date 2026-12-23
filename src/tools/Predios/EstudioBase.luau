--!strict
-- A casca dos estúdios de gravação (VOX-29): galpão com teto curvo, hall da plateia, dois
-- camarins, plateia em três lados, sala de corte, cabine no alto e a porta grande por onde
-- entra o cenário. Cada programa (EstudioMilhao, EstudioMaletas) monta o palco dentro dela.
--
-- Coordenadas: 100 x 74, frente (entrada da plateia) em -Z; o palco fica em +Z, entre
-- x = -27 e 27. `s`: lado da sala de corte (1 = +X); a porta grande fica do outro lado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstudiosPecas)
local Galeria = require(script.Parent.Galeria)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TECIDO = Enum.Material.Fabric

local em, lados, cx, vx = P.em, P.lados, P.cx, P.vx
local vao = M.vao

local Base = {}

Base.LARGURA, Base.FUNDO = 100, 74
Base.PISO = 0.4
Base.TETO = 28 -- forro do estúdio
Base.CABINE = 10.8 -- piso da cabine, a partir do piso
Base.PORTA_GRANDE = { 19, 34 } -- z
local HALL = 15 -- forro do hall
local ZH = -22 -- parede entre o hall e o estúdio
local ZC = 22 -- parede da sala de corte

export type Programa = {
	numero: number,
	nome: string,
	cor: Color3, -- cor forte do programa
	brilho: Color3, -- cor das luzes
	s: number,
	cabine: string, -- tipo do ponto da cabine do alto
	icone: (o: Kit.Obra) -> (), -- desenho do cartaz da rua: x ±5, y 0 a 15, frente em -Z
}

local ESCURO = E.ESCURO
local CREME = E.CREME

local function casca(o: Kit.Obra, p: Programa)
	local s = p.s
	local H = Base.TETO + 2
	o:caixa("Base", -50, 50, -1.4, Base.PISO, -37, 37, World.cinzaClaro)
	-- hall: parede da frente com a vitrine e as janelas altas dos camarins
	local frente = { -14, 14, Base.PISO, 12 }
	local janelas = { { -44, -30, 9.8, 13 }, { 30, 44, 9.8, 13 } }
	o:parede("x", -36.5, -50, 50, 0, HALL + 2, 1, CREME, { frente, janelas[1], janelas[2] }, World.quartzo)
	M.vidraca(o, "x", -36.5, frente, 4.6, { vao(-6, 6, Base.PISO, 9) })
	for _, j in janelas do
		M.vidraca(o, "x", -36.5, j, 4.6)
	end
	for _, x in { -49.5, 49.5 } do
		local fora = x > 0
		local a, b = if fora then World.quartzo else CREME, if fora then CREME else World.quartzo
		o:parede("z", x, -36, ZH, 0, HALL + 2, 1, a, {}, b)
	end
	o:caixa("Laje", -50, 50, HALL, HALL + 1, -37, ZH, CREME)
	-- estúdio: escuro por dentro
	local entradas = {
		vao(-22, -16, Base.PISO, 9),
		vao(16, 22, Base.PISO, 9),
		vao(-48, -44, Base.PISO, 8.4),
		vao(44, 48, Base.PISO, 8.4),
	}
	o:parede("x", ZH, -50, 50, 0, H, 1, CREME, entradas, ESCURO)
	for i, v in entradas do
		M.porta(o, "x", ZH, v, i > 2)
	end
	local fundos = vx(-s, 30, 34, Base.PISO, 8.8)
	o:parede("x", 36.5, -50, 50, 0, H, 1, ESCURO, { fundos }, CREME)
	M.porta(o, "x", 36.5, fundos, true)
	local grande = { Base.PORTA_GRANDE[1], Base.PORTA_GRANDE[2], Base.PISO, 18 }
	for _, l in { -1, 1 } do
		local vaos = if l == -s then { grande } else {}
		local a, b = if l > 0 then ESCURO else CREME, if l > 0 then CREME else ESCURO
		o:parede("z", l * 49.5, ZH + 0.5, 36, 0, H, 1, a, vaos, b)
		-- pilastras e faixa por fora
		for _, z in { -20, -6, 8, 35 } do
			cx(o, l, "Pilastra", 50, 50.6, 0, H, z - 0.7, z + 0.7, World.quartzo)
		end
		cx(o, l, "Faixa", 50, 50.3, 0, 3, ZH, 18, p.cor, nil, false)
	end
	-- a porta grande corre para o lado
	cx(o, -s, "PortaGrande", 50.7, 51.5, 0.3, 18.6, 2.6, 18.4, p.cor)
	for k = 0, 2 do
		cx(o, -s, "Reforco", 51.5, 51.7, 3 + k * 6, 3.6 + k * 6, 2.8, 18.2, World.quartzo, nil, false)
	end
	cx(o, -s, "Trilho", 50.5, 51.8, 18.6, 19.2, 2, 35, E.GRAFITE)
	cx(o, -s, "Soleira", 49, 52, -0.6, 0.38, 19, 34, World.cinza, Mat.street)
	-- número enorme ao lado da porta
	em(o, -s * 50, 0, -13, if s > 0 then 90 else -90):letreiroGrande(
		tostring(p.numero),
		0,
		14,
		-0.3,
		9,
		12,
		CREME,
		p.cor
	)
	-- cartazes do programa no lado da rua: o nome e o desenho
	for _, c in { { 21.5, 12 }, { 1, 5.6 } } do
		local q = em(o, s * 50, 0, c[1], -s * 90)
		local m = c[2]
		q:caixa("Cartaz", -m, m, 8, 27, -0.5, 0, p.cor)
		for _, y in { 8, 26.4 } do
			q:enfeite("Moldura", -m, m, y, y + 0.6, -0.8, -0.5, p.brilho)
		end
		for _, x in { -m, m - 0.6 } do
			q:enfeite("Moldura", x, x + 0.6, 8.6, 26.4, -0.8, -0.5, p.brilho)
		end
	end
	local nome = em(o, s * 50.5, 0, 21.5, -s * 90)
	local palavras = string.split(p.nome, " ")
	local corte = math.ceil(#palavras / 2)
	nome:letreiroGrande(table.concat(palavras, " ", 1, corte), 0, 20.8, 0, 21, 7, p.cor, World.quartzo)
	nome:letreiroGrande(table.concat(palavras, " ", corte + 1), 0, 13.4, 0, 21, 7, p.cor, p.brilho)
	p.icone(em(o, s * 50.5, 10, 1, -s * 90))
	-- teto curvo
	local forro = o:caixa("Forro", -49, 49, Base.TETO, Base.TETO + 1, ZH + 0.5, 36, ESCURO)
	forro.CastShadow = true
	local n, raio = 10, 9
	local function arco(i: number): Vector3
		local x = -50.6 + 101.2 * i / n
		return Vector3.new(x, H + raio * (1 - (x / 50.6) ^ 2), 0)
	end
	for i = 0, n - 1 do
		local a, b = arco(i), arco(i + 1)
		local meio = (a + b) / 2
		local t = o:em(CFrame.new(meio.X, meio.Y, 7.25) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X)))
		local c = (b - a).Magnitude / 2 + 0.1
		t:caixa("Telhado", -c, c, -0.5, 0.3, -30.2, 30.2, World.cinzaClaro:Lerp(World.quartzo, 0.4))
		for _, z in { ZH - 0.3, 36.3 } do
			o:caixa("Oitao", a.X, b.X, H, math.min(a.Y, b.Y) + 0.2, z - 0.2, z + 0.2, CREME)
		end
	end
end

local function letreiros(o: Kit.Obra, p: Programa)
	-- nome do programa em cima do hall, com moldura de lâmpadas
	local f = em(o, 0, 0, ZH - 0.5)
	f:caixa("Painel", -34, 34, 18, 28.4, -1, 0, p.cor)
	f:letreiroGrande(p.nome, 0, 23.2, -1, 62, 7, p.cor, World.quartzo)
	local g = o:grupo("LampadasDoLetreiro")
	local q = em(g, 0, 0, ZH - 1.5)
	for i = 0, 22 do
		for _, y in { 18.5, 27.9 } do
			local x = -33 + i * 3
			q:enfeite("Lampada", x - 0.3, x + 0.3, y - 0.3, y + 0.3, -0.3, 0, World.betula)
				:SetAttribute("Lampada", true)
		end
	end
	for _, x in { -22, 0, 22 } do
		PatioPecas.luz(q:enfeite("Lampada", x - 1.4, x + 1.4, 16.6, 17, -5, -4.4, World.betula), 22, 0.7)
	end
	PatioPecas.noite(g)
	-- marquise e número do estúdio
	o:caixa("Marquise", -18, 18, 12.4, 13.6, -43, -37, p.cor)
	em(o, 0, 0, -43):letreiroGrande(`ESTÚDIO {p.numero}`, 0, 13, 0, 22, 1.9, p.cor, World.quartzo)
	for _, x in { -17, 17 } do
		o:coluna("Pilar", x, -42, 0, 12.4, 0.8, World.quartzo)
	end
	local m = o:grupo("LuzDaMarquise")
	for _, x in { -9, 9 } do
		PatioPecas.luz(m:enfeite("Lampada", x - 3, x + 3, 12.2, 12.4, -40.6, -39.6, World.betula), 18, 0.35)
	end
	PatioPecas.noite(m)
end

local function hall(o: Kit.Obra, p: Programa)
	local q = em(o, 0, Base.PISO, 0)
	local alto = HALL - Base.PISO
	P.piso(q, -23.7, 23.7, -36, ZH - 0.5, 0, World.quartzo, Enum.Material.Marble)
	q:enfeite("Tapete", -3.4, 3.4, 0.07, 0.13, -36, -25.6, World.vermelho, TECIDO)
	q:enfeite("Tapete", -22, 22, 0.07, 0.13, -25.6, ZH - 0.6, World.vermelho, TECIDO)
	-- fundo para fotos
	local f = em(q, 0, 0, ZH - 0.5)
	f:enfeite("Painel", -13, 13, 0.4, 12, -0.4, 0, p.cor)
	f:letreiroGrande(p.nome, 0, 8.6, -0.4, 22, 3.4, p.cor, World.quartzo)
	for i = 0, 5 do
		local x = -10.5 + i * 4.2
		f:letreiro("VOXEL TV", x, 4.4 - i % 2 * 1.6, -0.4, 3.4, 0.9, p.cor:Lerp(World.preto, 0.25), p.brilho)
	end
	f:ponto("foto", 0, 3, -4.4, 180)
	Galeria.balcao(em(q, -20.4, 0, -33, -90), 5, p.cor, "credenciamento")
	M.placa(q, "Credenciamento", -23.65, 8.6, -33, -90, 6)
	Moveis.sofa(em(q, 21.6, 0, -33, 90), 5.4, p.cor)
	Moveis.tv(em(q, 23.65, 0, -33, 90), 8, 5)
	Moveis.planta(em(q, 12.4, 0, -34.4), 6)
	Moveis.planta(em(q, -12.4, 0, -34.4), 6)
	for _, x in { -14, 0, 14 } do
		q:luminaria(x, alto, -29, 7, 1.4, 24, 0.3, true)
	end
	-- placas em cima das portas da plateia
	for _, x in { -19, 19 } do
		M.placa(q, "Plateia", x, 10.4, ZH - 0.5, 0, 5)
	end
	-- camarins
	for _, l in { -1, 1 } do
		local porta = vao(-29, -25, Base.PISO, 8.4)
		o:parede("z", l * 24, -36, ZH - 0.5, 0, HALL, 0.6, World.quartzo, { porta })
		M.porta(o, "z", l * 24, porta, l < 0)
		local a, b = lados(l, 24.3, 49)
		q:enfeite("Carpete", a, b, 0, 0.06, -36, ZH - 0.5, World.cinza:Lerp(p.cor, 0.35), TECIDO)
		E.camarim(em(q, l * 37, 0, -36, 180), 15, 3)
		M.placa(q, if l == p.s then "Apresentador" else "Participantes", l * 23.65, 9.4, -27, -l * 90, 6)
		-- arara de figurino e sofá
		Galeria.arara(em(q, l * 34, 0, -24.4), 8, if l > 0 then 2 else 5)
		Moveis.sofa(em(q, l * 47, 0, -30, l * 90), 6, p.cor:Lerp(World.quartzo, 0.3))
		Moveis.quadro(em(q, l * 48.95, 0, -30, l * 90), 7.4, 5, 3, 3 + l)
		q:luminaria(l * 37, alto, -29.4, 9, 1.4, 26, 0.32, true)
	end
end

local function estudio(o: Kit.Obra, p: Programa)
	local s = p.s
	local q = em(o, 0, Base.PISO, 0)
	local alto = Base.TETO - Base.PISO
	q:enfeite("Piso", -49, 49, 0, 0.05, ZH + 0.5, 36, World.preto:Lerp(World.cinza, 0.7))
	-- painéis acústicos nas paredes
	for _, l in { -1, 1 } do
		for i = 0, 3 do
			local z = -19 + i * 9.6
			cx(q, l, "Acustico", 48.7, 49, 2, 20, z, z + 8.4, E.GRAFITE, TECIDO, false)
		end
	end
	-- plateia: no meio (de frente para o palco) e nos dois lados
	E.arquibancada(em(q, 0, 0, -2.6, 180), 30, 5, p.cor, 3.6)
	for _, l in { -1, 1 } do
		E.arquibancada(em(q, l * 29, 0, 5, l * 90), 19, 3, p.cor, 0)
	end
	q:ponto("plateia", 0, 3, 0, 180)
	-- treliças
	for i, z in { -10, 3, 14, 26 } do
		E.trelica(em(q, 0, 0, z, if z > 12 then 0 else 180), -40, 40, 21, if i == 1 then 6 else 10, p.brilho)
	end
	for _, x in { -38, 38 } do
		E.trelica(em(q, x, 0, 8, 90), -18, 18, 22.4, 0)
	end
	-- luz do palco forte, luz da plateia baixa
	for _, x in { -16, 0, 16 } do
		q:luminaria(x, 20, 8, 3, 1.4, 34, 0.55, true)
		q:luminaria(x, 20, 21, 3, 1.4, 34, 0.5, true)
	end
	for _, l in { -1, 1 } do
		q:luminaria(l * 30, alto, -10, 5, 1.4, 36, 0.3)
		q:luminaria(l * 44, alto, 14, 4, 1.4, 34, 0.24)
	end
	q:luminaria(0, alto, -14, 6, 1.4, 36, 0.3)
	-- câmeras de frente e a grua
	E.camera(em(q, -9, 0, 0.6, 172))
	E.camera(em(q, 9, 0, 0.6, 188))
	E.grua(em(q, -s * 25, 0, -8, -s * 130), 13, 13)
	E.caixas(em(q, -s * 44, 0, 14.6, 90))

	-- sala de corte embaixo, cabine em cima
	local a, b = lados(s, 30, 49)
	local porta = vx(s, 32, 36, Base.PISO, 8.8)
	local cima = Base.PISO + Base.CABINE
	local portaCima = vx(s, 44.4, 48.4, cima, cima + 8.4)
	o:parede("x", ZC, a, b, 0, 21, 0.6, E.GRAFITE, { porta, portaCima })
	M.porta(o, "x", ZC, porta)
	M.porta(o, "x", ZC, portaCima)
	local visor, visorCima = { 24.5, 34, 4, 8.6 }, { 24, 34.6, cima + 2.4, cima + 8.4 }
	o:parede("z", s * 30, ZC - 0.3, 36, 0, 21, 0.6, E.GRAFITE, { visor, visorCima })
	M.vidraca(o, "z", s * 30, visor, 4.7)
	M.vidraca(o, "z", s * 30, visorCima, 3.5)
	cx(o, s, "Laje", 29.7, 49, cima - 0.8, cima, ZC - 0.3, 36, E.GRAFITE)
	cx(o, s, "Teto", 29.7, 49, 21, 21.6, ZC - 0.3, 36, E.GRAFITE)
	local imagens = { p.cor, p.brilho, World.azulClaro, World.quartzo, World.laranja }
	E.mesaDeCorte(em(q, s * 48.9, 0, 29, s * 90), 11, imagens)
	Moveis.cadeira(em(q, s * 41.4, 0, 26.6, -s * 90), World.preto)
	Moveis.cadeira(em(q, s * 41.4, 0, 31.4, -s * 90), World.preto)
	q:ponto("sala_de_corte", s * 38, 3, 29, -s * 90)
	q:luminaria(s * 38, Base.CABINE - 0.8, 29, 6, 1.4, 20, 0.22, true)
	M.placa(q, "Sala de corte", s * 34, 9.4, ZC - 0.3, 0, 6)
	-- escada da cabine, encostada na parede
	local x0, x1 = lados(s, 44, 49)
	o:lance(x0, x1, 7.4, 18.6, Base.PISO, cima, Base.PISO, E.GRAFITE)
	o:caixa("Patamar", x0, x1, cima - 0.8, cima, 18.6, ZC - 0.3, E.GRAFITE)
	cx(o, s, "Corrimao", 43.9, 44.1, cima, cima + 3.2, 18.6, ZC - 0.3, E.ACO)
	o:barra(
		"Corrimao",
		Vector3.new(s * 44, Base.PISO + 3.4, 7.4),
		Vector3.new(s * 44, cima + 3.2, 18.6),
		0.25,
		0.25,
		E.ACO
	)
	local c = em(q, 0, Base.CABINE, 0)
	cx(c, s, "Bancada", 30.6, 32.8, 0, 2, 25, 33.6, E.GRAFITE)
	cx(c, s, "Bancada", 30.5, 33, 2, 2.3, 24.8, 33.8, World.quartzo)
	c:luminaria(s * 39, 9.4, 29, 6, 1.4, 20, 0.24, true)
	c:ponto(p.cabine, s * 36, 3, 29.4, s * 90)
end

function Base.construir(modelo: Model, cf: CFrame, p: Programa): Kit.Obra
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"), p)
	letreiros(o:grupo("Letreiros"), p)
	hall(o:grupo("Hall"), p)
	estudio(o:grupo("Estudio"), p)
	return em(o, 0, Base.PISO, 0)
end

return Base
