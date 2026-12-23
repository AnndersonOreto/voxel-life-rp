--!strict
-- Peças das Mansões (VOX-30): paredes de duas cores, vidraças com porta, telhado de telha
-- cinza-escura, cozinha, banheiros e garagem. A casa é entregue vazia: só a cozinha e os
-- banheiros vêm prontos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local MARMORE = Enum.Material.Marble

local em = P.em

local Q = {}

Q.INTERNA = M.PAREDE
Q.TELHA = World.cinza:Lerp(World.pedra, 0.1)
Q.PEDRA = World.pedra:Lerp(World.cinza, 0.25)

-- As cores de uma mansão.
export type Cores = { parede: Color3, base: Color3, madeira: Color3 }

function Q.vao(a: number, b: number, y0: number, y1: number): Kit.Vao
	return { a, b, y0, y1 }
end

---------------------------------------------------------------------------------------------
-- Paredes, vidros e pisos

-- Parede de fora: `lado` diz de que lado (+1 ou -1) fica a rua; o de dentro é claro.
function Q.fora(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	lado: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	cor: Color3,
	vaos: { Kit.Vao }?
)
	if lado > 0 then
		o:parede(eixo, pos, a0, a1, y0, y1, 1, Q.INTERNA, vaos, cor)
	else
		o:parede(eixo, pos, a0, a1, y0, y1, 1, cor, vaos, Q.INTERNA)
	end
end

function Q.dentro(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	vaos: { Kit.Vao }?
)
	o:parede(eixo, pos, a0, a1, y0, y1, 0.6, Q.INTERNA, vaos)
end

-- Portas de quarto (4 studs de largura) nos vãos dados.
function Q.portas(o: Kit.Obra, eixo: string, pos: number, vaos: { Kit.Vao }, inverte: boolean?)
	for _, v in vaos do
		M.porta(o, eixo, pos, v, inverte)
	end
end

-- Vidraça com uma porta de vidro no meio (opcional).
function Q.vidraca(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, porta: Kit.Vao?, inverte: boolean?)
	M.vidraca(o, eixo, pos, v, 4.6, if porta then { porta } else nil)
	if porta then
		M.portaDeVidro(o, eixo, pos, porta, inverte)
	end
end

function Q.vidracas(o: Kit.Obra, eixo: string, pos: number, vaos: { Kit.Vao })
	for _, v in vaos do
		M.vidraca(o, eixo, pos, v, 4.6)
	end
end

-- Piso de tábua de um quarto ou sala.
function Q.tabua(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, y: number, cor: Color3)
	P.piso(o, x0, x1, z0, z1, y, cor, LENHO)
end

-- Ripas de madeira em pé na frente de uma parede (z = a face da frente).
function Q.ripado(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z: number, cor: Color3)
	o:enfeite("Fundo", x0, x1, y0, y1, z - 0.12, z, cor:Lerp(World.preto, 0.35))
	local n = math.max(1, math.floor((x1 - x0) / 0.95))
	local passo = (x1 - x0) / n
	for i = 1, n do
		local x = x0 + (i - 0.5) * passo
		o:enfeite("Ripa", x - 0.3, x + 0.3, y0, y1, z - 0.42, z - 0.12, cor, LENHO)
	end
end

-- Parede de pedra: placas de tons e saliências um pouco diferentes sobre a parede (face em z).
function Q.pedras(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z: number, cor: Color3)
	local linhas = math.max(1, math.floor((y1 - y0) / 1.5 + 0.5))
	local h = (y1 - y0) / linhas
	for k = 1, linhas do
		local x, i = x0, 0
		while x < x1 - 0.05 do
			i += 1
			local t = (i * 7 + k * 13 + i * k * 5) % 9
			local ate = math.min(x + 2.4 + t % 4 * 0.7, x1)
			if x1 - ate < 1.2 then
				ate = x1
			end
			local tom = cor:Lerp(if t % 2 == 0 then World.cinza else World.cinzaClaro, 0.06 + t * 0.022)
			o:enfeite("Pedra", x, ate - 0.08, y0 + (k - 1) * h, y0 + k * h - 0.08, z - 0.16 - t % 3 * 0.09, z, tom)
			x = ate
		end
	end
