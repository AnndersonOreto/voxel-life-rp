--!strict
-- O terreno de uma Casa da Encosta (VOX-30): cerca baixa, entrada de carros, caminho de
-- pedras, varanda de madeira sobre estacas virada para o vale e jardim com pinheiros. Tudo em
-- coordenadas da parcela (veja Lotes/Parcela.luau), com y = 0 no piso da casa. A Estrada da
-- Montanha não tem calçada: z = 0 é a beira do asfalto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks
local PEDRA = Enum.Material.Rock
local GRAMA = Enum.Material.Grass
local em = P.em

local Quintal = {}

Quintal.ASFALTO = 0.53 - Ruas.TOPO_CALCADA -- o asfalto, contado da altura que Parcela usa
Quintal.PLANO = 40 -- daqui para trás o terreno acompanha a descida do morro
Quintal.GRAMA = -0.35

type Area = { number }
-- Altura do morro em (x, z), contada do piso da casa.
export type Morro = (x: number, z: number) -> number

export type Ficha = {
	sobe: number, -- piso da casa, contado da altura de Parcela (um pouco acima do asfalto)
	cerca: { estilo: string, cor: Color3, direita: boolean? }, -- direita: faz também a de +x
	caminho: { largura: number, estilo: string, pontos: { { number } } }, -- começa na estrada
	carros: { { x: number, w: number, ate: number, estilo: string } },
	pisos: { { any } }?, -- { x0, x1, z0, z1, estilo }
	varandas: { Area }, -- { x0, x1, z0, z1 }, no nível da casa
	guarda: string, -- tora, xis, cabo, ripa ou vidro
	madeira: Color3, -- da varanda
	itens: { { any } }?, -- { tipo, x, z, graus }
	arvores: { { any } }?, -- { tipo, x, z }
	plantas: { string },
}

-- Altura do asfalto em x, contada do piso da casa.
local function rua(p: Parcela.Parcela, f: Ficha, x: number): number
	local _, h = Parcela.frente(p, x)
	return h + Quintal.ASFALTO - f.sobe
end

-- Altura do pavimento em (x, z): sobe da estrada até o piso da casa nos primeiros studs.
local function rampa(p: Parcela.Parcela, f: Ficha, x: number, z: number, ate: number): number
	local beira = Parcela.frente(p, x)
	local t = math.clamp((z - beira) / math.max(ate - beira, 1), 0, 1)
	return rua(p, f, x) * (1 - t)
end

local function dentroDe(a: Area, x: number, z: number, folga: number): boolean
	return x > a[1] - folga and x < a[2] + folga and z > a[3] - folga and z < a[4] + folga
end

local function noCaminho(f: Ficha, x: number, z: number, folga: number): boolean
	local pontos = f.caminho.pontos
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
		if math.sqrt((x - a[1] - t * dx) ^ 2 + (z - a[2] - t * dz) ^ 2) < f.caminho.largura / 2 + folga then
			return true
		end
	end
	return false
end

-- O chão de terra do terreno (sem os pavimentos).
function Quintal.solo(p: Parcela.Parcela, f: Ficha, morro: Morro): Morro
	return function(x: number, z: number): number
		if Parcela.dentro(p, x, z) < -0.5 then
			return morro(x, z)
		end
		local h = rampa(p, f, x, z, Parcela.frente(p, x) + 10) + Quintal.GRAMA
		if z > Quintal.PLANO then
			return math.min(h, math.max(morro(x, z), h - (z - Quintal.PLANO) * 1.4))
		end
		return h
	end
end

