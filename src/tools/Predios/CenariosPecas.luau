--!strict
-- Peças dos cenários da cidade (VOX-119): casas em obra, ruínas, sucata, mata queimada e o que
-- uma cidade larga nos cantos. Sem texto, sem porta e sem função: é paisagem. y = 0 é o chão;
-- as bases descem um pouco, porque o terreno não é liso. A frente é -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carros = require(script.Parent.CarrosPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local V = require(script.Parent.VagoesPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local C = {}

C.TIJOLO = World.terracota:Lerp(World.laranja, 0.14):Lerp(World.marrom, 0.12)
C.CONCRETO = World.cinzaClaro:Lerp(World.cinza, 0.25)
C.FERRUGEM = World.terracota:Lerp(World.marrom, 0.5)
C.CARVAO = World.preto:Lerp(World.marrom, 0.22)
C.CINZA = World.cinza:Lerp(World.cinzaClaro, 0.35)
C.TABUA = World.betula:Lerp(World.carvalho, 0.5)
C.PEDRA = World.pedra:Lerp(World.arenito, 0.18)
local FOLHA = Enum.Material.Grass
local LENHO = Enum.Material.Wood

local function viga(o: Kit.Obra, nome: string, a: Vector3, b: Vector3, d: number, cor: Color3, colide: boolean)
	Pecas.viga(o.pai, nome, o.cf:PointToWorldSpace(a), o.cf:PointToWorldSpace(b), d, d, cor, LENHO, colide)
end

-- Alturas em que as fiadas de uma parede começam e acabam: de `fiada` em `fiada`, mais o peitoril
-- e a verga de cada vão.
function C.fiadas(topo: number, fiada: number, vaos: { Kit.Vao }): { number }
	local ys = { -1.5 }
	for y = 0, topo, fiada do
		table.insert(ys, y)
	end
	for _, v in vaos do
		table.insert(ys, v[3])
		table.insert(ys, v[4])
	end
	table.sort(ys)
	local limpas = { ys[1] }
	for _, y in ys do
		if y - limpas[#limpas] > 0.2 then
			table.insert(limpas, y)
		end
	end
	return limpas
end

-- Parede que o tempo comeu, em fiadas deitadas: cada uma vai só até onde a parede ainda tem
-- altura. `alto(t)` recebe a posição ao longo da parede. `passo`: o tamanho do dente. As fiadas são
-- blocos desencontrados: de tijolo, ou de `pedra`, mais altos e irregulares.
function C.paredao(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a: number,
	b: number,
	alto: (number) -> number,
	vaos: { Kit.Vao },
	cor: Color3,
	esp: number,
	passo: number,
	pedra: boolean?
)
	local ts = { a, b }
	local n = math.max(1, math.floor((b - a) / passo + 0.5))
	for i = 1, n - 1 do
		table.insert(ts, a + (b - a) * i / n)
	end
	for _, v in vaos do
		table.insert(ts, math.clamp(v[1], a, b))
		table.insert(ts, math.clamp(v[2], a, b))
	end
	table.sort(ts)
	local maior = 0
	for i = 1, #ts - 1 do
		maior = math.max(maior, alto((ts[i] + ts[i + 1]) / 2))
	end
	local e = esp / 2
	local function bloco(t0: number, t1: number, y0: number, y1: number, tom: Color3)
		if eixo == "x" then
			o:caixa("Parede", t0, t1, y0, y1, pos - e, pos + e, tom)
		else
			o:caixa("Parede", pos - e, pos + e, y0, y1, t0, t1, tom)
		end
	end
	local ys = C.fiadas(maior, if pedra then 1.5 else 0.95, vaos)
	table.insert(ys, maior)
	for k = 1, #ys - 1 do
		local y0, y1 = ys[k], ys[k + 1]
		if y1 - y0 < 0.1 then
			continue
		end
		local meio = (y0 + y1) / 2
		local inicio: number? = nil
		local function fecha(t: number)
			local de = inicio
			inicio = nil
			if not de then
				return
			end
			local q, i = de, 0
			while q < t - 0.05 do
				local comprido = if pedra
					then 2.6 + (k * 5 + i * 3) % 4 * 0.6
					elseif i == 0 and k % 2 == 0 then 1.7
					else 3.4
				local ate = math.min(t, q + comprido)
				local tom = (k * 7 + i * 5) % 6
				bloco(
					q,
					ate,
					y0,
					y1,
					if pedra then cor:Lerp(World.cinza, tom * 0.06) else cor:Lerp(World.preto, tom * 0.03)
				)
				q, i = ate, i + 1
			end
		end
		for i = 1, #ts - 1 do
			local t0, t1 = ts[i], ts[i + 1]
			if t1 - t0 < 0.02 then
				continue
			end
			local t = (t0 + t1) / 2
			local cheio = alto(t) >= meio
			for _, v in vaos do
				if t > v[1] and t < v[2] and meio > v[3] and meio < v[4] then
					cheio = false
				end
			end
			if cheio then
				inicio = inicio or t0
			else
				fecha(t0)
			end
		end
		fecha(b)
	end
end

-- Altura que cai para uma das pontas, em dentes.
local function quebrada(
	a: number,
	b: number,
	h0: number,
	h1: number,
	dente: number,
	semente: number
): (number) -> number
	return function(t)
		local q = (t - a) / (b - a)
		return math.max(0.3, h0 + (h1 - h0) * q + math.noise(t / 2.3, semente, 0.7) * dente * 2)
	end
end

---------------------------------------------------------------------------------------------
-- Material de obra

function C.areia(o: Kit.Obra, r: number, cor: Color3)
	local g = o:grupo("MonteDeAreia")
	for i = 0, 3 do
		local k = r * (1 - i * 0.24)
		em(g, 0, 0, 0, i * 27):caixa(
			"Monte",
			-k,
			k,
			-1,
			0.5 + i * r * 0.17,
			-k * 0.85,
			k * 0.85,
			cor,
			Enum.Material.Sand
		)
	end
end

function C.tijolos(o: Kit.Obra, nx: number, ny: number, falta: number)
	local g = o:grupo("PilhaDeTijolos")
	for y = 0, ny - 1 do
		local fim = if y == ny - 1 then nx - falta else nx
		if fim > 0 then
			g:caixa(
				"Tijolos",
				0,
				fim * 1.1,
				y * 0.62,
				y * 0.62 + 0.56,
				-1.2,
				1.2,
				C.TIJOLO:Lerp(World.preto, y % 2 * 0.06)
			)
		end
	end
	for i = 1, 3 do
		em(g, i * 1.6 - 1, 0, 2.2 + i % 2, i * 40):caixa("Tijolo", -0.55, 0.55, 0, 0.55, -0.35, 0.35, C.TIJOLO)
	end
end

function C.betoneira(o: Kit.Obra)
	local g = o:grupo("Betoneira")
	local cor = World.laranja:Lerp(World.cinza, 0.45):Lerp(World.marrom, 0.25)
	for _, x in { -1.6, 1.6 } do
		g:barra("Pe", Vector3.new(x, 0, 1.6), Vector3.new(x, 3, 0), 0.25, 0.25, cor)
		g:barra("Pe", Vector3.new(x, 0, -1.6), Vector3.new(x, 3, 0), 0.25, 0.25, cor)
		g:em(CFrame.new(x * 1.12, 0.8, 1.5) * CFrame.Angles(0, math.pi / 2, 0))
			:disco("Roda", 0, 0, 0, 1.6, 0.4, World.preto)
	end
	local t = g:em(CFrame.new(0, 3.3, 0) * CFrame.Angles(math.rad(38), 0, 0))
	t:disco("Tambor", 0, 0, 0.2, 3.2, 2, cor)
	t:disco("Boca", 0, 0, -1.3, 2.3, 1, cor:Lerp(World.preto, 0.2))
	t:disco("Dentro", 0, 0, -1.82, 1.9, 0.06, World.preto, false)
	g:caixa("Motor", 1.8, 2.9, 1.8, 3, -0.6, 0.8, World.cinza)
end

function C.carrinhoDeMao(o: Kit.Obra)
	local g = o:grupo("CarrinhoDeMao")
	g:caixa("Cacamba", -1.1, 1.1, 1.1, 1.3, -1.6, 1.2, World.verde:Lerp(World.cinza, 0.5))
	for _, x in { -1.1, 1.1 } do
		g:barra(
			"Lado",
			Vector3.new(x * 1.1, 1.7, -1.8),
			Vector3.new(x * 1.1, 1.7, 1.3),
			0.12,
			0.9,
			World.verde:Lerp(World.cinza, 0.5)
		)
		g:barra("Cabo", Vector3.new(x * 0.7, 0.8, -2.4), Vector3.new(x, 1.5, 3.4), 0.18, 0.18, C.TABUA)
		g:barra("Pe", Vector3.new(x * 0.9, 1.1, 1), Vector3.new(x * 0.9, 0, 1.3), 0.15, 0.15, World.cinza)
	end
	g:em(CFrame.new(0, 0.65, -2.4) * CFrame.Angles(0, math.pi / 2, 0)):disco("Roda", 0, 0, 0, 1.3, 0.35, World.preto)
end

-- Andaime de tubo encostado numa parede: `n` lances ao longo de x.
function C.andaime(o: Kit.Obra, n: number, andares: number)
	local g = o:grupo("Andaime")
	local cor = World.cinza:Lerp(C.FERRUGEM, 0.35)
	for i = 0, n do
		for _, z in { 0, 3 } do
			g:barra("Tubo", Vector3.new(i * 6, -0.6, z), Vector3.new(i * 6, andares * 6 + 2.4, z), 0.22, 0.22, cor)
		end
	end
	for k = 1, andares do
		local y = k * 6
		for i = 0, n - 1 do
			g:barra("Tubo", Vector3.new(i * 6, y - 6, 0), Vector3.new(i * 6 + 6, y, 0), 0.16, 0.16, cor)
			g:caixa("Tabua", i * 6 - 0.3, i * 6 + 6.3, y, y + 0.2, 0.2, 1.5, C.TABUA, Mat.boardwalk)
			if (i + k) % 3 ~= 0 then
				g:caixa(
					"Tabua",
					i * 6 - 0.3,
					i * 6 + 6.3,
					y,
					y + 0.2,
					1.6,
					2.9,
					C.TABUA:Lerp(World.marrom, 0.2),
					Mat.boardwalk
				)
			end
		end
	end
end

-- Arranque de coluna: os ferros que sobram para fora do concreto.
function C.arranque(o: Kit.Obra, x: number, z: number, y: number, alto: number, s: Random)
	for _, q in { { -0.35, -0.35 }, { 0.35, -0.35 }, { 0.35, 0.35 }, { -0.35, 0.35 } } do
		local t = Vector3.new(s:NextNumber(-0.3, 0.3), 0, s:NextNumber(-0.3, 0.3))
		local p = Vector3.new(x + q[1], y - 0.4, z + q[2])
		o:barra("Ferro", p, p + t + Vector3.yAxis * (alto + s:NextNumber(-0.5, 0.5)), 0.12, 0.12, C.FERRUGEM)
	end
	o:enfeite("Estribo", x - 0.42, x + 0.42, y + alto * 0.5, y + alto * 0.5 + 0.1, z - 0.42, z + 0.42, C.FERRUGEM)
end

-- Tapume de tábuas velhas, com falhas, ao longo de x.
function C.tapume(o: Kit.Obra, comprimento: number, s: Random)
	local g = o:grupo("Tapume")
	local x = 0
	while x < comprimento do
		local l = s:NextNumber(1.6, 2.4)
		if s:NextNumber() < 0.86 then
			local t = g:em(
				CFrame.new(x + l / 2, 0, 0) * CFrame.Angles(s:NextNumber(-0.05, 0.05), 0, s:NextNumber(-0.04, 0.04))
			)
			t:caixa(
				"Tabua",
				-l / 2,
				l / 2,
				-0.8,
				s:NextNumber(5.6, 6.8),
				-0.12,
				0.12,
				C.TABUA:Lerp(World.cinza, s:NextNumber(0, 0.45)),
				Mat.boardwalk
			)
		end
		x += l + 0.08
	end
	for _, y in { 1.4, 4.6 } do
		g:enfeite("Travessa", 0, comprimento, y, y + 0.35, 0.12, 0.35, C.TABUA:Lerp(World.marrom, 0.35), Mat.boardwalk)
	end
end

---------------------------------------------------------------------------------------------
-- Casas em obra

-- 1: só a fundação, com os ferros esperando e as primeiras fiadas de um canto. 30 x 24.
function C.casaFundacao(o: Kit.Obra, s: Random)
	local g = o:grupo("ObraFundacao")
	local w, d = 15, 12
	g:caixa("Contrapiso", -w, w * 0.2, -2, 0.35, -d, d, C.CONCRETO, Enum.Material.Concrete)
	g:caixa("Terra", w * 0.2, w, -2, 0.05, -d, d, World.marrom:Lerp(World.betula, 0.25), Enum.Material.Ground)
	for _, z in { -d, 0, d } do
		g:caixa("Baldrame", -w, w, -2, 1, z - 0.6, z + 0.6, C.CONCRETO:Lerp(World.branco, 0.12), Enum.Material.Concrete)
	end
	for _, x in { -w, w * 0.2, w } do
		g:caixa(
			"Baldrame",
			x - 0.6,
			x + 0.6,
			-2,
			0.98,
			-d,
			d,
			C.CONCRETO:Lerp(World.branco, 0.12),
			Enum.Material.Concrete
		)
		for _, z in { -d, 0, d } do
			C.arranque(g, x, z, 1, 5.4, s)
		end
	end
	C.paredao(g, "x", d, -w, w * 0.1, quebrada(-w, w * 0.1, 6, 1.4, 0.6, 3), {}, C.TIJOLO, 0.9, 1.5)
	C.paredao(g, "z", -w, -d * 0.2, d, quebrada(-d * 0.2, d, 1.4, 6, 0.6, 9), {}, C.TIJOLO, 0.9, 1.5)
	C.areia(em(g, 10, 0, -18), 3.6, World.arenito)
	C.betoneira(em(g, 3.6, 0, -17, 150))
	C.tijolos(em(g, -14, 0, -17, 8), 6, 5, 3)
	C.carrinhoDeMao(em(g, -2.4, 0, -19.6, 60))
	for i = 0, 4 do
		g:caixa(
			"SacoDeCimento",
			-7 + i % 2 * 0.3,
			-4.6,
			0.35 + i * 0.5,
			0.85 + i * 0.5,
			4,
			5.6,
			World.quartzo:Lerp(World.pedra, 0.35)
		)
	end
	for i = 0, 5 do
		g:barra(
			"Vergalhao",
			Vector3.new(4 + i * 0.4, 0.25, -9),
			Vector3.new(5 + i * 0.35, 0.25, 9),
			0.13,
			0.13,
			C.FERRUGEM
		)
	end
end

-- 2: paredes de tijolo na altura das janelas, com andaime. 34 x 26.
function C.casaDeTijolo(o: Kit.Obra, s: Random)
	local g = o:grupo("ObraDeTijolo")
	local w, d = 17, 13
	g:caixa("Contrapiso", -w - 1, w + 1, -2, 0.4, -d - 1, d + 1, C.CONCRETO, Enum.Material.Concrete)
	C.paredao(
		g,
		"x",
		-d,
		-w,
		w,
		quebrada(-w, w, 10.6, 7, 0.7, 5),
		{ { -12, -6, 3.6, 8.4 }, { -1.5, 3, 0.4, 8.4 }, { 7, 13, 3.6, 8.4 } },
		C.TIJOLO,
		0.9,
		1.5
	)
	C.paredao(
		g,
		"x",
		d,
		-w,
		w,
		quebrada(-w, w, 10.8, 10.8, 0.3, 2),
		{ { -10, -5, 4.4, 8.4 }, { 5, 10, 0.4, 8.4 } },
		C.TIJOLO,
		0.9,
		1.5
	)
	C.paredao(g, "z", -w, -d, d, quebrada(-d, d, 10.4, 10.8, 0.3, 6), { { -5, 1, 3.6, 8.4 } }, C.TIJOLO, 0.9, 1.5)
	C.paredao(g, "z", w, -d, d, quebrada(-d, d, 3.4, 10.6, 0.8, 8), {}, C.TIJOLO, 0.9, 1.5)
	C.paredao(
		g,
		"z",
		3.8,
		-d,
		d,
		quebrada(-d, d, 8, 5, 1, 4),
		{ { -4, 1, 0.4, 8.4 } },
		C.TIJOLO:Lerp(C.CONCRETO, 0.2),
		0.7,
		1.6
	)
	C.paredao(
		g,
		"x",
		1.6,
		-w,
		3.8,
		quebrada(-w, 3.8, 9, 6, 0.6, 7),
		{ { -4, 0, 0.4, 8.4 } },
		C.TIJOLO:Lerp(C.CONCRETO, 0.2),
		0.7,
		1.6
	)
	for _, x in { -w, w } do
		for _, z in { -d, d } do
			g:caixa(
				"Coluna",
				x - 0.7,
				x + 0.7,
				0,
				if x > 0 and z < 0 then 9.6 else 11,
				z - 0.7,
				z + 0.7,
				C.CONCRETO,
				Enum.Material.Concrete
			)
			C.arranque(g, x, z, if x > 0 and z < 0 then 9.6 else 11, 2.8, s)
		end
	end
	for _, q in { { -9, 3.4 }, { 10, 3.4 } } do -- vergas em cima das janelas
		g:caixa("Verga", q[1] - q[2] - 0.6, q[1] + q[2] + 0.6, 8.4, 9, -d - 0.5, -d + 0.5, C.CONCRETO)
	end
	C.andaime(em(g, -16.4, 0, -d - 4.2), 2, 1)
	C.tijolos(em(g, 7, 0.4, -4, 4), 5, 6, 2)
	C.areia(em(g, 13, 0, -d - 9), 4, World.arenito:Lerp(World.pedra, 0.25))
	C.betoneira(em(g, 5, 0, -d - 8, 200))
	C.carrinhoDeMao(em(g, 6.4, 0.4, 7, 100))
	L.entulho(em(g, w + 6, 0, 4), 3, s)
	L.palete(em(g, -w - 5, 0, -4, 20))
end

-- 3: sobrado parado no concreto, com a laje escorada e parte dos tijolos. 32 x 28.
function C.sobrado(o: Kit.Obra, s: Random)
	local g = o:grupo("ObraSobrado")
	local w, d, h = 16, 14, 11.4
	g:caixa("Contrapiso", -w - 1, w + 1, -2, 0.4, -d - 1, d + 1, C.CONCRETO, Enum.Material.Concrete)
	g:laje("Laje", -w - 1, w + 1, -d - 1, d + 1, h - 1, h, C.CONCRETO, { { 7, 14, -4, 9.6 } }, Enum.Material.Concrete)
	g:caixa("Laje", -w - 1, 3, h * 2 - 1, h * 2, -d - 1, 4, C.CONCRETO, Enum.Material.Concrete)
	for _, x in { -w, -0.5, w } do
		for _, z in { -d, 0, d } do
			g:caixa("Coluna", x - 0.7, x + 0.7, 0, h, z - 0.7, z + 0.7, C.CONCRETO, Enum.Material.Concrete)
			local cobre = x < w and z < d
			local topo = if cobre then h * 2 else h + s:NextNumber(3, 6)
			g:caixa("Coluna", x - 0.7, x + 0.7, h, topo, z - 0.7, z + 0.7, C.CONCRETO, Enum.Material.Concrete)
			C.arranque(g, x, z, topo, 3, s)
		end
	end
	-- escada de concreto, sem corrimão
	em(g, 0, 0, 3, 0):lance(7.4, 13.6, 6.4, -6.8, 0.4, h, nil, C.CONCRETO)
	-- vedação de tijolo, incompleta
	C.paredao(g, "x", d, -w, w, quebrada(-w, w, h - 1, h - 1, 0, 1), { { -12, -6, 4, 8.4 } }, C.TIJOLO, 0.8, 1.6)
	C.paredao(g, "z", -w, -d, d, quebrada(-d, d, 6, h - 1, 0.9, 5), { { -8, -3, 4, 8.4 } }, C.TIJOLO, 0.8, 1.6)
	C.paredao(g, "x", -d, -w, -0.5, quebrada(-w, -0.5, 7, 2, 0.9, 2), {}, C.TIJOLO, 0.8, 1.6)
	local c = em(g, 0, h, 0)
	for _, q in { { "z", -w, -d, 4, 7.4, 9.6 }, { "x", 4, -w, 3, 9.4, 3.4 } } :: { { any } } do
		C.paredao(c, q[1], q[2], q[3], q[4], quebrada(q[3], q[4], q[5], q[6], 0.9, 6), {}, C.TIJOLO, 0.8, 1.6)
	end
	-- escoras de madeira embaixo da laje de cima
	for i = 0, 3 do
		for k = 0, 1 do
			local x, z = -13 + i * 4, -10 + k * 8
			c:barra(
				"Escora",
				Vector3.new(x, 0, z),
				Vector3.new(x + s:NextNumber(-0.4, 0.4), h - 1, z),
				0.4,
				0.4,
				C.TABUA
			)
		end
	end
	for i = 0, 2 do
		c:enfeite("Travessa", -14, 0, h - 1.4, h - 1, -11 + i * 4.6, -10.4 + i * 4.6, C.TABUA, Mat.boardwalk)
	end
	C.tapume(em(g, -20, 0, -d - 8), 26, s)
	C.tijolos(em(g, -12, 0.4, 5, -6), 6, 4, 4)
	C.areia(em(g, 12, 0, -d - 5), 3.4, World.arenito)
	L.entulho(em(g, 3, 0.4, -7), 2.4, s)
	C.betoneira(em(g, 20.4, 0, -6, 260))
	for i = 0, 3 do
		g:caixa("BlocoDeConcreto", 18, 21.6, i * 1, i + 0.94, 4, 7, C.CONCRETO:Lerp(World.branco, 0.15 + i % 2 * 0.08))
	end
end

-- Um cômodo de tijolo com laje, sem reboco e sem janela, deixado pela metade. 18 x 16.
function C.comodo(o: Kit.Obra, s: Random)
	local g = o:grupo("ObraComodo")
	local w, d, h = 9, 8, 9.6
	g:caixa("Contrapiso", -w - 0.6, w + 0.6, -2, 0.3, -d - 0.6, d + 0.6, C.CONCRETO, Enum.Material.Concrete)
	local cheia = function(_: number)
		return h
	end
	C.paredao(g, "x", -d, -w, w, cheia, { { -6, -2, 0.3, 7.8 }, { 2, 6.4, 3.4, 7.4 } }, C.TIJOLO, 0.8, 1)
	C.paredao(g, "x", d, -w, w, cheia, { { -2, 2, 4, 7.4 } }, C.TIJOLO, 0.8, 1)
	C.paredao(g, "z", -w, -d, d, cheia, {}, C.TIJOLO, 0.8, 1.6)
	C.paredao(g, "z", w, -d, d, cheia, { { -2, 2, 3.4, 7.4 } }, C.TIJOLO, 0.8, 1)
	g:caixa("Laje", -w - 1, w + 1, h, h + 0.8, -d - 1.6, d + 1, C.CONCRETO, Enum.Material.Concrete)
	for _, x in { -w, w } do
		for _, z in { -d, d } do
			C.arranque(g, x, z, h + 0.8, 3.4, s)
		end
	end
	C.paredao(em(g, 0, h + 0.8, 0), "x", d, -w, 2, quebrada(-w, 2, 3.6, 0.8, 0.7, 4), {}, C.TIJOLO, 0.8, 1.6)
	C.tijolos(em(g, 11.6, 0, -4, 80), 5, 3, 2)
	C.areia(em(g, -4, 0, -d - 7), 2.8, World.arenito)
	L.entulho(em(g, 6, 0, -d - 6), 2.4, s)
	L.tambor(em(g, -w - 3, 0, -2), false)
end

---------------------------------------------------------------------------------------------
-- Ruínas

local function hera(o: Kit.Obra, x: number, y0: number, y1: number, z: number, s: Random)
	local y = y1
	while y > y0 do
		local r = s:NextNumber(0.8, 1.7)
		o:enfeite(
			"Hera",
			x - r,
			x + r,
			y - 1.4,
			y + 0.3,
			z - 0.3,
			z + 0.3,
			MataPecas.VERDES[s:NextInteger(1, 3)],
			FOLHA
		)
		x += s:NextNumber(-0.7, 0.7)
		y -= 1.3
	end
end

-- Casa que pegou fogo: paredes sujas de fuligem, vigas caídas e cinza no chão. 30 x 24.
function C.casaQueimada(o: Kit.Obra, s: Random)
	local g = o:grupo("CasaQueimada")
	local w, d = 15, 12
	local suja = World.quartzo:Lerp(World.cinza, 0.5)
	local fuligem = suja:Lerp(C.CARVAO, 0.7)
	g:caixa("Piso", -w, w, -2, 0.3, -d, d, C.CARVAO:Lerp(World.cinza, 0.3), Enum.Material.Concrete)
	local frente = quebrada(-w, w, 10, 5, 1.6, 3)
	C.paredao(g, "x", -d, -w, w, frente, { { -11, -6, 3.6, 8 }, { -2, 2, 0.3, 8 }, { 6, 11, 3.6, 7 } }, suja, 1, 1.4)
	C.paredao(g, "x", d, -w, w, quebrada(-w, w, 5, 11, 1.6, 7), { { 4, 9, 3.6, 8 } }, fuligem, 1, 1.4)
	C.paredao(
		g,
		"z",
		-w,
		-d,
		d,
		quebrada(-d, d, 10, 4.6, 1.4, 5),
		{ { -5, 0, 3.6, 8 } },
		suja:Lerp(fuligem, 0.5),
		1,
		1.4
	)
	C.paredao(g, "z", w, -d, d, quebrada(-d, d, 3, 11, 1.4, 1), {}, fuligem, 1, 1.4)
	C.paredao(g, "z", 2.5, -d, d, quebrada(-d, d, 2, 7, 1.4, 9), { { -3, 2, 0.3, 8 } }, fuligem, 0.7, 1.4)
	-- fuligem que subiu dos vãos, só onde ainda há parede
	for i = 0, 14 do
		local x = -14 + i * 2
		local topo = math.min(frente(x - 1), frente(x), frente(x + 1)) - 0.9
		local vao = (x > -11.6 and x < -5.4) or (x > -2.6 and x < 2.6) or (x > 5.4 and x < 11.6)
		if vao and topo > 8.6 then
			g:enfeite("Fuligem", x - 1, x + 1, 8.1, topo, -d - 0.56, -d - 0.48, C.CARVAO)
		end
	end
	-- o telhado caiu para dentro
	for i = 0, 6 do
		local x = -12 + i * 3.8 + s:NextNumber(-0.6, 0.6)
		local alto = if i % 2 == 0 then s:NextNumber(6, 10) else s:NextNumber(1.4, 3)
		viga(
			g,
			"VigaQueimada",
			Vector3.new(x, 0.5, -d + s:NextNumber(2, 7)),
			Vector3.new(x + s:NextNumber(-3, 3), alto, d - 0.8),
			0.7,
			C.CARVAO,
			true
		)
	end
	for _ = 1, 7 do
		em(g, s:NextNumber(-12, 12), 0.3, s:NextNumber(-9, 9), s:NextNumber(0, 180)):caixa(
			"Tabua",
			-2.4,
			2.4,
			0,
			0.3,
			-0.4,
			0.4,
			C.CARVAO,
			LENHO
		)
	end
	for i = 0, 3 do
		local c = em(g, -9 + i * 6, 0.3, 3 - i * 2.4, i * 33)
		c:caixa(
			"Cinza",
			-2.4,
			2.4,
			-0.4,
			0.4 + i % 2 * 0.3,
			-1.8,
			1.8,
			C.CINZA:Lerp(World.preto, 0.2),
			Enum.Material.Pebble
		)
	end
	-- a cama de ferro e o fogão que sobraram
	for _, z in { -7, -1.6 } do
		g:barra("Cama", Vector3.new(6, 2.6, z), Vector3.new(9.6, 2.6, z), 0.2, 0.2, C.FERRUGEM)
		g:barra("Cama", Vector3.new(6, 0.3, z), Vector3.new(6, 2.6, z), 0.2, 0.2, C.FERRUGEM)
		g:barra("Cama", Vector3.new(9.6, 0.3, z), Vector3.new(9.6, 2.6, z), 0.2, 0.2, C.FERRUGEM)
	end
	g:caixa("Estrado", 6, 9.6, 1.1, 1.3, -7, -1.6, C.FERRUGEM)
	g:caixa("Fogao", -13.8, -11, 0.3, 3.4, 2, 4.6, World.cinza:Lerp(World.preto, 0.35))
end

-- Fábrica velha de tijolo, sem telhado, com a chaminé. 46 x 28.
function C.fabrica(o: Kit.Obra, s: Random)
	local g = o:grupo("FabricaEmRuina")
	local w, d = 23, 14
	local tijolo = World.tijolo:Lerp(World.marrom, 0.35)
	g:caixa("Piso", -w, w, -2, 0.3, -d, d, C.CONCRETO:Lerp(World.cinza, 0.3), Enum.Material.Concrete)
	local janelas: { Kit.Vao } = {}
	for i = 0, 6 do
		local x = -19.5 + i * 6
		table.insert(janelas, if i == 3 then { x - 1, x + 4, 0.3, 11 } else { x, x + 3, 4.4, 11.6 })
	end
	C.paredao(g, "x", -d, -w, w, quebrada(-w, w, 15.6, 7, 1.8, 2), janelas, tijolo, 1.2, 1.5)
	C.paredao(g, "x", d, -w, w, quebrada(-w, w, 16, 13, 1.6, 8), janelas, tijolo, 1.2, 1.5)
	C.paredao(g, "z", -w, -d, d, function(t)
		return 16 + (1 - math.abs(t) / d) * 6 + math.noise(t, 3.3) * 1.4
	end, { { -3, 3, 0.3, 11 } }, tijolo, 1.2, 1.5)
	C.paredao(g, "z", w, -d, d, quebrada(-d, d, 4, 12, 2, 4), {}, tijolo, 1.2, 1.5)
	for i = 0, 7 do -- pilastras
		local x = -w + 0.6 + i * 6
		for _, l in { -1, 1 } do
			local a, b = P.lados(l, d + 0.5, d + 1.3)
			g:caixa(
				"Pilastra",
				x - 0.6,
				x + 0.6,
				-1.5,
				math.max(5, 14 - i * (if l == -1 then 1.3 else 0.3)),
				a,
				b,
				tijolo:Lerp(World.preto, 0.12)
			)
		end
	end
	-- tesouras de ferro: duas de pé, uma caída
	for i, x in { -17, -9 } do
		g:barra("Tesoura", Vector3.new(x, 14, -d), Vector3.new(x, 20, 0), 0.5, 0.5, C.FERRUGEM)
		g:barra("Tesoura", Vector3.new(x, 14, d), Vector3.new(x, 20, 0), 0.5, 0.5, C.FERRUGEM)
		g:barra("Tesoura", Vector3.new(x, 14, -d), Vector3.new(x, 14, d), 0.4, 0.4, C.FERRUGEM)
		g:barra("Tesoura", Vector3.new(x, 14, 0), Vector3.new(x, 20, 0), 0.3, 0.3, C.FERRUGEM)
		if i == 1 then
			g:barra("Terca", Vector3.new(-w, 17, -d / 2), Vector3.new(-9, 17, -d / 2), 0.4, 0.4, C.FERRUGEM)
			g:barra("Terca", Vector3.new(-w, 17, d / 2), Vector3.new(-9, 17, d / 2), 0.4, 0.4, C.FERRUGEM)
		end
	end
	g:barra("Tesoura", Vector3.new(2, 0.6, -10), Vector3.new(9, 11, 12), 0.5, 0.5, C.FERRUGEM)
	g:barra("Tesoura", Vector3.new(9, 11, 12), Vector3.new(16, 0.6, 2), 0.5, 0.5, C.FERRUGEM)
	-- chaminé, com a boca quebrada
	local c = em(g, -w - 9, 0, 4)
	c:caixa("Base", -4, 4, -2, 6, -4, 4, tijolo:Lerp(World.preto, 0.1))
	local alto, y = 40, 6
	for i = 0, 6 do
		local passo = (alto - 6) / 7
		local r = 5.6 - i * 0.36
		c:coluna("Chamine", 0, 0, y, y + passo, r, tijolo:Lerp(World.preto, i % 2 * 0.07))
		c:coluna("Anel", 0, 0, y + passo - 0.4, y + passo, r + 0.4, C.CONCRETO, false)
		y += passo
	end
	for i = 0, 4 do
		local a = i * 1.1
		c:caixa(
			"Dente",
			math.cos(a) * 1.4 - 0.5,
			math.cos(a) * 1.4 + 0.5,
			alto,
			alto + 1 + i % 3,
			math.sin(a) * 1.4 - 0.5,
			math.sin(a) * 1.4 + 0.5,
			tijolo
		)
	end
	-- máquina morta, entulho e o mato que tomou conta
	local q = em(g, -15, 0.3, 5, 12)
	q:caixa("Caldeira", -3, 3, 0, 1.4, -2, 2, World.cinza)
	q:em(CFrame.new(0, 3.4, 0) * CFrame.Angles(0, math.pi / 2, 0)):disco("Caldeira", 0, 0, 0, 4.4, 7.6, C.FERRUGEM)
	q:coluna("Cano", 2.4, 0, 5, 10, 1, C.FERRUGEM)
	for _, p in { { 12, -6, 3.4 }, { 4, 6, 2.6 }, { -4, -8, 2.2 }, { 19, 8, 3 } } do
		L.entulho(em(g, p[1], 0.3, p[2], p[1] * 9), p[3], s)
	end
	MataPecas.arvore(em(g, 13, 0.3, 5), 19, 11, s)
	MataPecas.arbusto(em(g, -3, 0.3, 9), 2.4, s)
	MataPecas.arbusto(em(g, 20, 0.3, -8), 2.2, s)
	MataPecas.capim(em(g, 7, 0.3, -9), 3, s)
	hera(g, -21, 1, 13, -d - 0.8, s)
	hera(g, -6.6, 1, 10, -d - 0.8, s)
	hera(g, 16, 0, 5, -d - 0.8, s)
end

-- Ruína de pedra com arcos, bem antiga. 36 x 26.
function C.ruinaDePedra(o: Kit.Obra, s: Random)
	local g = o:grupo("RuinaDePedra")
	local w, d = 18, 13
	local function bloco(c: Kit.Obra, a: number, h: number, b: number)
		c:caixa("Pedra", -a, a, -h, h, -b, b, C.PEDRA:Lerp(World.cinza, s:NextNumber(0, 0.35)), Enum.Material.Rock)
	end
	-- a fachada dos arcos: pilares e aduelas
	local pilares = { -18, -9, 0, 9, 18 }
	for i, x in pilares do
		local h = if i == 5 then 5 else 9
		for k = 0, math.floor(h / 1.8) - 1 do
			local c = em(g, x + s:NextNumber(-0.12, 0.12), 0.5 + k * 1.8, -d, s:NextNumber(-3, 3))
			bloco(c, 1.4, 0.88, 1.3)
		end
	end
	for i = 1, 3 do
		if i == 3 then
			break -- o terceiro arco caiu
		end
		local meio = (pilares[i] + pilares[i + 1]) / 2
		for k = 0, 8 do
			local a = math.pi * k / 8
			local c = g:em(CFrame.new(meio + math.cos(a) * 4.2, 9 + math.sin(a) * 4.2, -d) * CFrame.Angles(0, 0, a))
			bloco(c, 0.95, 0.92, 1.2)
		end
	end
	for k = 0, 4 do
		local c = em(g, -16 + k * 3.7, 14.6, -d, s:NextNumber(-3, 3))
		bloco(c, 1.8, 0.8, 1.2)
	end
	-- as outras paredes, em pedras soltas umas sobre as outras
	for _, l in { { "z", -w, 11, 5 }, { "x", d, 6, 2 }, { "z", w, 3.4, 7 } } :: { { any } } do
		local meio = if l[1] == "x" then w else d
		C.paredao(
			g,
			l[1],
			l[2],
			-meio,
			meio,
			quebrada(-meio, meio, l[3], l[4], 1.8, l[4]),
			{ { -2, 2, 2.6, 7 } },
			C.PEDRA,
			1.8,
			2.2,
			true
		)
	end
	-- pedras caídas e piso quebrado
	for _ = 1, 16 do
		local c = em(g, s:NextNumber(-20, 21), 0.4, s:NextNumber(-17, 15), s:NextNumber(0, 180))
		bloco(
			c:em(CFrame.Angles(s:NextNumber(-0.5, 0.5), 0, s:NextNumber(-0.5, 0.5))),
			s:NextNumber(0.8, 1.5),
			s:NextNumber(0.5, 0.8),
			0.9
		)
	end
	for i = 0, 11 do
		if i % 5 ~= 3 then
			local x, z = -13 + (i % 4) * 7, -7 + math.floor(i / 4) * 6
			em(g, x, 0, z, s:NextNumber(-6, 6)):caixa(
				"Laje",
				-2.8,
				2.8,
				-1,
				0.16 + i % 3 * 0.05,
				-2.4,
				2.4,
				C.PEDRA:Lerp(World.cinzaClaro, 0.3),
				Enum.Material.Rock
			)
		end
	end
	hera(g, -9, 2, 14, -d - 1.4, s)
	hera(g, -17.6, 1, 11, -d - 1.4, s)
	MataPecas.arvore(em(g, 6, 0, 4), 17, 11, s)
	MataPecas.arbusto(em(g, -12, 0, 8), 2.4, s)
	MataPecas.flores(em(g, 0, 0, -6), s)
	MataPecas.capim(em(g, 13, 0, -6), 2.6, s)
end

-- O que sobrou de um sítio: a base de pedra, três degraus e a chaminé sozinha. 26 x 20.
function C.fundacaoVelha(o: Kit.Obra, s: Random)
	local g = o:grupo("FundacaoVelha")
	local w, d = 13, 10
	for _, l in { { "x", -d, w }, { "x", d, w }, { "z", -w, d }, { "z", w, d } } :: { { any } } do
		C.paredao(
			g,
			l[1],
			l[2],
			-l[3],
			l[3],
			quebrada(-l[3], l[3], 2.2, 1.4, 0.9, l[2]),
			if l[1] == "x" and l[2] < 0 then { { -2.4, 2.4, 0.4, 9 } } else {},
			C.PEDRA,
			1.5,
			2,
			true
		)
	end
	for i = 0, 2 do
		g:caixa(
			"Degrau",
			-2.4,
			2.4,
			-1.5,
			0.5 + i * 0.5,
			-d - 3.4 + i * 1.1,
			-d + 0.6,
			C.PEDRA:Lerp(World.cinzaClaro, 0.25),
			Enum.Material.Rock
		)
	end
	-- lareira e chaminé
	local c = em(g, w - 3, 0, 4)
	c:caixa("Lareira", -3, -1.6, -1, 5, -2.4, 2.4, C.PEDRA, Enum.Material.Rock)
	c:caixa("Lareira", 1.6, 3, -1, 5, -2.4, 2.4, C.PEDRA, Enum.Material.Rock)
	c:caixa("Lareira", -1.6, 1.6, -1, 5, 1.2, 2.4, C.CARVAO)
	c:caixa("Lareira", -3.2, 3.2, 5, 6.6, -2.6, 2.6, C.PEDRA:Lerp(World.cinza, 0.2), Enum.Material.Rock)
	for i = 0, 5 do
		local r = 1.9 - i * 0.05
		em(c, 0, 6.6 + i * 1.9, 0.4, i * 2):caixa(
			"Chamine",
			-r,
			r,
			0,
			1.94,
			-r,
			r,
			C.PEDRA:Lerp(World.cinza, i % 2 * 0.18),
			Enum.Material.Rock
		)
	end
	for i = 0, 3 do
		viga(
			g,
			"VigaPodre",
			Vector3.new(-9 + i * 4, 0.4, -6 + i),
			Vector3.new(-5 + i * 4.4, 0.9 + i % 2, 6),
			0.55,
			World.abeto:Lerp(World.cinza, 0.4),
			true
		)
	end
	MataPecas.arbusto(em(g, -8, 0, 4), 2.6, s)
	MataPecas.flores(em(g, -4, 0, -4), s)
	MataPecas.capim(em(g, 2, 0, 7), 2.8, s)
	MataPecas.capim(em(g, 4, 0, -7), 2.2, s)
	MataPecas.arvore(em(g, -10, 0, -14), 16, 10, s)
end

-- Muro de tijolo velho que caiu no meio, ao longo de x.
function C.muro(o: Kit.Obra, comprimento: number, s: Random)
	local g = o:grupo("MuroVelho")
	local cor = C.TIJOLO:Lerp(World.cinza, 0.3)
	local m = comprimento / 2
	local buraco = s:NextNumber(-0.3, 0.3) * comprimento
	C.paredao(g, "x", 0, -m, m, function(t)
		return math.clamp(1 + math.abs(t - buraco) * 0.9 + math.noise(t / 2, 7.7) * 1.6, 0.6, 7)
	end, {}, cor, 1, 1.6)
	for x = -m, m, 9.6 do
		if math.abs(x - buraco) > 5 then
			g:caixa("Pilar", x - 0.8, x + 0.8, -1.5, 7.6, -0.8, 0.8, C.CONCRETO)
		end
	end
	L.entulho(em(g, buraco, 0, -2.4), 3, s)
	hera(g, m * 0.6, 1, 6.6, -0.7, s)
end

---------------------------------------------------------------------------------------------
-- Sucata

-- Tira luz e vidro e puxa tudo para `cor` (a ferrugem, se não vier outra).
local function enferrujar(m: Instance, quanto: number, cor: Color3?)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Material == Enum.Material.Glass or p.Material == Enum.Material.Neon then
				p:Destroy()
			elseif p.Color == World.vidroEscuro then
				p.Color, p.Reflectance = C.CARVAO, 0 -- o vão escuro, já sem o vidro
				p.Material = Mat.built
			else
				p.Color = p.Color:Lerp(cor or C.FERRUGEM, quanto)
			end
		end
	end
	for _, l in m:GetDescendants() do
		if l:IsA("Light") or l:IsA("SurfaceGui") then
			l:Destroy()
		end
	end
end

-- Carcaça de carro, sem vidro e afundada. `queimada`: preta.
function C.carcaca(o: Kit.Obra, modelo: string, queimada: boolean)
	local g = o:em(CFrame.new(0, -0.7, 0) * CFrame.Angles(math.rad(2.4), 0, math.rad(-3.5))):grupo("Carcaca")
	Carros.carro(g, modelo, if queimada then C.CARVAO else C.FERRUGEM:Lerp(World.pedra, 0.35))
	if queimada then
		enferrujar(g.pai, 0.82, C.CARVAO:Lerp(C.FERRUGEM, 0.16))
	else
		enferrujar(g.pai, 0.45)
	end
	if queimada then
		o:coluna("Cinza", 0, 0, -0.5, 0.06, 13, C.CARVAO:Lerp(World.cinza, 0.25), false)
	end
end

-- Vagão velho fora de uso, num pedaço de linha tomado pelo mato (ao longo de x).
function C.vagao(o: Kit.Obra, s: Random)
	local g = o:grupo("VagaoVelho")
	for i = 0, 11 do
		em(g, -26 + i * 4.8, -0.2, 0, s:NextNumber(-7, 7)):caixa(
			"Dormente",
			-0.6,
			0.6,
			-0.4,
			0.3,
			-4,
			4,
			World.abeto:Lerp(World.cinza, 0.3),
			LENHO
		)
	end
	for _, z in { -2.6, 2.6 } do
		g:caixa("Trilho", -28, 28, 0.1, 0.6, z - 0.25, z + 0.25, C.FERRUGEM)
	end
	local v = g:em(CFrame.new(-2, 0.5, 0) * CFrame.Angles(math.rad(-2), 0, 0)):grupo("Vagao")
	V.fechado(v, C.FERRUGEM:Lerp(World.cinza, 0.25))
	enferrujar(v.pai, 0.3)
	for i = -2, 2 do
		MataPecas.capim(em(g, i * 7 + 2, 0, 4.4 * (i % 2 * 2 - 1)), s:NextNumber(2, 3.4), s)
	end
end

-- Ônibus abandonado, sem rodas de um lado. 10 x 34, frente em -z.
function C.onibus(o: Kit.Obra)
	local g = o:em(CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(4))):grupo("OnibusVelho")
	local cor = World.quartzo:Lerp(World.betula, 0.6):Lerp(C.FERRUGEM, 0.34)
	g:caixa("Chassi", -4.2, 4.2, 1, 1.8, -16.4, 16.4, World.cinza)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 4.1, 4.5)
		g:caixa("Lado", a, b, 1.6, 5, -16.8, 16.8, cor)
		g:caixa("Lado", a, b, 9, 10.4, -16.8, 16.8, cor)
		g:enfeite("Faixa", s * 4.53 - 0.04, s * 4.53 + 0.04, 3.4, 4.3, -16.8, 16.8, World.azul:Lerp(World.cinza, 0.6))
		for i = 0, 7 do
			local z = -16.4 + i * 4.68
			g:caixa("Coluna", a, b, 5, 9, z - 0.35, z + 0.35, cor)
		end
		for i, z in { -11, 10.6 } do
			if s == 1 or i == 1 then
				g:em(CFrame.new(s * 4, 1.4, z) * CFrame.Angles(0, math.pi / 2, 0))
					:disco("Pneu", 0, 0, 0, 3.2, 1.2, World.preto)
			end
		end
		g:enfeite("Ferrugem", s * 4.54 - 0.04, s * 4.54 + 0.04, 1.6, 2.8, -4, 6, C.FERRUGEM)
	end
	for _, z in { -16.8, 16.4 } do
		g:caixa("Ponta", -4.5, 4.5, 1.6, 5, z, z + 0.4, cor)
		g:caixa("Ponta", -4.5, 4.5, 9, 10.4, z, z + 0.4, cor)
	end
	for _, x in { -3, 3 } do
		g:disco("Farol", x, 3, -16.9, 1.1, 0.14, World.preto, false)
	end
	g:caixa("Piso", -4.1, 4.1, 1.8, 2.1, -16.4, 16.4, World.cinza:Lerp(World.marrom, 0.3))
	g:caixa("Teto", -4.5, 4.5, 10.4, 10.9, -16.8, 16.8, cor:Lerp(C.FERRUGEM, 0.3))
	for i = 0, 5 do
		if i ~= 3 then
			local z = -8 + i * 3.8
			g:caixa("Banco", -3.8, -0.9, 2.1, 3.6, z - 0.9, z + 0.9, World.azul:Lerp(World.cinza, 0.6))
			g:caixa("Encosto", -3.8, -0.9, 3.6, 5.8, z + 0.6, z + 0.9, World.azul:Lerp(World.cinza, 0.6))
		end
	end
end

function C.pneus(o: Kit.Obra, s: Random)
	local g = o:grupo("PilhaDePneus")
	for i = 0, 3 do
		L.pneu(em(g, s:NextNumber(-0.2, 0.2), i * 0.86, s:NextNumber(-0.2, 0.2)))
	end
	for i = 0, 1 do
		L.pneu(em(g, 3, i * 0.86, 0.6))
	end
	L.pneu(em(g, 0.8, 0, 3), true)
	L.pneu(em(g, -2.4, 0, 2))
end

-- Manilhas de concreto empilhadas (ao longo de z).
function C.manilhas(o: Kit.Obra)
	local g = o:grupo("Manilhas")
	local function tubo(x: number, y: number, z: number, giro: number)
		local c = em(g, x, y, z, giro)
		c:disco("Manilha", 0, 0, 0, 4.4, 7, C.CONCRETO)
		c:disco("Boca", 0, 0, -3.52, 3.6, 0.06, World.preto, false)
		c:disco("Boca", 0, 0, 3.52, 3.6, 0.06, World.preto, false)
	end
	for i = -1, 1 do
		tubo(i * 4.5, 2, 0, 0)
	end
	tubo(-2.25, 5.9, 0, 0)
	tubo(9.4, 1.8, 4, 58)
end

function C.eletrodomestico(o: Kit.Obra, tipo: string)
	local g = o:grupo("Eletrodomestico")
	local cor = World.quartzo:Lerp(World.betula, 0.3)
	if tipo == "geladeira" then
		local c = g:em(CFrame.new(0, 0.9, 0) * CFrame.Angles(math.rad(84), 0, math.rad(6)))
		c:caixa("Geladeira", -1.5, 1.5, -3.2, 3.2, -1.2, 1.2, cor)
		c:enfeite("Fresta", -1.52, 1.52, 1, 1.12, -1.24, -1.18, World.cinza)
		c:enfeite("Puxador", 1, 1.2, -0.8, 0.7, -1.4, -1.2, World.cinza)
		c:enfeite("Ferrugem", -1.4, 0.2, -3, -1.8, -1.23, -1.2, C.FERRUGEM)
	elseif tipo == "fogao" then
		local c = g:em(CFrame.Angles(math.rad(-9), 0, math.rad(7)))
		c:caixa("Fogao", -1.4, 1.4, -0.4, 3, -1.2, 1.2, cor:Lerp(C.FERRUGEM, 0.25))
		c:enfeite("Forno", -1, 1, 0.5, 2, -1.25, -1.2, World.preto)
		for _, q in { { -0.7, -0.5 }, { 0.7, -0.5 }, { -0.7, 0.5 }, { 0.7, 0.5 } } do
			c:coluna("Boca", q[1], q[2], 3, 3.1, 0.7, World.preto, false)
		end
	else
		local c = g:em(CFrame.Angles(math.rad(6), 0, math.rad(-12)))
		c:caixa("Maquina", -1.4, 1.4, -0.4, 3, -1.3, 1.3, cor)
		c:disco("Porta", 0, 1.4, -1.32, 1.7, 0.1, World.cinza, false)
		c:disco("Porta", 0, 1.4, -1.38, 1.2, 0.06, World.preto, false)
	end
end

function C.sofaVelho(o: Kit.Obra)
	local g = o:em(CFrame.Angles(math.rad(-3), 0, math.rad(4))):grupo("SofaVelho")
	local cor = World.marrom:Lerp(World.betula, 0.3)
	g:caixa("Assento", -3.4, 3.4, -0.4, 1.5, -1.2, 1.4, cor)
	g:caixa("Encosto", -3.4, 3.4, 1.5, 3.4, 0.8, 1.6, cor:Lerp(World.preto, 0.1))
	for _, x in { -3.7, 3.7 } do
		g:caixa("Braco", x - 0.4, x + 0.4, -0.4, 2.4, -1.3, 1.6, cor:Lerp(World.preto, 0.16))
	end
	g:enfeite("Rasgo", 0.4, 1.9, 1.5, 1.56, -0.6, 0.5, World.quartzo)
end

-- Monte de lixo do lixão: a base de terra e tudo jogado por cima.
function C.lixao(o: Kit.Obra, raio: number, s: Random)
	local g = o:grupo("Lixao")
	for i = 0, 2 do
		local r = raio * (0.8 - i * 0.24)
		em(g, 0, 0, 0, i * 31):caixa(
			"Monte",
			-r,
			r,
			-2,
			0.7 + i * 1.3,
			-r * 0.8,
			r * 0.8,
			World.marrom:Lerp(World.cinza, 0.45 + i * 0.1),
			Enum.Material.Ground
		)
	end
	for i = 1, 46 do
		local a, longe = i * 2.4, raio * math.sqrt(s:NextNumber(0.02, 1.3))
		local x, z = math.cos(a) * longe, math.sin(a) * longe * 0.85
		local q = math.max(math.abs(x), math.abs(z) * 1.2) / raio
		local y = if q < 0.3 then 3.3 elseif q < 0.54 then 2 elseif q < 0.78 then 0.7 else 0
		local c = g:em(CFrame.new(x, y, z) * CFrame.Angles(s:NextNumber(-0.2, 0.2), a, s:NextNumber(-0.2, 0.2)))
		local k = i % 8
		if k < 4 then
			L.saco(c, s)
		elseif k == 4 then
			L.papelao(c, s)
		elseif k == 5 then
			L.pneu(c, s:NextNumber() < 0.4)
		else
			L.miudo(c, s)
		end
	end
	C.eletrodomestico(em(g, raio * 0.95, 0, -raio * 0.5, 30), "geladeira")
	C.eletrodomestico(em(g, -raio * 0.9, 0, -raio * 0.6, -40), "fogao")
	C.eletrodomestico(em(g, -raio * 0.2, 0, -raio * 1.05, 10), "maquina")
	C.sofaVelho(em(g, raio * 0.4, 0, raio * 1.1, 200))
	L.televisao(em(g, -raio, 0, raio * 0.4, 70))
	L.carrinho(em(g, raio * 1.05, 0, raio * 0.5))
end

-- Fumaça fina de coisa que ainda queima.
function C.fumaca(o: Kit.Obra, tamanho: number)
	local p = o:enfeite("Brasa", -0.4, 0.4, 0, 0.3, -0.4, 0.4, C.CARVAO)
	local f = Instance.new("ParticleEmitter")
	f.Name = "Fumaca"
	f.Texture = "rbxasset://textures/particles/smoke_main.dds"
	f.Rate = 4
	f.Lifetime = NumberRange.new(6, 9)
	f.Speed = NumberRange.new(2.4, 3.6)
	f.Acceleration = Vector3.new(0.35, 0.1, 0.2)
	f.SpreadAngle = Vector2.new(7, 7)
	f.Rotation = NumberRange.new(0, 360)
	f.RotSpeed = NumberRange.new(-12, 12)
	f.LightInfluence = 1
	f.Color = ColorSequence.new(World.cinza)
	f.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, tamanho * 0.3), NumberSequenceKeypoint.new(1, tamanho) })
	f.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	f.Parent = p
