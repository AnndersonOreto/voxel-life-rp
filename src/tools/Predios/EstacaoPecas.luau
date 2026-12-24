--!strict
-- Peças da Estação Centro (VOX-29): cores, vãos em arco, telhado de telha, marquise, grade de
-- ferro, bancos, relógios, placas e a locomotiva antiga.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local E = {}

E.PEDRA = World.arenito:Lerp(World.quartzo, 0.55)
E.PEDRA2 = World.arenito:Lerp(World.pedra, 0.25)
E.TIJOLO = World.tijolo:Lerp(World.terracota, 0.55):Lerp(World.vermelho, 0.2)
E.TELHA = World.terracota:Lerp(World.laranja, 0.28)
E.TELHA2 = World.terracota:Lerp(World.marrom, 0.25)
E.FERRO = World.verde:Lerp(World.preto, 0.62)
E.PISO = World.terracota:Lerp(World.arenito, 0.3)
E.MADEIRA = World.marrom:Lerp(World.abeto, 0.35)
E.INTERNA = World.quartzo:Lerp(World.arenito, 0.3)
E.PLACA = World.azul:Lerp(World.preto, 0.35)

E.PLATAFORMA = 1.8 -- piso da estação (e das plataformas), acima da calçada
E.CHAO = -1.2 -- grama em volta

---------------------------------------------------------------------------------------------
-- Arcos

-- Enche os cantos de cima de um vão retangular (centro ± raio, de y a y + raio) e deixa um
-- arco redondo. `n`: faixas do arco.
function E.arco(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	centro: number,
	raio: number,
	y: number,
	esp: number,
	cor: Color3,
	n: number
)
	local f = o:naParede(eixo, pos, centro)
	for i = 0, n - 1 do
		local a, b = math.pi * i / n, math.pi * (i + 1) / n
		local x0, x1 = -raio * math.cos(a), -raio * math.cos(b)
		local h0, h1 = raio * math.sin(a), raio * math.sin(b)
		local lo, hi = math.min(h0, h1), math.max(h0, h1)
		if raio - hi > 0.02 then
			f:caixa("Arco", x0, x1, y + hi, y + raio, -esp / 2, esp / 2, cor)
		end
		if hi - lo > 0.02 then
			local s = if h1 > h0 then -1 else 1
			Pecas.cunha(
				f.pai,
				"Arco",
				Vector3.new(esp, hi - lo, x1 - x0),
				f.cf
					* CFrame.fromMatrix(
						Vector3.new((x0 + x1) / 2, y + (lo + hi) / 2, 0),
						Vector3.new(0, 0, s),
						Vector3.new(0, -1, 0),
						Vector3.new(s, 0, 0)
					),
				cor,
				Mat.built,
				true
			)
		end
	end
end

-- Moldura de pedra em volta do arco, saindo dos dois lados da parede.
function E.moldura(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	centro: number,
	raio: number,
	y0: number,
	y: number,
	esp: number,
	cor: Color3,
	n: number
)
	local f = o:naParede(eixo, pos, centro)
	local r = raio + 0.35
	for i = 0, n - 1 do
		local a, b = math.pi * i / n, math.pi * (i + 1) / n
		f:barra(
			"Moldura",
			Vector3.new(-r * math.cos(a), y + r * math.sin(a), 0),
			Vector3.new(-r * math.cos(b), y + r * math.sin(b), 0),
			esp,
			0.9,
			cor
		)
	end
	for _, s in { -1, 1 } do
		f:enfeite("Moldura", s * r - 0.45, s * r + 0.45, y0, y, -esp / 2, esp / 2, cor)
	end
	f:enfeite("Chave", -0.7, 0.7, y + raio - 0.2, y + raio + 1.5, -esp / 2 - 0.15, esp / 2 + 0.15, cor)
end

function E.vaoEmArco(centro: number, raio: number, y0: number, y: number): Kit.Vao
	return { centro - raio, centro + raio, y0, y + raio }
end