-- O chão para Predios.gerar: altura (0 = piso da casa) e material.
function Quintal.terreno(
	p: Parcela.Parcela,
	f: Ficha,
	casa: { Area },
	morro: Morro
): (number, number) -> (number?, Enum.Material)
	local solo = Quintal.solo(p, f, morro)
	return function(x: number, z: number): (number?, Enum.Material)
		if Parcela.dentro(p, x, z) < -0.5 then
			return nil, GRAMA
		end
		local h = solo(x, z)
		for _, c in f.carros do
			if math.abs(x - c.x) < c.w / 2 + 1 and z < c.ate + 1 then
				return math.min(h, rampa(p, f, x, z, c.ate) - 1.5), Enum.Material.Ground
			end
		end
		for _, a in casa do
			if dentroDe(a, x, z, 1.4) then
				return math.min(h, -1.6), Enum.Material.Ground
			end
		end
		for _, a in f.pisos or {} do
			if dentroDe(a :: any, x, z, 1.2) then
				return math.min(h, -1.5), Enum.Material.Ground
			end
		end
		for _, a in f.varandas do
			if dentroDe(a, x, z, 0.6) then
				return math.min(h, -1.5), Enum.Material.Ground
			end
		end
		for _, a in casa do
			if dentroDe(a, x, z, 3.4) then
				-- terra em volta da casa: a grama alta atravessaria a parede
				return h, Enum.Material.Ground
			end
		end
		return h, GRAMA
	end
end

---------------------------------------------------------------------------------------------
-- Cercas

-- Trecho de cerca de `a` a `b` (pontos no chão). Baixa: dá para ver a casa da estrada.
local function cerca(g: Kit.Obra, a: Vector3, b: Vector3, estilo: string, cor: Color3)
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if d.Magnitude < 0.6 then
		return
	end
	local function vara(y: number, largura: number, altura: number, material: Enum.Material)
		local s = Vector3.yAxis * y
		Pecas.viga(g.pai, "Cerca", g.cf * (a + s), g.cf * (b + s), largura, altura, cor, material, true)
	end
	if estilo == "tora" then
		for _, q in { a, b } do
			g:coluna("Mourao", q.X, q.Z, q.Y - 1.5, q.Y + 3.4, 0.85, cor:Lerp(World.preto, 0.12))
		end
		for _, y in { 1.1, 2.4 } do
			vara(y, 0.4, 0.45, LENHO)
		end
	elseif estilo == "xis" then
		for _, q in { a, b } do
			g:caixa("Mourao", q.X - 0.4, q.X + 0.4, q.Y - 1.5, q.Y + 3.5, q.Z - 0.4, q.Z + 0.4, cor, LENHO)
		end
		vara(3, 0.35, 0.4, LENHO)
		vara(0.7, 0.35, 0.4, LENHO)
		local s, t = Vector3.yAxis * 0.8, Vector3.yAxis * 2.9
		Pecas.viga(g.pai, "Cerca", g.cf * (a + s), g.cf * (b + t), 0.25, 0.3, cor, LENHO, false)
		Pecas.viga(g.pai, "Cerca", g.cf * (a + t), g.cf * (b + s), 0.25, 0.3, cor, LENHO, false)
	elseif estilo == "tabuas" then
		for _, q in { a, b } do
			g:caixa("Mourao", q.X - 0.35, q.X + 0.35, q.Y - 1.5, q.Y + 3.8, q.Z - 0.35, q.Z + 0.35, M.METAL)
		end
		for k = 0, 3 do
			vara(0.75 + k * 0.85, 0.22, 0.65, LENHO)
		end
	else
		-- muro baixo de pedra
		local m = (a + b) / 2
		local cf = CFrame.fromMatrix(Vector3.new(m.X, 0, m.Z), d.Unit, Vector3.yAxis)
		local w, l = g:em(cf), d.Magnitude / 2 + 0.1
		local de, ate = math.min(a.Y, b.Y) - 1.8, math.max(a.Y, b.Y) + 2.5
		w:caixa("MuroDePedra", -l, l, de, ate, -0.8, 0.8, World.pedra:Lerp(World.arenito, 0.2), PEDRA)
		w:caixa("Tampo", -l, l, ate, ate + 0.35, -1, 1, World.cinzaClaro)
	end
end