end

-- Barraco de tábua e zinco que desabou.
function C.barracoCaido(o: Kit.Obra, s: Random)
	local g = o:grupo("BarracoCaido")
	for i = 0, 6 do
		if i ~= 4 then
			g:em(CFrame.new(-6 + i * 1.9, 0, 4) * CFrame.Angles(0, 0, s:NextNumber(-0.12, 0.12))):caixa(
				"Tabua",
				-0.9,
				0.9,
				-1,
				s:NextNumber(4, 7.4),
				-0.12,
				0.12,
				C.TABUA:Lerp(World.cinza, s:NextNumber(0.2, 0.6)),
				LENHO
			)
		end
	end
	for _, x in { -6.6, 6 } do
		viga(g, "Esteio", Vector3.new(x, -1, 3.6), Vector3.new(x + 0.6, 8, 3.4), 0.6, World.abeto, true)
	end
	viga(g, "Esteio", Vector3.new(-6, 0.4, -5), Vector3.new(-4, 3, 2), 0.6, World.abeto, true)
	-- o zinco escorregou e ficou apoiado no que sobrou
	local z = g:em(CFrame.new(-0.6, 3.6, -0.6) * CFrame.Angles(math.rad(-37), math.rad(5), math.rad(4)))
	for i = 0, 5 do
		z:caixa(
			"Zinco",
			-7 + i * 2.3,
			-4.75 + i * 2.3,
			i % 2 * 0.12,
			i % 2 * 0.12 + 0.14,
			-5.4 + s:NextNumber(-0.6, 0.6),
			5.6,
			if i % 3 == 1 then C.FERRUGEM else World.cinzaClaro:Lerp(C.FERRUGEM, 0.25)
		)
	end
	for _ = 1, 5 do
		em(g, s:NextNumber(-8, 8), 0.1, s:NextNumber(-10, -5), s:NextNumber(0, 180)):caixa(
			"Tabua",
			-2.6,
			2.6,
			0,
			0.2,
			-0.4,
			0.4,
			C.TABUA:Lerp(World.cinza, 0.4),
			LENHO
		)
	end
	L.colchao(em(g, 7.6, 0, -2, 40))
	L.saco(em(g, -8.4, 0, -3), s)
