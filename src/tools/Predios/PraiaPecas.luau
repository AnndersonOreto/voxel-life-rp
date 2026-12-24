--!strict
-- Peças da praia (VOX-27): coqueiros, guarda-sóis, toalhas, cadeiras, pranchas, guarita de
-- salva-vidas, quiosque de palha, rede, quadra de areia, tochas, jangada, caiaques, fogueira,
-- pedras da costa e a passarela de tábuas. y = 0 é a areia (ou o deque) onde a peça fica.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TECIDO = Enum.Material.Fabric
local TABUA = Mat.boardwalk
local PEDRA = Enum.Material.Rock
local em = P.em

local B = {}

B.DEQUE = World.carvalho:Lerp(World.abeto, 0.25)
B.VIGA = World.abeto:Lerp(World.marrom, 0.35)
B.CLARA = World.betula:Lerp(World.quartzo, 0.35)
B.PALHA = World.betula:Lerp(World.carvalho, 0.35)
B.PALHA2 = World.carvalho:Lerp(World.betula, 0.25)
B.CORDA = World.betula:Lerp(World.quartzo, 0.4)
B.BRANCO = World.quartzo
B.QUENTE = Color3.fromRGB(255, 196, 120)
B.VIVAS = {
	World.vermelho,
	World.amarelo,
	World.ciano,
	World.laranja,
	World.azulClaro,
	World.rosa,
	World.lima,
	World.magenta,
}

local function viga(
	o: Kit.Obra,
	nome: string,
	a: Vector3,
	b: Vector3,
	l: number,
	h: number,
	cor: Color3,
	colide: boolean?
)
	Pecas.viga(o.pai, nome, o.cf * a, o.cf * b, l, h, cor, Mat.built, colide == true)
end
B.viga = viga

function B.assento(p: Part): Part
	CollectionService:AddTag(p, E.TAG_ASSENTO)
	return p
end

---------------------------------------------------------------------------------------------
-- Natureza

-- Coqueiro: tronco curvo, folhas que caem e cocos. `inclina`: quanto a copa sai do pé (+X).
function B.coqueiro(o: Kit.Obra, altura: number, inclina: number)
	local g = o:grupo("Coqueiro")
	local function p(t: number): Vector3
		return Vector3.new(inclina * t ^ 1.7, -1.5 + (altura + 1.5) * t, 0)
	end
	for i = 0, 3 do
		local cor = World.abeto:Lerp(World.betula, 0.15 + i % 2 * 0.2)
		viga(g, "Tronco", p(i / 4), p((i + 1.06) / 4), 1.5 - i * 0.22, 1.5 - i * 0.22, cor, true)
	end
	local copa = g:em(CFrame.new(p(1)))
	for i = 0, 7 do
		local f = copa:em(CFrame.Angles(0, i * math.pi / 4 + 0.2, 0))
		local alto = if i % 2 == 0 then 1.7 else 0.5
		local cor = if i % 2 == 0 then World.folha else World.folha:Lerp(World.verde, 0.45)
		viga(f, "Folha", Vector3.zero, Vector3.new(0, alto, -4), 1.7, 0.22, cor)
		viga(f, "Folha", Vector3.new(0, alto, -3.9), Vector3.new(0, alto - 3, -7.4), 1.3, 0.2, cor)
	end
	for _, a in { 0.6, 2.7, 4.6 } do
		local x, z = math.cos(a) * 0.95, math.sin(a) * 0.95
		copa:enfeite("Coco", x - 0.55, x + 0.55, -1.3, -0.2, z - 0.55, z + 0.55, World.marrom)
	end
end

-- Pedras grandes da costa, encostadas umas nas outras.
function B.rochedo(o: Kit.Obra, raio: number, s: Random)
	local g = o:grupo("Rochedo")
	for i = 1, s:NextInteger(3, 5) do
		local a = i * 1.7 + s:NextNumber(-0.4, 0.4)
		local r = raio * s:NextNumber(0.35, 0.62)
		local d = if i == 1 then 0 else raio * 0.55
		local cor = World.pedra:Lerp(World.cinza, s:NextNumber(0, 0.35))
		local p = g:caixa("Pedra", -r, r, -r * 0.7, r * s:NextNumber(0.7, 1.1), -r * 0.85, r * 0.85, cor, PEDRA)
		p.CFrame = g.cf
			* CFrame.new(math.cos(a) * d, r * 0.1, math.sin(a) * d)
			* CFrame.Angles(s:NextNumber(-0.35, 0.35), s:NextNumber(0, 6), s:NextNumber(-0.35, 0.35))
	end
end

