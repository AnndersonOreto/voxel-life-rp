--!strict
-- As duas empresas do centro (VOX-29/VOX-31): a Lavanderia e a Gráfica, num prédio de tijolo de
-- dois andares, todo entrável. Térreo com o salão das máquinas (vitrine e balcão) e o estoque,
-- com porta de carga nos fundos; escritório do dono em cima. Lote de 45 x 45. As outras
-- empresas ficam em Empresas.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EmpresaCasco)
local Fachada = require(script.Parent.Fachada)
local J = require(script.Parent.JornalMoveis)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local em = P.em

local Empresa = {}

Empresa.LARGURA = 45
Empresa.FUNDO = 45

local PISO = 0.3
local TETO = PISO + 12
local PISO2 = TETO + 1
local TETO2 = PISO2 + 11
local FURO = { -8, 14, 15.5, 21.5 } -- escada, no canto dos fundos

-- `montar` recebe a obra com a origem no piso do térreo, no meio do lote.
export type Estilo = {
	nome: string,
	parede: Color3,
	detalhe: Color3,
	base: Color3,
	toldo: Color3,
	montar: (Kit.Obra) -> (),
}

-- Lavadoras de um lado, secadoras do outro; dobra no meio e araras com a roupa pronta.
local function lavanderia(o: Kit.Obra)
	for i = 0, 4 do
		Q.lavadora(em(o, -19.8, 0, -17 + i * 4.1, -90), false)
	end
	for i = 0, 2 do
		Q.lavadora(em(o, 19.8, 0, -17 + i * 4.1, 90), true)
	end
	Q.mesaDeCorte(em(o, -9.6, 0, -9, 90), 11, 4.6, World.quartzo)
	for i, cor in { World.azul, World.quartzo, World.vermelho, World.arenito } do
		for k = 0, 1 + i % 2 do
			o:enfeite("Toalhas", -11, -8.6, 3.16 + k * 0.4, 3.5 + k * 0.4, -14.6 + i * 2.2, -13 + i * 2.2, cor)
		end
	end
	Q.arara(em(o, 9, 0, -14), 8, 1)
	Q.arara(em(o, 9, 0, -8.6), 8, 4)
	Q.carrinhoDeRoupa(em(o, -14.4, 0, 3.6, 80), World.azul)
	Q.carrinhoDeRoupa(em(o, -9, 0, 5, 95), World.verde)
	-- estoque: sabão em tambores, sacos e estantes de roupa de cama
	J.prateleira(em(o, 20.2, 0, 15, 90), 11)
	Q.carga(em(o, 6, 0, 10.95), "tambor", 2.6, 0)
	Q.carga(em(o, 11, 0, 10.95), "saco", 2.4, 1)
	Q.carga(em(o, 1, 0, 10.95), "filme", 2.6, 1)
end

-- Impressora grande, guilhotina, papel empilhado e provas na parede.
local function grafica(o: Kit.Obra)
	Q.offset(em(o, -17.4, 0, -8, -90))
	Q.maquina(em(o, 8.6, 0, -14.6, 180), 7, 4.4, 4, World.vermelho)
	Q.mesaDeCorte(em(o, -8.4, 0, -10, 90), 10, 4.6, World.verde)
	for i, cor in { World.amarelo, World.ciano, World.magenta } do
		o:enfeite("Prova", -9.8, -7.2, 3.16, 3.2 + i * 0.04, -15 + i * 2.6, -13 + i * 2.6, cor)
	end
	Q.cartazes(em(o, 9, 0, 8), 5)
	J.pilha(em(o, 19, 0, -12), 3)
	J.pilha(em(o, 19, 0, -8), 2)
	J.carrinho(em(o, -10.6, 0, 3.4, 80))
	-- estoque: bobinas, papel e tinta
	J.prateleira(em(o, 20.2, 0, 15, 90), 11)
	J.bobina(em(o, 5, 0, 10.95, 90))
	J.pilha(em(o, 10.4, 0, 10.6), 4)
	Q.carga(em(o, 0.4, 0, 10.95), "tambor", 2.6, 0)
end

Empresa.LAVANDERIA = {
	nome = "LAVANDERIA",
	parede = World.tijolo,
	detalhe = World.quartzo,
	base = World.cinza,
	toldo = World.azul,
	montar = lavanderia,
} :: Estilo

Empresa.GRAFICA = {
	nome = "GRÁFICA",
	parede = World.arenito,
	detalhe = World.quartzo,
	base = World.cinza,
	toldo = World.vermelho,
	montar = grafica,
} :: Estilo

function Empresa.construir(modelo: Model, cf: CFrame, CORES: Estilo)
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
	local nome = frente:letreiro(CORES.nome, 0, PISO + 11.6, 0, 22, 2.2, CORES.toldo, World.branco)
	nome.Name = "LetreiroDaEmpresa"
	E.vendeSe(em(o, 12.6, 0, -m - 2))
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
	CORES.montar(em(dentro, 0, PISO, 0))
	E.areaDeEntrega(em(dentro, 0, PISO - E.PISO + 0.02, 0), -17, 15.6, 7, 8)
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
	Moveis.tapete(em(dentro, -12, PISO2 + 0.05, -6), 13, 10, CORES.toldo)
	Moveis.arquivo(em(dentro, -19.8, PISO2, 6.6, -90), 3)
	Moveis.planta(em(dentro, -19.6, PISO2, -19.4), 6)
	Moveis.planta(em(dentro, 19.6, PISO2, -19.4), 6)
	Moveis.mesaDeReuniao(em(dentro, 10, PISO2, -8), 10, 4.4, World.abeto, CORES.toldo)
	for _, x in { -11, 11 } do
		dentro:luminaria(x, TETO, -8, 5, 3, 28, 0.4)
		dentro:luminaria(x, TETO2, -8, 5, 3, 28, 0.4)
	end
	dentro:luminaria(-14, TETO, 14.5, 5, 3, 24, 0.4)
	dentro:luminaria(4, TETO2, 12, 5, 3, 26, 0.4)
	dentro:ponto("empresa", 0, PISO + 3, -m - 5, 180)
	dentro:ponto("balcao", 10, PISO + 3, -1.6, 180)
	dentro:ponto("estoque", 5.4, PISO + 3, 14.2, 0)
	dentro:ponto("estoque", 16.6, PISO + 3, 13, -90)
	dentro:ponto("escritorio", -12, PISO2 + 3, -3, 0)
end

return Empresa
