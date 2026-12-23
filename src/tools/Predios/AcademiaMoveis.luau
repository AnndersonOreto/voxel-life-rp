--!strict
-- Peças da Academia (VOX-29): aparelhos de musculação, bicicletas, ringue, sacos, catracas,
-- bar de shakes e as barras da praça de treino. Origem no piso, no meio da peça, com a frente
-- em -Z. Cada aparelho tem um ponto "treino" com o atributo `aparelho`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light

local A = {}

A.LARANJA = World.laranja
A.GRAFITE = World.preto:Lerp(World.cinza, 0.4)
A.PAREDE = World.quartzo:Lerp(World.cinzaClaro, 0.25)
A.BORRACHA = World.cinza:Lerp(World.pedra, 0.4)
A.MADEIRA = World.betula:Lerp(World.carvalho, 0.45)

local em = P.em
local LARANJA, GRAFITE = A.LARANJA, A.GRAFITE
local ACO, PRETO = World.pedra, World.preto

function A.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.4, LARANJA, World.preto)
end

-- Ponto de treino: `aparelho` diz qual é.
function A.treino(o: Kit.Obra, aparelho: string, x: number, z: number, graus: number?, alto: number?)
	o:ponto("treino", x, 3 + (alto or 0), z, graus):SetAttribute("aparelho", aparelho)
end

-- Halter grande de enfeite (letreiro e parede), ao longo de x, de frente para -Z.
function A.halter(o: Kit.Obra, comprimento: number, altura: number, cor: Color3, barra: Color3)
	local m = comprimento / 2
	o:enfeite("Halter", -m * 0.55, m * 0.55, -altura * 0.09, altura * 0.09, -0.5, -0.1, barra)
	for _, s in { -1, 1 } do
		for i, t in { { 0.55, 0.72, 1 }, { 0.74, 0.88, 0.74 }, { 0.9, 1, 0.4 } } do
			local a, b = P.lados(s, m * t[1], m * t[2])
			local h = altura / 2 * t[3]
			o:enfeite("Halter", a, b, -h, h, -0.6 + i * 0.05, 0, cor)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Cardio

function A.esteira(o: Kit.Obra)
	H.esteira(o)
	A.treino(o, "esteira", 0, -0.6, 180, 0.6)
end

-- Bicicleta ergométrica: quem pedala olha para +Z. `spinning`: sem painel nem ponto próprio.
function A.bicicleta(o: Kit.Obra, spinning: boolean)
	o:enfeite("Base", -1.1, 1.1, 0, 0.3, -2.2, -1.8, PRETO)
	o:enfeite("Base", -1.1, 1.1, 0, 0.3, 1.9, 2.3, PRETO)
	o:caixa("Quadro", -0.25, 0.25, 0.3, 0.7, -2, 2.1, GRAFITE)
	o:enfeite("Quadro", -0.2, 0.2, 0.7, 3.2, -1.3, -0.9, GRAFITE)
	o:enfeite("Selim", -0.55, 0.55, 3.2, 3.5, -1.9, -0.5, PRETO)
	o:enfeite("Quadro", -0.2, 0.2, 0.7, 3.8, 1.2, 1.6, GRAFITE)
	o:enfeite("Guidao", -0.9, 0.9, 3.8, 4, 0.8, 1.5, PRETO)
	Pecas.cilindro(o.pai, "Roda", 2.1, 0.3, o.cf * CFrame.new(0, 1.4, 1.2), LARANJA, Mat.built, false)
	for _, s in { -1, 1 } do
		o:enfeite("Pedal", s * 0.5 - 0.2, s * 0.5 + 0.2, 1.3 + s * 0.4, 1.45 + s * 0.4, -0.2, 0.4, PRETO)
	end
	if not spinning then
		o:enfeite("Painel", -0.7, 0.7, 4, 5, 1.5, 1.7, PRETO)
		o:enfeite("Painel", -0.5, 0.5, 4.2, 4.8, 1.45, 1.5, World.lima, LUZ)
		A.treino(o, "bicicleta", -1.9, -0.6, 180)
	end