local function cercas(o: Kit.Obra, p: Parcela.Parcela, f: Ficha, solo: Morro, numero: number)
	local g = o:grupo("Cercas")
	local vaos =
		{ { f.caminho.pontos[1][1] - f.caminho.largura / 2 - 1, f.caminho.pontos[1][1] + f.caminho.largura / 2 + 1 } }
	for _, c in f.carros do
		table.insert(vaos, { c.x - c.w / 2 - 1, c.x + c.w / 2 + 1 })
	end
	local e0 = Parcela.divisas(p, 3) + 0.6
	local _, d0 = Parcela.divisas(p, 3)
	d0 -= 0.6
	local function ponto(x: number): Vector3
		local z = Parcela.frente(p, x) + 3.2
		return Vector3.new(x, solo(x, z), z)
	end
	for _, r in
		Kit.recortar(
			e0,
			d0,
			0,
			1,
			(function()
				local lista = {}
				for _, v in vaos do
					table.insert(lista, { v[1], v[2], 0, 1 })
				end
				return lista
			end)()
		)
	do
		local n = math.max(1, math.floor((r[2] - r[1]) / 6.5 + 0.5))
		for i = 1, n do
			cerca(
				g,
				ponto(r[1] + (r[2] - r[1]) * (i - 1) / n),
				ponto(r[1] + (r[2] - r[1]) * i / n),
				f.cerca.estilo,
				f.cerca.cor
			)
		end
	end
	-- os lados vão até onde começa a descida
	local function lado(l: { { number } }, dentro: number)
		local n = 6
		local function em2(t: number): Vector3
			local x, z = l[1][1] + (l[2][1] - l[1][1]) * t + dentro, l[1][2] + (l[2][2] - l[1][2]) * t
			return Vector3.new(x, solo(x + dentro, z), z)
		end
		for i = 1, n do
			local a, b = 0.07 + 0.77 * (i - 1) / n, 0.07 + 0.77 * i / n
			cerca(g, em2(a), em2(b), f.cerca.estilo, f.cerca.cor)
		end
	end
	lado(p.esq, 0.5)
	if f.cerca.direita then
		lado(p.dir, -0.5)
	end
	-- pilares de pedra na entrada dos carros, com luz, e a caixa de correio com o número
	for _, c in f.carros do
		for _, s in { -1, 1 } do
			local q = ponto(c.x + s * (c.w / 2 + 1))
			local w = g:em(CFrame.new(q))
			w:caixa("Pilar", -1, 1, -1.8, 4, -1, 1, World.pedra:Lerp(World.arenito, 0.2), PEDRA)
			w:caixa("Tampo", -1.25, 1.25, 4, 4.4, -1.25, 1.25, World.cinzaClaro)
			local n = w:grupo("Luz")
			local l = n:enfeite("Lampada", -0.45, 0.45, 4.4, 5.3, -0.45, 0.45, World.betula)
			n:enfeite("Chapeu", -0.7, 0.7, 5.3, 5.6, -0.7, 0.7, M.METAL)
			PatioPecas.luz(l, 14, 0.35)
			PatioPecas.noite(n)
		end
	end
	local q = ponto(vaos[1][2] + 1.2)
	local w = g:em(CFrame.new(q.X, q.Y, q.Z - 1.4))
	w:caixa("Poste", -0.25, 0.25, -1.5, 3.4, -0.25, 0.25, f.cerca.cor, LENHO)
	w:caixa("Correio", -0.6, 0.6, 3.4, 4.6, -1.1, 0.9, f.madeira:Lerp(World.vermelho, 0.55))
	em(w, 0, 3.5, -1.12, 0):letreiro(tostring(numero), 0, 0, 0, 0.9, 0.9, M.METAL, World.quartzo)
end

---------------------------------------------------------------------------------------------
-- Varanda sobre estacas