end

-- Poste de madeira tombado, com o fio no chão.
function C.posteCaido(o: Kit.Obra)
	local g = o:grupo("PosteCaido")
	viga(g, "Toco", Vector3.new(0, -2, 0), Vector3.new(0.3, 2.4, 0), 1, World.abeto, true)
	viga(g, "Poste", Vector3.new(0.6, 1.9, 0), Vector3.new(21, 0.5, 2.4), 0.9, World.abeto, true)
	viga(g, "Cruzeta", Vector3.new(18.6, 0.4, -1), Vector3.new(19, 2.8, 5), 0.5, World.abeto, false)
	for i = 0, 3 do
		local p = Vector3.new(19 + i * 4, 0.12, 4 + i % 2 * 2.4)
		g:barra("Fio", p, Vector3.new(23 + i * 4, 0.12, 4 + (i + 1) % 2 * 2.4), 0.12, 0.12, World.preto)
	end
end

---------------------------------------------------------------------------------------------
-- Mata doente e queimada

-- Árvore queimada: o tronco preto e poucos galhos.
function C.queimada(o: Kit.Obra, altura: number, s: Random)
	local g = o:grupo("ArvoreQueimada")
	local topo = Vector3.new(s:NextNumber(-2.4, 2.4), altura, s:NextNumber(-2.4, 2.4))
	local meio = topo * 0.5 + Vector3.new(s:NextNumber(-0.7, 0.7), 0, s:NextNumber(-0.7, 0.7))
	local cor = C.CARVAO:Lerp(World.cinza, s:NextNumber(0, 0.18))
	viga(g, "Tronco", Vector3.new(0, -2, 0), meio, 1.5, cor, true)
	viga(g, "Tronco", meio * 0.96, topo, 1, cor, true)
	for i = 1, s:NextInteger(3, 5) do
		local de = meio:Lerp(topo, s:NextNumber(0, 0.9))
		local a, l = i * 1.9 + s:NextNumber(-0.5, 0.5), altura * s:NextNumber(0.16, 0.34)
		local ponta = de + Vector3.new(math.cos(a) * l, l * s:NextNumber(0.2, 0.9), math.sin(a) * l)
		viga(g, "Galho", de, ponta, 0.42, cor, false)
		if i % 2 == 0 then
			viga(g, "Galho", de:Lerp(ponta, 0.6), ponta + Vector3.new(-0.8, 1.4, 0.9), 0.22, cor, false)
		end
	end
	g:coluna("Cinza", 0, 0, -0.6, 0.12, s:NextNumber(3.4, 5.4), C.CARVAO:Lerp(World.cinza, 0.4), false)