end

---------------------------------------------------------------------------------------------
-- Musculação

local function anilhas(o: Kit.Obra, x: number, y: number, z: number, d: number)
	for _, s in { -1, 1 } do
		for i = 0, 1 do
			local cf = o.cf * CFrame.new(s * (x + i * 0.42), y, z)
			local cor = if i == 0 then PRETO else LARANJA
			Pecas.cilindro(o.pai, "Anilha", d - i * 0.6, 0.36, cf, cor, Mat.built, false)
		end
	end
end

-- Supino: o banco vai de -Z (pés) a +Z (cabeça).
function A.supino(o: Kit.Obra)
	o:caixa("Banco", -0.8, 0.8, 1.2, 1.7, -3, 2.4, PRETO)
	o:enfeite("Pe", -0.6, 0.6, 0, 1.2, -2.6, 2, ACO)
	for _, s in { -1, 1 } do
		o:caixa("Suporte", s * 2 - 0.15, s * 2 + 0.15, 0, 4.4, 1.6, 1.9, LARANJA)
		o:enfeite("Suporte", s * 2 - 0.2, s * 2 + 0.2, 0, 0.2, 0.6, 2.9, LARANJA)
	end
	o:enfeite("Barra", -3.9, 3.9, 4.35, 4.55, 1.65, 1.85, World.branco)
	anilhas(o, 2.9, 4.45, 1.75, 2.4)
	A.treino(o, "supino", 0, -4.6, 0)
end

-- Gaiola de agachamento, encostada em +Z.
function A.agachamento(o: Kit.Obra)
	for _, x in { -2.2, 2.2 } do
		for _, z in { -1.8, 1.8 } do
			o:caixa("Gaiola", x - 0.18, x + 0.18, 0, 8.4, z - 0.18, z + 0.18, LARANJA)
		end
		o:enfeite("Gaiola", x - 0.15, x + 0.15, 8.2, 8.5, -1.8, 1.8, LARANJA)
		o:enfeite("Gaiola", x - 0.12, x + 0.12, 3, 3.2, -1.8, 1.8, ACO)
	end
	for _, z in { -1.8, 1.8 } do
		o:enfeite("Gaiola", -2.2, 2.2, 8.2, 8.5, z - 0.15, z + 0.15, LARANJA)
	end
	o:enfeite("Barra", -4, 4, 5.4, 5.6, -2.1, -1.9, World.branco)
	anilhas(o, 3, 5.5, -2, 2.6)
	A.treino(o, "agachamento", 0, -4, 180)
end

-- Torre de cabos (crossover): duas colunas de pesos com a barra em cima.
function A.crossover(o: Kit.Obra)
	for _, s in { -1, 1 } do
		o:caixa("Torre", s * 5 - 0.7, s * 5 + 0.7, 0, 0.4, -1.2, 1.2, GRAFITE)
		for _, z in { -0.7, 0.7 } do
			o:caixa("Torre", s * 5 - 0.15, s * 5 + 0.15, 0.4, 9, z - 0.15, z + 0.15, GRAFITE)
		end
		for i = 0, 7 do
			local y = 0.5 + i * 0.42
			o:enfeite("Peso", s * 5 - 0.6, s * 5 + 0.6, y, y + 0.36, -0.5, 0.5, if i == 5 then LARANJA else PRETO)
		end
		o:enfeite("Cabo", s * 5 - 0.05, s * 5 + 0.05, 3.9, 9, -0.05, 0.05, ACO)
		o:barra("Cabo", Vector3.new(s * 4.6, 8.6, 0), Vector3.new(s * 3.2, 5, 0), 0.08, 0.08, ACO)
		o:enfeite("Puxador", s * 3.2 - 0.3, s * 3.2 + 0.3, 4.7, 4.9, -0.1, 0.1, PRETO)
	end
	o:enfeite("Torre", -5.2, 5.2, 9, 9.4, -0.3, 0.3, GRAFITE)
	A.treino(o, "crossover", 0, -1.8, 180)