-- Guarda-corpo de `comprimento`, com o começo na origem e correndo em +X.
local function guarda(g: Kit.Obra, l: number, estilo: string, cor: Color3)
	if estilo == "vidro" then
		g:guarda("x", 0, 0, l, 0, M.METAL)
		return
	end
	local n = math.max(1, math.ceil(l / 5.5))
	local barreira = g:caixa("Barreira", 0, l, 0, 3.5, -0.12, 0.12, World.branco)
	barreira.Transparency = 1
	barreira.CastShadow = false
	for i = 0, n do
		local x = l * i / n
		if estilo == "tora" then
			g:coluna("Mourao", x, 0, -0.6, 3.8, 0.75, cor:Lerp(World.preto, 0.12))
		else
			g:enfeite("Montante", x - 0.25, x + 0.25, -0.6, 3.5, -0.25, 0.25, cor, LENHO)
		end
	end
	g:enfeite("Corrimao", -0.2, l + 0.2, 3.3, 3.65, -0.4, 0.4, cor, LENHO)
	if estilo == "tora" then
		for _, y in { 1, 2.1 } do
			g:enfeite("Travessa", 0, l, y, y + 0.4, -0.2, 0.2, cor, LENHO)
		end
	elseif estilo == "cabo" then
		for y = 0.6, 2.9, 0.55 do
			g:enfeite("Cabo", 0, l, y, y + 0.08, -0.04, 0.04, M.METAL)
		end
	elseif estilo == "xis" then
		g:enfeite("Travessa", 0, l, 0.3, 0.6, -0.15, 0.15, cor, LENHO)
		for i = 1, n do
			local a, b = l * (i - 1) / n, l * i / n
			g:barra("Xis", Vector3.new(a, 0.5, 0), Vector3.new(b, 3.3, 0), 0.2, 0.28, cor)
			g:barra("Xis", Vector3.new(a, 3.3, 0), Vector3.new(b, 0.5, 0), 0.2, 0.28, cor)
		end
	else
		g:enfeite("Travessa", 0, l, 0.3, 0.55, -0.15, 0.15, cor, LENHO)
		local k = math.max(1, math.floor(l / 0.9))
		for i = 1, k do
			local x = (i - 0.5) * l / k
			g:enfeite("Ripa", x - 0.12, x + 0.12, 0.4, 3.3, -0.1, 0.1, cor, LENHO)
		end
	end
end

