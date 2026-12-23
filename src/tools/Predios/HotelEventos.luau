--!strict
-- Centro de Eventos do Hotel (VOX-29): prédio baixo nos fundos, a oeste, com foyer, salão para
-- casamentos, festas e palestras, e telhado verde. Liga com o restaurante por uma passagem de
-- vidro. Coordenadas do Hotel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LUZ = Style.Material.light
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local TECIDO = Enum.Material.Fabric
local GRAMA = Enum.Material.Grass

local Eventos = {}

local X0, X1, Z0, Z1 = -106, -54, 34, 106
local PISO, TETO = 1, 17
local MEIO = 49 -- parede entre o foyer e o salão
Eventos.AREA = { X0 - 0.5, X1 + 0.5, Z0 - 0.5, Z1 + 0.5 }
Eventos.PASSAGEM = { -85, -75, 21.5, Z0 - 0.5 }

local PAREDE, DESTAQUE, METAL, GRAFITE, BRANCO = M.PAREDE, M.DESTAQUE, M.METAL, M.GRAFITE, M.BRANCO
local em, vao, vidraca = P.em, M.vao, M.vidraca

local function passagem(o: Kit.Obra)
	local a = Eventos.PASSAGEM
	o:caixa("Base", a[1], a[2], -1, PISO, a[3], a[4], World.cinzaClaro)
	P.piso(o, a[1] + 0.5, a[2] - 0.5, a[3], a[4], PISO, World.quartzo, MARMORE)
	for _, x in { a[1] + 0.3, a[2] - 0.3 } do
		vidraca(o, "z", x, vao(a[3], a[4], PISO, 11), 4)
	end
	o:caixa("Cobertura", a[1] - 0.6, a[2] + 0.6, 12, 13, a[3], a[4], BRANCO)
	o:enfeite("Forro", a[1] + 0.6, a[2] - 0.6, 11.8, 12, a[3], a[4], M.MADEIRA, TABUA)
	o:luminaria(-80, 11.8, 27.5, 0.6, 7, 17, 0.2)
end