end

local SECAS = {
	World.betula:Lerp(World.marrom, 0.45),
	World.amarelo:Lerp(World.marrom, 0.6),
	World.folha:Lerp(World.marrom, 0.55),
}

-- Árvore doente: copa rala, meio marrom.
function C.doente(o: Kit.Obra, altura: number, s: Random)
	local g = o:grupo("ArvoreDoente")
	local topo = Vector3.new(s:NextNumber(-1.6, 1.6), altura, s:NextNumber(-1.6, 1.6))
	local casca = World.abeto:Lerp(World.cinza, 0.35)
	viga(g, "Tronco", Vector3.new(0, -2, 0), topo, 1.2, casca, true)
	local cor = SECAS[s:NextInteger(1, #SECAS)]
	for i = 1, 4 do
		local de = topo * (0.5 + i * 0.1)
		local a, l = i * 1.7 + s:NextNumber(-0.4, 0.4), altura * s:NextNumber(0.2, 0.32)
		local ponta = de + Vector3.new(math.cos(a) * l, l * 0.6, math.sin(a) * l)
		viga(g, "Galho", de, ponta, 0.36, casca, false)
		local r = altura * s:NextNumber(0.1, 0.16)
		g:em(CFrame.new(ponta) * CFrame.Angles(0.2, a, 0.15))
			:enfeite("Folhas", -r, r, -r * 0.8, r * 0.7, -r, r * 0.9, cor:Lerp(World.folha, i * 0.06), FOLHA)
	end
end

-- Mato seco, cor de palha.
function C.palha(o: Kit.Obra, altura: number, s: Random)
	local g = o:grupo("MatoSeco")
	local cor = World.betula:Lerp(World.marrom, s:NextNumber(0.1, 0.4))
	for i = 1, 5 do
		local a = i * 1.26 + s:NextNumber(-0.3, 0.3)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local alto = altura * s:NextNumber(0.6, 1)
		Pecas.viga(
			g.pai,
			"Folha",
			g.cf:PointToWorldSpace(d * 0.15 - Vector3.yAxis * 0.4),
			g.cf:PointToWorldSpace(d * altura * 0.38 + Vector3.yAxis * alto),
			0.15,
			0.07,
			cor,
			Mat.built,
			false
		)
	end
end

function C.cupinzeiro(o: Kit.Obra, s: Random)
	local g = o:grupo("Cupinzeiro")
	local alto = s:NextNumber(2, 3.8)
	for i = 0, 2 do
		local r = 1.4 - i * 0.36
		em(g, s:NextNumber(-0.15, 0.15), 0, 0, i * 30):caixa(
			"Terra",
			-r,
			r,
			-1,
			alto * (0.5 + i * 0.25),
			-r,
			r,
			World.terracota:Lerp(World.marrom, 0.55),
			Enum.Material.Ground
		)
	end
end

-- Urubu pousado, ou de asa aberta.
function C.urubu(o: Kit.Obra, aberta: boolean)
	local g = o:grupo("Urubu")
	local cor = World.preto:Lerp(World.cinza, 0.15)
	for _, x in { -0.25, 0.25 } do
		g:enfeite("Pata", x - 0.06, x + 0.06, 0, 0.6, -0.06, 0.06, World.cinza)
	end
	local c = g:em(CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-28), 0, 0))
	c:enfeite("Corpo", -0.5, 0.5, -0.5, 0.5, -0.9, 0.9, cor)
	c:enfeite("Cauda", -0.35, 0.35, -0.2, 0, 0.9, 1.6, cor)
	g:enfeite("Cabeca", -0.2, 0.2, 1.6, 2.1, -1, -0.5, World.cinza:Lerp(World.terracota, 0.25))
	g:enfeite("Bico", -0.08, 0.08, 1.65, 1.85, -1.35, -1, World.betula)
	for _, s in { -1, 1 } do
		if aberta then
			g:em(CFrame.new(s * 0.5, 1.4, 0) * CFrame.Angles(0, 0, s * 0.4))
				:enfeite("Asa", math.min(0, s * 2.4), math.max(0, s * 2.4), -0.05, 0.05, -0.7, 0.7, cor)
		else
			c:enfeite("Asa", s * 0.55 - 0.08, s * 0.55 + 0.08, -0.3, 0.45, -0.6, 1.1, cor:Lerp(World.cinza, 0.15))
		end
	end