-- Deque de madeira no nível y = 0 sobre o morro: estacas, vigas, travas e guarda-corpo onde
-- o chão fica longe. `casa`: áreas construídas encostadas (sem guarda-corpo ali).
function Quintal.deque(
	o: Kit.Obra,
	areas: { Area },
	casa: { Area },
	solo: Morro,
	estilo: string,
	cor: Color3,
	corDaGuarda: Color3
)
	local g = o:grupo("Varanda")
	local estaca = cor:Lerp(World.preto, 0.25)
	for k, a in areas do
		local x0, x1, z0, z1 = a[1], a[2], a[3], a[4]
		g:caixa("Deque", x0, x1, -0.45, 0.02, z0, z1, cor, TABUA)
		-- juntas das tábuas
		for z = z0 + 1.4, z1 - 0.4, 1.4 do
			g:enfeite("Junta", x0, x1, 0.02, 0.035, z - 0.05, z + 0.05, estaca)
		end
		local nx, nz = math.max(1, math.floor((x1 - x0) / 9 + 0.5)), math.max(1, math.floor((z1 - z0) / 8 + 0.5))
		for i = 0, nx do
			local x = math.clamp(x0 + (x1 - x0) * i / nx, x0 + 0.6, x1 - 0.6)
			g:enfeite("Viga", x - 0.35, x + 0.35, -1.2, -0.45, z0 + 0.1, z1 - 0.1, estaca, LENHO)
			for j = 0, nz do
				local z = math.clamp(z0 + (z1 - z0) * j / nz, z0 + 0.6, z1 - 0.6)
				local s = solo(x, z)
				local repetida = false
				for n, b in areas do
					repetida = repetida or (n < k and dentroDe(b, x, z, 0.5))
				end
				if s < -1.6 and not repetida then
					g:caixa("Sapata", x - 1.1, x + 1.1, s - 4, s + 0.9, z - 1.1, z + 1.1, World.pedra, PEDRA)
					g:caixa("Estaca", x - 0.55, x + 0.55, s, -1.2, z - 0.55, z + 0.55, estaca, LENHO)
					-- travas em xis entre as estacas da beira
					if i < nx and j == nz then
						local x2 = math.clamp(x0 + (x1 - x0) * (i + 1) / nx, x0 + 0.6, x1 - 0.6)
						local s2 = solo(x2, z)
						if s < -6 and s2 < -6 then
							local alto = -1.4
							local de, para = math.max(s, -14) + 1, math.max(s2, -14) + 1
							g:barra("Trava", Vector3.new(x, de, z), Vector3.new(x2, alto, z), 0.35, 0.5, estaca)
							g:barra("Trava", Vector3.new(x, alto, z), Vector3.new(x2, para, z), 0.35, 0.5, estaca)
						end
					end
				end
			end
		end
		-- beiras: testeira em todas, guarda-corpo só onde há altura
		local lados = {
			{ x0, z1, x1, z1, 0 },
			{ x1, z0, x0, z0, 180 },
			{ x0, z0, x0, z1, -90 },
			{ x1, z1, x1, z0, 90 },
		}
		for _, l in lados do
			local comprimento = math.abs(l[3] - l[1]) + math.abs(l[4] - l[2])
			local n = math.ceil(comprimento / 1)
			local de: number? = nil
			local alto = false
			local function fecha(ate: number)
				if de and ate - de > 0.8 then
					local t = de / comprimento
					local x, z = l[1] + (l[3] - l[1]) * t, l[2] + (l[4] - l[2]) * t
					local b = em(g, x, 0, z, l[5])
					b:enfeite("Testeira", 0, ate - de, -1, 0.04, -0.1, 0.1, estaca, LENHO)
					if alto then
						-- encolhe para dentro, para não ficar pendurado na beira
						guarda(b:em(CFrame.new(0, 0, -0.35)), ate - de, estilo, corDaGuarda)
					end
				end
				de = nil
			end
			for i = 1, n do
				local t = (i - 0.5) / n
				local x, z = l[1] + (l[3] - l[1]) * t, l[2] + (l[4] - l[2]) * t
				-- logo do lado de fora desta beira
				local fx = if l[5] == -90 then x - 0.7 elseif l[5] == 90 then x + 0.7 else x
				local fz = if l[5] == 0 then z + 0.7 elseif l[5] == 180 then z - 0.7 else z
				local livre = true
				for j, b in areas do
					livre = livre and (j == k or not dentroDe(b, fx, fz, 0))
				end
				for _, b in casa do
					livre = livre and not dentroDe(b, fx, fz, 0.2)
				end
				local agora = solo(fx, fz) < -2.2
				if de and (not livre or agora ~= alto) then
					fecha((i - 1) * comprimento / n)
				end
				if livre and not de then
					de, alto = (i - 1) * comprimento / n, agora
				end
			end
			fecha(comprimento)
		end
	end
end

---------------------------------------------------------------------------------------------

