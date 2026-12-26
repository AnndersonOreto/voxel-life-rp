--!strict
-- A prisão da Delegacia (VOX-29).
--
--   Entrada  no térreo do prédio, em camadas: portão 1, eclusa, portão 2, eclusa, portão 3,
--            porta de aço, última eclusa e portão 5. Só abre um de cada vez (futuro).
--   Pavilhão anexo atrás do prédio, com 12 celas em dois níveis, galeria, área comum,
--            refeitório, banho, oficina, biblioteca e a entrada do choque (pátio policial).
--   Pátio    banho de sol murado, com arame e duas torres de vigia.
--   Federal  no subsolo: 7 solitárias, dois portões e gaiolas para o exercício.
--
-- Coordenadas da obra da Delegacia (ver Delegacia.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local AZUL = D.AZUL
local PAREDE = World.quartzo
local PEDRA = World.cinza:Lerp(World.cinzaClaro, 0.45)
local CONCRETO = World.cinzaClaro
local ESCURO = World.cinzaClaro:Lerp(World.cinza, 0.35)
local ACO = World.cinza:Lerp(World.cinzaClaro, 0.25)

local em, placa, vao, porta, piso = P.em, D.placa, D.vao, D.porta, D.piso

local Prisao = {}

-- Do prédio: parede do corredor, parede das salas, parede de trás e piso do térreo.
local NORTE, SUL, ZT = 4, 14.8, 30
local OESTE = -4.9
local PISO, SUB = 1, -14
-- Portões da entrada, de fora para dentro (x).
local PORTOES = { -6.4, -20, -34 }
-- Porta de aço entre o prédio e o pavilhão, e a sala de controle, que avança no pavilhão.
Prisao.PASSAGEM = { -45.3, -40.3, PISO, PISO + 8.4 }
Prisao.AQUARIO = { -36, -27, PISO, PISO + 8.4 }

-- Pavilhão: x de -46 a 18, z de 30,5 a 70; piso de cima, teto e platibanda.
local X0, X1, Z1 = -46, 18, 70
local FRENTE, GALERIA, CELA = 39, 54.5, 59
local P2, TETO = 10.4, 19.6
local L = 9 -- largura da cela
local CELAS = { -41, -32, -23, -5, 4, 13 } -- meio de cada cela
local SAIDA = { -18.5, -9.5 } -- passagem para o pátio, entre as celas

local function luz(o: Kit.Obra, x: number, y: number, z: number, brilho: number, alcance: number?)
	o:luminaria(x, y, z, 5, 1, alcance or 18, brilho, true)
end

-- Portão de barras no corredor (paredes em `a0` e `a1`), com a parede em cima.
local function portao(o: Kit.Obra, x: number, y: number, numero: string, fundo: Color3, ordem: number?)
	local g = if ordem then o:comPortas({ Grupo = "prisao", Numero = ordem, Acesso = "policia" }) else o
	D.grade(g, "z", x, NORTE + 0.3, 14.5, y, y + 10, { 7, 11 })
	o:caixa("Verga", x - 0.3, x + 0.3, y + 10, y + 13, NORTE + 0.3, 14.5, PAREDE)
	em(o, x + 0.4, y + 11.5, 9.4, -90):letreiro(numero, 0, 0, 0, 7, 1.6, fundo, World.branco)
	o:enfeite("Limite", x + 0.5, x + 0.9, y + 0.06, y + 0.1, NORTE + 0.3, 14.5, World.amarelo)
end

---------------------------------------------------------------------------------------------
-- Entrada em camadas (térreo do prédio)

function Prisao.entrada(o: Kit.Obra)
	local y, t = PISO, 14
	piso(o, -45.4, PORTOES[1], NORTE + 0.3, SUL, y, CONCRETO)
	for i, x in PORTOES do
		portao(o, x, y, `PORTÃO {i}`, AZUL, i)
	end
	for _, x in { -13, -27, -40 } do
		luz(o, x, y + 13, 9.4, 0.2)
	end
	-- parede das salas
	local revista, controle = vao(-16, -11.6, y), vao(-26, -21.6, y)
	local janela = { -38.6, -34.8, y + 3.4, y + 8 }
	o:parede("x", SUL, -40.2, OESTE - 0.3, y, t, 0.6, PAREDE, { revista, controle, janela })
	o:vidro(janela[1], janela[2], janela[3], janela[4], SUL - 0.1, SUL + 0.1)
	porta(o, "x", SUL, revista)
	porta(o, "x", SUL, controle)
	placa(o, "Revista", -13.8, y + 9.9, SUL - 0.4, 0, 6)
	placa(o, "Controle", -23.8, y + 9.9, SUL - 0.4, 0, 6)
	o:parede("z", -20, SUL + 0.3, ZT - 0.5, y, t, 0.6, PAREDE)
	o:parede("z", -39.9, SUL + 0.3, ZT - 0.5, y, t, 0.6, PAREDE)
	-- corredor até a porta de aço
	piso(o, -45.4, -40.2, SUL, ZT - 0.5, y, CONCRETO)
	luz(o, -42.8, y + 13, 22, 0.18)
	placa(o, "Portão 4", -42.8, y + 9.9, ZT - 0.6, 0, 5)

	-- revista: detector, mesa, uniformes e pertences
	local r = o:grupo("Revista")
	piso(r, -19.7, -5.2, SUL + 0.3, ZT - 0.6, y, World.branco)
	local d = em(r, -13.8, y, 21.4)
	for _, x in { -2.2, 2.2 } do
		d:caixa("Detector", x - 0.35, x + 0.35, 0, 7.8, -1, 1, World.cinza)
		d:enfeite("LuzDoDetector", x - 0.4, x + 0.4, 5.6, 6, -1.05, -0.9, World.lima, LUZ)
	end
	d:caixa("Detector", -2.55, 2.55, 7.8, 8.8, -1, 1, World.cinza)
	local e = em(r, -13.8, y, ZT - 1.5)
	e:caixa("Estante", -5, 5, 0, 0.3, -1, 1, World.cinza)
	for h = 1, 3 do
		e:enfeite("Estante", -5, 5, h * 2.3, h * 2.3 + 0.2, -1, 1, World.cinza)
	end
	for _, x in { -5, 5 } do
		e:enfeite("Estante", x - 0.15, x + 0.15, 0, 7.4, -1, 1, World.cinza)
	end
	for h = 0, 2 do
		for i = 0, 3 do
			local x = -3.7 + i * 2.5
			local cor = if h == 1 then World.laranja else World.betula
			e:enfeite("Pertences", x - 0.95, x + 0.95, 0.3 + h * 2.3, 1.7 + h * 2.3, -0.8, 0.8, cor)
		end
	end
	D.mesaDeAco(em(r, -7.2, y, 21, 90), 5, 2.4)
	r:ponto("revista", -17.4, y + 3, 24, -90)
	luz(r, -13, y + 13, 21, 0.2)

	-- controle: monitores e chaves; o vidro da frente fica dentro do pavilhão
	local c = o:grupo("Controle")
	piso(c, -39.6, -20.3, SUL + 0.3, ZT + 0.5, y, World.cinza)
	D.telao(em(c, -39.6, y, 22.4, -90), 6)
	D.console(em(c, -35, y, 22.4, -90))
	Moveis.cadeira(em(c, -31.8, y, 22.4, -90), World.preto)
	local k = em(c, -20.3, y, 24.6, 90)
	k:caixa("Chaves", -2, 2, 3.4, 6.8, -0.4, 0, ACO)
	for i = 0, 11 do
		local x, h = -1.5 + i % 6 * 0.6, 4 + math.floor(i / 6) * 1.4
		k:enfeite("Chave", x - 0.1, x + 0.1, h, h + 0.8, -0.5, -0.4, World.latao)
	end
	c:ponto("carcereiro", -24.6, y + 3, 24.6, -90)
	luz(c, -30, y + 13, 22, 0.16)
end

---------------------------------------------------------------------------------------------
-- Pavilhão

local function janelaDeCela(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	f:vidro(-m, m, v[3], v[4], -0.1, 0.1).Color = World.azulClaro
	D.barrasDeJanela(o, eixo, pos + (if pos > 0 then 0.45 else -0.45), v)
end

local function cascaDoPavilhao(o: Kit.Obra)
	o:caixa("Fundacao", X0 - 0.5, X1 + 0.5, -2, PISO, ZT + 0.5, Z1 + 0.5, CONCRETO)
	local vista: { Kit.Vao } = {}
	for _, x in CELAS do
		table.insert(vista, { x - 1.8, x + 1.8, PISO + 6.2, PISO + 8 })
		table.insert(vista, { x - 1.8, x + 1.8, P2 + 6.2, P2 + 8 })
	end
	table.insert(vista, { -17, -11, P2 + 2.8, P2 + 8 })
	local paraPatio = vao(-16.4, -11.6, PISO)
	local vaosDoFundo = table.clone(vista)
	table.insert(vaosDoFundo, paraPatio)
	o:parede("x", Z1, X0 - 0.5, X1 + 0.5, PISO, TETO, 1, PAREDE, vaosDoFundo, PEDRA)
	for _, v in vista do
		janelaDeCela(o, "x", Z1, v)
	end
	porta(o:comPortas({}), "x", Z1, paraPatio)
	local oeste: { Kit.Vao } = { { 41, 53, 12.4, 17 } }
	o:parede("z", X0, ZT + 0.5, Z1 - 0.5, PISO, TETO, 1, PEDRA, oeste, PAREDE)
	janelaDeCela(o, "z", X0, oeste[1])
	local leste: { Kit.Vao } = { { 41, 50, 12.4, 17 } }
	local choque = vao(33, 37.4, PISO)
	o:parede("z", X1, ZT + 0.5, Z1 - 0.5, PISO, TETO, 1, PAREDE, { leste[1], choque }, PEDRA)
	janelaDeCela(o, "z", X1, leste[1])
	porta(o, "z", X1, choque)
	-- parede do prédio, vista de dentro
	o:parede("x", ZT + 0.7, X0 + 0.5, X1 - 0.5, PISO, P2 - 0.8, 0.4, PAREDE, { Prisao.PASSAGEM, Prisao.AQUARIO })
	o:caixa("Parede", X0 + 0.5, X1 - 0.5, P2, TETO, ZT + 1.2, ZT + 1.6, PAREDE)
	-- piso de cima, com o vazio da área comum, e o telhado com claraboia
	o:laje("Laje", X0 + 0.5, X1 - 0.5, ZT + 0.5, Z1 - 0.5, P2 - 0.8, P2, CONCRETO, { { -41, 12, 43.5, GALERIA } })
	local furo = { -36, 8, 44, 53 }
	o:laje("Telhado", X0 - 0.5, X1 + 0.5, ZT + 0.5, Z1 + 0.5, TETO, TETO + 0.8, World.branco, { furo })
	o:vidro(furo[1], furo[2], TETO + 0.3, TETO + 0.6, furo[3], furo[4]).Color = World.azulClaro
	for i = 0, 11 do
		local x = furo[1] + i * 4
		o:enfeite("BarraDaClaraboia", x - 0.12, x + 0.12, TETO + 0.6, TETO + 0.9, furo[3], furo[4], ACO)
	end
	-- platibanda azul
	o:caixa("Platibanda", X0 - 0.8, X1 + 0.8, TETO - 0.6, TETO + 1.6, Z1 + 0.5, Z1 + 0.9, AZUL)
	for _, x in { X0 - 0.9, X1 + 0.5 } do
		o:caixa("Platibanda", x, x + 0.4, TETO - 0.6, TETO + 1.6, ZT + 1.2, Z1 + 0.5, AZUL)
	end
	-- pilastras entre as celas
	for _, x in { -45.8, -36.5, -27.5, -18.5, -9.5, -0.5, 8.5, 17.8 } do
		o:enfeite("Pilastra", x - 0.5, x + 0.5, 0, TETO - 0.6, Z1 + 0.5, Z1 + 1.1, World.branco)
	end
end

-- Faixa da frente (z de 31 a 39): última eclusa, controle, cozinha, banho e entrada do choque.
local function frenteDoPavilhao(o: Kit.Obra)
	local y, t = PISO, P2 - 0.8
	local a, b, c, d = -36.6, -26.4, -8, 8
	piso(o, X0 + 0.6, X1 - 0.5, ZT + 0.5, FRENTE, y, CONCRETO)
	for _, x in { a, c, d } do
		o:parede("z", x, ZT + 0.9, FRENTE, y, t, 0.6, PAREDE)
	end
	local copa = vao(31.6, 35.8, y)
	o:parede("z", b, ZT + 0.9, FRENTE, y, t, 0.6, PAREDE, { copa })
	porta(o, "z", b, copa)
	-- portões de barras da última eclusa e da entrada do choque
	local ultima = o:comPortas({ Grupo = "prisao", Numero = 5, Acesso = "policia" })
	D.grade(ultima, "x", FRENTE, X0 + 0.5, a - 0.3, y, t, { -43.4, -39 })
	em(o, -41.2, t - 0.6, FRENTE - 0.4):letreiro("PORTÃO 5", 0, 0, 0, 6, 1, AZUL, World.branco)
	D.grade(o, "x", FRENTE, d + 0.3, X1 - 0.5, y, t, { 10.6, 15 })
	em(o, 12.8, t - 0.6, FRENTE + 0.4, 180):letreiro("SÓ POLÍCIA", 0, 0, 0, 6, 1, World.vermelho, World.branco)
	luz(o, -41, t, 35, 0.14, 12)
	luz(o, 13, t, 35, 0.14, 12)
	o:ponto("embarque_de_preso", 13, y + 3, 35.2, -90)

	-- vidro da sala de controle
	o:parede("x", FRENTE, a + 0.3, b - 0.3, y, t, 0.6, PAREDE, { { a + 0.8, b - 0.8, y + 2.6, t - 0.6 } })
	local v = o:vidro(a + 0.8, b - 0.8, y + 2.6, t - 0.6, FRENTE - 0.15, FRENTE + 0.15)
	v.Color = World.azulClaro
	D.console(em(o, -31.5, y, 36.6, 180))
	Moveis.cadeira(em(o, -31.5, y, 33.6, 180), World.preto)
	o:ponto("controle_da_prisao", -34.6, y + 3, 33, 180)
	luz(o, -31.5, t, 34, 0.12, 12)

	-- cozinha com a janela de servir
	local janela = { -24, -11, y + 3.2, y + 6.8 }
	o:parede("x", FRENTE, b + 0.3, c - 0.3, y, t, 0.6, PAREDE, { janela })
	o:caixa("Balcao", janela[1] - 0.3, janela[2] + 0.3, y + 3, y + 3.3, FRENTE - 1.6, FRENTE + 1.2, World.cinza)
	for i = 0, 4 do
		local cor = ({ World.laranja, World.lima, World.branco, World.marrom, World.amarelo })[i + 1]
		o:enfeite("Cuba", -23.4 + i * 2.5, -21.6 + i * 2.5, y + 3.3, y + 3.45, FRENTE - 1.4, FRENTE - 0.4, cor)
	end
	o:caixa("Fogao", -23.8, -19.6, y, y + 3.2, ZT + 0.9, ZT + 2.7, World.cinza)
	for i = 0, 1 do
		o:coluna("Panela", -22.8 + i * 2.1, ZT + 1.8, y + 3.2, y + 4.4, 1.6, World.cinzaClaro, false)
	end
	o:caixa("Geladeira", -12.2, -8.6, y, y + 7.4, ZT + 0.9, ZT + 3.4, World.branco)
	o:caixa("Bancada", -19.6, -12.4, y, y + 3.2, ZT + 0.9, ZT + 2.8, World.cinzaClaro)
	luz(o, -17, t, 35, 0.16, 13)

	-- banho, sem porta, com meia parede entre os chuveiros
	piso(o, c + 0.3, d - 0.3, ZT + 0.9, FRENTE, y, World.azulClaro:Lerp(World.branco, 0.5))
	o:parede("x", FRENTE, c + 0.3, d - 0.3, y, t, 0.6, PAREDE, { { -3, 3, y, y + 8 } })
	for i = -2, 2 do
		local x = i * 3
		o:enfeite("Chuveiro", x - 0.1, x + 0.1, y + 7, y + 7.2, ZT + 0.9, ZT + 2.2, ACO)
		o:enfeite("Chuveiro", x - 0.4, x + 0.4, y + 6.8, y + 7, ZT + 1.8, ZT + 2.6, ACO)
		o:enfeite("Registro", x - 0.2, x + 0.2, y + 3.6, y + 4, ZT + 0.9, ZT + 1.1, World.vermelho)
		if i < 2 then
			o:caixa("Divisoria", x + 1.4, x + 1.6, y, y + 4.4, ZT + 0.9, ZT + 3.4, World.branco)
		end
	end
	-- grelha solta no canto: o começo de uma fuga
	o:enfeite("Grelha", 7.5, 7.7, y + 0.4, y + 3.4, 34.6, 37.6, World.preto)
	for i = 0, 5 do
		o:enfeite("Grelha", 7.35, 7.5, y + 0.5 + i * 0.5, y + 0.7 + i * 0.5, 34.6, 37.6, ACO)
	end
	o:ponto("fuga", 5, y + 3, 36.2, -90)
	o:ponto("banho", 0, y + 3, 35.8, 0)
	luz(o, 0, t, 35.4, 0.14, 13)
end

local function areaComum(o: Kit.Obra)
	local y = PISO
	piso(o, X0 + 0.6, X1 - 0.5, FRENTE, CELA, y, World.cinzaClaro:Lerp(World.branco, 0.25))
	o:enfeite("Limite", X0 + 0.6, X1 - 0.5, y + 0.06, y + 0.1, 56, 56.3, World.amarelo)
	D.refeitorio(em(o, -30, y, 47.4), 12)
	D.refeitorio(em(o, -15, y, 47.4), 12)
	o:ponto("refeitorio", -17.5, y + 3, 42, 0)
	-- telefones na parede e TV com bancos
	for i = 0, 1 do
		local x = 4.6 + i * 2.2
		o:enfeite("Telefone", x - 0.6, x + 0.6, y + 3.6, y + 5.6, FRENTE + 0.3, FRENTE + 0.6, World.cinza)
		o:enfeite("Telefone", x - 0.4, x - 0.1, y + 4, y + 5.4, FRENTE + 0.6, FRENTE + 0.8, World.preto)
	end
	o:ponto("telefone_do_preso", 5.7, y + 3, 42, 0)
	Moveis.tv(em(o, X1 - 0.5, y, 46, 90), 6, 6)
	D.bancoLongo(em(o, 9, y, 46, 90), 7)
	-- escada para a galeria, com corrimão
	local e = em(o, -2, 0, 52.75, 90)
	e:lance(-1.75, 1.75, 0, 14, y, P2, y, CONCRETO)
	for _, x in { -1.7, 1.7 } do
		e:barra("Corrimao", Vector3.new(x, y + 3.4, 0), Vector3.new(x, P2 + 3.4, 14), 0.2, 0.25, ACO)
		for i = 0, 4 do
			local z = i * 3.5
			local h = y + (P2 - y) * z / 14
			e:enfeite("Balaustre", x - 0.08, x + 0.08, h, h + 3.4, z - 0.08, z + 0.08, ACO)
		end
	end
	-- galeria: grades de proteção em volta do vazio
	D.grade(o, "x", 43.5, -41, 12, P2, P2 + 4)
	D.grade(o, "x", GALERIA, -41, 12, P2, P2 + 4)
	D.grade(o, "z", -41, 43.5, GALERIA, P2, P2 + 4)
	D.grade(o, "z", 12, 43.5, 51, P2, P2 + 4)
	for _, x in { -36, -16, 6 } do
		luz(o, x, TETO, 41, 0.22, 22)
		luz(o, x, TETO, 56.6, 0.22, 22)
	end
	for _, x in { -38, -23, -5, 13 } do
		luz(o, x, P2 - 0.8, 56.6, 0.14, 13)
	end
end

local function celasDoPavilhao(o: Kit.Obra)
	for i, x in CELAS do
		for nivel, y in { PISO, P2 } do
			local alto = if nivel == 1 then P2 - 0.8 - PISO else TETO - P2
			local numero = tostring(nivel * 100 + i)
			D.cela(em(o, x, y, CELA), L, Z1 - 0.5 - CELA, alto, "cela_comum", numero, World.laranja, false)
			o:luminaria(x, y + alto, 65, 2, 1, 11, 0.14, true)
		end
	end
	for _, x in { -36.5, -27.5, -18.5, -9.5, -0.5, 8.5 } do
		o:parede("z", x, CELA - 0.2, Z1 - 0.5, PISO, P2 - 0.8, 0.5, PAREDE)
		o:parede("z", x, CELA - 0.2, Z1 - 0.5, P2, TETO, 0.5, PAREDE)
	end
	-- passagem para o pátio: portão de barras e porta de aço
	D.grade(o:comPortas({}), "x", CELA, SAIDA[1] + 0.25, SAIDA[2] - 0.25, PISO, P2 - 0.8, { -16.2, -11.8 })
	em(o, -14, P2 - 1.4, CELA - 0.4):letreiro("PÁTIO", 0, 0, 0, 4, 1, AZUL, World.branco)
	luz(o, -14, P2 - 0.8, 64.6, 0.12, 12)
	-- em cima dela, um canto com banco e janela
	D.bancoLongo(em(o, -14, P2, 67.6), 6)
end

-- Salas de cima, sobre a faixa da frente: oficina e biblioteca.
local function salasDeCima(o: Kit.Obra)
	local y = P2
	local oficina, livros = vao(-33, -28.6, y), vao(-4, 0.4, y)
	o:parede("x", FRENTE, X0 + 0.5, X1 - 0.5, y, TETO, 0.6, PAREDE, {
		oficina,
		livros,
		{ -26, -16, y + 3.2, y + 7.6 },
		{ 4, 14, y + 3.2, y + 7.6 },
	})
	o:vidro(-26, -16, y + 3.2, y + 7.6, FRENTE - 0.1, FRENTE + 0.1)
	o:vidro(4, 14, y + 3.2, y + 7.6, FRENTE - 0.1, FRENTE + 0.1)
	porta(o:comPortas({}), "x", FRENTE, oficina, true)
	porta(o:comPortas({}), "x", FRENTE, livros, true)
	placa(o, "Oficina", -30.8, y + 8.9, FRENTE + 0.4, 180, 5)
	placa(o, "Biblioteca", -1.8, y + 8.9, FRENTE + 0.4, 180, 5)
	o:parede("z", -13, ZT + 1.6, FRENTE - 0.3, y, TETO, 0.6, PAREDE)
	-- oficina: dobrar e costurar roupa
	piso(o, X0 + 0.6, -13.3, ZT + 1.6, FRENTE - 0.3, y, World.cinza)
	for i, x in { -40, -21 } do
		local m = em(o, x, y, 33.6)
		D.mesaDeAco(m, 8, 2.6)
		for k = -1, 1 do
			local cor = if (k + i) % 2 == 0 then World.laranja else World.quartzo
			m:enfeite("Roupa", k * 2.5 - 0.9, k * 2.5 + 0.9, 3.1, 3.9 + k * 0.2, -0.8, 0.8, cor)
		end
	end
	o:ponto("trabalho_do_preso", -21, y + 3, 36.6, 0)
	luz(o, -38, TETO, 35, 0.14, 14)
	luz(o, -21, TETO, 35, 0.14, 14)
	-- biblioteca: estantes e mesas
	piso(o, -12.7, X1 - 0.5, ZT + 1.6, FRENTE - 0.3, y, World.abeto, Enum.Material.WoodPlanks)
	Moveis.estante(em(o, -8, y, ZT + 2.4), 8, 7, World.marrom)
	Moveis.estante(em(o, 5.2, y, ZT + 2.4), 5, 7, World.marrom)
	H.mesaRedonda(em(o, 12, y, 34.8), AZUL)
	o:ponto("biblioteca", 6, y + 3, 36.4, 0)
	luz(o, -6, TETO, 35, 0.14, 14)
	luz(o, 9, TETO, 35, 0.14, 14)
end

function Prisao.pavilhao(o: Kit.Obra)
	cascaDoPavilhao(o:grupo("Casca"))
	frenteDoPavilhao(o:grupo("Frente"))
	areaComum(o:grupo("AreaComum"))
	celasDoPavilhao(o:grupo("Celas"))
	salasDeCima(o:grupo("SalasDeCima"))
end

---------------------------------------------------------------------------------------------
-- Pátio do banho de sol: x de -38 a 18, z de 70,5 a 97

local ALTO = 13

local function muro(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Muro", x0, x1, -1, ALTO, z0, z1, World.quartzo)
	o:enfeite("Friso", x0 - 0.1, x1 + 0.1, ALTO - 1.6, ALTO - 1, z0 - 0.1, z1 + 0.1, AZUL)
	-- arame: três fios nas hastes
	local emX = x1 - x0 > z1 - z0
	local n = math.max(1, math.floor(math.max(x1 - x0, z1 - z0) / 6))
	local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
	for k = 1, 3 do
		local y = ALTO + k * 0.6
		if emX then
			o:enfeite("Arame", x0, x1, y, y + 0.08, mz - 0.04, mz + 0.04, World.cinza)
		else
			o:enfeite("Arame", mx - 0.04, mx + 0.04, y, y + 0.08, z0, z1, World.cinza)
		end
	end
	for i = 0, n do
		local x = if emX then x0 + 0.2 + (x1 - x0 - 0.4) * i / n else mx
		local z = if emX then mz else z0 + 0.2 + (z1 - z0 - 0.4) * i / n
		o:enfeite("Haste", x - 0.1, x + 0.1, ALTO, ALTO + 2, z - 0.1, z + 0.1, World.cinza)
	end
end

-- Torre de vigia com refletor virado para -Z da obra.
local function torre(o: Kit.Obra)
	o:caixa("Torre", -2.2, 2.2, -1, 14, -2.2, 2.2, World.quartzo)
	o:enfeite("Friso", -2.3, 2.3, 11.4, 12, -2.3, 2.3, AZUL)
	o:caixa("Piso", -3.2, 3.2, 14, 14.6, -3.2, 3.2, CONCRETO)
	o:caixa("Peitoril", -3, 3, 14.6, 17, -3, 3, AZUL)
	o:caixa("Vidro", -2.9, 2.9, 17, 20, -2.9, 2.9, World.vidroEscuro, Mat.glass)
	for _, x in { -2.9, 2.9 } do
		for _, z in { -2.9, 2.9 } do
			o:enfeite("Pilar", x - 0.2, x + 0.2, 17, 20, z - 0.2, z + 0.2, World.branco)
		end
	end
	o:caixa("Telhado", -3.8, 3.8, 20, 20.7, -3.8, 3.8, AZUL)
	local g = o:grupo("Refletor")
	local l = g:enfeite("Lampada", -1.6, 1.6, 20.8, 22.2, -3.4, -2.8, World.branco)
	PatioPecas.luz(l, 44, 0.8)
	PatioPecas.noite(g)
end

function Prisao.patio(o: Kit.Obra)
	o:caixa("Piso", -37.6, 17.6, -1, 0.06, 70.5, 96.4, CONCRETO, Mat.sidewalk)
	muro(o, -38.4, -37.6, 70.9, 97)
	muro(o, 17.6, 18.4, 70.9, 97)
	muro(o, -37.6, 17.6, 96.2, 97)
	torre(em(o, -41, 0, 92.4, -40))
	torre(em(o, 21.4, 0, 94.6, 40))
	-- saída do pavilhão
	o:caixa("Patamar", -18, -10, -1, PISO, 70.5, 75, World.quartzo, Mat.sidewalk)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(8, PISO, 3.4),
		o.cf * CFrame.new(-14, PISO / 2 + 0.01, 76.7) * CFrame.Angles(0, math.pi, 0),
		World.quartzo,
		Mat.sidewalk,
		true
	)
	-- linha que o preso não pode passar
	for _, r in { { -36.4, 16.4, 94.7, 95 }, { -36.4, -36.1, 72, 94.7 }, { 16.1, 16.4, 72, 94.7 } } do
		o:enfeite("Limite", r[1], r[2], 0.06, 0.1, r[3], r[4], World.vermelho)
	end
	-- meia quadra de basquete
	o:enfeite("Quadra", -35.6, -19, 0.06, 0.1, 74, 94, World.terracota)
	local function risco(x0: number, x1: number, z0: number, z1: number)
		o:enfeite("Linha", x0, x1, 0.1, 0.14, z0, z1, World.branco)
	end
	risco(-35.6, -19, 74, 74.3)
	risco(-35.6, -19, 93.7, 94)
	risco(-19.3, -19, 74.3, 93.7)
	risco(-35.6, -26, 80, 80.3)
	risco(-35.6, -26, 87.7, 88)
	risco(-26.3, -26, 80.3, 87.7)
	D.cesta(em(o, -37.6, 0, 84, -90))
	o:ponto("basquete", -23, 3, 84, 90)
	-- barras, mesa e bancos
	local b = em(o, 6, 0, 90)
	for i = 0, 3 do
		b:caixa("Barra", -6.15 + i * 4, -5.85 + i * 4, 0, 7.6 - i, -0.15, 0.15, World.cinza)
		if i < 3 then
			b:enfeite("Barra", -6 + i * 4, -2 + i * 4, 6.3 - i, 6.5 - i, -0.1, 0.1, World.cinzaClaro)
		end
	end
	b:ponto("musculacao", 0, 3, -3.4, 180)
	D.refeitorio(em(o, 6, 0, 78), 8)
	D.bancoLongo(em(o, 14.6, 0, 84, 90), 8)
	D.bancoLongo(em(o, -10, 0, 92.6), 8)
	o:ponto("banho_de_sol", -14, 3, 83, 0)
end

---------------------------------------------------------------------------------------------
-- Prisão federal (subsolo): só solitárias

function Prisao.federal(o: Kit.Obra)
	local y = SUB
	local t = -y -- altura até a laje
	piso(o, -45.4, PORTOES[1], NORTE + 0.3, SUL, y, World.cinza)
	portao(o, PORTOES[1], y, "PRISÃO FEDERAL", World.vermelho)
	portao(o, -17.6, y, "SOLITÁRIAS", World.vermelho)
	luz(o, -12, y + 13, 9.4, 0.2)
	for _, x in { -25, -34, -43 } do
		o:luminaria(x, y + 13, 9.4, 2.4, 1, 15, 0.16, true)
	end
	-- triagem, entre os dois portões
	local triagem = vao(-13.8, -9.4, y)
	o:parede("x", SUL, -17.6, OESTE - 0.3, y, 0, 0.6, PAREDE, { triagem })
	porta(o, "x", SUL, triagem)
	placa(o, "Triagem", -11.6, y + 9.9, SUL - 0.4, 0, 6)
	piso(o, -17.3, -5.2, SUL + 0.3, ZT - 0.6, y, World.cinzaClaro)
	local m = em(o, -11.2, y, 25.6, 180)
	Moveis.escrivaninha(m, 6, World.cinza)
	Moveis.cadeira(em(m, 0, 0, 2.7), World.preto)
	Moveis.arquivo(em(o, -15.2, y, ZT - 1.8), 1)
	o:ponto("triagem_federal", -14.6, y + 3, 22, 180)
	luz(o, -11, y + 13, 21, 0.18)

	-- quatro solitárias de um lado e três do outro
	local s = o:grupo("Solitarias")
	local larg, fundo = 27.6 / 4, 9.6
	for i = 1, 4 do
		local x = -45.5 + (i - 0.5) * larg
		D.solitaria(em(s, x, y, SUL), larg, fundo, t, "cela_federal", `F{i}`)
	end
	for i = 1, 3 do
		local x = -45.5 + (i + 0.5) * larg
		D.solitaria(em(s, x, y, NORTE, 180), larg, fundo, t, "cela_federal", `F{8 - i}`)
	end
	for i = 1, 4 do
		local x = -45.5 + i * larg
		s:parede("z", x, SUL + 0.4, ZT - 0.5, y, 0, 0.6, ESCURO)
	end
	for i = 1, 3 do
		s:parede("z", -45.5 + i * larg, NORTE - fundo, NORTE - 0.4, y, 0, 0.6, ESCURO)
	end
	s:caixa("Parede", -45.5, -17.6, y, 0, SUL + fundo, SUL + fundo + 0.6, ESCURO)
	s:caixa("Parede", -45.5 + larg - 0.3, -17.3, y, 0, NORTE - fundo - 0.6, NORTE - fundo, ESCURO)

	-- gaiolas: o preso federal se exercita sozinho, uma hora por dia
	local g = o:grupo("Gaiolas")
	piso(g, -45.4, -45.5 + larg - 0.3, NORTE - fundo - 0.6, NORTE + 0.3, y, World.cinza)
	piso(g, -45.4, -17.3, -25.4, NORTE - fundo - 0.6, y, World.cinza)
	local w, frente = (45.5 - 17.3) / 3, -14.6
	for i = 1, 3 do
		local a = -45.5 + (i - 1) * w
		D.grade(g, "x", frente, a, a + w, y, y + 10, { a + 2.4, a + 6.6 })
		if i > 1 then
			D.grade(g, "z", a, -25.5, frente, y, y + 10)
		end
		local cx = a + w / 2
		g:enfeite("Barra", cx - 2.4, cx + 2.4, y + 6.6, y + 6.8, -23.2, -23, World.cinzaClaro)
		for _, d in { -2.4, 2.4 } do
			g:caixa("Barra", cx + d - 0.15, cx + d + 0.15, y, y + 6.8, -23.25, -22.95, World.cinza)
		end
		g:luminaria(cx, y + 13, -20, 5, 3, 16, 0.4, false)
		g:ponto("exercicio_federal", cx, y + 3, -19, 180)
	end
	g:caixa("Verga", -45.5, -17.3, y + 10, 0, frente - 0.2, frente + 0.2, PAREDE)
	em(g, -31.4, y + 11.5, frente + 0.3, 180):letreiro(
		"EXERCÍCIO INDIVIDUAL",
		0,
		0,
		0,
		14,
		1.6,
		World.vermelho,
		World.branco
	)
	luz(g, -40, y + 13, -10, 0.16)
	luz(g, -26, y + 13, -10, 0.16)
	D.bancoLongo(em(g, -24, y, -7.4), 7)
end

return Prisao