function B.concha(o: Kit.Obra, n: number)
	if n % 2 == 0 then
		local cor = World.laranja:Lerp(World.arenito, 0.3)
		for i = 0, 4 do
			local f = o:em(CFrame.Angles(0, i * math.pi * 0.4, 0))
			f:enfeite("Estrela", -0.16, 0.16, 0, 0.14, -0.75, 0.1, cor)
		end
	else
		o:enfeite("Concha", -0.45, 0.45, 0, 0.3, -0.4, 0.4, World.rosa:Lerp(World.quartzo, 0.6))
		o:enfeite("Concha", -0.25, 0.25, 0.1, 0.42, -0.5, 0.25, World.quartzo)
	end
end

function B.gaivota(o: Kit.Obra)
	o:enfeite("Gaivota", -0.35, 0.35, 0.6, 1.2, -0.8, 0.7, B.BRANCO)
	o:enfeite("Gaivota", -0.25, 0.25, 1.1, 1.65, -1, -0.45, B.BRANCO)
	o:enfeite("Bico", -0.1, 0.1, 1.25, 1.4, -1.35, -1, World.laranja)
	for _, x in { -0.4, 0.4 } do
		o:enfeite("Asa", x - 0.08, x + 0.08, 0.75, 1.15, -0.5, 0.95, World.cinzaClaro)
		o:enfeite("Pe", x * 0.45 - 0.05, x * 0.45 + 0.05, 0, 0.6, -0.05, 0.05, World.laranja)
	end
end

---------------------------------------------------------------------------------------------
-- Sol e areia

-- Guarda-sol de gomos, um pouco tombado.
function B.guardaSol(o: Kit.Obra, a: Color3, b: Color3)
	local g = o:grupo("GuardaSol"):em(CFrame.Angles(math.rad(5), 0, math.rad(4)))
	g:coluna("Haste", 0, 0, -1, 8.8, 0.24, B.CLARA, false)
	for i = 0, 7 do
		local f = g:em(CFrame.Angles(0, i * math.pi / 4, 0))
		viga(f, "Gomo", Vector3.new(0, 8.6, 0), Vector3.new(0, 7.2, -4.6), 3.7, 0.12, if i % 2 == 0 then a else b)
	end
	g:enfeite("Ponta", -0.25, 0.25, 8.5, 9.1, -0.25, 0.25, a)
end

-- Guarda-sol fixo de palha.
function B.sombreiro(o: Kit.Obra)
	local g = o:grupo("Sombreiro")
	g:coluna("Haste", 0, 0, -1.5, 9, 0.6, B.VIGA)
	for i, q in { { 8.2, 11 }, { 9, 8.4 }, { 9.8, 5.6 }, { 10.6, 2.8 } } do
		local r = q[2] / 2
		local f = g:em(CFrame.Angles(0, i * 0.35, 0))
		f:enfeite("Palha", -r, r, q[1], q[1] + 0.9, -r, r, if i % 2 == 0 then B.PALHA2 else B.PALHA)
	end
end

function B.toalha(o: Kit.Obra, cor: Color3, faixa: Color3)
	o:enfeite("Toalha", -1.3, 1.3, -0.2, 0.1, -2.7, 2.7, cor, TECIDO)
	for _, z in { -2, 0, 2 } do
		o:enfeite("Toalha", -1.3, 1.3, 0.1, 0.13, z - 0.3, z + 0.3, faixa, TECIDO)
	end
end

-- Cadeira de praia baixa; quem senta olha para -Z.
function B.cadeira(o: Kit.Obra, cor: Color3)
	B.assento(o:caixa("Assento", -1.1, 1.1, 0.9, 1.1, -1.1, 1, cor, TECIDO))
	local e = o:em(CFrame.new(0, 1, 0.9) * CFrame.Angles(math.rad(22), 0, 0))
	e:caixa("Encosto", -1.1, 1.1, 0, 2.7, -0.1, 0.1, cor, TECIDO)
	for _, x in { -1.2, 1.2 } do
		o:enfeite("Armacao", x - 0.1, x + 0.1, -0.3, 1.9, -1.1, -0.9, B.BRANCO)
		o:enfeite("Armacao", x - 0.1, x + 0.1, -0.3, 1.9, 0.9, 1.1, B.BRANCO)
		o:enfeite("Braco", x - 0.18, x + 0.18, 1.9, 2.05, -1.2, 1.2, B.CLARA)
	end
end

-- Espreguiçadeira de madeira: pés em -Z.
function B.espreguicadeira(o: Kit.Obra, cor: Color3)
	B.assento(o:caixa("Espreguicadeira", -1.4, 1.4, 1, 1.25, -3.4, 1.2, B.DEQUE))
	o:enfeite("Colchao", -1.25, 1.25, 1.25, 1.55, -3.3, 1.1, cor, TECIDO)
	local e = o:em(CFrame.new(0, 1.15, 1.2) * CFrame.Angles(math.rad(-38), 0, 0))
	e:caixa("Encosto", -1.4, 1.4, -0.12, 0.12, 0, 3, B.DEQUE)
	e:enfeite("Colchao", -1.25, 1.25, 0.12, 0.4, 0, 2.9, cor, TECIDO)
	e:enfeite("Almofada", -1, 1, 0.4, 0.75, 1.8, 2.7, B.BRANCO, TECIDO)
	for _, z in { -3, 1 } do
		o:enfeite("Pe", -1.3, 1.3, -0.3, 1, z - 0.14, z + 0.14, B.VIGA)
	end