local function entradas(o: Kit.Obra, p: Parcela.Parcela, f: Ficha)
	for _, c in f.carros do
		local g = o:grupo("Entrada")
		local piso = J.PISOS[c.estilo]
		local function ponto(s: number, t: number): Vector3
			local x = c.x + s * c.w / 2
			local a = Parcela.frente(p, x) - 1
			local z = a * (1 - t) + c.ate * t
			return Vector3.new(x, rampa(p, f, x, z, c.ate) + 0.03, z)
		end
		local n = math.max(2, math.ceil(c.ate / 6))
		for i = 0, n - 1 do
			local a, b, d, e = ponto(-1, i / n), ponto(1, i / n), ponto(-1, (i + 1) / n), ponto(1, (i + 1) / n)
			Pecas.triangulo(g.pai, "Rampa", g.cf * a, g.cf * b, g.cf * d, 1.4, piso[1], piso[2])
			Pecas.triangulo(g.pai, "Rampa", g.cf * b, g.cf * d, g.cf * e, 1.4, piso[1], piso[2])
		end
	end
	-- lajes de pedra soltas até a porta
	local g = o:grupo("Caminho")
	local piso = J.PISOS[f.caminho.estilo]
	local s = Random.new(math.floor(f.caminho.pontos[1][1] * 10) + 77)
	local k = 0
	for i = 1, #f.caminho.pontos - 1 do
		local a, b = f.caminho.pontos[i], f.caminho.pontos[i + 1]
		local va, vb = Vector3.new(a[1], 0, a[2]), Vector3.new(b[1], 0, b[2])
		local n = math.max(1, math.floor((vb - va).Magnitude / 2.7 + 0.5))
		for j = 1, n do
			k += 1
			local q = va:Lerp(vb, (j - 0.5) / n)
			local y = rampa(p, f, q.X, q.Z, Parcela.frente(p, q.X) + 10) + 0.04
			local w = f.caminho.largura / 2 - s:NextNumber(0, 0.5)
			local l = (vb - va).Magnitude / n / 2 - 0.12
			local dir = CFrame.lookAt(q + Vector3.yAxis * y, vb + Vector3.yAxis * y)
			local d = s:NextNumber(-0.25, 0.25)
			local cor = piso[1]:Lerp(if k % 2 == 0 then World.cinza else World.quartzo, s:NextNumber(0, 0.12))
			g:em(dir * CFrame.Angles(0, math.rad(s:NextNumber(-3, 3)), 0))
				:caixa("Laje", -w + d, w + d, -1.2, 0, -l, l, cor, piso[2])
		end
	end
end