-- Janela em arco num vão de E.vaoEmArco: vidro, caixilhos de ferro, peitoril e moldura.
function E.janela(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	centro: number,
	raio: number,
	y0: number,
	y: number,
	cor: Color3
)
	E.arco(o, eixo, pos, centro, raio, y, 1, cor, 6)
	local f = o:naParede(eixo, pos, centro)
	P.azulado(f, -raio, raio, y0, y + raio, -0.1, 0.1)
	for _, x in { -raio / 3, raio / 3 } do
		f:enfeite("Caixilho", x - 0.1, x + 0.1, y0, y + raio * 0.94, -0.2, 0.2, E.FERRO)
	end
	for _, h in { y0 + (y - y0) * 0.5, y } do
		f:enfeite("Caixilho", -raio, raio, h - 0.12, h + 0.12, -0.22, 0.22, E.FERRO)
	end
	f:enfeite("Peitoril", -raio - 0.8, raio + 0.8, y0 - 0.6, y0, -0.95, 0.95, E.PEDRA)
	E.moldura(o, eixo, pos, centro, raio, y0, y, 1.4, E.PEDRA, 6)
end

-- Portal em arco: `porta` = meia largura das folhas de vidro (0: passagem aberta).
function E.portal(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	centro: number,
	raio: number,
	y: number,
	cor: Color3,
	porta: number,
	inverte: boolean?
)
	local piso = E.PLATAFORMA
	E.arco(o, eixo, pos, centro, raio, y, 1, cor, 8)
	E.moldura(o, eixo, pos, centro, raio, piso, y, 1.6, E.PEDRA, 8)
	if porta > 0 then
		local f = o:naParede(eixo, pos, centro)
		local topo = piso + 8.6
		P.azulado(f, -raio, raio, topo + 0.5, y + raio, -0.1, 0.1)
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, porta + 0.5, raio)
			P.azulado(f, a, b, piso, topo + 0.5, -0.1, 0.1)
			f:enfeite(
				"Caixilho",
				s * raio * 0.4 - 0.12,
				s * raio * 0.4 + 0.12,
				topo,
				y + raio * 0.9,
				-0.22,
				0.22,
				E.FERRO
			)
		end
		f:enfeite("Caixilho", -raio, raio, topo + 0.1, topo + 0.7, -0.3, 0.3, E.FERRO)
		f:enfeite("Caixilho", -raio, raio, y - 0.15, y + 0.15, -0.25, 0.25, E.FERRO)
		o:portaNoVao(eixo, pos, { centro - porta, centro + porta, piso, topo }, E.MADEIRA, E.FERRO, true, inverte)
	end
end

---------------------------------------------------------------------------------------------
-- Telhados

local function tri(o: Kit.Obra, a: Vector3, b: Vector3, c: Vector3, esp: number, cor: Color3)
	Pecas.triangulo(
		o.pai,
		"Telhado",
		o.cf:PointToWorldSpace(a),
		o.cf:PointToWorldSpace(b),
		o.cf:PointToWorldSpace(c),
		esp,
		cor,
		Mat.built
	)
end

-- Telhado de quatro águas (telha), com fiadas, cumeeira e beiral de pedra. Se for quadrado,
-- vira uma pirâmide. `telha` e `fiada`: cores (sem elas, a terracota da Estação Centro).
function E.telhado(
	o: Kit.Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	alt: number,
	telha: Color3?,
	fiada: Color3?
)
	local TELHA, TELHA2 = telha or E.TELHA, fiada or E.TELHA2
	local m = math.min(x1 - x0, z1 - z0) / 2
	local zm = (z0 + z1) / 2
	local a, b, c, d = Vector3.new(x0, y, z0), Vector3.new(x1, y, z0), Vector3.new(x1, y, z1), Vector3.new(x0, y, z1)
	local e, f = Vector3.new(x0 + m, y + alt, zm), Vector3.new(x1 - m, y + alt, zm)
	for _, t in { { a, b, f }, { c, d, e }, { b, c, f }, { d, a, e } } do
		tri(o, t[1], t[2], t[3], 0.5, TELHA)
	end
	if (f - e).Magnitude > 0.1 then
		tri(o, a, f, e, 0.5, TELHA)
		tri(o, c, e, f, 0.5, TELHA)
		o:barra("Cumeeira", e, f, 1, 0.7, TELHA2)
	end
	for _, q in { { a, e }, { d, e }, { b, f }, { c, f } } do
		o:barra("Cumeeira", q[1], q[2], 0.8, 0.6, TELHA2)
	end
	-- fiadas de telha
	local n = math.max(2, math.floor(m / 2.4))
	for i = 1, n - 1 do
		local r = i / n
		local g, h = m * r, y + alt * r + 0.08
		local p, q = Vector3.new(x0 + g, h, z0 + g), Vector3.new(x1 - g, h, z0 + g)
		local s, t = Vector3.new(x1 - g, h, z1 - g), Vector3.new(x0 + g, h, z1 - g)
		for _, l in { { p, q }, { q, s }, { s, t }, { t, p } } do
			o:barra("Fiada", l[1], l[2], 0.3, 0.22, TELHA2)
		end
	end
	for _, r in { { x0 - 0.3, x1 + 0.3, z0 - 0.3, z0 + 0.5 }, { x0 - 0.3, x1 + 0.3, z1 - 0.5, z1 + 0.3 } } do
		o:enfeite("Calha", r[1], r[2], y - 0.7, y + 0.1, r[3], r[4], E.PEDRA)
	end
	for _, r in { { x0 - 0.3, x0 + 0.5 }, { x1 - 0.5, x1 + 0.3 } } do
		o:enfeite("Calha", r[1], r[2], y - 0.69, y + 0.09, z0 + 0.5, z1 - 0.5, E.PEDRA)
	end
