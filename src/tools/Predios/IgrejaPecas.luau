--!strict
-- Peças da Igreja (VOX-30): paredes de pedra com arcos ogivais, vitrais, contrafortes, agulha,
-- sino, bancos, altar e castiçais. Vitrais e enfeites são geométricos: nada de símbolo
-- religioso (e nenhum caixilho em cruz).
--
-- Um pano de parede corre em x, com o lado de fora em z = 0 (virado para -Z) e o de dentro em
-- z = espessura.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em = P.em

local I = {}

I.PEDRA = World.pedra:Lerp(World.arenito, 0.2)
I.CLARA = World.cinzaClaro:Lerp(World.arenito, 0.5) -- molduras, cunhais e cimalhas
I.ARDOSIA = World.cinza:Lerp(World.marrom, 0.18):Lerp(World.pedra, 0.12)
I.MADEIRA = World.marrom:Lerp(World.abeto, 0.35)
I.FERRO = World.cinza:Lerp(World.preto, 0.45)

local TONS = {
	I.PEDRA:Lerp(World.quartzo, 0.16),
	I.PEDRA:Lerp(World.cinza, 0.2),
	I.PEDRA:Lerp(World.arenito, 0.28),
	I.PEDRA:Lerp(World.cinza, 0.1),
}
local VIDROS = { World.azul, World.vermelho, World.amarelo, World.ciano, World.roxo, World.laranja, World.azulClaro }

-- Vão ogival: x0, x1, base, nascença do arco e ponta. `tipo`: vitral, porta (o arco ganha uma
-- bandeira de vitral e a folha fica embaixo) ou aberto.
export type Arco = { x0: number, x1: number, y0: number, ys: number, y1: number, tipo: string }

function I.arco(meio: number, largura: number, y0: number, ys: number, y1: number, tipo: string): Arco
	return { x0 = meio - largura / 2, x1 = meio + largura / 2, y0 = y0, ys = ys, y1 = y1, tipo = tipo }
end

-- Canto de cima do vão: triângulo com o ângulo reto em (x, alto), que desce até `baixo` e anda
-- `largura` para o lado s.
local function canto(
	o: Kit.Obra,
	s: number,
	x: number,
	baixo: number,
	alto: number,
	largura: number,
	z0: number,
	z1: number,
	cor: Color3
)
	local cf = CFrame.fromMatrix(
		Vector3.new(x + s * largura / 2, (baixo + alto) / 2, (z0 + z1) / 2),
		Vector3.new(0, 0, -s),
		Vector3.new(0, -1, 0),
		Vector3.new(-s, 0, 0)
	)
	Pecas.cunha(o.pai, "Arco", Vector3.new(z1 - z0, alto - baixo, largura), o.cf * cf, cor, Mat.built, true)
end

-- Os pontos do arco do lado esquerdo: nascença, meio e ponta.
local function curva(v: Arco): { Vector3 }
	local m = (v.x1 - v.x0) / 2
	return {
		Vector3.new(v.x0, v.ys, 0),
		Vector3.new(v.x0 + m * 0.34, v.ys + (v.y1 - v.ys) * 0.62, 0),
		Vector3.new(v.x0 + m, v.y1, 0),
	}
end

local function ogiva(o: Kit.Obra, v: Arco, z0: number, z1: number, cor: Color3)
	local a, b, c = table.unpack(curva(v))
	local dx, w = b.X - a.X, c.X - b.X
	for _, s in { 1, -1 } do
		local x = if s == 1 then v.x0 else v.x1
		canto(o, s, x, a.Y, b.Y, dx, z0, z1, cor)
		canto(o, s, x + s * dx, b.Y, c.Y, w, z0, z1, cor)
		local e, d = math.min(x, x + s * dx), math.max(x, x + s * dx)
		o:caixa("Arco", e, d, b.Y, c.Y, z0, z1, cor)
	end
end

