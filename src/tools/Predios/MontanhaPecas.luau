--!strict
-- Peças da montanha (VOX-26): pinheiro de corte, tora, vagonete, trilho, bloco de minério,
-- escora, lampião, defensa de estrada e escadaria de madeira ou de metal. y = 0 é o chão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LISO = Style.Material.built
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks

local G = {}

G.CASCA = World.marrom:Lerp(World.abeto, 0.35)
G.TORA = World.abeto:Lerp(World.carvalho, 0.35)
G.ESCURA = World.marrom:Lerp(World.abeto, 0.5)
G.CORTE = World.betula:Lerp(World.carvalho, 0.35)
G.FERRO = World.cinza:Lerp(World.preto, 0.2)
G.TRILHO = World.cinzaClaro:Lerp(World.terracota, 0.25)
G.FERRUGEM = World.terracota:Lerp(World.marrom, 0.35)

-- As cores dos minérios que aparecem na pedra.
G.MINERIOS = {
	pedra = World.cinzaClaro:Lerp(World.quartzo, 0.45),
	carvao = World.preto,
	ferro = World.terracota:Lerp(World.betula, 0.45),
	ouro = World.amarelo,
}

-- Viga entre dois pontos da obra, com o material escolhido.
local function viga(
	o: Kit.Obra,
	nome: string,
	a: Vector3,
	b: Vector3,
	larga: number,
	alta: number,
	cor: Color3,
	mat: Enum.Material?,
	colide: boolean?
)
	local p, q = o.cf:PointToWorldSpace(a), o.cf:PointToWorldSpace(b)
	Pecas.viga(o.pai, nome, p, q, larga, alta, cor, mat or LISO, colide == true)
end
G.viga = viga