end

-- Marquise da plataforma, ao longo de x: colunas de ferro no meio (z = 0), mãos-francesas,
-- telhado de duas águas e lambrequim. `meia`: meia largura; y = piso da plataforma.
function E.marquise(o: Kit.Obra, x0: number, x1: number, meia: number, piso: number, telha: Color3?, fiada: Color3?)
	local TELHA, TELHA2 = telha or E.TELHA, fiada or E.TELHA2
	local beira, topo = piso + 10.8, piso + 13.4
	local inclinado = math.sqrt(meia ^ 2 + (topo - beira) ^ 2)
	for _, s in { -1, 1 } do
		local de, ate = Vector3.new((x0 + x1) / 2, beira, s * meia), Vector3.new((x0 + x1) / 2, topo, 0)
		local cf = CFrame.lookAt((de + ate) / 2, ate)
		Pecas.nova(o.pai, "Cobertura", Vector3.new(x1 - x0, 0.35, inclinado), o.cf * cf, TELHA, Mat.built, true)
		for i = 1, 3 do
			local p = de:Lerp(ate, i / 4) + Vector3.new(0, 0.25, 0)
			o:enfeite("Fiada", x0, x1, p.Y - 0.1, p.Y + 0.1, p.Z - 0.15, p.Z + 0.15, TELHA2)
		end
		o:enfeite("Lambrequim", x0 - 0.1, x1 + 0.1, beira - 1, beira + 0.2, s * meia - 0.12, s * meia + 0.12, E.FERRO)
	end
	o:enfeite("Cumeeira", x0 - 0.1, x1 + 0.1, topo - 0.1, topo + 0.45, -0.5, 0.5, TELHA2)
	o:enfeite("Viga", x0, x1, topo - 1.3, topo - 0.6, -0.3, 0.3, E.FERRO)
	-- frontões nas pontas
	for _, x in { x0, x1 } do
		em(o, x, 0, 0, 90):frontao(-meia, meia, beira - 0.1, topo, -0.15, 0.15, E.FERRO)
	end
	local n = math.max(1, math.floor((x1 - x0 - 6) / 17.5 + 0.5))
	for i = 0, n do
		local x = x0 + 3 + (x1 - x0 - 6) * i / n
		o:caixa("Base", x - 0.75, x + 0.75, piso, piso + 1.6, -0.75, 0.75, E.PEDRA)
		o:coluna("Coluna", x, 0, piso + 1.6, topo - 1, 0.7, E.FERRO)
		o:coluna("Capitel", x, 0, piso + 8, piso + 8.5, 1.15, E.FERRO, false)
		for _, s in { -1, 1 } do
			o:barra(
				"MaoFrancesa",
				Vector3.new(x, piso + 8.3, 0),
				Vector3.new(x, beira + 0.3, s * (meia - 1.4)),
				0.3,
				0.4,
				E.FERRO
			)
			o:barra(
				"Travessa",
				Vector3.new(x, topo - 0.7, 0),
				Vector3.new(x, beira - 0.1, s * (meia - 0.2)),
				0.3,
				0.4,
				E.FERRO
			)
		end
	end