end

-- Leg press inclinado; o banco fica em -Z.
function A.legPress(o: Kit.Obra)
	o:caixa("Base", -1.8, 1.8, 0, 0.5, -3.4, 3.2, GRAFITE)
	o:caixa("Banco", -1, 1, 0.5, 1.5, -1.8, -0.2, PRETO)
	local e = o:em(CFrame.new(0, 1.3, -1.8) * CFrame.Angles(math.rad(-50), 0, 0))
	e:enfeite("Banco", -1, 1, -0.2, 0.2, -2.6, 0, PRETO)
	for _, s in { -1, 1 } do
		o:barra("Trilho", Vector3.new(s * 1.5, 0.6, 0), Vector3.new(s * 1.5, 5, 3), 0.25, 0.25, LARANJA)
	end
	local p = o:em(CFrame.new(0, 3.6, 2) * CFrame.Angles(math.rad(-34), 0, 0))
	p:enfeite("Plataforma", -1.7, 1.7, -1.3, 1.3, -0.15, 0.15, ACO)
	anilhas(p, 1.95, 0, 0.5, 2.2)
	A.treino(o, "leg_press", 3.4, -1, 90)
end

-- Puxada alta (pulley): a coluna fica em +Z.
function A.puxada(o: Kit.Obra)
	o:caixa("Torre", -1, 1, 0, 9, 1.2, 1.9, GRAFITE)
	for i = 0, 8 do
		local y = 0.6 + i * 0.42
		o:enfeite("Peso", -0.8, 0.8, y, y + 0.36, 0.7, 1.2, if i == 6 then LARANJA else PRETO)
	end
	o:enfeite("Torre", -0.2, 0.2, 8.6, 9, -1.4, 1.2, GRAFITE)
	o:enfeite("Cabo", -0.04, 0.04, 6.4, 8.6, -1.3, -1.22, ACO)
	o:enfeite("Barra", -2, 2, 6.2, 6.4, -1.36, -1.16, ACO)
	o:caixa("Banco", -0.8, 0.8, 1.4, 1.8, -1.8, 0, PRETO)
	o:enfeite("Pe", -0.2, 0.2, 0, 1.4, -1.2, -0.6, ACO)
	o:enfeite("Apoio", -1, 1, 2.6, 3, -0.3, 0.2, LARANJA)
	A.treino(o, "puxada", 0, -3.4, 180)
end

-- Suporte comprido de halteres, encostado em +Z.
function A.halteres(o: Kit.Obra, largura: number)
	local m = largura / 2
	for k = 0, 2 do
		local y = 0.9 + k * 1.6
		o:caixa("Suporte", -m, m, y - 0.2, y, -1.6 + k * 0.45, -0.4 + k * 0.45, GRAFITE)
		local n = math.floor(largura / 1.5)
		for i = 0, n - 1 do
			local x = -m + (i + 0.5) * largura / n
			local r = 0.24 + (n - i) / n * 0.2
			local z = -1 + k * 0.45
			for _, s in { -1, 1 } do
				o:enfeite("Halter", x + s * 0.4 - 0.16, x + s * 0.4 + 0.16, y, y + r * 2, z - r, z + r, PRETO)
			end
			o:enfeite("Halter", x - 0.24, x + 0.24, y + r - 0.08, y + r + 0.08, z - 0.08, z + 0.08, ACO)
		end
	end
	for _, x in { -m, m } do
		o:caixa("Suporte", x - 0.15, x + 0.15, 0, 4.6, -1.6, 0.4, LARANJA)
	end
	A.treino(o, "halteres", 0, -4, 180)
end

---------------------------------------------------------------------------------------------
-- Recepção, bar, boxe