-- Moldura de pedra clara em volta do vão, na face z (para fora do pano, -0.35).
local function moldura(o: Kit.Obra, v: Arco, z: number, fora: number, peitoril: boolean)
	local z0, z1 = math.min(z, z + fora), math.max(z, z + fora)
	o:enfeite("Moldura", v.x0 - 0.6, v.x0, v.y0, v.ys, z0, z1, I.CLARA)
	o:enfeite("Moldura", v.x1, v.x1 + 0.6, v.y0, v.ys, z0, z1, I.CLARA)
	local p, meio = curva(v), (v.x0 + v.x1) / 2
	local zm = (z0 + z1) / 2
	for _, s in { 1, -1 } do
		for i = 1, 2 do
			local function onde(q: Vector3): Vector3
				-- por fora da linha do arco
				return Vector3.new(meio + s * (q.X - meio - 0.25), q.Y + 0.2, zm)
			end
			-- um pouco mais comprida, para as peças se encontrarem nas quinas
			local a, b = onde(p[i]), onde(p[i + 1])
			local sobra = (b - a).Unit * 0.24
			o:barra("Moldura", a - sobra, b + sobra, z1 - z0, 0.65, I.CLARA)
		end
	end
	if peitoril then
		o:enfeite(
			"Peitoril",
			v.x0 - 0.9,
			v.x1 + 0.9,
			v.y0 - 0.5,
			v.y0,
			math.min(z, z + fora * 2),
			math.max(z, z + fora * 2),
			I.CLARA
		)
	end
end