end

-- Trave de campo de terra, feita de pau (o gol abre para +z).
function C.trave(o: Kit.Obra)
	local g = o:grupo("Trave")
	for _, x in { -6, 6 } do
		viga(g, "Pau", Vector3.new(x, -1, 0), Vector3.new(x + 0.15, 6.4, 0), 0.5, C.TABUA, true)
		viga(g, "Pau", Vector3.new(x, 6.2, 0), Vector3.new(x, 0, 3.6), 0.26, C.TABUA, false)
	end
	viga(g, "Pau", Vector3.new(-6.6, 6.3, 0), Vector3.new(6.7, 6.5, 0), 0.45, C.TABUA, true)
	for i = 0, 5 do
		local x = -5 + i * 2
		if i ~= 2 then
			g:barra("Rede", Vector3.new(x, 6.2, 0), Vector3.new(x, 0, 3.5), 0.07, 0.07, World.quartzo)
		end
	end
	for i = 1, 3 do
		g:barra(
			"Rede",
			Vector3.new(-6, 6.2 - i * 1.7, i * 0.98),
			Vector3.new(6, 6.2 - i * 1.7, i * 0.98),
			0.07,
			0.07,
			World.quartzo
		)
	end
end

---------------------------------------------------------------------------------------------
-- Outros