end

-- Lâmpada pendente de ferro; acende à noite (etiqueta no grupo de quem chama).
function E.pendente(o: Kit.Obra, x: number, y: number, z: number, haste: number, alcance: number, brilho: number)
	o:enfeite("Haste", x - 0.06, x + 0.06, y, y + haste, z - 0.06, z + 0.06, E.FERRO)
	o:coluna("Abajur", x, z, y - 0.3, y + 0.3, 2, E.FERRO, false)
	local l = o:coluna("Lampada", x, z, y - 0.55, y - 0.3, 1.4, World.betula:Lerp(World.quartzo, 0.4), false)
	PatioPecas.luz(l, alcance, brilho)
	local luz = l:FindFirstChildOfClass("PointLight")
	if luz then
		luz.Color = Color3.fromRGB(255, 230, 190)
	end
end

---------------------------------------------------------------------------------------------
-- Grades

-- Muro baixo de pedra com grade de ferro, ao longo de x, de 0 a `comprimento`. y0: pé do
-- muro; muro: topo da parte de pedra; topo: ponta da grade.
function E.grade(o: Kit.Obra, comprimento: number, y0: number, muro: number, topo: number)
	o:caixa("Muro", 0, comprimento, y0, muro, -0.55, 0.55, E.TIJOLO)
	o:enfeite("Rodape", 0, comprimento, y0, muro - (muro - y0) * 0.62, -0.68, 0.68, E.PEDRA2)
	o:caixa("Capa", 0, comprimento, muro, muro + 0.35, -0.8, 0.8, E.PEDRA)
	local pilares = math.max(1, math.floor(comprimento / 18 + 0.5))
	for i = 0, pilares do
		local x = comprimento * i / pilares
		o:caixa("Pilar", x - 0.95, x + 0.95, y0, topo - 0.4, -0.95, 0.95, E.PEDRA)
		o:enfeite("Pilar", x - 1.2, x + 1.2, topo - 0.4, topo + 0.1, -1.2, 1.2, E.PEDRA2)
	end
	for _, y in { muro + 1, topo - 1.1 } do
		o:enfeite("Barra", 0, comprimento, y - 0.12, y + 0.12, -0.14, 0.14, E.FERRO)
	end
	-- a colisão é uma folha só, e não barra por barra; passa do topo, para ninguém pular
	local folha = o:caixa("Folha", 0, comprimento, muro + 0.35, topo + 9, -0.1, 0.1, E.FERRO)
	folha.Transparency = 1
	folha.CastShadow = false
	local n = math.floor(comprimento / 1.35)
	for i = 1, n - 1 do
		local x = comprimento * i / n
		o:enfeite("Lanca", x - 0.09, x + 0.09, muro + 0.35, topo - (i % 2) * 0.45, -0.09, 0.09, E.FERRO)
	end
end

-- Guarda-corpo de ferro ao longo de x, de 0 a `comprimento`, com 3,6 de altura.
function E.guarda(o: Kit.Obra, comprimento: number, y: number)
	local folha = o:caixa("Folha", 0, comprimento, y, y + 3.6, -0.1, 0.1, E.FERRO)
	folha.Transparency = 1
	folha.CastShadow = false
	for _, h in { 0.4, 2, 3.4 } do
		o:enfeite("Barra", 0, comprimento, y + h - 0.12, y + h + 0.12, -0.13, 0.13, E.FERRO)
	end
	local n = math.max(1, math.floor(comprimento / 4 + 0.5))
	for i = 0, n do
		local x = comprimento * i / n
		o:enfeite("Balaustre", x - 0.18, x + 0.18, y, y + 3.6, -0.18, 0.18, E.FERRO)
	end
end

---------------------------------------------------------------------------------------------
-- Mobília