-- Vitral: losangos coloridos entre tiras de chumbo, no meio da parede.
local function vitral(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z: number, semente: number)
	local fundo =
		o:enfeite("Vitral", x0, x1, y0, y1, z - 0.06, z + 0.06, World.azulClaro:Lerp(World.quartzo, 0.25), Mat.glass)
	fundo.Transparency = 0.3
	fundo.CanCollide = true
	local colunas = math.max(1, math.floor((x1 - x0) / 1.3 + 0.5))
	local lado = (x1 - x0) / colunas
	local linhas = math.max(1, math.floor((y1 - y0) / (lado * 1.25) + 0.5))
	local alto = (y1 - y0) / linhas
	for i = 1, colunas do
		for k = 1, linhas do
			local cor = VIDROS[(i * 3 + k * 2 + semente + math.abs(i * 2 - colunas - 1)) % #VIDROS + 1]
			local r = math.min(lado, alto) * 0.66
			local p = o:enfeite("Vitral", -r / 2, r / 2, -r / 2, r / 2, -0.13, 0.13, cor, Mat.glass)
			p.CFrame = o.cf
				* CFrame.new(x0 + (i - 0.5) * lado, y0 + (k - 0.5) * alto, z)
				* CFrame.Angles(0, 0, math.pi / 4)
			p.Transparency = 0.12
		end
	end
	for i = 1, colunas - 1 do
		o:enfeite("Chumbo", x0 + i * lado - 0.07, x0 + i * lado + 0.07, y0, y1, z - 0.17, z + 0.17, I.FERRO)
	end
end

-- Pedras aparentes: fiadas de blocos em tons diferentes, um pouco para fora da parede.
local function pedras(
	o: Kit.Obra,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	vaos: { Arco },
	s: Random,
	falha: number
)
	local fiada = 1.15
	for k = 0, math.floor((y1 - y0) / fiada) - 1 do
		local y = y0 + k * fiada
		local x = x0 + s:NextNumber(0, 5)
		while x < x1 - 1.4 do
			local w = math.min(s:NextNumber(1.3, 3), x1 - x)
			local livre = s:NextNumber() > falha
			for _, v in vaos do
				if x < v.x1 + 0.7 and x + w > v.x0 - 0.7 and y < v.y1 + 0.8 and y + fiada > v.y0 - 0.6 then
					livre = false
				end
			end
			if livre then
				local cor = TONS[s:NextInteger(1, #TONS)]
				o:enfeite("Pedra", x + 0.06, x + w - 0.06, y + 0.06, y + fiada - 0.06, -0.12, 0.05, cor)
			end
			x += w + s:NextNumber(0, 3)
		end
	end
end

-- Pano de parede. `s`: sorteio das pedras aparentes (sem, parede lisa).
function I.pano(
	o: Kit.Obra,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	esp: number,
	arcos: { Arco },
	s: Random?,
	dentro: Color3?
)
	local vaos = {}
	for _, v in arcos do
		table.insert(vaos, { v.x0, v.x1, v.y0, v.y1 })
	end
	local meio = if dentro then esp * 0.6 else esp
	for _, r in Kit.recortar(x0, x1, y0, y1, vaos) do
		o:caixa("Parede", r[1], r[2], r[3], r[4], 0, meio, I.PEDRA)
		if dentro then
			o:caixa("Parede", r[1], r[2], r[3], r[4], meio, esp, dentro)
		end
	end
	for i, v in arcos do
		ogiva(o, v, 0, meio, I.PEDRA)
		if dentro then
			ogiva(o, v, meio, esp, dentro)
		end
		moldura(o, v, 0, -0.35, v.tipo ~= "porta")
		if dentro then
			moldura(o, v, esp, 0.25, v.tipo == "vitral")
		end
		if v.tipo == "vitral" then
			vitral(o, v.x0, v.x1, v.y0, v.y1, esp / 2, i * 3)
		elseif v.tipo == "porta" then
			vitral(o, v.x0, v.x1, v.ys, v.y1, esp / 2, i * 3)
			o:enfeite("Verga", v.x0, v.x1, v.ys - 0.1, v.ys + 0.4, 0.1, esp - 0.1, I.MADEIRA)
			o:portaNoVao("x", esp / 2, { v.x0, v.x1, v.y0, v.ys - 0.1 }, I.MADEIRA, I.CLARA)
		end
	end
	if s then
		pedras(o, x0, x1, math.max(y0, 0), y1, arcos, s, 0.2)
	end
end

-- Pedras aparentes no triângulo da empena (face em z = 0), longe da rosácea.
function I.pedrasDaEmpena(o: Kit.Obra, meia: number, y0: number, y1: number, furo: { number }, s: Random)
	local fiada = 1.15
	for k = 0, math.floor((y1 - y0) / fiada) - 2 do
		local y = y0 + 0.3 + k * fiada
		local m = meia * (1 - (y + fiada - y0) / (y1 - y0)) - 0.9
		local x = -m + s:NextNumber(0, 2)
		while x < m - 1.3 do
			local w = math.min(s:NextNumber(1.3, 3), m - x)
			local cx, cy = math.clamp(0, x, x + w), math.clamp(furo[1], y, y + fiada)
			if math.sqrt(cx ^ 2 + (cy - furo[1]) ^ 2) > furo[2] and s:NextNumber() > 0.25 then
				local cor = TONS[s:NextInteger(1, #TONS)]
				o:enfeite("Pedra", x + 0.06, x + w - 0.06, y + 0.06, y + fiada - 0.06, -0.12, 0.05, cor)
			end
			x += w + s:NextNumber(0, 3)
		end
	end
end

-- Cunhal: pedras claras, uma longa e uma curta, na quina (0, 0) virada para (-X, -Z).
function I.cunhal(o: Kit.Obra, y0: number, y1: number)
	local n = math.floor((y1 - y0) / 1.5)
	local h = (y1 - y0) / n
	for i = 0, n - 1 do
		local a, b = 2, 1.2
		if i % 2 == 1 then
			a, b = b, a
		end
		o:enfeite("Cunhal", -0.2, a, y0 + i * h + 0.05, y0 + (i + 1) * h - 0.05, -0.2, b, I.CLARA)
	end
end

-- Contraforte encostado no pano (lado de fora), em dois degraus com a água inclinada.
function I.contraforte(o: Kit.Obra, altura: number)
	local meio = altura * 0.58
	for _, q in { { -1.5, meio, 2 }, { meio, altura, 1.2 } } do
		o:caixa("Contraforte", -0.9, 0.9, q[1], q[2], -q[3], 0, I.PEDRA)
		local h = q[3] * 0.9
		Pecas.cunha(
			o.pai,
			"Contraforte",
			Vector3.new(2, h, q[3] + 0.1),
			o.cf * CFrame.new(0, q[2] + h / 2, -(q[3] + 0.1) / 2),
			I.CLARA,
			Mat.built,
			true
		)
	end
	o:enfeite("Contraforte", -1.1, 1.1, -1.5, 0.9, -2.2, 0, I.CLARA)
end

-- Agulha de quatro lados: base quadrada de meia largura m, na altura y.
function I.agulha(o: Kit.Obra, m: number, y: number, altura: number)
	-- a CornerWedge tem a ponta em (+X, -Z): cada quarto gira para ela cair no meio
	for _, q in { { -1, 1, 0 }, { 1, 1, 90 }, { 1, -1, 180 }, { -1, -1, 270 } } do
		local c = Instance.new("CornerWedgePart")
		c.Name = "Agulha"
		c.Anchored = true
		c.Size = Vector3.new(m, altura, m)
		c.CFrame = o.cf * CFrame.new(q[1] * m / 2, y + altura / 2, q[2] * m / 2) * CFrame.Angles(0, math.rad(q[3]), 0)
		c.Color = I.ARDOSIA
		c.Material = Mat.built
		c.TopSurface = Enum.SurfaceType.Smooth
		c.BottomSurface = Enum.SurfaceType.Smooth
		c.Parent = o.pai
	end
	-- fiadas de ardósia e as quinas
	for i = 1, 8 do
		local t = i / 9
		local r, h = m * (1 - t) + 0.12, y + altura * t
		o:enfeite("Telha", -r, r, h - 0.22, h, -r, r, I.ARDOSIA:Lerp(World.preto, if i % 2 == 0 then 0.35 else 0.18))
	end
	local topo = Vector3.new(0, y + altura, 0)
	for _, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		o:barra("Espigao", Vector3.new(q[1] * m, y, q[2] * m), topo, 0.5, 0.4, I.ARDOSIA:Lerp(World.preto, 0.4))
	end
	o:coluna("Ponta", 0, 0, y + altura - 0.6, y + altura + 2.6, 0.3, World.latao, false)
	local bola = o:enfeite("Ponta", -0.6, 0.6, y + altura + 0.2, y + altura + 1.4, -0.6, 0.6, World.latao)
	bola.Shape = Enum.PartType.Ball
end

-- Sino pendurado numa viga; y é a boca do sino. A corda desce até `corda`.
function I.sino(o: Kit.Obra, y: number, vao: number, corda: number)
	local bronze = World.latao:Lerp(World.marrom, 0.25)
	o:coluna("Sino", 0, 0, y, y + 0.5, 3.8, World.latao, false)
	o:coluna("Sino", 0, 0, y + 0.5, y + 1.5, 3.2, bronze, false)
	o:coluna("Sino", 0, 0, y + 1.5, y + 2.7, 2.6, bronze, false)
	o:coluna("Sino", 0, 0, y + 2.7, y + 3.3, 1.8, World.latao, false)
	o:coluna("Badalo", 0, 0, y - 0.6, y + 0.2, 0.8, I.FERRO, false)
	o:enfeite("Viga", -vao, vao, y + 3.3, y + 4.2, -0.5, 0.5, I.MADEIRA)
	o:enfeite("Corda", -0.1, 0.1, corda, y - 0.5, -0.1, 0.1, World.betula)
	o:enfeite("Corda", -0.22, 0.22, corda - 0.3, corda + 0.9, -0.22, 0.22, World.vermelho)
end

-- Banco comprido de madeira para três pessoas (cada lugar é um Assento); olha para +Z.
function I.banco(o: Kit.Obra, largura: number)
	local m, lugar = largura / 2, largura / 3
	for i = 1, 3 do
		local x = -m + (i - 1) * lugar
		local a = o:caixa("Assento", x, x + lugar, 1.35, 1.7, -0.8, 0.9, I.MADEIRA:Lerp(World.carvalho, 0.35))
		-- quem senta olha para o altar
		a.CFrame *= CFrame.Angles(0, math.pi, 0)
		CollectionService:AddTag(a, E.TAG_ASSENTO)
	end
	o:caixa("Encosto", -m, m, 1.7, 4, -1.1, -0.8, I.MADEIRA:Lerp(World.carvalho, 0.35))
	o:enfeite("Encosto", -m - 0.1, m + 0.1, 4, 4.3, -1.3, -0.7, I.MADEIRA)
	for _, x in { -m - 0.15, m + 0.15 } do
		o:caixa("Lateral", x - 0.2, x + 0.2, 0, 3, -1.15, 0.95, I.MADEIRA)
		o:enfeite("Lateral", x - 0.28, x + 0.28, 3, 3.25, -1.2, 1.05, I.MADEIRA:Lerp(World.preto, 0.2))
	end
end

function I.vela(o: Kit.Obra, y: number, altura: number)
	o:coluna("Vela", 0, 0, y, y + altura, 0.35, World.quartzo, false)
	local c = o:enfeite("Chama", -0.09, 0.09, y + altura, y + altura + 0.35, -0.09, 0.09, World.amarelo, Mat.light)
	c.Shape = Enum.PartType.Block
end

-- Castiçal alto de ferro, com cinco velas.
function I.castical(o: Kit.Obra)
	o:coluna("Castical", 0, 0, 0, 0.25, 1.6, I.FERRO, false)
	o:coluna("Castical", 0, 0, 0.25, 4.6, 0.25, I.FERRO)
	o:enfeite("Castical", -1.4, 1.4, 4.5, 4.7, -0.12, 0.12, I.FERRO)
	for i = -2, 2 do
		I.vela(em(o, i * 0.62, 0, 0), 4.7, 1.3 - math.abs(i) * 0.3)
	end
	local luz = Instance.new("PointLight")
	luz.Range, luz.Brightness, luz.Color = 11, 0.16, Color3.fromRGB(255, 214, 160)
	luz.Parent = o:enfeite("Castical", -0.1, 0.1, 4.5, 4.7, -0.1, 0.1, I.FERRO)
end

local BUQUE = { World.quartzo, World.rosa, World.quartzo, World.rosa:Lerp(World.quartzo, 0.5) }

-- Arranjo de flores claras.
function I.flores(o: Kit.Obra, y: number, r: number, s: Random)
	for i = 1, 9 do
		local a, d = i * 2.4, r * math.sqrt(i / 9)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = y + r * 0.9 - d * 0.5 + s:NextNumber(-0.1, 0.1)
		local g = r * 0.3
		o:enfeite(
			"Folhagem",
			x - g * 0.8,
			x + g * 0.8,
			y,
			h,
			z - g * 0.8,
			z + g * 0.8,
			World.folha,
			Enum.Material.Grass
		)
		o:enfeite("Flor", x - g, x + g, h, h + g * 1.3, z - g, z + g, BUQUE[i % #BUQUE + 1])
	end
end

function I.pedestal(o: Kit.Obra, s: Random)
	o:caixa("Pedestal", -0.9, 0.9, 0, 0.4, -0.9, 0.9, I.CLARA)
	o:coluna("Pedestal", 0, 0, 0.4, 2.7, 1.1, I.CLARA)
	o:caixa("Pedestal", -0.9, 0.9, 2.7, 3.1, -0.9, 0.9, I.CLARA)
	I.flores(o, 3.1, 1.3, s)
end

-- Mesa do altar, de pedra, com toalha branca, velas e flores.
function I.altar(o: Kit.Obra, s: Random)
	o:caixa("Altar", -3.6, 3.6, 0, 0.35, -1.7, 1.7, I.CLARA)
	for _, x in { -2.7, 0, 2.7 } do
		o:caixa("Altar", x - 0.5, x + 0.5, 0.35, 2.9, -1.1, 1.1, I.CLARA)
	end
	o:caixa("Altar", -2.2, 2.2, 0.35, 2.9, -0.7, 0.7, I.PEDRA)
	o:caixa("Altar", -3.9, 3.9, 2.9, 3.4, -1.6, 1.6, I.CLARA:Lerp(World.quartzo, 0.35))
	o:enfeite("Toalha", -2.4, 2.4, 3.4, 3.46, -1.66, 1.66, World.quartzo)
	o:enfeite("Toalha", -2.4, 2.4, 1.9, 3.46, -1.7, -1.6, World.quartzo)
	o:enfeite("Toalha", -2.4, 2.4, 1.9, 2.15, -1.74, -1.7, World.latao)
	for _, k in { -1, 1 } do
		I.vela(em(o, k * 3.2, 0, 0), 3.4, 1.5)
		I.vela(em(o, k * 2.7, 0, 0.5), 3.4, 1)
	end
	I.flores(em(o, 0, 0, 0.2), 3.46, 1, s)
end

-- Púlpito de leitura (quem celebra fica atrás, em +Z).
function I.pulpito(o: Kit.Obra)
	o:caixa("Pulpito", -1.2, 1.2, 0, 0.3, -1, 1, I.MADEIRA)
	o:caixa("Pulpito", -0.9, 0.9, 0.3, 3.6, -0.5, 0.5, I.MADEIRA:Lerp(World.carvalho, 0.35))
	local t = o:enfeite("Pulpito", -1.4, 1.4, -0.12, 0.12, -1, 1, I.MADEIRA)
	t.CFrame = o.cf * CFrame.new(0, 3.9, 0) * CFrame.Angles(math.rad(-16), 0, 0)
	local l = o:enfeite("Livro", -0.9, 0.9, -0.08, 0.08, -0.6, 0.6, World.quartzo)
	l.CFrame = o.cf * CFrame.new(0, 4.08, 0.02) * CFrame.Angles(math.rad(-16), 0, 0)
end

-- Rosácea na face z: aro de pedra e pétalas coloridas. `fora`: -1 (vista de -Z) ou 1.
function I.rosacea(o: Kit.Obra, y: number, z: number, diametro: number, fora: number)
	local r = diametro / 2
	o:disco("Rosacea", 0, y, z + fora * 0.12, diametro + 1.6, 0.5, I.CLARA)
	o:disco("Rosacea", 0, y, z + fora * 0.25, diametro, 0.4, I.FERRO)
	for i = 0, 9 do
		local a = i * math.pi / 5
		local cor = VIDROS[i % 5 + 1]
		o:disco("Vitral", math.sin(a) * r * 0.68, y + math.cos(a) * r * 0.68, z + fora * 0.36, r * 0.4, 0.3, cor)
		local b = a + math.pi / 10
		o:disco(
			"Vitral",
			math.sin(b) * r * 0.38,
			y + math.cos(b) * r * 0.38,
			z + fora * 0.35,
			r * 0.2,
			0.3,
			World.azulClaro
		)
	end
	o:disco("Vitral", 0, y, z + fora * 0.37, r * 0.46, 0.3, World.amarelo)
end

-- Tesoura de madeira do telhado, de parede a parede.
function I.tesoura(o: Kit.Obra, meia: number, y: number, cume: number)
	local v = Vector3.new
	o:enfeite("Tesoura", -meia, meia, y - 0.5, y + 0.4, -0.45, 0.45, I.MADEIRA)
	o:enfeite("Tesoura", -0.4, 0.4, y, cume, -0.4, 0.4, I.MADEIRA)
	for _, k in { -1, 1 } do
		o:barra("Tesoura", v(k * meia, y - 0.4, 0), v(0, cume - 0.4, 0), 0.8, 0.9, I.MADEIRA)
		o:barra("Tesoura", v(k * 0.3, y + 0.6, 0), v(k * meia * 0.5, y + (cume - y) * 0.46, 0), 0.6, 0.6, I.MADEIRA)
		o:barra("Tesoura", v(k * meia, y - 4, 0), v(k * (meia - 3.4), y - 0.2, 0), 0.6, 0.6, I.MADEIRA)
		o:enfeite("Tesoura", k * meia - 0.4, k * meia + 0.4, y - 4.6, y, -0.4, 0.4, I.CLARA)
	end
end

-- Hera subindo pela parede (lado de fora em -Z), a partir do chão.
function I.hera(o: Kit.Obra, largura: number, altura: number, s: Random)
	for _ = 1, math.floor(largura * altura / 5) do
		local y = altura * s:NextNumber() ^ 1.7
		local m = largura / 2 * (1 - y / altura * 0.6)
		local x, a, b = s:NextNumber(-m, m), s:NextNumber(0.6, 1.3), s:NextNumber(0.5, 1.2)
		local cor = World.folha:Lerp(World.verde, s:NextNumber(0.1, 0.7))
		o:enfeite("Hera", x - a, x + a, y - b, y + b, -s:NextNumber(0.2, 0.42), 0, cor, Enum.Material.Grass)
	end
end

return I
