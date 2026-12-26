--!strict
-- Peças da natureza bruta (montanha e cenários da cidade): rochedo, desmoronamento, galhos
-- quebrados, samambaia, cogumelos, ninfeia, arco de pedra e a água que cai.
-- Cada peça recebe um sorteio (`s`), para nada sair igual. y = 0 é o chão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local ROCHA = Enum.Material.Rock
local FOLHA = Enum.Material.Grass
local LENHO = Enum.Material.Wood

local N = {}

local AGUA = World.azulClaro:Lerp(World.branco, 0.45)

local function viga(o: Kit.Obra, nome: string, a: Vector3, b: Vector3, d: number, cor: Color3, colide: boolean)
	Pecas.viga(o.pai, nome, o.cf:PointToWorldSpace(a), o.cf:PointToWorldSpace(b), d, d, cor, LENHO, colide)
end

local function torto(s: Random, quanto: number): CFrame
	return CFrame.Angles(s:NextNumber(-quanto, quanto), s:NextNumber(0, 6.2), s:NextNumber(-quanto, quanto))
end

local function cinza(s: Random): Color3
	return World.pedra:Lerp(World.cinzaClaro, s:NextNumber(0, 0.4))
end

-- Blocos de pedra meio enterrados, às vezes com musgo em cima.
function N.rochedo(o: Kit.Obra, r: number, s: Random)
	local g = o:grupo("Rochedo")
	for i = 1, s:NextInteger(2, 4) do
		local a, h, b = r * s:NextNumber(0.55, 1), r * s:NextNumber(0.5, 1.15), r * s:NextNumber(0.55, 1)
		local x, z = if i == 1 then 0 else s:NextNumber(-r, r), if i == 1 then 0 else s:NextNumber(-r, r)
		local c = g:em(CFrame.new(x, 0, z) * torto(s, 0.3))
		c:caixa("Pedra", -a, a, -r, h / i, -b, b, cinza(s), ROCHA)
		if i == 1 and s:NextNumber() < 0.4 then
			c:enfeite("Musgo", -a * 0.7, a * 0.5, h - 0.05, h + 0.2, -b * 0.6, b * 0.7, MataPecas.VERDES[2], FOLHA)
		end
	end
end

-- Pedras que rolaram do barranco: grandes no meio, miúdas em volta.
function N.desmoronado(o: Kit.Obra, raio: number, s: Random, chao: (number, number) -> number)
	local g = o:grupo("Desmoronado")
	for _ = 1, 11 do
		local a, longe = s:NextNumber(0, 6.2), raio * math.sqrt(s:NextNumber())
		local x, z = math.cos(a) * longe, math.sin(a) * longe
		local r = (1 - longe / raio * 0.75) * s:NextNumber(0.8, 1.7) + 0.3
		local c = g:em(CFrame.new(x, chao(x, z), z) * torto(s, 0.6))
		c:caixa("Pedra", -r, r, -r * 0.7, r * 0.8, -r * 0.8, r * 0.8, cinza(s), ROCHA)
	end
end

-- Galhos quebrados no chão, alguns ainda com folha seca.
function N.galhos(o: Kit.Obra, s: Random)
	local g = o:grupo("GalhosQuebrados")
	for i = 1, s:NextInteger(2, 4) do
		local a, l = s:NextNumber(0, 6.2), s:NextNumber(2.2, 5)
		local de = Vector3.new(s:NextNumber(-1.6, 1.6), 0.15, s:NextNumber(-1.6, 1.6))
		local d = Vector3.new(math.cos(a), s:NextNumber(0.02, 0.2), math.sin(a))
		local cor = if i % 2 == 0 then MataPecas.SECA else MataPecas.CASCA
		viga(g, "Galho", de, de + d * l, s:NextNumber(0.25, 0.5), cor, false)
		local meio = de + d * l * 0.6
		viga(g, "Galho", meio, meio + Vector3.new(d.Z, 0.35, -d.X) * l * 0.35, 0.18, cor, false)
	end
end

-- Tronco partido: um pedaço em pé, lascado, e o resto da árvore no chão ao lado.
function N.partida(o: Kit.Obra, altura: number, s: Random)
	local g = o:grupo("ArvorePartida")
	local quebra = Vector3.new(s:NextNumber(-0.4, 0.4), altura * s:NextNumber(0.25, 0.4), 0)
	viga(g, "Tronco", Vector3.new(0, -2, 0), quebra, 1.5, MataPecas.CASCA, true)
	for i = -1, 1 do
		viga(
			g,
			"Lasca",
			quebra + Vector3.new(i * 0.4, -0.5, 0),
			quebra + Vector3.new(i * 0.6, 1.4, i * 0.2),
			0.35,
			World.betula,
			false
		)
	end
	local fim = Vector3.new(altura * 0.8, 0.6, s:NextNumber(-2, 2))
	viga(g, "Tronco", quebra + Vector3.new(0.5, -0.4, 0), fim, 1.2, MataPecas.CASCA, true)
	for i = 1, 4 do
		local p = quebra:Lerp(fim, 0.4 + i * 0.14)
		local lado = if i % 2 == 0 then 1 else -1
		viga(g, "Galho", p, p + Vector3.new(1.8, s:NextNumber(0.6, 2.4), lado * 2.6), 0.32, MataPecas.CASCA, false)
	end