end

-- Toras deitadas, roliças, com as pontas cruzadas nos cantos da casa. As fiadas contam de
-- `chao`, para casar entre os trechos de uma parede com janelas.
function Q.toras(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z: number, cor: Color3, chao: number)
	local h = 1.1
	for k = math.floor((y0 - chao) / h + 0.01), math.ceil((y1 - chao) / h - 0.01) - 1 do
		local a, b = math.max(chao + k * h, y0), math.min(chao + (k + 1) * h, y1)
		if b - a < 0.12 then
			continue
		end
		local tom = cor:Lerp(if k % 2 == 0 then World.preto else World.betula, 0.05 + (k * 5) % 3 * 0.03)
		o:enfeite("Tora", x0, x1, a, b, z - 0.22, z, tom:Lerp(World.preto, 0.3), LENHO)
		if b - a > 0.35 then
			o:enfeite("Tora", x0, x1, a + 0.1, b - 0.1, z - 0.42, z - 0.22, tom, LENHO)
		end
	end
end

-- Tábuas em pé (ou toras deitadas) sobre um oitão, com a face em z.
function Q.oitaoDeMadeira(
	o: Kit.Obra,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z: number,
	cor: Color3,
	toras: boolean
)
	local meio, meia = (x0 + x1) / 2, (x1 - x0) / 2
	if toras then
		local n = math.max(1, math.floor((y1 - y0) / 1.1))
		for k = 0, n - 1 do
			local a, b = y0 + k * 1.1, y0 + (k + 1) * 1.1
			local m = meia * (1 - (b - y0) / (y1 - y0))
			if m > 0.4 then
				Q.toras(o, meio - m, meio + m, a, b, z, cor, y0)
			end
		end
		return
	end
	local n = math.max(2, math.floor((x1 - x0) / 0.95))
	for i = 1, n do
		local x = x0 + (i - 0.5) * (x1 - x0) / n
		local topo = y1 - (math.abs(x - meio) + 0.3) / meia * (y1 - y0)
		if topo - y0 > 0.3 then
			o:enfeite("Ripa", x - 0.3, x + 0.3, y0, topo, z - 0.3, z, cor, LENHO)
		end
	end
end

-- Telhado de uma água só: beira de baixo em z0, na altura y, subindo até z1.
function Q.agua(
	o: Kit.Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	inclina: number,
	telha: Color3?,
	forro: Color3?
)
	local cor = telha or Q.TELHA
	local ang = math.atan(inclina)
	local l = (z1 - z0) / math.cos(ang)
	local meio = CFrame.new((x0 + x1) / 2, y + (z1 - z0) / 2 * inclina, (z0 + z1) / 2) * CFrame.Angles(-ang, 0, 0)
	local g = o:em(meio)
	local m = (x1 - x0) / 2
	g:caixa("Forro", -m, m, -0.35, 0, -l / 2, l / 2, forro or World.quartzo, LENHO)
	local n = math.max(2, math.floor(l / 1.4))
	for i = 1, n do
		local z = -l / 2 + (i - 0.5) * l / n
		local tom = cor:Lerp(World.preto, if i % 2 == 0 then 0.14 else 0.04)
		g:em(CFrame.new(0, 0.12, z) * CFrame.Angles(0.07, 0, 0))
			:enfeite("Telha", -m, m, -0.13, 0.13, -l / n / 2 - 0.2, l / n / 2 + 0.1, tom)
	end
	g:enfeite("Testeira", -m, m, -0.5, 0.2, -l / 2 - 0.2, -l / 2, M.METAL)
end

---------------------------------------------------------------------------------------------
-- Telhado