-- Cilindro deitado entre dois pontos (tora, tubo).
local function rolico(
	o: Kit.Obra,
	nome: string,
	a: Vector3,
	b: Vector3,
	d: number,
	cor: Color3,
	mat: Enum.Material,
	colide: boolean
): Part
	local p, q = o.cf:PointToWorldSpace(a), o.cf:PointToWorldSpace(b)
	local eixo = (q - p).Unit
	local lado = if math.abs(eixo.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local z = eixo:Cross(lado).Unit
	local cf = CFrame.fromMatrix((p + q) / 2, eixo, z:Cross(eixo).Unit, z)
	return Pecas.cilindro(o.pai, nome, d, (q - p).Magnitude, cf, cor, mat, colide)
end
G.tubo = rolico

---------------------------------------------------------------------------------------------
-- Floresta

-- Pinheiro alto da floresta de corte: tronco grosso aparente e a copa em saias.
function G.pinheiro(o: Kit.Obra, altura: number, s: Random)
	local d = 1.5 + altura * 0.026
	local t = o:coluna("Tronco", 0, 0, -2.5, altura * 0.9, d, G.CASCA)
	t.Material = LENHO
	local n = if altura > 40 then 7 else 6
	local base = s:NextNumber(0.24, 0.34)
	local tom = s:NextInteger(1, 3)
	for i = 0, n - 1 do
		local f = i / (n - 1)
		local r = altura * (0.175 - f * 0.15)
		local y = altura * (base + (0.94 - base) * f)
		local alto = altura * 0.085
		local g = o:em(CFrame.Angles(0, i * 0.75 + tom, 0))
		local cor = PracaPecas.PINHEIRO[(tom + i) % 3 + 1]
		g:enfeite("Folhas", -r, r, y - alto / 2, y + alto / 2, -r, r, cor, Enum.Material.Grass)
	end
end

-- Tora deitada no eixo x, com as pontas cortadas. y = 0 é embaixo dela.
function G.tora(o: Kit.Obra, comprimento: number, d: number, colide: boolean?)
	local m = comprimento / 2
	local y = d / 2
	rolico(o, "Tora", Vector3.new(-m, y, 0), Vector3.new(m, y, 0), d, G.CASCA, LENHO, colide ~= false)
	for _, l in { -1, 1 } do
		rolico(o, "Corte", Vector3.new(l * m, y, 0), Vector3.new(l * (m + 0.06), y, 0), d * 0.86, G.CORTE, LENHO, false)
	end
end

-- Pilha de toras: `base` toras embaixo e uma a menos em cada camada.
function G.pilha(o: Kit.Obra, comprimento: number, base: number, d: number, s: Random)
	local g = o:grupo("PilhaDeToras")
	for camada = 0, base - 2 do
		local n = base - camada
		for i = 1, n do
			local z = (i - (n + 1) / 2) * d
			local fora = s:NextNumber(-0.6, 0.6)
			G.tora(g:em(CFrame.new(fora, camada * d * 0.87, z)), comprimento, d * s:NextNumber(0.94, 1))
		end
	end
	-- estacas que seguram a pilha
	for _, x in { -comprimento * 0.32, comprimento * 0.32 } do
		for _, l in { -1, 1 } do
			local z = l * (base * d / 2 + 0.4)
			g:caixa("Estaca", x - 0.35, x + 0.35, -1, d * 2.2, z - 0.35, z + 0.35, G.ESCURA, LENHO)
		end
	end
end

-- Pilha de tábuas serradas, com sarrafos entre as camadas.
function G.tabuas(o: Kit.Obra, comprimento: number, largura: number, camadas: number)
	local g = o:grupo("Tabuas")
	local m, w = comprimento / 2, largura / 2
	for i = 0, camadas - 1 do
		local y = i * 0.95
		for _, x in { -m * 0.7, 0, m * 0.7 } do
			g:enfeite("Sarrafo", x - 0.2, x + 0.2, y, y + 0.25, -w, w, G.ESCURA, LENHO)
		end
		local cor = G.CORTE:Lerp(World.carvalho, i % 3 * 0.15)
		g:enfeite("Tabua", -m, m, y + 0.25, y + 0.95, -w, w, cor, TABUA)
	end
	local c = g:caixa("Miolo", -m, m, 0, camadas * 0.95, -w, w, G.CORTE)
	c.Transparency = 1
	c.CastShadow = false
end

---------------------------------------------------------------------------------------------
-- Mina

-- Trilho estreito por cima dos pontos (a altura é a do chão).
function G.trilho(o: Kit.Obra, pontos: { Vector3 })
	local g = o:grupo("TrilhoDaMina")
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local d = b - a
		local dir = d.Unit
		local lado = dir:Cross(Vector3.yAxis).Unit * 1.7
		for _, l in { -1, 1 } do
			local sobe = Vector3.yAxis * 0.42
			viga(g, "TrilhoDeFerro", a + lado * l + sobe, b + lado * l + sobe, 0.26, 0.34, G.TRILHO)
		end
		local n = math.max(1, math.floor(d.Magnitude / 3))
		for k = 0, n - 1 do
			local p = a + dir * ((k + 0.5) * d.Magnitude / n) + Vector3.yAxis * 0.12
			viga(g, "DormenteDaMina", p - lado * 1.5, p + lado * 1.5, 0.8, 0.3, G.ESCURA, LENHO)
		end
	end
end

-- Vagonete no trilho (anda em z). `carga`: a cor do que leva, ou nil para vazio.
function G.vagonete(o: Kit.Obra, carga: Color3?, s: Random)
	local g = o:grupo("Vagonete")
	for _, z in { -1.5, 1.5 } do
		for _, x in { -1.7, 1.7 } do
			rolico(g, "Roda", Vector3.new(x - 0.2, 1.1, z), Vector3.new(x + 0.2, 1.1, z), 1.3, World.preto, LISO, false)
		end
	end
	g:caixa("Chassi", -1.5, 1.5, 1.2, 1.7, -2.6, 2.6, World.preto)
	g:caixa("Caixote", -2, 2, 1.7, 3.8, -2.7, 2.7, G.FERRUGEM)
	for _, y in { 1.9, 3.5 } do
		g:enfeite("Cinta", -2.12, 2.12, y, y + 0.35, -2.82, 2.82, G.FERRO)
	end
	if carga then
		for i = 1, 7 do
			local x, z, r = s:NextNumber(-1.2, 1.2), s:NextNumber(-1.9, 1.9), s:NextNumber(0.6, 0.95)
			local p = g:em(CFrame.new(x, 3.9, z) * CFrame.Angles(s:NextNumber(0, 1), i, s:NextNumber(0, 1)))
			local cor = if i % 3 == 0 then World.pedra else carga
			p:enfeite("Carga", -r, r, -r, r, -r, r, cor, Enum.Material.Slate)
		end
	else
		g:enfeite("Fundo", -1.7, 1.7, 3.7, 3.85, -2.4, 2.4, World.preto)
	end
end

-- Bloco de minério do tamanho de um bloco, com os veios nas faces. O meio do bloco é a origem.
G.BLOCO = 4.4
function G.minerio(o: Kit.Obra, tipo: string, s: Random): Kit.Obra
	local g = o:grupo("Minerio")
	local m = G.BLOCO / 2
	local rocha = if tipo == "ouro" or tipo == "ferro" then World.pedra:Lerp(World.preto, 0.35) else World.pedra
	if tipo == "pedra" then
		rocha = World.cinzaClaro
	end
	g:caixa("Bloco", -m, m, -m, m, -m, m, rocha, Enum.Material.Slate)
	local cor = G.MINERIOS[tipo]
	local mat = if tipo == "ouro" then Enum.Material.Foil else LISO
	-- a frente, os lados e o topo
	for _, giro in { 0, 90, -90, 180 } do
		local f = g:em(CFrame.Angles(0, math.rad(giro), 0))
		for _, q in { { -0.95, 0.9 }, { 0.85, 1.05 }, { 0.1, -0.1 }, { -0.9, -1.1 }, { 1.05, -0.95 } } do
			local x, y = q[1] + s:NextNumber(-0.3, 0.3), q[2] + s:NextNumber(-0.3, 0.3)
			local a, b = s:NextNumber(0.3, 0.62), s:NextNumber(0.26, 0.5)
			f:enfeite("Veio", x - a, x + a, y - b, y + b, -m - 0.1, -m + 0.1, cor, mat)
		end
		if giro == 180 then
			break
		end
	end
	return g
end

-- Escora de madeira de uma galeria: dois esteios, a travessa e as mãos-francesas.
function G.escora(o: Kit.Obra, meia: number, alto: number)
	local g = o:grupo("Escora")
	for _, l in { -1, 1 } do
		g:caixa("Esteio", l * meia - 0.7, l * meia + 0.7, -1.5, alto, -0.7, 0.7, G.TORA, LENHO)
		viga(
			g,
			"MaoFrancesa",
			Vector3.new(l * meia, alto - 3, 0),
			Vector3.new(l * (meia - 2.6), alto, 0),
			0.7,
			0.7,
			G.ESCURA,
			LENHO
		)
	end
	g:caixa("Travessa", -meia - 1.6, meia + 1.6, alto, alto + 1.4, -0.8, 0.8, G.TORA, LENHO)
end

-- Lampião pendurado: y = 0 é o gancho.
function G.lampiao(o: Kit.Obra, alcance: number, brilho: number, cor: Color3?)
	local g = o:grupo("Lampiao")
	g:enfeite("Gancho", -0.07, 0.07, -0.9, 0, -0.07, 0.07, World.preto)
	g:enfeite("Tampa", -0.55, 0.55, -1.15, -0.9, -0.55, 0.55, World.preto)
	local v = g:enfeite("Chama", -0.38, 0.38, -2.05, -1.15, -0.38, 0.38, cor or World.laranja, Enum.Material.Neon)
	g:enfeite("Tampa", -0.5, 0.5, -2.25, -2.05, -0.5, 0.5, World.preto)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = cor or Color3.fromRGB(255, 208, 160)
	luz.Parent = v
end

---------------------------------------------------------------------------------------------
-- Estrada e trilhas

-- Defensa de metal da estrada, pelos pontos (a altura é a do chão).
function G.defensa(o: Kit.Obra, pontos: { Vector3 })
	local g = o:grupo("Defensa")
	for i, p in pontos do
		g:caixa("Poste", p.X - 0.25, p.X + 0.25, p.Y - 2, p.Y + 2.6, p.Z - 0.25, p.Z + 0.25, World.cinza)
		local q = pontos[i + 1]
		if q then
			local a, b = p + Vector3.yAxis * 2, q + Vector3.yAxis * 2
			viga(g, "Lamina", a, b, 0.35, 1.1, World.cinzaClaro, nil, true)
			viga(g, "Friso", a, b, 0.5, 0.3, World.quartzo)
		end
	end
end

export type Estilo = { metal: boolean, largura: number, guarda: number? }

-- Corrimão entre dois pontos do chão, com dois tubos e balaústres.
function G.corrimao(o: Kit.Obra, a: Vector3, b: Vector3, metal: boolean)
	local d = (b - a).Magnitude
	if d < 0.6 then
		return
	end
	local haste = if metal then G.FERRO else G.ESCURA
	local mat = if metal then LISO else LENHO
	for _, y in { 1.7, 3.2 } do
		viga(o, "Corrimao", a + Vector3.yAxis * y, b + Vector3.yAxis * y, 0.28, 0.28, haste, mat, true)
	end
	local n = math.max(1, math.round(d / 7))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		o:enfeite("Balaustre", p.X - 0.2, p.X + 0.2, p.Y - 0.3, p.Y + 3.4, p.Z - 0.2, p.Z + 0.2, haste, mat)
	end
end

-- Escadaria e passarelas por uma lista de patamares: mesma altura = passarela; alturas
-- diferentes = lance de degraus. Os trechos seguem os eixos x e z do mundo. `solo`: a altura
-- do chão, para os pés.
function G.escadaria(o: Kit.Obra, nos: { Vector3 }, estilo: Estilo, solo: (number, number) -> number)
	local w = estilo.largura / 2
	local piso = if estilo.metal then World.cinzaClaro else G.TORA
	local mat = if estilo.metal then Enum.Material.DiamondPlate else TABUA
	local haste = if estilo.metal then G.FERRO else G.ESCURA
	local matHaste = if estilo.metal then LISO else LENHO
	local function pe(x: number, y: number, z: number)
		local h = solo(x, z)
		if y - h > 1 then
			o:caixa("Pe", x - 0.4, x + 0.4, h - 2, y - 0.5, z - 0.4, z + 0.4, haste, matHaste)
		end
	end
	local function corrimao(a: Vector3, b: Vector3)
		G.corrimao(o, a, b, estilo.metal)
	end
	for i, p in nos do
		-- patamar, com guarda nos lados sem saída
		o:caixa("Patamar", p.X - w, p.X + w, p.Y - 0.6, p.Y, p.Z - w, p.Z + w, piso, mat)
		local aberto: { [string]: boolean } = {}
		local ponta = i == 1 or i == #nos
		for _, k in { i - 1, i + 1 } do
			local q = nos[k]
			if q then
				local dx, dz = q.X - p.X, q.Z - p.Z
				if math.abs(dx) > math.abs(dz) then
					aberto[if dx > 0 then "x+" else "x-"] = true
				else
					aberto[if dz > 0 then "z+" else "z-"] = true
				end
			end
		end
		if not ponta then
			local y = p.Y
			local cantos = {
				["x+"] = { Vector3.new(p.X + w, y, p.Z - w), Vector3.new(p.X + w, y, p.Z + w) },
				["x-"] = { Vector3.new(p.X - w, y, p.Z - w), Vector3.new(p.X - w, y, p.Z + w) },
				["z+"] = { Vector3.new(p.X - w, y, p.Z + w), Vector3.new(p.X + w, y, p.Z + w) },
				["z-"] = { Vector3.new(p.X - w, y, p.Z - w), Vector3.new(p.X + w, y, p.Z - w) },
			}
			for lado, c in cantos do
				if not aberto[lado] then
					corrimao(c[1], c[2])
				end
			end
		end
		for _, a in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			pe(p.X + a[1] * (w - 0.5), p.Y, p.Z + a[2] * (w - 0.5))
		end
		local q = nos[i + 1]
		if not q then
			continue
		end
		local d = Vector3.new(q.X - p.X, 0, q.Z - p.Z)
		local u = d.Unit
		local a, b = p + u * w, q - u * w
		local n = Vector3.new(u.Z, 0, -u.X) * w
		local comprimento = d.Magnitude - 2 * w
		if comprimento < 0.2 then
			continue
		end
		if math.abs(q.Y - p.Y) < 0.05 then
			local x0, x1 = math.min(a.X, b.X), math.max(a.X, b.X)
			local z0, z1 = math.min(a.Z, b.Z), math.max(a.Z, b.Z)
			if math.abs(u.X) > 0.5 then
				z0, z1 = p.Z - w, p.Z + w
			else
				x0, x1 = p.X - w, p.X + w
			end
			o:caixa("Passarela", x0, x1, p.Y - 0.6, p.Y, z0, z1, piso, mat)
			for t = 10, comprimento - 4, 10 do
				local m = a + u * t
				pe(m.X + n.X * 0.9, p.Y, m.Z + n.Z * 0.9)
				pe(m.X - n.X * 0.9, p.Y, m.Z - n.Z * 0.9)
			end
		else
			-- os degraus e uma rampa invisível, para o personagem subir liso
			local de, ate = if q.Y > p.Y then a else b, if q.Y > p.Y then b else a
			local dir = if q.Y > p.Y then u else -u
			local f = o:em(CFrame.lookAt(de, de + dir))
			local sobe = ate.Y - de.Y
			local k = math.ceil(sobe / 1.1)
			for j = 1, k do
				local z0, z1 = (j - 1) / k * comprimento, j / k * comprimento
				local y = sobe * j / k
				f:caixa("Degrau", -w, w, y - 0.45, y, -z1 - 0.25, -z0, piso, mat)
			end
			local r0, r1 = Vector3.new(0, 0, comprimento / k), Vector3.new(0, sobe, -comprimento + comprimento / k)
			local rampa = Pecas.nova(
				f.pai,
				"Rampa",
				Vector3.new(2 * w, 0.4, (r1 - r0).Magnitude),
				f.cf * CFrame.lookAt((r0 + r1) / 2, r1) * CFrame.new(0, -0.2, 0),
				piso,
				LISO,
				true
			)
			rampa.Transparency = 1
			rampa.CastShadow = false
			for _, l in { -1, 1 } do
				local x = l * w
				viga(
					f,
					"Longarina",
					Vector3.new(x, -0.7, 0),
					Vector3.new(x, sobe - 0.7, -comprimento),
					0.4,
					1.1,
					haste,
					matHaste
				)
			end
			local m = (a + b) / 2
			for _, l in { -1, 1 } do
				pe(m.X + n.X * 0.95 * l, m.Y - 0.5, m.Z + n.Z * 0.95 * l)
			end
		end
		corrimao(a + n, b + n)
		corrimao(a - n, b - n)
	end
end

-- A altura da pista diante do pátio, pela lista { x, altura }.
function G.pista(perfil: { { number } }, x: number): number
	for i = 2, #perfil do
		local a, b = perfil[i - 1], perfil[i]
		if x <= b[1] or i == #perfil then
			return a[2] + (b[2] - a[2]) * math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return 0
end

-- Entrada de asfalto entre a beira do lote (z = 0) e a estrada (z = `beira`), que sobe junto
-- com a pista.
function G.acesso(o: Kit.Obra, perfil: { { number } }, beira: number)
	local g = o:grupo("Entrada")
	for i = 2, #perfil do
		local a, b = perfil[i - 1], perfil[i]
		local w = g.cf
		local p, q = w * Vector3.new(a[1], 0.03, 0.1), w * Vector3.new(b[1], 0.03, 0.1)
		local r = w * Vector3.new(a[1], a[2] - 0.03, beira)
		local t = w * Vector3.new(b[1], b[2] - 0.03, beira)
		Pecas.triangulo(g.pai, "Entrada", p, q, r, 0.6, World.cinza, Style.Material.street)
		Pecas.triangulo(g.pai, "Entrada", q, t, r, 0.6, World.cinza, Style.Material.street)
	end
end

-- Placa de madeira com uma ou duas linhas curtas, de frente para -Z. y = 0 é o chão.
function G.placa(o: Kit.Obra, texto: string, largura: number, altura: number, pe: number)
	local g = o:grupo("Placa")
	local m = largura / 2
	for _, x in { -m * 0.75, m * 0.75 } do
		g:caixa("Pe", x - 0.25, x + 0.25, -1, pe + altura, 0.05, 0.5, G.ESCURA, LENHO)
	end
	-- lê-se dos dois lados
	g:letreiro(texto, 0, pe + altura / 2, 0.05, largura, altura, G.TORA, World.quartzo)
	local tras = g:em(CFrame.new(0, 0, 0.55) * CFrame.Angles(0, math.pi, 0))
	tras:letreiro(texto, 0, pe + altura / 2, 0.05, largura, altura, G.TORA, World.quartzo)
end

-- Refletor de obra no tripé, aceso à noite (fora) ou sempre (dentro).
function G.refletor(o: Kit.Obra, alcance: number, brilho: number, sempre: boolean?)
	local g = o:grupo("Refletor")
	for i = 0, 2 do
		local a = i * 2.1
		viga(
			g,
			"Tripe",
			Vector3.new(0, 4.6, 0),
			Vector3.new(math.cos(a) * 1.4, 0, math.sin(a) * 1.4),
			0.16,
			0.16,
			World.cinza
		)
	end
	g:enfeite("Caixa", -1, 1, 4.6, 6, -0.35, 0.35, World.amarelo)
	local v = g:enfeite("Vidro", -0.8, 0.8, 4.8, 5.8, -0.45, -0.3, World.betula:Lerp(World.quartzo, 0.5))
	PatioPecas.luz(v, alcance, brilho)
	if sempre then
		v.Material = Enum.Material.Neon
	else
		PatioPecas.noite(g)
	end
end

return G