end

function N.samambaia(o: Kit.Obra, s: Random)
	local g = o:grupo("Samambaia")
	local cor = MataPecas.VERDES[s:NextInteger(1, 3)]
	for i = 1, 7 do
		local a = i * 0.9 + s:NextNumber(-0.2, 0.2)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local l = s:NextNumber(1.4, 2.2)
		local p, q = o.cf:PointToWorldSpace(d * 0.1), o.cf:PointToWorldSpace(d * l + Vector3.yAxis * l * 0.6)
		Pecas.viga(g.pai, "Folha", p, q, 0.5, 0.08, cor, Style.Material.built, false)
	end
end

function N.cogumelos(o: Kit.Obra, s: Random)
	local g = o:grupo("Cogumelos")
	local cor = if s:NextNumber() < 0.5 then World.terracota else World.betula:Lerp(World.marrom, 0.3)
	for _ = 1, 4 do
		local x, z, h = s:NextNumber(-0.8, 0.8), s:NextNumber(-0.8, 0.8), s:NextNumber(0.35, 0.8)
		g:coluna("Pe", x, z, -0.2, h, 0.16, World.betula, false)
		g:coluna("Chapeu", x, z, h, h + 0.18, h * 0.9, cor, false)
	end
end

-- Folhas redondas na flor da água (y = 0 é a água).
function N.ninfeia(o: Kit.Obra, s: Random)
	local g = o:grupo("Ninfeia")
	for i = 1, 4 do
		local x, z = s:NextNumber(-2.6, 2.6), s:NextNumber(-2.6, 2.6)
		g:coluna("Folha", x, z, 0, 0.1, s:NextNumber(1.2, 2.2), MataPecas.VERDES[i % 3 + 1], false)
		if i == 1 then
			g:coluna("Flor", x, z, 0.1, 0.4, 0.6, World.quartzo, false)
		end
	end
end

-- Arco de pedra natural, ao longo de x: dá para passar por baixo.
function N.arco(o: Kit.Obra, vao: number, altura: number, s: Random)
	local g = o:grupo("ArcoDePedra")
	local n = 9
	for i = 0, n do
		local a = math.pi * i / n
		local x, y = math.cos(a) * vao / 2, math.sin(a) * altura
		local r = 2.5 + math.abs(math.cos(a)) * 1.7
		local c = g:em(CFrame.new(x, y, s:NextNumber(-0.5, 0.5)) * CFrame.Angles(s:NextNumber(-0.2, 0.2), 0, a))
		c:caixa("Pedra", -r * 0.8, r * 0.8, -r, r, -r, r * 0.9, cinza(s), ROCHA)
	end
	g:enfeite("Musgo", -vao * 0.22, vao * 0.2, altura + 2.2, altura + 2.7, -1.6, 1.4, MataPecas.VERDES[2], FOLHA)
end

local function emissor(peca: BasePart, dados: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	for k, v in dados do
		(e :: any)[k] = v
	end
	e.Parent = peca
end

-- Água que cai: `pontos` do mundo, do alto do lago até a água de baixo. A lâmina acompanha a
-- pedra, com fios de espuma, e levanta névoa onde bate.
function N.cachoeira(o: Kit.Obra, pontos: { Vector3 }, largura: number, s: Random)
	local g = o:grupo("Cachoeira")
	local lado = Vector3.xAxis
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local d = (b - a).Magnitude
		local larga = largura * (1 + 0.25 * i / #pontos)
		local cf = CFrame.lookAt((a + b) / 2, b, lado:Cross(b - a).Unit * -1)
		local lamina =
			Pecas.nova(g.pai, "Agua", Vector3.new(larga, 0.7, d + 0.6), cf, AGUA, Style.Material.built, false)
		lamina.Transparency = 0.38
		lamina.CastShadow = false
		for k = 1, 4 do
			local x = (k - 2.5) * larga / 4 + s:NextNumber(-0.7, 0.7)
			local fio = Pecas.nova(
				g.pai,
				"Espuma",
				Vector3.new(s:NextNumber(0.5, 1.3), 0.3, d + 0.4),
				cf * CFrame.new(x, 0.35, 0),
				World.branco,
				Style.Material.built,
				false
			)
			fio.Transparency = s:NextNumber(0.25, 0.55)
			fio.CastShadow = false
		end
		if a.Y - b.Y > 5 then
			emissor(lamina, {
				Rate = 9,
				Lifetime = NumberRange.new(0.8, 1.3),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, -34, 0),
				Size = NumberSequence.new(1.6, 2.6),
				Transparency = NumberSequence.new(0.6, 1),
				Color = ColorSequence.new(World.branco),
				LightInfluence = 1,
			})
		end
	end
	local fim = pontos[#pontos]
	local bate = Pecas.nova(
		g.pai,
		"Espuma",
		Vector3.new(largura * 1.6, 0.3, 6),
		CFrame.new(fim + Vector3.new(0, 0.1, 1.5)),
		World.branco,
		Style.Material.built,
		false
	)
	bate.Transparency = 0.45
	bate.CastShadow = false
	emissor(bate, {
		Rate = 14,
		Lifetime = NumberRange.new(2, 3.4),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(50, 50),
		Size = NumberSequence.new(3, 8),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.75),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(World.branco),
		LightInfluence = 1,
	})
end

return N