-- Torre de transmissão de treliça. Devolve as pontas dos braços, no mundo.
function C.torre(o: Kit.Obra, alto: number): { Vector3 }
	local g = o:grupo("TorreDeTransmissao")
	local cor = World.cinzaClaro:Lerp(World.cinza, 0.3)
	local function canto(i: number, y: number): Vector3
		local r = 6.4 * (1 - y / alto) ^ 1.15 + 1
		local a = i * math.pi / 2 + math.pi / 4
		return Vector3.new(math.cos(a) * r * 1.2, y, math.sin(a) * r * 1.2)
	end
	local niveis = { 0, 11, 21, 30, 38, alto }
	for i = 0, 3 do
		g:caixa(
			"Sapata",
			canto(i, 0).X - 1.2,
			canto(i, 0).X + 1.2,
			-2,
			1,
			canto(i, 0).Z - 1.2,
			canto(i, 0).Z + 1.2,
			C.CONCRETO,
			Enum.Material.Concrete
		)
		for k = 1, #niveis - 1 do
			local y0, y1 = niveis[k], niveis[k + 1]
			g:barra("Montante", canto(i, y0), canto(i, y1), 0.6, 0.6, cor)
			g:barra("Treliça", canto(i, y0), canto(i + 1, y1), 0.26, 0.26, cor)
			g:barra("Treliça", canto(i + 1, y0), canto(i, y1), 0.26, 0.26, cor)
			g:barra("Treliça", canto(i, y1), canto(i + 1, y1), 0.26, 0.26, cor)
		end
	end
	local pontas = {}
	for _, y in { alto - 14, alto - 6 } do
		for _, s in { -1, 1 } do
			local p = Vector3.new(s * 11, y, 0)
			g:barra("Braco", Vector3.new(0, y + 1.6, 0), p, 0.5, 0.5, cor)
			g:barra("Braco", Vector3.new(0, y - 1, 0), p, 0.4, 0.4, cor)
			g:coluna("Isolador", p.X, 0, y - 3, y, 0.6, World.marrom, false)
			table.insert(pontas, g.cf:PointToWorldSpace(p - Vector3.yAxis * 3))
		end
	end
	return pontas