-- Cunhas do oitão (o triângulo da parede debaixo de um telhado de duas águas), de frente
-- para -Z. `vidro`: oitão de vidro, com montantes.
function Q.oitao(
	o: Kit.Obra,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	cor: Color3,
	vidro: boolean?
)
	local meio, meia = (x0 + x1) / 2, (x1 - x0) / 2
	for _, lado in { 1, -1 } do
		local cf = CFrame.fromMatrix(
			Vector3.new(meio - lado * meia / 2, (y0 + y1) / 2, (z0 + z1) / 2),
			Vector3.new(0, 0, -lado),
			Vector3.yAxis,
			Vector3.new(lado, 0, 0)
		)
		local c = Pecas.cunha(
			o.pai,
			if vidro then "Vidro" else "Oitao",
			Vector3.new(z1 - z0, y1 - y0, meia),
			o.cf * cf,
			if vidro then World.azulClaro else cor,
			if vidro then Mat.glass else Mat.built,
			true
		)
		if vidro then
			c.Transparency = 0.45
			c.CastShadow = false
			local z = (z0 + z1) / 2
			o:barra("Montante", Vector3.new(meio - lado * meia, y0, z), Vector3.new(meio, y1, z), 0.5, 0.6, M.METAL)
		end
	end
	if vidro then
		o:enfeite("Montante", meio - 0.15, meio + 0.15, y0, y1, z0 - 0.15, z1 + 0.15, M.METAL)
		for _, t in { -0.5, 0.5 } do
			local x = meio + t * meia
			o:enfeite("Montante", x - 0.12, x + 0.12, y0, (y0 + y1) / 2, z0 - 0.15, z1 + 0.15, M.METAL)
		end
		o:enfeite("Montante", x0, x1, y0 - 0.2, y0 + 0.2, z0 - 0.2, z1 + 0.2, M.METAL)
	end
end

