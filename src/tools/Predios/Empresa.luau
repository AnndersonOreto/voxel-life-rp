--!strict
-- Empresa à venda (VOX-29/VOX-31): prédio de tijolo de dois andares, todo entrável e quase
-- vazio, para o dono montar. Térreo com loja (vitrine e balcão) e estoque com porta de carga
-- nos fundos; escritório em cima. Lote de 45 x 45.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fachada = require(script.Parent.Fachada)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Empresa = {}

Empresa.LARGURA = 45
Empresa.FUNDO = 45

local PISO = 0.3
local TETO = PISO + 12
local PISO2 = TETO + 1
local TETO2 = PISO2 + 11
local FURO = { -8, 14, 15.5, 21.5 } -- escada, no canto dos fundos

-- Cores de cada empresa: as duas do centro não são iguais.
export type Estilo = { parede: Color3, detalhe: Color3, base: Color3, toldo: Color3 }

local PADRAO: Estilo = { parede = World.tijolo, detalhe = World.quartzo, base = World.cinza, toldo = World.azul }

Empresa.CLARA = {
	parede = World.arenito,
	detalhe = World.quartzo,
	base = World.cinza,
	toldo = World.vermelho,
} :: Estilo

function Empresa.construir(modelo: Model, cf: CFrame, estilo: Estilo?)
	local CORES = estilo or PADRAO
	local o = Kit.nova(modelo, cf)
	local fora = o:grupo("Fachada")
	local dentro = o:grupo("Interior")
	local m = 22.5
	fora:caixa("Base", -m, m, -2, PISO, -m, m, CORES.base)

	-- frente: porta dupla no meio, duas vitrines, quatro janelas em cima
	local porta = { -3.5, 3.5, PISO, PISO + 8.6 }
	local vaos = { porta }
	for _, v in { { -19.5, -5.5 }, { 5.5, 19.5 } } do
		local vao = { v[1], v[2], PISO + 1.8, PISO + 8.6 }
		table.insert(vaos, vao)
		fora:vidro(vao[1], vao[2], vao[3], vao[4], -m + 0.4, -m + 0.6)
		for i = 0, 3 do
			local x = v[1] + (v[2] - v[1]) * i / 3
			fora:enfeite("Caixilho", x - 0.2, x + 0.2, vao[3], vao[4], -m + 0.2, -m + 0.8, CORES.detalhe)
		end
	end
	local function janelas(eixo: string, pos: number, meios: { number }, y: number, lista: { Kit.Vao })
		for _, a in meios do
			local v = { a - 2.8, a + 2.8, y + 2.6, y + 8.6 }
			table.insert(lista, v)
			fora:janela(eixo, pos, v, CORES.detalhe, CORES.detalhe)
		end
	end
	janelas("x", -m + 0.5, { -16, -5.5, 5.5, 16 }, PISO2, vaos)
	fora:parede("x", -m + 0.5, -m, m, PISO, TETO2, 1, CORES.parede, vaos, World.quartzo)
	fora:portaNoVao("x", -m + 0.5, porta, CORES.toldo, CORES.detalhe, true)
	-- lados e fundos
	for _, s in { -1, 1 } do
		local lista: { Kit.Vao } = {}
		janelas("z", s * (m - 0.5), { -13, 0 }, PISO, lista)
		janelas("z", s * (m - 0.5), { -13, 0, 13 }, PISO2, lista)
		local a, b = CORES.parede, World.quartzo
		if s > 0 then
			a, b = b, a
		end
		fora:parede("z", s * (m - 0.5), -m + 1, m - 1, PISO, TETO2, 1, a, lista, b)
	end
	local carga = { -21, -14, PISO, PISO + 9 }
	local atras = { carga }
	janelas("x", m - 0.5, { -16, 18 }, PISO2, atras)
	fora:parede("x", m - 0.5, -m, m, PISO, TETO2, 1, World.quartzo, atras, CORES.parede)
	fora:portaNoVao("x", m - 0.5, carga, World.cinza, CORES.detalhe, false, true)

	-- toldo, placa de venda, frisos e telhado da cidade
	local frente = fora:em(CFrame.new(0, 0, -m))
	frente:toldo(-20, 20, PISO + 10.4, 4, CORES.toldo, World.quartzo)
	frente:letreiro("EMPRESA À VENDA", 0, PISO + 11.6, 0, 22, 2.2, CORES.toldo, World.branco)
	frente:enfeite("Friso", -m, m, PISO2 - 0.2, PISO2 + 0.6, -0.4, 0.2, CORES.detalhe)
	Fachada.cornija(frente, m * 2, TETO2 + 2.4, CORES, true)
	fora:caixa("Telhado", -m + 1, m - 1, TETO2, TETO2 + 1, -m + 1, m - 1, World.cinza)
	Fachada.teto(
		fora,
		m * 2,
		m * 2,
		TETO2,
		{ parede = CORES.parede, detalhe = CORES.detalhe, base = CORES.base },
		Random.new(7)
	)

	-- térreo: loja na frente, estoque atrás
	local passagem = { -5, -1, PISO, PISO + 8.5 }
	dentro:enfeite("Piso", -m + 1, m - 1, PISO, PISO + 0.05, -m + 1, 8, World.carvalho, Enum.Material.WoodPlanks)
	dentro:enfeite("Piso", -m + 1, m - 1, PISO, PISO + 0.05, 9, m - 1, World.cinzaClaro, Style.Material.sidewalk)
	dentro:parede("x", 8.5, -m + 1, m - 1, PISO, TETO, 1, World.quartzo, { passagem })
	dentro:portaNoVao("x", 8.5, passagem, World.abeto, World.quartzo)
	dentro:caixa("Balcao", 5, 16, PISO, PISO + 3.4, 1, 3, World.abeto)
	dentro:caixa("Tampo", 4.6, 16.4, PISO + 3.4, PISO + 3.8, 0.6, 3.4, World.quartzo)
	dentro:enfeite("Registradora", 12, 14, PISO + 3.8, PISO + 5.2, 1.4, 2.8, World.cinza)
	for _, s in { -1, 1 } do
		Moveis.planta(dentro:em(CFrame.new(s * 19.4, PISO, -19)), 6)
	end
	for i = 0, 1 do
		local x = -16 + i * 5
		dentro:caixa("Caixote", x - 1.6, x + 1.6, PISO, PISO + 3, 10, 13, World.carvalho)
	end
	-- escada encostada nos fundos: sobe em x, de -8 até 14
	local e = dentro:em(CFrame.Angles(0, math.pi / 2, 0))
	e:lance(-FURO[4], -FURO[3], FURO[1], FURO[2], PISO, PISO2, PISO, World.abeto)
	dentro:laje("Laje", -m + 1, m - 1, -m + 1, m - 1, TETO, PISO2, World.quartzo, { FURO })
	-- escritório
	dentro:laje(
		"Piso",
		-m + 1,
		m - 1,
		-m + 1,
		m - 1,
		PISO2,
		PISO2 + 0.05,
		World.carvalho,
		{ FURO },
		Enum.Material.WoodPlanks
	)
	dentro:guarda("x", FURO[3] - 0.2, FURO[1] - 0.2, FURO[2], PISO2, World.preto)
	dentro:guarda("z", FURO[1] - 0.2, FURO[3] - 0.2, FURO[4], PISO2, World.preto)
	Moveis.escrivaninha(dentro:em(CFrame.new(-12, PISO2, -6)), 9, World.abeto)
	Moveis.cadeira(dentro:em(CFrame.new(-12, PISO2, -3.2)), World.preto)
	for _, x in { -11, 11 } do
		dentro:luminaria(x, TETO, -8, 5, 3, 28, 0.4)
		dentro:luminaria(x, TETO2, -8, 5, 3, 28, 0.4)
	end
	dentro:luminaria(-14, TETO, 14.5, 5, 3, 24, 0.4)
	dentro:luminaria(4, TETO2, 12, 5, 3, 26, 0.4)
	dentro:ponto("empresa", 0, PISO + 3, -m - 5, 180)
	dentro:ponto("balcao", 10, PISO + 3, -1.6, 180)
	dentro:ponto("estoque", -14, PISO + 3, 16, 0)
end

return Empresa