end

-- Cabo pendurado entre dois pontos do mundo.
function C.cabo(o: Kit.Obra, a: Vector3, b: Vector3, barriga: number)
	local g = o:grupo("Cabo")
	local antes = a
	for i = 1, 8 do
		local t = i / 8
		local p = a:Lerp(b, t) - Vector3.yAxis * barriga * 4 * t * (1 - t)
		Pecas.viga(g.pai, "Cabo", antes, p, 0.22, 0.22, World.preto, Mat.built, false)
		antes = p
	end
end

-- Trapiche velho que o mar levou aos pedaços: anda para -z. y = 0: a tábua.
function C.trapiche(o: Kit.Obra, comprimento: number, s: Random)
	local g = o:grupo("TrapicheVelho")
	local cor = World.abeto:Lerp(World.cinza, 0.5)
	local z = 0
	while z < comprimento do
		local q = z / comprimento
		if s:NextNumber() > q * 0.75 then
			g:em(
				CFrame.new(0, -s:NextNumber(0, 0.4) * q, -z)
					* CFrame.Angles(0, s:NextNumber(-0.05, 0.05), s:NextNumber(-0.1, 0.1) * q)
			):caixa(
				"Tabua",
				-3,
				3,
				-0.3,
				0,
				-0.55,
				0.55,
				cor:Lerp(World.marrom, s:NextNumber(0, 0.35)),
				Mat.boardwalk
			)
		end
		z += 1.25
	end
	for i = 0, math.floor(comprimento / 8) do
		for _, x in { -2.7, 2.7 } do
			local t = i * 8
			viga(
				g,
				"Estaca",
				Vector3.new(x, -26, -t),
				Vector3.new(x + s:NextNumber(-1, 1) * t / comprimento, s:NextNumber(0.4, 3.4), -t),
				0.9,
				World.abeto,
				true
			)
			if t < comprimento * 0.5 then
				g:barra("Longarina", Vector3.new(x, -0.6, -t), Vector3.new(x, -0.6, -t - 8), 0.4, 0.6, cor)
			end
		end
	end