-- Telhado de telhas: beiral de (x0, z0) a (x1, z1) na altura y, com a cumeeira ao longo de x.
-- `esq` e `dir`: água também na ponta de -x e na de +x (quatro águas); sem, a ponta é reta e
-- pede um oitão. Cada fiada de telhas é uma tábua um pouco levantada na beira de baixo.
function Q.telhado(
	o: Kit.Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	inclina: number,
	esq: boolean,
	dir: boolean,
	telha: Color3?,
	forro: Color3?
): number
	local corDaTelha, corDoForro = telha or Q.TELHA, forro or World.quartzo
	local r = (z1 - z0) / 2
	local cume = y + r * inclina
	local meio = (z0 + z1) / 2
	local e, d = if esq then r else 0, if dir then r else 0
	local function mundo(x: number, h: number, z: number): Vector3
		return o.cf:PointToWorldSpace(Vector3.new(x, h, z))
	end
	-- forro inclinado (o que se vê por baixo) e a base das telhas
	local function agua(a: Vector3, b: Vector3, c: Vector3, f: Vector3)
		Pecas.triangulo(o.pai, "Forro", a, b, c, 0.4, corDoForro, Mat.built)
		Pecas.triangulo(o.pai, "Forro", a, c, f, 0.4, corDoForro, Mat.built)
	end
	local ce, cd = mundo(x0 + e, cume, meio), mundo(x1 - d, cume, meio)
	agua(mundo(x0, y, z0), mundo(x1, y, z0), cd, ce)
	agua(mundo(x1, y, z1), mundo(x0, y, z1), ce, cd)
	if esq then
		Pecas.triangulo(o.pai, "Forro", mundo(x0, y, z1), mundo(x0, y, z0), ce, 0.4, corDoForro, Mat.built)
	end
	if dir then
		Pecas.triangulo(o.pai, "Forro", mundo(x1, y, z0), mundo(x1, y, z1), cd, 0.4, corDoForro, Mat.built)
	end
	-- fiadas de telha
	local ang = math.atan(inclina)
	local n = math.max(2, math.floor(r / 1.35 + 0.5))
	local passo = r / n
	local fundo = passo / math.cos(ang) + 0.35
	for i = 1, n do
		local dist = (i - 0.5) * passo
		local h = y + dist * inclina + 0.24
		local cor = corDaTelha:Lerp(World.preto, if i % 2 == 0 then 0.14 else 0.04)
		local a, b = x0 + (if esq then dist else 0), x1 - (if dir then dist else 0)
		for _, s in { 1, -1 } do
			local z = if s > 0 then z0 + dist else z1 - dist
			local cf = CFrame.new((a + b) / 2, h, z) * CFrame.Angles(s * (-ang + 0.07), 0, 0)
			Pecas.nova(o.pai, "Telha", Vector3.new(b - a, 0.26, fundo), o.cf * cf, cor, Mat.built, false)
		end
		local largo = z1 - z0 - 2 * dist
		for _, lado in { { esq, 1, x0 + dist }, { dir, -1, x1 - dist } } :: { { any } } do
			if lado[1] and largo > 0.2 then
				local cf = CFrame.new(lado[3], h, meio) * CFrame.Angles(0, 0, lado[2] * (ang - 0.07))
				Pecas.nova(o.pai, "Telha", Vector3.new(fundo, 0.26, largo), o.cf * cf, cor, Mat.built, false)
			end
		end
	end
	-- cumeeira e espigões
	local escura = corDaTelha:Lerp(World.preto, 0.3)
	local topo = Vector3.new(0, 0.42, 0)
	local pe, pd = Vector3.new(x0 + e, cume, meio) + topo, Vector3.new(x1 - d, cume, meio) + topo
	o:barra("Cumeeira", pe, pd, 1.5, 0.45, escura)
	for _, z in { z0, z1 } do
		if esq then
			o:barra("Espigao", Vector3.new(x0, y, z) + topo, pe, 1.3, 0.4, escura)
		end
		if dir then
			o:barra("Espigao", Vector3.new(x1, y, z) + topo, pd, 1.3, 0.4, escura)
		end
		-- testeira e calha na beira de baixo
		local fora = if z == z0 then -0.25 else 0.25
		o:enfeite("Testeira", x0, x1, y - 0.45, y + 0.3, math.min(z, z + fora), math.max(z, z + fora), M.METAL)
	end
	for _, p in { { esq, x0, -0.25 }, { dir, x1, 0.25 } } :: { { any } } do
		local x, fora = p[2], p[3]
		if p[1] then
			o:enfeite("Testeira", math.min(x, x + fora), math.max(x, x + fora), y - 0.45, y + 0.3, z0, z1, M.METAL)
		else
			-- ponta reta: a testeira sobe com as duas águas
			for _, z in { z0, z1 } do
				o:barra("Testeira", Vector3.new(x, y, z), Vector3.new(x, cume, meio), 0.4, 0.9, M.METAL)
			end
		end
	end
	return cume
end

---------------------------------------------------------------------------------------------
-- Cozinha e banheiros (o que já vem pronto)