-- Banco comprido de madeira com encosto nos dois lados, ao longo de x.
function E.bancoDuplo(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	o:caixa("Banco", -m, m, 1.3, 1.65, -1.9, 1.9, E.MADEIRA)
	o:caixa("Banco", -m, m, 1.65, 4, -0.2, 0.2, E.MADEIRA)
	o:enfeite("Banco", -m, m, 4, 4.2, -0.35, 0.35, E.FERRO)
	for _, x in { -m + 0.25, m - 0.25 } do
		o:enfeite("Pe", x - 0.25, x + 0.25, 0, 1.3, -1.7, 1.7, E.FERRO)
		o:enfeite("Braco", x - 0.25, x + 0.25, 1.65, 2.7, -1.7, 1.7, E.FERRO)
	end
end

local function mostrador(o: Kit.Obra, d: number)
	o:disco("Relogio", 0, 0, -0.12, d, 0.24, E.FERRO)
	o:disco("Relogio", 0, 0, -0.3, d * 0.88, 0.14, World.quartzo)
	for i = 0, 11 do
		local a = i * math.pi / 6
		local r = d * 0.36
		local w = if i % 3 == 0 then 0.05 else 0.03
		local m = o:em(CFrame.new(math.sin(a) * r, math.cos(a) * r, -0.4) * CFrame.Angles(0, 0, -a))
		m:enfeite("Marca", -d * w / 2, d * w / 2, -d * 0.05, d * 0.05, -0.03, 0.03, World.preto)
	end
	for _, p in { { -60, 0.22, 0.05 }, { 60, 0.33, 0.035 } } do
		local m = o:em(CFrame.new(0, 0, -0.46) * CFrame.Angles(0, 0, -math.rad(p[1])))
		m:enfeite("Ponteiro", -d * p[3] / 2, d * p[3] / 2, -d * 0.04, d * p[2], -0.03, 0.03, World.preto)
	end
end
E.mostrador = mostrador

-- Relógio de duas faces, pendurado; lê-se de quem vem por x.
function E.relogio(o: Kit.Obra, haste: number)
	o:enfeite("Haste", -0.12, 0.12, 1.4, 1.4 + haste, -0.12, 0.12, E.FERRO)
	for _, g in { 90, -90 } do
		mostrador(em(o, 0, 0, 0, g):em(CFrame.new(0, 0, -0.15)), 3)
	end
end

-- Placa azul com o nome da estação, em dois postes; lê-se dos dois lados.
function E.placa(o: Kit.Obra, texto: string)
	for _, x in { -3.4, 3.4 } do
		o:caixa("Poste", x - 0.16, x + 0.16, 0, 7.4, -0.16, 0.16, E.FERRO)
	end
	local p = o:enfeite("Placa", -3.6, 3.6, 5.4, 7.2, -0.22, 0.22, E.PLACA)
	Pecas.escrever(p, texto, World.quartzo)
end

function E.lixeira(o: Kit.Obra)
	o:coluna("Lixeira", 0, 0, 0, 2.8, 1.7, E.FERRO)
	o:coluna("Lixeira", 0, 0, 2.8, 3.1, 1.9, World.latao, false)
end

-- Rocha grande, meio enterrada; `n` varia o tamanho e o giro.
function E.rocha(o: Kit.Obra, tamanho: number, n: number)
	local cor = World.pedra:Lerp(World.cinzaClaro, n % 3 * 0.25)
	for i, t in { { 0, 0, 1 }, { 0.55, 0.3, 0.62 }, { -0.5, 0.42, 0.5 } } do
		local s = tamanho * t[3]
		local p = o:caixa("Rocha", -s * 0.5, s * 0.5, -s * 0.45, s * 0.42, -s * 0.42, s * 0.42, cor, Enum.Material.Rock)
		p.CFrame = o.cf
			* CFrame.new(t[1] * tamanho, 0, t[2] * tamanho)
			* CFrame.Angles(0.22 * ((n + i) % 3 - 1), n * 0.9 + i * 1.3, 0.2 * ((n + i) % 2))
	end
end

---------------------------------------------------------------------------------------------
-- Locomotiva a vapor (peça de museu), com a frente em +x; y = 0 é o topo do trilho.
function E.locomotiva(o: Kit.Obra)
	local PRETO = World.preto:Lerp(World.cinza, 0.35)
	local VERDE = World.verde:Lerp(World.preto, 0.35)
	local VERM = World.vermelho
	local function deitado(nome: string, x0: number, x1: number, y: number, d: number, cor: Color3)
		Pecas.cilindro(o.pai, nome, d, x1 - x0, o.cf * CFrame.new((x0 + x1) / 2, y, 0), cor, Mat.built, true)
	end
	local function roda(x: number, d: number)
		for _, s in { -1, 1 } do
			o:disco("Roda", x, d / 2, s * 2.5, d, 0.5, VERM)
			o:disco("Roda", x, d / 2, s * 2.62, d * 0.78, 0.4, PRETO)
			for k = 0, 3 do
				local r = o:em(CFrame.new(x, d / 2, s * 2.86) * CFrame.Angles(0, 0, k * math.pi / 4))
				r:enfeite("Raio", -0.14, 0.14, -d * 0.4, d * 0.4, -0.06, 0.06, VERM)
			end
		end
	end
	o:caixa("Chassi", -9, 12, 2.4, 3.4, -2.1, 2.1, VERM)
	for _, x in { -5.4, -0.6, 4.2 } do
		roda(x, 4.4)
	end
	for _, x in { 8.2, 10.8 } do
		roda(x, 2.4)
	end
	for _, s in { -1, 1 } do
		o:enfeite("Biela", -5.6, 8.4, 2, 2.5, s * 3.05 - 0.12, s * 3.05 + 0.12, World.latao)
		o:caixa("Cilindro", 7.4, 10.4, 2.5, 4.5, s * 3 - 0.8, s * 3 + 0.8, PRETO)
	end
	deitado("Caldeira", -3.5, 11.6, 6.4, 5, VERDE)
	for _, x in { -1.6, 2.6, 6.8 } do
		deitado("Cinta", x - 0.15, x + 0.15, 6.4, 5.14, World.latao)
	end
	deitado("Fumeiro", 9, 11.9, 6.4, 5.2, PRETO)
	deitado("Porta", 11.9, 12.2, 6.4, 3.6, PRETO)
	deitado("Porta", 12.2, 12.4, 6.4, 0.9, World.latao)
	o:coluna("Chamine", 10.2, 0, 8.6, 11.4, 1.7, PRETO)
	o:coluna("Chamine", 10.2, 0, 11.4, 12, 2.4, PRETO)
	o:coluna("Domo", 5, 0, 8.6, 10, 2, World.latao)
	o:coluna("Domo", 0.6, 0, 8.6, 9.8, 1.7, VERDE)
	-- farol
	o:enfeite("Farol", 11.2, 12.2, 9.2, 10.6, -0.7, 0.7, PRETO)
	o:enfeite("Farol", 12.2, 12.3, 9.4, 10.4, -0.5, 0.5, World.betula, Mat.light)
	-- cabine
	o:caixa("Cabine", -9, -3.5, 3.4, 4, -2.7, 2.7, PRETO)
	for _, s in { -1, 1 } do
		o:caixa("Cabine", -8.8, -3.5, 4, 6.8, s * 2.6 - 0.15, s * 2.6 + 0.15, VERDE)
		for _, x in { -8.7, -3.7 } do
			o:caixa("Cabine", x - 0.2, x + 0.2, 6.8, 10.2, s * 2.6 - 0.15, s * 2.6 + 0.15, VERDE)
		end
	end
	o:caixa("Cabine", -9.6, -3, 10.2, 10.7, -3.2, 3.2, PRETO)
	-- limpa-trilhos
	o:caixa("Parachoque", 12, 12.6, 2.2, 3.6, -2.8, 2.8, VERM)
	Pecas.cunha(
		o.pai,
		"LimpaTrilhos",
		Vector3.new(4.6, 1.8, 2.2),
		o.cf * CFrame.new(13.1, 1.3, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		VERM,
		Mat.built,
		true
	)
	-- tender com carvão
	o:caixa("Tender", -17.5, -9.8, 2.6, 7, -2.7, 2.7, VERDE)
	o:enfeite("Friso", -17.6, -9.7, 6.4, 6.7, -2.8, 2.8, World.latao)
	for i = 0, 5 do
		local c = o:em(CFrame.new(-16.4 + i * 1.1, 7.1, (i % 3 - 1) * 1.2) * CFrame.Angles(i, i * 2, 0))
		c:enfeite("Carvao", -0.9, 0.9, -0.7, 0.7, -0.9, 0.9, World.preto)
	end
	for _, x in { -15.6, -11.8 } do
		roda(x, 2.8)
	end
end

return E