local function casca(o: Kit.Obra)
	o:caixa("Base", X0 - 0.5, X1 + 0.5, -1, PISO, Z0 - 0.5, Z1 + 0.5, World.cinzaClaro)
	local entrada = vao(-84, -76, PISO, 9.4)
	local norte = { vao(-104, -87, PISO + 0.6, 12.6), vao(-73, -56, PISO + 0.6, 12.6) }
	o:parede("x", Z0, X0 - 0.5, X1 + 0.5, PISO, TETO, 1, GRAFITE, { entrada, norte[1], norte[2] }, PAREDE)
	for _, v in norte do
		vidraca(o, "x", Z0, v, 4.2)
	end
	M.portaDeVidro(o, "x", Z0, entrada)
	local rua = vao(38, 45, PISO, 9.4)
	local oeste = { vao(54, 64, PISO + 5, 8), vao(68, 78, PISO + 5, 8), vao(82, 92, PISO + 5, 8) }
	local w = table.clone(oeste)
	table.insert(w, rua)
	o:parede("z", X0, Z0 + 0.5, Z1 - 0.5, PISO, TETO, 1, GRAFITE, w, PAREDE)
	local jardim = vao(70, 77, PISO, 9.4)
	local leste = { vao(36, 47, PISO + 0.6, 12.6), vao(53, 66, PISO + 0.6, 12.6), vao(81, 92, PISO + 0.6, 12.6) }
	local e = table.clone(leste)
	table.insert(e, jardim)
	o:parede("z", X1, Z0 + 0.5, Z1 - 0.5, PISO, TETO, 1, PAREDE, e, GRAFITE)
	for _, v in oeste do
		vidraca(o, "z", X0, v, 3.4)
	end
	for _, v in leste do
		vidraca(o, "z", X1, v, 4.2)
	end
	M.portaDeVidro(o, "z", X0, rua)
	M.portaDeVidro(o, "z", X1, jardim, true)
	o:parede("x", Z1, X0 - 0.5, X1 + 0.5, PISO, TETO, 1, PAREDE, nil, GRAFITE)
	-- degraus das duas saídas de fora
	for _, r in { { X0 - 5.5, X0 - 0.5, 36.5, 46.5, 1 }, { X1 + 0.5, X1 + 5.5, 68.5, 78.5, -1 } } do
		local meio = (r[1] + r[2]) / 2
		Pecas.cunha(
			o.pai,
			"Rampa",
			Vector3.new(r[4] - r[3], 1, r[2] - r[1]),
			o.cf * CFrame.new(meio, 0.5, (r[3] + r[4]) / 2) * CFrame.Angles(0, r[5] * math.pi / 2, 0),
			World.cinzaClaro,
			Style.Material.sidewalk,
			true
		)
	end

	-- telhado verde com beiral branco
	o:caixa("Telhado", X0 - 2, X1 + 2, TETO, TETO + 1, Z0 - 2, Z1 + 2, BRANCO)
	o:caixa("Beiral", X0 - 2, X1 + 2, TETO + 1, TETO + 1.8, Z0 - 2, Z0 - 1.4, BRANCO)
	o:caixa("Beiral", X0 - 2, X1 + 2, TETO + 1, TETO + 1.8, Z1 + 1.4, Z1 + 2, BRANCO)
	for _, x in { X0 - 2, X1 + 1.4 } do
		o:caixa("Beiral", x, x + 0.6, TETO + 1, TETO + 1.8, Z0 - 1.4, Z1 + 1.4, BRANCO)
	end
	o:enfeite("Gramado", X0 - 1.4, X1 + 1.4, TETO + 1, TETO + 1.5, Z0 - 1.4, Z1 + 1.4, World.folha, GRAMA)
	for i = 0, 13 do
		local x, z = X0 + 5 + (i * 17) % 44, Z0 + 5 + (i * 23) % 64
		local h = 2.6 + i % 3 * 0.6
		o:enfeite("Folhagem", x - 1.6, x + 1.6, TETO + 1.4, TETO + h, z - 1.6, z + 1.6, M.VERDES[i % 3 + 1], GRAMA)
	end
	M.jardimVertical(em(o, X0 - 0.5, 0, 98.6, 90), 11, PISO, TETO - 1)
	-- letreiros nas duas entradas
	em(o, X0 - 0.5, 13, 41.5, 90):letreiro("CENTRO DE EVENTOS", 0, 0, 0, 12, 1.8, GRAFITE, World.quartzo)
	em(o, X1 + 0.5, 13, 73.5, -90):letreiro("CENTRO DE EVENTOS", 0, 0, 0, 12, 1.8, GRAFITE, World.quartzo)
end

local function foyer(o: Kit.Obra)
	local y = PISO
	P.piso(o, X0 + 0.5, X1 - 0.5, Z0 + 0.5, MEIO, y, World.quartzo, MARMORE)
	local dupla = vao(-84, -76, y, 9.4)
	o:parede("x", MEIO, X0 + 0.5, X1 - 0.5, y, TETO, 0.8, PAREDE, { dupla })
	M.porta(o, "x", MEIO, dupla)
	em(o, -80, y + 11.6, MEIO - 0.4):letreiro("SALÃO VOXEL", 0, 0, 0, 12, 1.8, GRAFITE, World.quartzo)
	Moveis.sofa(em(o, -95, y, 46.4), 8, M.CLARO)
	Moveis.mesaDeCentro(em(o, -95, y, 42.6), 4.6, 2.4)
	Moveis.sofa(em(o, -65, y, 46.4), 8, M.CLARO)
	Moveis.mesaDeCentro(em(o, -65, y, 42.6), 4.6, 2.4)
	for _, x in { -88.4, -71.6 } do
		M.jardineira(em(o, x, y, 37.6), 4, 9, 5)
	end
	for _, x in { -95, -80, -65 } do
		o:luminaria(x, TETO, 41, 7, 0.6, 21, 0.2)
	end