local function jardim(o: Kit.Obra, p: Parcela.Parcela, f: Ficha, casa: { Area }, solo: Morro, numero: number)
	local g = o:grupo("Jardim")
	local s = Random.new(numero * 131 + 9)
	local itens: { Area } = {}
	for _, i in f.itens or {} do
		local t = J.ITENS[i[1]]
		local r = math.max(t[1], t[2])
		table.insert(itens, { i[2] - r, i[2] + r, i[3] - r, i[3] + r })
	end
	local postas: { { number } } = {}
	local function livre(x: number, z: number, r: number): boolean
		if Parcela.dentro(p, x, z) < r or noCaminho(f, x, z, r) then
			return false
		end
		for _, lista in { casa, f.varandas, itens, (f.pisos or {}) :: any } do
			for _, a in lista do
				if dentroDe(a, x, z, r) then
					return false
				end
			end
		end
		for _, c in f.carros do
			if math.abs(x - c.x) < c.w / 2 + r + 0.6 and z < c.ate + r then
				return false
			end
		end
		for _, q in postas do
			if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (r + q[3]) ^ 2 then
				return false
			end
		end
		return true
	end
	for _, a in f.arvores or {} do
		J.ARVORES[a[1]](em(g, a[2], solo(a[2], a[3]) - 0.1, a[3], s:NextInteger(0, 359)), s)
		table.insert(postas, { a[2], a[3], 2.2 })
	end
	local function plantar(tipo: string, x: number, z: number)
		J.PLANTAS[tipo](em(g, x, solo(x, z), z, s:NextInteger(0, 359)), s)
		table.insert(postas, { x, z, 1.5 })
	end
	-- no pé das paredes da casa e em manchas pelo gramado
	local k = 0
	for _, a in casa do
		for x = a[1] + 2.2, a[2] - 1.4, 3.6 do
			if livre(x, a[3] - 1.9, 1.3) then
				k += 1
				plantar(f.plantas[k % #f.plantas + 1], x, a[3] - 1.9)
			end
		end
	end
	for _ = 1, 90 do
		local x, z = s:NextNumber(-32, 32), s:NextNumber(4, 48)
		if math.noise(x / 9, z / 9, numero * 3.3) > 0 and livre(x, z, 1.6) then
			k += 1
			plantar(f.plantas[k % #f.plantas + 1], x, z)
		end
	end
end

function Quintal.construir(o: Kit.Obra, p: Parcela.Parcela, f: Ficha, casa: { Area }, morro: Morro, numero: number)
	local solo = Quintal.solo(p, f, morro)
	cercas(o, p, f, solo, numero)
	entradas(o, p, f)
	local chao = o:grupo("Pavimentos")
	for _, a in f.pisos or {} do
		J.pavimento(chao, a[1], a[2], a[3], a[4], a[5])
	end
	-- alicerce de pedra onde o morro já desce debaixo da casa
	for _, a in casa do
		local fundo = math.min(solo(a[1], a[4]), solo(a[2], a[4]))
		if fundo < -1.6 then
			o:caixa("Alicerce", a[1], a[2], fundo - 3, -1.6, a[4] - 6, a[4], World.pedra, PEDRA)
		end
	end
	Quintal.deque(o, f.varandas, casa, solo, f.guarda, f.madeira, f.cerca.cor)
	local coisas = o:grupo("Quintal")
	for k, i in f.itens or {} do
		local t = J.ITENS[i[1]]
		assert(t, "coisa de quintal desconhecida: " .. tostring(i[1]))
		local naVaranda = false
		for _, a in f.varandas do
			naVaranda = naVaranda or dentroDe(a, i[2], i[3], 0)
		end
		t[3](em(coisas, i[2], if naVaranda then 0.03 else solo(i[2], i[3]) + 0.05, i[3], i[4] or 0), numero + k)
	end
	jardim(o, p, f, casa, solo, numero)
end

-- O que não cabe onde a ficha manda (para os testes). As varandas podem passar dos fundos do
-- terreno (ficam sobre a encosta), mas não das divisas dos lados.
function Quintal.conferir(p: Parcela.Parcela, f: Ficha, casa: { Area }): { string }
	local erros = {}
	local function cabe(nome: string, a: Area, folga: number)
		for _, x in { a[1], a[2] } do
			for _, z in { a[3], a[4] } do
				local e, d = Parcela.divisas(p, z)
				local sobra = math.min(x - e, d - x)
				if sobra < folga then
					table.insert(
						erros,
						string.format("%s: (%.0f, %.0f) passa %.1f da divisa", nome, x, z, folga - sobra)
					)
				end
			end
		end
	end
	local function bate(a: Area, b: Area): boolean
		return a[1] < b[2] - 0.05 and b[1] < a[2] - 0.05 and a[3] < b[4] - 0.05 and b[3] < a[4] - 0.05
	end
	for i, a in casa do
		cabe("casa " .. i, a, 1.2)
		for k, v in f.varandas do
			if bate(a, v) then
				table.insert(erros, `varanda {k} em cima da casa {i}`)
			end
		end
	end
	for i, v in f.varandas do
		cabe("varanda " .. i, v, 0.6)
	end
	local areas: { { any } } = {}
	for i, a in casa do
		table.insert(areas, { "casa " .. i, a })
	end
	for _, i in f.itens or {} do
		local t = J.ITENS[i[1]]
		local vira = math.abs((i[4] or 0) % 180 - 90) < 1
		local mx, mz = if vira then t[2] else t[1], if vira then t[1] else t[2]
		local a = { i[2] - mx, i[2] + mx, i[3] - mz, i[3] + mz }
		cabe(i[1], a, 0.8)
		for _, outra in areas do
			if bate(a, outra[2]) then
				table.insert(erros, `{i[1]} em cima de {outra[1]}`)
			end
		end
		-- ou inteiro em cima de uma varanda, ou inteiro fora dela
		local cantos, nela = 0, 0
		for _, x in { a[1], a[2] } do
			for _, z in { a[3], a[4] } do
				cantos += 1
				for _, v in f.varandas do
					if dentroDe(v, x, z, 0.02) then
						nela += 1
						break
					end
				end
			end
		end
		if nela ~= 0 and nela ~= cantos then
			table.insert(erros, `{i[1]} passa da beira da varanda`)
		end
		table.insert(areas, { i[1], a })
	end
	return erros
end

return Quintal