-- Cozinha encostada em +Z, com `largura` studs: geladeira numa ponta, pia no meio, cooktop,
-- forno e coifa. `janela`: deixa livre a parede de cima da pia.
function Q.cozinha(o: Kit.Obra, largura: number, cor: Color3, janela: boolean?)
	local m = largura / 2
	local tampo = World.quartzo
	-- geladeira de duas portas
	o:caixa("Geladeira", m - 3.4, m, 0, 7.6, -1.5, 1, World.cinzaClaro:Lerp(World.branco, 0.45))
	o:enfeite("Porta", m - 1.74, m - 1.66, 0.3, 7.5, -1.56, -1.5, M.METAL)
	for _, x in { m - 2.1, m - 1.3 } do
		o:enfeite("Puxador", x - 0.08, x + 0.08, 3, 5.6, -1.75, -1.5, M.METAL)
	end
	o:enfeite("Armario", m - 3.4, m, 7.8, 9.4, -1, 1, cor, LENHO)
	-- armários de baixo e tampo
	local a, b = -m, m - 3.6
	o:caixa("Armario", a, b, 0.4, 3.1, -1.2, 1, cor, LENHO)
	o:enfeite("Rodape", a, b, 0, 0.4, -0.9, 1, M.METAL)
	o:caixa("Tampo", a - 0.1, b, 3.1, 3.4, -1.4, 1, tampo, MARMORE)
	o:enfeite("Espelho", a, b, 3.4, if janela then 4.1 else 6.2, 0.9, 1, tampo, MARMORE)
	local n = math.max(2, math.floor((b - a) / 2.4))
	for i = 1, n do
		local x = a + (i - 0.5) * (b - a) / n
		local w = (b - a) / n / 2 - 0.08
		o:enfeite("Porta", x - w, x + w, 0.55, 2.95, -1.28, -1.2, cor:Lerp(World.quartzo, 0.08), LENHO)
		o:enfeite("Puxador", x - 0.5, x + 0.5, 2.65, 2.75, -1.4, -1.28, M.METAL)
	end
	-- pia
	local xp = a + (b - a) * 0.62
	o:enfeite("Cuba", xp - 1.3, xp + 1.3, 3.36, 3.44, -0.9, 0.5, M.METAL)
	o:enfeite("Torneira", xp - 0.08, xp + 0.08, 3.4, 4.7, 0.5, 0.66, World.branco)
	o:enfeite("Torneira", xp - 0.08, xp + 0.08, 4.6, 4.75, -0.3, 0.6, World.branco)
	-- cooktop, forno e coifa
	local xf = a + (b - a) * 0.22
	o:enfeite("Cooktop", xf - 1.4, xf + 1.4, 3.4, 3.46, -1.1, 0.5, World.preto)
	for _, x in { -0.7, 0.7 } do
		for _, z in { -0.7, 0.1 } do
			o:coluna("Boca", xf + x, z, 3.46, 3.52, 0.7, World.cinza, false)
		end
	end
	o:enfeite("Forno", xf - 1.3, xf + 1.3, 0.6, 2.9, -1.36, -1.26, World.preto)
	o:enfeite("Forno", xf - 1, xf + 1, 0.9, 2.2, -1.4, -1.36, World.vidroEscuro, Mat.glass)
	o:enfeite("Puxador", xf - 1, xf + 1, 2.45, 2.6, -1.55, -1.36, World.branco)
	if not janela then
		o:enfeite("Coifa", xf - 1.5, xf + 1.5, 6.6, 7, -1, 1, M.METAL)
		o:enfeite("Coifa", xf - 0.6, xf + 0.6, 7, 10.6, -0.1, 1, M.METAL)
		local c, d = xf + 1.7, b
		if d - c > 2 then
			o:enfeite("Armario", c, d, 6.4, 9.4, -0.3, 1, cor, LENHO)
		end
	end
end