end

function C.poco(o: Kit.Obra, s: Random)
	local g = o:grupo("PocoVelho")
	for k = 0, 2 do
		for i = 0, 8 do
			if k == 2 and i % 4 == 1 then
				continue
			end
			local a = (i + k * 0.5) / 9 * math.pi * 2
			g:em(CFrame.Angles(0, a, 0) * CFrame.new(0, k * 1.1, 2.6)):caixa(
				"Pedra",
				-0.98,
				0.98,
				-0.6,
				0.55,
				-0.5,
				0.5,
				C.PEDRA:Lerp(World.cinza, s:NextNumber(0, 0.4)),
				Enum.Material.Rock
			)
		end
	end
	g:coluna("Fundo", 0, 0, 0, 0.4, 4.6, World.preto, false)
	viga(g, "Esteio", Vector3.new(-3, -1, 0), Vector3.new(-2.8, 7.4, 0), 0.5, World.abeto, true)
	viga(g, "Esteio", Vector3.new(3, -1, 0), Vector3.new(3.8, 6.4, 0.6), 0.5, World.abeto, true)
	viga(g, "Eixo", Vector3.new(-3.4, 6, 0), Vector3.new(4.2, 5.6, 0.4), 0.45, C.TABUA, false)
	g:barra("Corda", Vector3.new(0, 5.8, 0.2), Vector3.new(0.2, 1.6, 0.1), 0.14, 0.14, World.betula)
end

-- Cerca de mourões velhos com arame, de a até b (no chão do mundo, dado por `altura`).
function C.cercaVelha(o: Kit.Obra, a: Vector3, b: Vector3, altura: (number, number) -> number, s: Random)
	local g = o:grupo("CercaVelha")
	local n = math.max(1, math.floor((b - a).Magnitude / 9 + 0.5))
	local antes: { Vector3 }? = nil
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		local base = Vector3.new(p.X, altura(p.X, p.Z), p.Z)
		local falta = s:NextNumber() < 0.16
		local topo = base + Vector3.new(s:NextNumber(-0.8, 0.8), s:NextNumber(4, 5), s:NextNumber(-0.8, 0.8))
		local fios: { Vector3 }? = nil
		if not falta then
			Pecas.viga(
				g.pai,
				"Mourao",
				base - Vector3.yAxis * 1.5,
				topo,
				0.55,
				0.55,
				World.abeto:Lerp(World.cinza, 0.45),
				LENHO,
				true
			)
			fios = { base:Lerp(topo, 0.45), base:Lerp(topo, 0.88) }
			if antes then
				for k, f in fios :: { Vector3 } do
					if s:NextNumber() < 0.8 then
						Pecas.viga(
							g.pai,
							"Arame",
							(antes :: { Vector3 })[k],
							f,
							0.09,
							0.09,
							C.FERRUGEM,
							Mat.built,
							false
						)
					end
				end
			end
		end
		antes = fios
	end
end

return C