end

-- Prancha em pé, enfiada na areia.
function B.prancha(o: Kit.Obra, cor: Color3, faixa: Color3)
	local g = o:em(CFrame.Angles(math.rad(6), 0, 0))
	g:caixa("Prancha", -0.95, 0.95, 0.4, 6.4, -0.12, 0.12, cor)
	g:enfeite("Prancha", -0.72, 0.72, -0.8, 7.4, -0.11, 0.11, cor)
	g:enfeite("Prancha", -0.4, 0.4, 7.4, 8.1, -0.1, 0.1, cor)
	g:enfeite("Faixa", -0.18, 0.18, -0.6, 8, -0.16, 0.16, faixa)
end

-- Suporte com pranchas para alugar.
function B.pranchas(o: Kit.Obra, n: number, tom: number)
	local m = n * 1.3
	for _, x in { -m, m } do
		o:caixa("Pe", x - 0.25, x + 0.25, -1.4, 4.2, -0.25, 0.25, B.VIGA)
	end
	for _, y in { 1.4, 3.8 } do
		o:caixa("Travessa", -m, m, y, y + 0.35, 0.1, 0.4, B.VIGA)
	end
	for i = 0, n - 1 do
		local a = B.VIVAS[(i + tom) % #B.VIVAS + 1]
		local b = if i % 2 == 0 then B.BRANCO else World.preto
		B.prancha(em(o, -m + 1.3 + i * 2.6, 0.4, -0.35), a, b)
	end
end

function B.cooler(o: Kit.Obra, cor: Color3)
	o:enfeite("Cooler", -0.9, 0.9, -0.1, 1.2, -0.6, 0.6, cor)
	o:enfeite("Cooler", -1, 1, 1.2, 1.5, -0.7, 0.7, B.BRANCO)
	o:enfeite("Alca", -0.7, 0.7, 1.5, 1.75, -0.08, 0.08, cor)
end

function B.bola(o: Kit.Obra, d: number, a: Color3)
	local r = d / 2
	local p = o:enfeite("Bola", -r, r, 0, d, -r, r, a)
	p.Shape = Enum.PartType.Ball
	o:enfeite("BolaFaixa", -r * 0.35, r * 0.35, d * 0.06, d * 0.985, -r * 0.35, r * 0.35, B.BRANCO)
end

function B.castelo(o: Kit.Obra)
	local areia = World.arenito:Lerp(World.carvalho, 0.18)
	o:enfeite("Castelo", -1.6, 1.6, -0.2, 0.9, -1.6, 1.6, areia)
	for _, x in { -1.4, 1.4 } do
		for _, z in { -1.4, 1.4 } do
			o:coluna("Torre", x, z, 0, 1.8, 1, areia, false)
		end
	end
	o:coluna("Torre", 0, 0, 0.9, 2.6, 1.3, areia, false)
	o:enfeite("Bandeirinha", -0.04, 0.04, 2.6, 3.7, -0.04, 0.04, World.marrom)
	o:enfeite("Bandeirinha", 0.04, 0.8, 3.2, 3.7, -0.03, 0.03, World.vermelho)
	o:coluna("Balde", 2.9, 0.4, -0.1, 1, 0.95, World.azulClaro, false)
	o:barra("Pazinha", Vector3.new(2.6, 0, -1.2), Vector3.new(3.4, 1.4, -1), 0.3, 0.1, World.amarelo)
end

-- Um lugar na areia: guarda-sol, cadeiras ou toalhas e as coisas da família. Olha para -Z.
function B.acampamento(o: Kit.Obra, s: Random)
	local n = s:NextInteger(1, #B.VIVAS)
	local a, b = B.VIVAS[n], B.VIVAS[(n + s:NextInteger(1, 4)) % #B.VIVAS + 1]
	B.guardaSol(em(o, 0, 0, 1.2, s:NextNumber(0, 90)), a, if s:NextNumber() < 0.65 then B.BRANCO else b)
	if s:NextNumber() < 0.55 then
		B.cadeira(em(o, -2.4, 0, -0.6, 8), a)
		B.cadeira(em(o, 2.4, 0, -0.6, -8), b)
	else
		B.toalha(em(o, -2, 0, -0.8, 5), a, B.BRANCO)
		B.toalha(em(o, 2, 0, -0.6, -7), b, B.BRANCO)
	end
	if s:NextNumber() < 0.6 then
		B.cooler(em(o, s:NextNumber(-0.6, 0.6), 0, 2.8, s:NextNumber(-30, 30)), b)
	end
	local sorte = s:NextNumber()
	if sorte < 0.22 then
		B.castelo(em(o, 5.6, 0, -4, 30))
	elseif sorte < 0.45 then
		B.bola(em(o, -4.8, 0, -4), 1.7, b)
	elseif sorte < 0.6 then
		B.prancha(em(o, 4.8, 0, 2.6, 20), a, b)
	end
end

---------------------------------------------------------------------------------------------
-- Madeira e palha

-- Telhado de palha de quatro águas, em camadas, com o beiral em y.
function B.telhadoDePalha(o: Kit.Obra, lx: number, lz: number, y: number, camadas: number)
	local g = o:grupo("TelhadoDePalha")
	local menor = math.min(lx, lz) / 2
	for i = 0, camadas - 1 do
		local tira = menor * 0.94 * i / camadas
		local x, z = lx / 2 - tira, lz / 2 - tira
		local y0 = y + i * 1.35
		g:caixa("Palha", -x, x, y0, y0 + 1.5, -z, z, if i % 2 == 0 then B.PALHA else B.PALHA2, Mat.built, false)
	end
	-- franja da beira
	local x, z = lx / 2, lz / 2
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, z - 0.5, z)
		g:enfeite("Franja", -x, x, y - 0.6, y, a, b, B.PALHA2)
		a, b = P.lados(s, x - 0.5, x)
		g:enfeite("Franja", a, b, y - 0.6, y, -z, z, B.PALHA2)
	end
end

-- Telhado de duas águas com a cumeeira em X; `y`: topo das paredes; `alto`: quanto a cumeeira
-- sobe. Fecha os oitões e passa `beiral` das paredes.
function B.duasAguas(
	o: Kit.Obra,
	area: { number },
	y: number,
	alto: number,
	beiral: number,
	telha: Color3,
	oitao: Color3,
	material: Enum.Material?
)
	local x0, x1, z0, z1 = area[1], area[2], area[3], area[4]
	local zm, meia = (z0 + z1) / 2, (z1 - z0) / 2
	local xm, lx = (x0 + x1) / 2, x1 - x0 + beiral * 2
	local passa = 1 + beiral / meia
	for _, s in { -1, 1 } do
		Pecas.viga(
			o.pai,
			"Telhado",
			o.cf * Vector3.new(xm, y + alto + 0.25, zm),
			o.cf * Vector3.new(xm, y + alto + 0.25 - alto * passa, zm + s * meia * passa),
			lx,
			0.5,
			if s == 1 then telha:Lerp(World.preto, 0.08) else telha,
			material or Mat.built,
			true
		)
	end
	o:enfeite(
		"Cumeeira",
		x0 - beiral,
		x1 + beiral,
		y + alto + 0.1,
		y + alto + 0.7,
		zm - 0.5,
		zm + 0.5,
		telha:Lerp(World.preto, 0.2)
	)
	for _, x in { x0 + 0.25, x1 - 0.25 } do
		o:naParede("z", x, zm):frontao(-meia, meia, y, y + alto, -0.25, 0.25, oitao)
	end
end

-- Lampião num poste de madeira: acende à noite.
function B.lampiao(o: Kit.Obra, altura: number)
	local g = o:grupo("Lampiao")
	g:caixa("Poste", -0.35, 0.35, -1.5, altura, -0.35, 0.35, B.VIGA)
	g:enfeite("Braco", -0.2, 0.2, altura - 0.5, altura - 0.2, -2, 0, B.VIGA)
	g:enfeite("Tampa", -0.6, 0.6, altura - 1, altura - 0.8, -2.4, -1.2, World.preto)
	local l = g:enfeite("Lampada", -0.45, 0.45, altura - 2.2, altura - 1, -2.25, -1.35, World.betula)
	PatioPecas.luz(l, 26, 0.7)
	local luz = l:FindFirstChildOfClass("PointLight")
	if luz then
		luz.Color = B.QUENTE
	end
	PatioPecas.noite(g)
end

function B.poste(o: Kit.Obra, x: number, z: number, y0: number, y1: number, d: number?)
	o:coluna("Esteio", x, z, y0, y1, d or 1, B.VIGA)
end

-- Quiosque de palha com balcão na frente (-Z), 13 x 11. `cor` pinta o balcão.
function B.quiosque(o: Kit.Obra, cor: Color3, ponto: string)
	local g = o:grupo("Quiosque")
	g:caixa("Piso", -7, 7, -2.5, 0.25, -5.6, 6, B.DEQUE, TABUA)
	for _, x in { -6, 6 } do
		for _, z in { -4.4, 5 } do
			B.poste(g, x, z, 0, 9.4, 0.8)
		end
	end
	g:caixa("Balcao", -6, 6, 0.25, 3.4, -4.1, -3.1, cor)
	for i = 0, 5 do
		g:enfeite("Ripa", -5.8 + i * 2, -4.2 + i * 2, 0.6, 3.1, -4.2, -4.1, if i % 2 == 0 then B.BRANCO else cor)
	end
	g:caixa("Tampo", -6.5, 6.5, 3.4, 3.75, -4.7, -2.8, B.CLARA)
	g:caixa("Fundo", -6, 6, 0.25, 9.2, 4.6, 5, B.CLARA)
	g:caixa("Lateral", -6.2, -5.8, 0.25, 4, -3.1, 4.6, cor)
	g:caixa("Lateral", 5.8, 6.2, 0.25, 4, 1.6, 4.6, cor)
	-- bancada, prateleiras e o que se vende
	g:caixa("Bancada", -5.6, 1.6, 0.25, 3, 3, 4.6, B.VIGA)
	g:caixa("Geladeira", 2.4, 5.4, 0.25, 6.6, 2.8, 4.6, World.vermelho)
	g:enfeite("PortaDeVidro", 2.7, 5.1, 1.2, 6.2, 2.7, 2.8, World.vidroEscuro, Mat.glass)
	for i, y in { 4.6, 6.6 } do
		g:enfeite("Prateleira", -5.6, 1.6, y, y + 0.2, 3.7, 4.6, B.VIGA)
		for k = 0, 5 do
			local x = -5.1 + k * 1.2
			local c = B.VIVAS[(k * 3 + i) % #B.VIVAS + 1]
			g:enfeite("Garrafa", x - 0.25, x + 0.25, y + 0.2, y + 1.3, 3.9, 4.4, c)
		end
	end
	for i = 0, 3 do
		g:coluna("CocoVerde", -4.9 + i * 1.3, -3.7, 3.75, 4.75, 1.05, World.lima:Lerp(World.verde, 0.3), false)
	end
	for _, x in { -3.6, 0, 3.6 } do
		g:coluna("Banqueta", x, -6.7, -1.2, 2.2, 0.4, B.VIGA, false)
		B.assento(g:coluna("Banqueta", x, -6.7, 2.2, 2.6, 1.7, cor))
	end
	g:luminaria(0, 9.2, 0, 1.6, 1.6, 16, 0.4)
	B.telhadoDePalha(g, 17, 15, 9.2, 5)
	g:ponto(ponto, 0, 3, -7.6, 180)
end

-- Rede entre dois esteios, com 11 studs de vão em X.
function B.rede(o: Kit.Obra, cor: Color3)
	local g = o:grupo("Rede")
	for _, x in { -5.6, 5.6 } do
		B.poste(g, x, 0, -1.6, 6.4, 0.8)
	end
	local antes = Vector3.new(-5.5, 5.4, 0)
	for i = 1, 6 do
		local x = -5.5 + i * 11 / 6
		local p = Vector3.new(x, 5.4 - 3.1 * (1 - (x / 5.5) ^ 2), 0)
		local pano = i > 1 and i < 6
		viga(g, "Rede", antes, p, if pano then 2.7 else 0.3, 0.14, if pano then cor else B.CORDA)
		antes = p
	end
	local a = B.assento(g:caixa("Assento", -2.4, 2.4, 2, 2.3, -1, 1, cor))
	a.Transparency = 1
	a.CastShadow = false
end

-- Ducha da praia, no estrado.
function B.chuveiro(o: Kit.Obra)
	o:caixa("Estrado", -2.2, 2.2, -1, 0.2, -2.2, 2.2, B.DEQUE, TABUA)
	o:coluna("Cano", 0, 1.4, 0, 8.4, 0.5, World.ciano)
	o:enfeite("Cano", -0.15, 0.15, 8.1, 8.4, -0.4, 1.4, World.ciano)
	o:coluna("Ducha", 0, -0.4, 7.8, 8.1, 1.3, World.branco, false)
	o:enfeite("Torneira", -0.4, 0.4, 3.8, 4.1, 1, 1.2, World.vermelho)
	o:ponto("ducha", 0, 3, -0.4, 0)
end

-- Tocha de bambu: acende à noite.
function B.tocha(o: Kit.Obra)
	local g = o:grupo("Tocha")
	g:coluna("Haste", 0, 0, -1.4, 6.4, 0.35, B.PALHA2)
	g:coluna("Copo", 0, 0, 6, 7, 0.9, B.VIGA, false)
	local f = g:enfeite("Chama", -0.3, 0.3, 7, 8.1, -0.3, 0.3, World.laranja:Lerp(World.amarelo, 0.45))
	PatioPecas.luz(f, 20, 0.6)
	local luz = f:FindFirstChildOfClass("PointLight")
	if luz then
		luz.Color = B.QUENTE
	end
	PatioPecas.noite(g)
end

-- Fio de lâmpadas entre dois pontos, com a barriga no meio. Só a do meio ilumina de verdade.
function B.varal(o: Kit.Obra, a: Vector3, b: Vector3, desce: number)
	local g = o:grupo("Varal")
	local n = math.clamp(math.floor((b - a).Magnitude / 5), 3, 10)
	local antes = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.yAxis * desce * 4 * t * (1 - t)
		viga(g, "Fio", antes, p, 0.08, 0.08, World.preto)
		if i < n then
			local l =
				g:enfeite("Lampada", p.X - 0.25, p.X + 0.25, p.Y - 0.7, p.Y - 0.1, p.Z - 0.25, p.Z + 0.25, World.betula)
			if i == math.floor(n / 2) then
				PatioPecas.luz(l, 24, 0.55)
				local luz = l:FindFirstChildOfClass("PointLight")
				if luz then
					luz.Color = B.QUENTE
				end
			else
				l:SetAttribute("Lampada", true)
			end
		end
		antes = p
	end
	PatioPecas.noite(g)
end

-- Fogueira do luau, com pedras em volta e troncos para sentar.
function B.fogueira(o: Kit.Obra)
	local g = o:grupo("Fogueira")
	for i = 0, 9 do
		local f = g:em(CFrame.Angles(0, i * math.pi / 5, 0))
		f:enfeite("Pedra", -0.75, 0.75, -0.4, 0.7 + i % 3 * 0.15, -3, -1.9, World.pedra, PEDRA)
	end
	g:coluna("Cinza", 0, 0, -0.2, 0.15, 4, World.cinza, false)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		viga(g, "Lenha", d * 1.6 + Vector3.yAxis * 0.2, -d * 0.2 + Vector3.yAxis * 2.2, 0.5, 0.5, World.marrom)
	end
	for i, q in { { 1.3, 2.4, World.laranja }, { 0.85, 3.4, World.amarelo }, { 0.45, 4.2, World.betula } } do
		local r = (q[1] :: number) / 2
		local f = g:em(CFrame.Angles(0, i * 0.7, 0))
		local c = f:enfeite("Chama", -r, r, 0.5, q[2] :: number, -r, r, q[3] :: Color3)
		if i == 2 then
			PatioPecas.luz(c, 34, 1)
			local luz = c:FindFirstChildOfClass("PointLight")
			if luz then
				luz.Color = B.QUENTE
			end
		else
			c:SetAttribute("Lampada", true)
		end
	end
	PatioPecas.noite(g)
	for i = 0, 4 do
		local f = o:em(CFrame.Angles(0, i * math.pi * 0.4, 0))
		local t = Pecas.cilindro(
			o.pai,
			"TroncoDeitado",
			1.7,
			6,
			f.cf * CFrame.new(0, 0.7, -8.4),
			World.abeto,
			Enum.Material.Wood,
			true
		)
		B.assento(t)
	end
	o:ponto("fogueira", 0, 3, -5.4, 180)
end

---------------------------------------------------------------------------------------------
-- Guarita, quadra e barcos

-- Guarita de salva-vidas: olha para o mar (-Z); a escada fica atrás. Dá para subir.
function B.guarita(o: Kit.Obra)
	local g = o:grupo("Guarita")
	local v, y = World.vermelho, 8
	for _, x in { -4.4, 4.4 } do
		for _, z in { -4, 4 } do
			viga(g, "Perna", Vector3.new(x * 1.25, -4, z * 1.2), Vector3.new(x, y, z), 0.8, 0.8, B.BRANCO, true)
		end
		viga(g, "Tirante", Vector3.new(x * 1.2, 0, -4.7), Vector3.new(x, y - 0.6, 4), 0.35, 0.35, B.BRANCO)
	end
	g:caixa("Plataforma", -6, 6, y, y + 0.5, -7, 6, B.DEQUE, TABUA)
	local p = y + 0.5
	-- cabine, aberta para o mar
	g:caixa("Parede", -4.6, 4.6, p, p + 3, -2.6, -2.2, v)
	for _, x in { -4.6, 4.2 } do
		g:caixa("Parede", x, x + 0.4, p, p + 3, -2.6, 4, v)
		for _, z in { -2.6, 3.6 } do
			g:caixa("Quina", x, x + 0.4, p + 3, p + 8, z, z + 0.4, B.BRANCO)
		end
	end
	g:caixa("Parede", -4.6, -1.8, p, p + 8, 3.6, 4, v)
	g:caixa("Parede", 1.8, 4.6, p, p + 8, 3.6, 4, v)
	g:caixa("Faixa", -4.7, 4.7, p + 2.6, p + 3.1, -2.75, -2.15, B.BRANCO)
	-- telhado de duas águas
	for _, s in { -1, 1 } do
		viga(
			g,
			"Telhado",
			Vector3.new(0, p + 10, 0.6),
			Vector3.new(s * 6.4, p + 7.6, 0.6),
			10.4,
			0.35,
			if s == 1 then v else v:Lerp(World.preto, 0.12)
		)
	end
	g:frontao(-4.6, 4.6, p + 8, p + 9.7, 3.6, 4, B.BRANCO)
	g:frontao(-4.6, 4.6, p + 8, p + 9.7, -2.6, -2.2, B.BRANCO)
	-- banco, boia, prancha de resgate e bandeira
	B.assento(g:caixa("Banco", -3.4, 0, p, p + 1.6, 0.4, 1.8, B.CLARA))
	for i = 0, 7 do
		local a = i * math.pi / 4
		local c = if i % 2 == 0 then v else B.BRANCO
		local x, h = 2.4 + math.cos(a) * 1.05, p + 1.5 + math.sin(a) * 1.05
		g:enfeite("Boia", x - 0.42, x + 0.42, h - 0.42, h + 0.42, -2.95, -2.6, c)
	end
	B.prancha(em(g, -5.6, p - 0.2, 1.4, 90), World.amarelo, v)
	g:coluna("Mastro", 5.4, -6.4, p, p + 13, 0.3, B.BRANCO)
	g:enfeite("Bandeira", 5.5, 9, p + 10.6, p + 12.8, -6.45, -6.35, World.lima)
	-- guarda-corpo e escada
	for _, x in { -5.8, 5.8 } do
		g:caixa("Corrimao", x - 0.15, x + 0.15, p + 2.8, p + 3.1, -6.8, 5.8, B.BRANCO)
		for _, z in { -6.7, -0.4, 5.7 } do
			g:caixa("Balaustre", x - 0.15, x + 0.15, p, p + 2.8, z - 0.15, z + 0.15, B.BRANCO)
		end
	end
	g:caixa("Corrimao", -5.8, 5.8, p + 2.8, p + 3.1, -6.95, -6.65, B.BRANCO)
	g:lance(-1.8, 1.8, 17.5, 6, -0.6, p, nil, B.DEQUE)
	for _, x in { -2, 2 } do
		viga(g, "Corrimao", Vector3.new(x, 2.6, 17), Vector3.new(x, p + 3, 6), 0.25, 0.25, B.BRANCO)
	end
	g:ponto("salva_vidas", 0, p + 3, -4.8, 0)
end

-- Quadra de areia marcada com fita. `rede`: vôlei; sem ela, dois gols (futebol de areia).
function B.quadra(o: Kit.Obra, lx: number, lz: number, rede: boolean)
	local g = o:grupo(if rede then "QuadraDeVolei" else "CampoDeAreia")
	local x, z = lx / 2, lz / 2
	local fita = if rede then World.azulClaro else World.amarelo
	for _, s in { -1, 1 } do
		g:enfeite("Fita", -x, x, 0, 0.16, s * z - 0.15, s * z + 0.15, fita)
		g:enfeite("Fita", s * x - 0.15, s * x + 0.15, 0, 0.16, -z, z, fita)
	end
	if rede then
		for _, s in { -1, 1 } do
			g:coluna("Poste", 0, s * (z + 2), -1.4, 9, 0.6, B.VIGA)
		end
		g:enfeite("FaixaDaRede", -0.1, 0.1, 8, 8.5, -z - 2, z + 2, World.amarelo)
		g:enfeite("FaixaDaRede", -0.08, 0.08, 5, 5.25, -z - 2, z + 2, World.amarelo)
		local malha = g:enfeite("Rede", -0.03, 0.03, 5.2, 8, -z - 2, z + 2, B.BRANCO)
		malha.Transparency = 0.62
		for i = 0, 11 do
			local k = -z - 1 + i * (2 * z + 2) / 11
			g:enfeite("Malha", -0.05, 0.05, 5.2, 8, k - 0.04, k + 0.04, B.BRANCO)
		end
		g:ponto("volei_de_praia", -x / 2, 3, 0, -90)
		g:ponto("volei_de_praia", x / 2, 3, 0, 90)
		B.bola(em(g, x * 0.4, 0, z * 0.3), 1.5, World.amarelo)
	else
		for _, s in { -1, 1 } do
			local f = em(g, s * x, 0, 0, if s == 1 then 90 else -90)
			for _, k in { -5.5, 5.5 } do
				f:coluna("Trave", k, 0, -1, 6.6, 0.45, B.BRANCO)
				viga(f, "Trave", Vector3.new(k, 6.5, 0), Vector3.new(k, 0, 3.4), 0.2, 0.2, B.BRANCO)
			end
			f:caixa("Trave", -5.7, 5.7, 6.4, 6.8, -0.22, 0.22, B.BRANCO)
			local malha = f:enfeite("Rede", -5.5, 5.5, 0, 7.2, -0.03, 0.03, B.BRANCO)
			malha.CFrame = f.cf * CFrame.new(0, 3.2, 1.75) * CFrame.Angles(math.rad(-28), 0, 0)
			malha.Transparency = 0.6
		end
		B.bola(em(g, 0, 0, 0), 1.3, World.preto)
		g:ponto("futebol_de_areia", 0, 3, -3, 180)
	end
end

function B.caiaque(o: Kit.Obra, cor: Color3)
	o:caixa("Caiaque", -1.1, 1.1, 0, 1.1, -4, 4, cor)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 4, 5.6)
		o:enfeite("Caiaque", -0.75, 0.75, 0.15, 1.1, a, b, cor)
		a, b = P.lados(s, 5.6, 6.6)
		o:enfeite("Caiaque", -0.35, 0.35, 0.35, 1.1, a, b, cor)
	end
	o:enfeite("Assento", -0.7, 0.7, 1.1, 1.16, -1.2, 1.2, World.preto)
	o:barra("Remo", Vector3.new(-1.3, 1.3, -3), Vector3.new(0.9, 1.35, 3), 0.18, 0.18, B.CLARA)
	o:enfeite("Remo", -1.7, -0.9, 1.25, 1.37, -4.3, -3, World.amarelo)
end

-- Barco de pescador, puxado na areia ou amarrado (proa em -Z).
function B.barco(o: Kit.Obra, cor: Color3, faixa: Color3)
	o:caixa("Barco", -2.4, 2.4, 0, 0.6, -5, 6, cor)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 2.2, 2.7)
		o:caixa("Casco", a, b, 0.2, 2.4, -5, 6, cor)
		a, b = P.lados(s, 2.15, 2.8)
		o:enfeite("Faixa", a, b, 2.1, 2.55, -5, 6, faixa)
		viga(o, "Proa", Vector3.new(s * 2.45, 1.4, -5), Vector3.new(0, 2, -9.2), 0.5, 2.2, cor)
	end
	o:caixa("Popa", -2.4, 2.4, 0.2, 2.4, 5.6, 6, cor)
	for _, z in { -3, 1.4 } do
		B.assento(o:caixa("Banco", -2.2, 2.2, 1.4, 1.7, z - 0.6, z + 0.6, B.CLARA))
	end
	o:enfeite("Rede", -1.6, 1.5, 0.6, 1.3, 2.8, 5, World.ciano:Lerp(World.quartzo, 0.35), TECIDO)
	viga(o, "Remo", Vector3.new(-1.9, 2.5, 4.6), Vector3.new(-1.2, 2.7, -4), 0.22, 0.22, B.CLARA)
end

-- Jangada: toras, mastro e a vela triangular.
function B.jangada(o: Kit.Obra, vela: Color3)
	for i = -2, 2 do
		local t = Pecas.cilindro(
			o.pai,
			"Tora",
			1.3,
			13 - math.abs(i),
			o.cf * CFrame.new(i * 1.25, 0.5, 0) * CFrame.Angles(0, math.pi / 2, 0),
			B.CLARA,
			Enum.Material.Wood,
			true
		)
		t.CastShadow = true
	end
	o:caixa("Banco", -2, 2, 1.1, 2, 3, 3.8, B.VIGA)
	o:coluna("Mastro", 0, -2, 0, 17, 0.4, B.VIGA)
	viga(o, "Retranca", Vector3.new(0, 3.4, -2), Vector3.new(0, 4.4, 7), 0.25, 0.25, B.VIGA)
	Pecas.triangulo(
		o.pai,
		"Vela",
		o.cf * Vector3.new(0.05, 3.6, -1.8),
		o.cf * Vector3.new(0.05, 4.6, 6.8),
		o.cf * Vector3.new(0.05, 16.8, -1.8),
		0.12,
		vela,
		Mat.built
	)
end

function B.boiaDoMar(o: Kit.Obra, cor: Color3)
	o:coluna("BoiaDoMar", 0, 0, -0.8, 0.9, 2, cor, false)
	o:coluna("BoiaDoMar", 0, 0, 0.9, 1.6, 1, B.BRANCO, false)
end

-- Corda entre estacas, de a até b (no chão de cada ponta).
function B.cerca(o: Kit.Obra, a: Vector3, b: Vector3)
	local n = math.max(1, math.floor((b - a).Magnitude / 8 + 0.5))
	local antes: Vector3? = nil
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		o:coluna("Estaca", p.X, p.Z, p.Y - 2, p.Y + 2.8, 0.5, B.VIGA)
		local topo = p + Vector3.yAxis * 2.4
		if antes then
			local meio = antes:Lerp(topo, 0.5) - Vector3.yAxis * 0.5
			viga(o, "Corda", antes, meio, 0.18, 0.18, B.CORDA)
			viga(o, "Corda", meio, topo, 0.18, 0.18, B.CORDA)
		end
		antes = topo
	end
end

return B