-- Ilha com bancada e banquetas do lado de -Z.
function Q.ilha(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Ilha", -m, m, 0.3, 3.1, -0.9, 1.4, cor, LENHO)
	o:enfeite("Rodape", -m + 0.2, m - 0.2, 0, 0.3, -0.7, 1.2, M.METAL)
	o:caixa("Tampo", -m - 0.2, m + 0.2, 3.1, 3.45, -2, 1.6, World.quartzo, MARMORE)
	local n = math.max(2, math.floor(largura / 2.8))
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		o:coluna("Banqueta", x, -2.7, 0, 2.1, 0.25, M.METAL, false)
		o:coluna("Banqueta", x, -2.7, 0, 0.15, 1.3, M.METAL, false)
		o:coluna("Banqueta", x, -2.7, 2.1, 2.45, 1.6, World.quartzo, false)
	end
end

function Q.pendentes(o: Kit.Obra, largura: number, teto: number, n: number)
	for i = 1, n do
		local x = -largura / 2 + (i - 0.5) * largura / n
		o:enfeite("Fio", x - 0.04, x + 0.04, 7.2, teto, -0.04, 0.04, M.METAL)
		o:luminaria(x, 7.3, 0, 0.9, 0.9, 12, 0.25)
	end
end

function Q.pia(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Gabinete", -m, m, 1, 2.8, -1.1, 0.7, cor, LENHO)
	o:caixa("Tampo", -m - 0.1, m + 0.1, 2.8, 3.1, -1.2, 0.7, World.quartzo, MARMORE)
	o:enfeite("Cuba", -0.9, 0.9, 3.1, 3.5, -0.8, 0.3, World.branco)
	o:enfeite("Torneira", -0.07, 0.07, 3.1, 4.2, 0.4, 0.55, M.METAL)
	o:enfeite("Torneira", -0.07, 0.07, 4.1, 4.22, -0.2, 0.5, M.METAL)
	local e = o:enfeite("Espelho", -m, m, 4.4, 8, 0.6, 0.7, World.vidro, Mat.glass)
	e.Reflectance = 0.25
	o:enfeite("Moldura", -m, m, 8, 8.15, 0.5, 0.7, World.betula, Mat.light)
end

-- Banheiro pronto: as peças ficam encostadas em +Z, nas posições x dadas.
export type Banheiro = { pia: number, larguraDaPia: number?, vaso: number, box: number, banheira: { number }? }
function Q.banheiro(o: Kit.Obra, b: Banheiro, cor: Color3)
	local g = o:grupo("Banheiro")
	Q.pia(em(g, b.pia, 0, -0.7), b.larguraDaPia or 3.4, cor)
	M.vaso(em(g, b.vaso, 0, -1.1))
	M.box(em(g, b.box, 0, -2))
	if b.banheira then
		M.banheira(em(g, b.banheira[1], 0, b.banheira[2]), b.banheira[3], b.banheira[4], true)
	end
end

---------------------------------------------------------------------------------------------
-- Garagem

-- Garagem de 3 carros, com a frente (os portões) em z0. `portoes`: os vãos na parede da
-- frente. Os portões ficam recolhidos no teto até o módulo de portas usar.
function Q.garagem(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, portoes: { Kit.Vao }, cor: Color3?)
	local g = o:grupo("Garagem")
	g:enfeite("PisoDaGaragem", x0, x1, 0, 0.05, z0, z1, World.pedra, Mat.sidewalk)
	for i, v in portoes do
		local meio = (v[1] + v[2]) / 2
		g:enfeite("Portao", v[1], v[2], v[4] + 0.2, v[4] + 0.4, z0 + 1, z0 + 9.5, cor or World.cinzaClaro)
		for _, x in { v[1] + 0.1, v[2] - 0.1 } do
			g:enfeite("Trilho", x - 0.1, x + 0.1, v[4] + 0.1, v[4] + 0.45, z0 + 0.6, z0 + 10, M.METAL)
			g:enfeite("Trilho", x - 0.1, x + 0.1, 0, v[4], z0 + 0.5, z0 + 0.7, M.METAL)
		end
		if i > 1 then
			local x = (portoes[i - 1][2] + v[1]) / 2
			g:enfeite("Linha", x - 0.15, x + 0.15, 0.05, 0.09, z0 + 1.5, z1 - 1, World.quartzo)
		end
		g:luminaria(meio, 10.9, (z0 + z1) / 2, 1, 7, 22, 0.35, true)
		local p = o:ponto("garagem", meio, 3, (z0 + z1) / 2, 0)
		p:SetAttribute("vaga", i)
	end
end

-- Arandela de parede, acesa só de noite (parede atrás, em +Z).
function Q.arandela(o: Kit.Obra)
	local g = o:grupo("Arandela")
	g:enfeite("Arandela", -0.35, 0.35, -0.9, 0.9, -0.5, 0, M.METAL)
	local l = g:enfeite("Lampada", -0.22, 0.22, -0.7, 0.7, -0.6, -0.5, World.betula)
	PatioPecas.luz(l, 13, 0.35)
	PatioPecas.noite(g)
end

return Q