end

local function salao(o: Kit.Obra)
	local y = PISO
	P.piso(o, X0 + 0.5, X1 - 0.5, MEIO + 0.4, Z1 - 0.5, y, M.MADEIRA, TABUA)
	-- tapete do corredor até o palco, ripas de madeira e luzes
	o:enfeite("Tapete", -82, -78, y + 0.06, y + 0.12, 50.4, 82, DESTAQUE, TECIDO)
	for i = 0, 2 do
		for _, x in { -99, -89.4, -70.6, -61 } do
			M.mesaPosta(em(o, x, y, 57 + i * 10.6, 45), M.CLARO)
		end
	end
	-- pista de dança e palco
	for i = 0, 5 do
		for k = 0, 1 do
			local x, z = -92 + i * 4, 85 + k * 4
			local cor = if (i + k) % 2 == 0 then World.quartzo else GRAFITE
			o:enfeite("Pista", x, x + 4, y + 0.06, y + 0.12, z, z + 4, cor, MARMORE)
		end
	end
	o:caixa("Palco", -96, -64, y, y + 2, 96.4, Z1 - 0.5, GRAFITE)
	o:enfeite("Piso", -96, -64, y + 2, y + 2.08, 96.4, Z1 - 0.5, M.MADEIRA, TABUA)
	o:enfeite("FitaDeLuz", -96, -64, y + 1.6, y + 1.8, 96.3, 96.4, World.betula, LUZ)
	for _, x in { -99, -61 } do
		o:lance(x - 2.4, x + 2.4, 98.6, 101.6, y, y + 2, y, GRAFITE)
		o:caixa("Palco", x - 3, x + 3, y, y + 2, 101.6, Z1 - 0.5, GRAFITE)
	end
	local telao =
		o:enfeite("Telao", -89, -71, y + 4.4, y + 13.4, Z1 - 0.8, Z1 - 0.5, World.vidroEscuro, Style.Material.glass)
	telao.Reflectance = 0.1
	o:enfeite("Moldura", -89.4, -70.6, y + 4, y + 13.8, Z1 - 0.7, Z1 - 0.5, World.preto)
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local x = -80 + s * (10.6 + i * 1.3)
			o:enfeite("Cortina", x - 0.6, x + 0.6, y + 2, TETO, Z1 - 1.4 - i % 2 * 0.3, Z1 - 0.8, DESTAQUE, TECIDO)
		end
		-- caixas de som
		o:caixa("CaixaDeSom", -80 + s * 14.6 - 1.2, -80 + s * 14.6 + 1.2, y + 2, y + 7, 98, 100.4, World.preto)
	end
	local pulpito = em(o, -80, y + 2, 99)
	pulpito:caixa("Pulpito", -1.4, 1.4, 0, 3.6, -0.7, 0.7, M.MADEIRA, Enum.Material.Wood)
	pulpito:enfeite("Microfone", -0.06, 0.06, 3.6, 4.8, -0.1, 0.02, METAL)
	pulpito:ponto("evento", 0, 3, 2.6, 0)
	o:ponto("pista_de_danca", -80, y + 3, 89, 180)
	for i = 0, 8 do
		local z = MEIO + 4 + i * 5.6
		o:enfeite("Ripa", X0 + 0.5, X1 - 0.5, TETO - 0.8, TETO, z - 0.3, z + 0.3, M.MADEIRA, Enum.Material.Wood)
	end
	for _, z in { 57, 68, 79, 90 } do
		for _, x in { -95, -80, -65 } do
			o:luminaria(x, TETO - 0.8, z, 5, 0.6, 22, 0.16)
		end
	end
end

function Eventos.construir(o: Kit.Obra)
	passagem(o)
	casca(o)
	foyer(o)
	salao(o)
end

return Eventos