-- Catraca: um braço de cada lado do corredor de passagem (x = 0 é o meio da peça).
function A.catraca(o: Kit.Obra)
	o:caixa("Catraca", -0.45, 0.45, 0, 3.4, -1.4, 1.4, GRAFITE)
	o:enfeite("Catraca", -0.47, 0.47, 3.4, 3.55, -1.45, 1.45, ACO)
	o:enfeite("Visor", -0.3, 0.3, 3.55, 3.62, -1.1, -0.5, World.lima, LUZ)
	for i = 0, 2 do
		local a = o:em(CFrame.new(0.45, 2.7, 0) * CFrame.Angles(i * 2 * math.pi / 3, 0, 0))
		a:enfeite("Braco", 0, 0.9, 0, 0.16, -0.08, 0.08, ACO)
	end
end

-- Balcão do bar de shakes com liquidificadores; quem serve fica em +Z.
function A.barDeShakes(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:caixa("Balcao", -m, m, 0, 3.4, -0.8, 0.8, A.MADEIRA, Enum.Material.Wood)
	o:caixa("Tampo", -m - 0.2, m + 0.2, 3.4, 3.75, -1.2, 1, World.quartzo, Enum.Material.Marble)
	o:enfeite("Friso", -m, m, 0.4, 0.8, -0.86, -0.8, LARANJA)
	for i, cor in { World.rosa, World.lima, World.roxo } do
		local x = -m + 1.4 + (i - 1) * 1.7
		o:enfeite("Liquidificador", x - 0.45, x + 0.45, 3.75, 4.5, 0, 0.8, PRETO)
		o:enfeite("Copo", x - 0.35, x + 0.35, 4.5, 5.9, 0.1, 0.7, cor)
	end
	for i = 0, 2 do
		local x = m - 3.6 + i * 1.3
		o:enfeite("Pote", x - 0.5, x + 0.5, 3.75, 5.1, 0, 0.8, if i % 2 == 0 then PRETO else LARANJA)
		o:enfeite("Tampa", x - 0.52, x + 0.52, 5.1, 5.35, -0.02, 0.82, World.vermelho)
	end
	o:ponto("bar_de_shakes", 0, 3, -5, 180)
	for i = 0, 2 do
		local x = (i - 1) * largura / 3.2
		o:coluna("Banqueta", x, -2.6, 0, 2.3, 0.3, ACO, false)
		o:coluna("Banqueta", x, -2.6, 0, 0.2, 1.5, ACO, false)
		o:coluna("Banqueta", x, -2.6, 2.3, 2.75, 1.7, LARANJA)
	end
end

-- Ringue de boxe de `lado` studs, com degrau em -Z.
function A.ringue(o: Kit.Obra, lado: number)
	local m = lado / 2
	o:caixa("Ringue", -m, m, 0, 2, -m, m, PRETO)
	o:enfeite("Lona", -m + 0.3, m - 0.3, 2, 2.06, -m + 0.3, m - 0.3, World.quartzo)
	o:enfeite("Saia", -m - 0.05, m + 0.05, 0.3, 1.7, -m - 0.05, m + 0.05, World.vermelho)
	o:caixa("Degrau", -2, 2, 0, 1, -m - 2.2, -m, GRAFITE)
	local q = m - 0.9
	for i, p in { { -q, -q }, { q, -q }, { q, q }, { -q, q } } do
		local cor = if i == 1 then World.vermelho elseif i == 3 then World.azul else World.quartzo
		o:caixa("Canto", p[1] - 0.25, p[1] + 0.25, 2, 6.6, p[2] - 0.25, p[2] + 0.25, ACO)
		o:enfeite("Canto", p[1] - 0.45, p[1] + 0.45, 2.8, 6.4, p[2] - 0.45, p[2] + 0.45, cor)
	end
	for k = 0, 2 do
		local y = 3.3 + k * 1.2
		local cor = ({ World.vermelho, World.quartzo, World.azul })[k + 1]
		o:enfeite("Corda", -q, q, y, y + 0.16, q - 0.08, q + 0.08, cor)
		o:enfeite("Corda", -q - 0.08, -q + 0.08, y, y + 0.16, -q, q, cor)
		o:enfeite("Corda", q - 0.08, q + 0.08, y, y + 0.16, -q, q, cor)
		-- a frente fica aberta no meio, para subir
		o:enfeite("Corda", -q, -2.2, y, y + 0.16, -q - 0.08, -q + 0.08, cor)
		o:enfeite("Corda", 2.2, q, y, y + 0.16, -q - 0.08, -q + 0.08, cor)
	end
	for _, x in { -2.2, 2.2 } do
		o:enfeite("Corda", x - 0.1, x + 0.1, 2, 5.9, -q - 0.1, -q + 0.1, ACO)
	end
	o:ponto("ringue", 0, 5, 0, 180)
end

-- Saco de pancada pendurado no teto (altura do teto em `teto`).
function A.saco(o: Kit.Obra, teto: number)
	o:enfeite("Corrente", -0.08, 0.08, 7, teto, -0.08, 0.08, ACO)
	o:coluna("Saco", 0, 0, 2.2, 7, 1.7, World.vermelho)
	o:coluna("Saco", 0, 0, 4.2, 4.6, 1.76, PRETO, false)
	A.treino(o, "saco_de_boxe", 0, -2.8, 180)
end

-- Espelho grande na parede (+Z).
function A.espelho(o: Kit.Obra, largura: number, y0: number, y1: number)
	local e = o:enfeite("Espelho", -largura / 2, largura / 2, y0, y1, -0.15, 0, World.vidro, Mat.glass)
	e.Reflectance = 0.35
	o:enfeite("Moldura", -largura / 2, largura / 2, y1, y1 + 0.2, -0.2, 0, GRAFITE)
end

---------------------------------------------------------------------------------------------
-- Praça de treino (ao ar livre)

-- Barras fixas de três alturas, ao longo de x.
function A.barrasFixas(o: Kit.Obra)
	for i = 0, 3 do
		local x = -7.5 + i * 5
		o:caixa("Barra", x - 0.2, x + 0.2, 0, 9.4 - math.max(0, i - 1) * 0.9, -0.2, 0.2, LARANJA)
	end
	for i = 0, 2 do
		local x = -7.5 + i * 5
		local y = 8.8 - i * 0.9
		o:enfeite("Barra", x, x + 5, y, y + 0.22, -0.11, 0.11, ACO)
	end
	A.treino(o, "barra_fixa", -5, -2.2, 180)
end

-- Barras paralelas, ao longo de z.
function A.paralelas(o: Kit.Obra)
	for _, x in { -1.2, 1.2 } do
		for _, z in { -2.8, 2.8 } do
			o:caixa("Barra", x - 0.15, x + 0.15, 0, 4, z - 0.15, z + 0.15, GRAFITE)
		end
		o:enfeite("Barra", x - 0.13, x + 0.13, 4, 4.26, -3.2, 3.2, LARANJA)
	end
	A.treino(o, "paralelas", 0, -5, 180)
end

-- Banco inclinado de abdominal; a cabeça fica em -Z.
function A.abdominal(o: Kit.Obra)
	local b = o:em(CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(14), 0, 0))
	b:caixa("Banco", -1, 1, -0.15, 0.15, -3, 3, A.MADEIRA, Enum.Material.Wood)
	for _, x in { -0.8, 0.8 } do
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 2, -2.4, -2.1, GRAFITE)
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 0.8, 2.1, 2.4, GRAFITE)
	end
	o:enfeite("Apoio", -1.2, 1.2, 2.5, 2.8, -2.9, -2.6, LARANJA)
	A.treino(o, "abdominal", 3, 0, 90)
end

-- Caixas de salto em três alturas.
function A.caixasDeSalto(o: Kit.Obra)
	for i, h in { 1.2, 2.2, 3.2 } do
		local x = -3.6 + (i - 1) * 3.6
		o:caixa("CaixaDeSalto", x - 1.4, x + 1.4, 0, h, -1.4, 1.4, A.MADEIRA, Enum.Material.Wood)
		o:letreiro(tostring(i * 20 + 20), x, h / 2, -1.4, 1.4, 0.9, A.MADEIRA, PRETO)
	end
	A.treino(o, "caixa_de_salto", 0, -4.4, 180)
end

return A
