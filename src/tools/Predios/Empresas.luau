--!strict
-- As empresas que os jogadores compram (VOX-31): uma por canto da cidade, cada uma com um ramo
-- que não vira mecânica de jogo (nada de padaria, roupa, pet shop, floricultura, lava-carros ou
-- mecânica: isso o jogador vai usar de verdade em outros lugares). O dono busca mercadoria no
-- depósito, descarrega na área listrada (`entrega_de_mercadoria`) e repõe o estoque.
--
-- Aqui ficam as de galpão, com pátio e 2 vagas; a Lavanderia (3) e a Gráfica (4), no centro,
-- são do prédio de tijolo em Empresa.luau. Em cada `dentro`, `L(x, z, graus)` dá a obra no
-- piso: x do lado normal (espelha sozinho) e z contado da frente do prédio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local E = require(script.Parent.EmpresaCasco)
local H = require(script.Parent.HospitalMoveis)
local J = require(script.Parent.JornalMoveis)
local Kit = require(script.Parent.Kit)
local Lazer = require(script.Parent.LazerPecas)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local PISO = E.PISO

export type Lugar = (number, number, number?) -> Kit.Obra

local Empresas = {}

local GRAFITE = World.cinza:Lerp(World.preto, 0.2)
local CONCRETO = World.quartzo:Lerp(World.cinzaClaro, 0.72)
local CLARA = World.quartzo:Lerp(World.cinzaClaro, 0.25)

Empresas.FICHAS = {
	["empresa-1"] = {
		nome = "ARMAZÉM GERAL",
		s = 1,
		largura = 78,
		fundo = 76,
		x = 34,
		z0 = 20,
		z1 = 75,
		alto = 20,
		calcada = 12.5,
		porta = { -13, -7 },
		carga = { { 4, 16 }, { 20, 32 } },
		vagas = { -28.5, -19.5 },
		escritorio = { -33, -18, 10 },
		vidros = { { -31, -20, 3.8, 8.4 }, { -5, 1, 3.8, 8.4 } },
		parede = World.cinzaClaro,
		base = GRAFITE,
		detalhe = World.azul,
		piso = CONCRETO,
		telhado = "arco",
		placa = { -16, 15.4, 32, 4 },
		corDaPlaca = World.azul,
	},
	["empresa-2"] = {
		nome = "DISTRIBUIDORA DE ÁGUA",
		s = -1,
		largura = 64,
		fundo = 70,
		x = 31,
		z0 = 20,
		z1 = 69,
		alto = 16.4,
		calcada = 12,
		porta = { -10, -4 },
		carga = { { 12, 24 } },
		vagas = { -25.5, -16.5 },
		escritorio = { -30, -15, 10 },
		vidros = { { -28, -17, 3.8, 8.4 }, { -1.5, 8.5, 3.8, 8.4 } },
		parede = World.quartzo,
		base = World.azul,
		detalhe = World.azulClaro,
		piso = CONCRETO,
		telhado = "plano",
		placa = { -10, 13.6, 38, 3.2 },
		corDaPlaca = World.azul,
	},
	["empresa-5"] = {
		nome = "GUARDA-VOLUMES",
		s = 1,
		largura = 66,
		fundo = 68,
		x = 32,
		z0 = 19,
		z1 = 67,
		alto = 15.4,
		calcada = 12.5,
		porta = { -10, -4 },
		carga = { { 14, 26 } },
		vagas = { -26.5, -17.5 },
		escritorio = { -31, -16, 10 },
		vidros = { { -29, -18, 3.8, 8.4 }, { -1.5, 10, 3.8, 8.4 } },
		parede = CLARA,
		base = World.laranja,
		detalhe = World.laranja,
		piso = CONCRETO,
		telhado = "plano",
		placa = { -11, 12.8, 30, 3 },
		corDaPlaca = GRAFITE,
	},
	["empresa-6"] = {
		nome = "FÁBRICA DE EMBALAGENS",
		s = -1,
		largura = 64,
		fundo = 72,
		x = 31,
		z0 = 20,
		z1 = 71,
		alto = 17,
		calcada = 14,
		porta = { -10, -4 },
		carga = { { 12, 24 } },
		vagas = { -25.5, -16.5 },
		escritorio = { -30, -15, 10 },
		vidros = { { -28, -17, 3.8, 8.4 }, { -1.5, 8.5, 3.8, 8.4 } },
		parede = World.tijolo,
		base = World.cinza,
		detalhe = World.arenito,
		piso = CONCRETO,
		telhado = "serra",
		placa = { -10, 13.8, 38, 3.2 },
		corDaPlaca = World.verde,
	},
	["empresa-7"] = {
		nome = "VIDRAÇARIA",
		s = 1,
		largura = 62,
		fundo = 68,
		x = 30,
		z0 = 20,
		z1 = 67,
		alto = 16,
		calcada = 14.5,
		porta = { -10, -4 },
		carga = { { 12, 24 } },
		vagas = { -24.5, -15.5 },
		escritorio = { -29, -14, 10 },
		vidros = { { -27, -16, 2.4, 9 }, { -2.4, 9.6, 2.4, 9 } },
		altas = { { -27, 9.6, 14.2, 15.6 } },
		parede = World.pedra,
		base = GRAFITE,
		detalhe = World.ciano,
		piso = CONCRETO,
		telhado = "agua",
		placa = { -9, 12.3, 24, 2.8 },
		corDaPlaca = World.ciano,
	},
	["empresa-8"] = {
		nome = "ESTOFARIA",
		s = 1,
		largura = 46,
		fundo = 58,
		x = 22.5,
		z0 = 19,
		z1 = 57,
		alto = 14,
		calcada = 12,
		porta = { -3.4, 2.6 },
		carga = { { 11, 20.6 } },
		vagas = { -17.5, -8.5 },
		escritorio = { -21.5, -10, 9 },
		vidros = { { -20, -11.5, 3.8, 8.4 }, { 5, 9.2, 3.8, 8.4 } },
		parede = World.arenito,
		base = World.abeto,
		detalhe = World.marrom,
		piso = World.arenito:Lerp(World.carvalho, 0.25),
		telhado = "agua",
		placa = { -5, 12.2, 20, 2.6 },
		corDaPlaca = World.vermelho,
	},
	["empresa-9"] = {
		nome = "FÁBRICA DE GELO",
		s = -1,
		largura = 62,
		fundo = 66,
		x = 30,
		z0 = 20,
		z1 = 65,
		alto = 16,
		calcada = 14.5,
		porta = { -10, -4 },
		carga = { { 12, 24 } },
		vagas = { -24.5, -15.5 },
		escritorio = { -29, -14, 10 },
		vidros = { { -27, -16, 3.8, 8.4 }, { -1.5, 8.5, 3.8, 8.4 } },
		parede = World.branco,
		base = World.ciano,
		detalhe = World.azul,
		piso = CONCRETO,
		telhado = "arco",
		placa = { -9, 13.4, 30, 3.2 },
		corDaPlaca = World.azul,
	},
	["empresa-10"] = {
		nome = "ENTREPOSTO DE PESCADO",
		s = 1,
		largura = 62,
		fundo = 66,
		x = 30,
		z0 = 20,
		z1 = 65,
		alto = 15,
		calcada = 12,
		porta = { -11, -5 },
		carga = { { 11, 24 } },
		vagas = { -25, -16 },
		escritorio = { -29, -15, 10 },
		vidros = { { -27, -17, 3.8, 8.4 }, { -2.5, 7.5, 3.8, 8.4 } },
		parede = World.quartzo,
		base = World.azul:Lerp(World.ciano, 0.4),
		detalhe = World.laranja,
		piso = CONCRETO,
		telhado = "agua",
		placa = { -8, 12.8, 34, 2.8 },
		corDaPlaca = World.azul:Lerp(World.preto, 0.2),
	},
} :: { [string]: E.Ficha }

---------------------------------------------------------------------------------------------

local DENTRO: { [string]: (Lugar, E.Ficha, number) -> () } = {}

-- Recepção: balcão de frente para a porta e cadeiras embaixo da vitrine.
local function recepcao(L: Lugar, f: E.Ficha)
	local x = (f.porta[1] + f.porta[2]) / 2
	local b = L(x, 14)
	H.balcao(b, 8, 1, f.corDaPlaca)
	b:ponto("balcao", 0, 3, -3.4, 180)
	H.longarina(L(f.porta[2] + 6, 2.9, 180), if f.carga[1][1] - f.porta[2] > 10 then 3 else 2, f.corDaPlaca)
	Moveis.planta(L(f.porta[2] + 1.6, 2.2), 5)
end

-- Armazém: porta-paletes altos, empilhadeiras e paletes no chão.
DENTRO["empresa-1"] = function(L, _, d)
	local tipos = { "caixa", "caixa", "filme", "tambor", "saco" }
	for i, x in { -17.6, 17.6 } do
		Q.portaPaletes(L(x, d - 1.1), 29, 3, 4.9, tipos, 10 + i)
		Q.portaPaletes(L(x, 35), 27, 3, 4.9, tipos, 20 + i)
		Q.portaPaletes(L(x, 35, 180), 27, 3, 4.9, tipos, 30 + i)
	end
	Q.empilhadeira(L(-1, 23.5, 120), World.amarelo)
	Q.empilhadeira(L(14, 45.6, 90), World.amarelo)
	for i, p in { { -27, 17 }, { -22.4, 17.4 }, { -27, 21.8 }, { 26, 22 }, { 21, 21.6 } } do
		C.palete(L(p[1], p[2], i * 3), 1 + i % 3, i)
	end
	Q.paleteira(L(10, 16, 200))
	local e = L(0, 29.6)
	e:ponto("estoque", -17.6, 3, -1.4, 180)
	e:ponto("estoque", 17.6, 3, -1.4, 180)
	e:ponto("estoque", -17.6, 3, 15, 180)
	e:ponto("estoque", 17.6, 3, 15, 180)
end

-- Água: filtros, enchedora, esteira de galões e estantes.
DENTRO["empresa-2"] = function(L, _, d)
	for i = 0, 3 do
		Q.tanque(L(-26 + i * 6.4, d - 5), 5, 9 + i % 2 * 1.6, E.ACO)
	end
	local cano = L(-16.4, d - 5)
	for _, y in { 11.2, 12 } do
		Q.deitado(cano, "Cano", "x", 0.5, 21, 0, y, 0, if y > 11.5 then World.azul else World.cinzaClaro)
	end
	cano:enfeite("Cano", 10.2, 10.7, 6, 12.2, -16, -15.5, World.azul)
	cano:enfeite("Cano", 10.2, 10.7, 11.8, 12.2, -15.5, 0.2, World.azul)
	Q.maquina(L(-22, 28), 7, 7.4, 4.4, World.azul)
	Q.maquina(L(-6, 28), 6, 6.4, 4.4, World.quartzo)
	local linha = L(3.6, 28)
	Q.esteira(linha, 13, 3)
	Q.esteira(L(-13.8, 28), 9.2, 3)
	for i = 0, 6 do
		Q.galao(linha:em(CFrame.new(-5.6 + i * 1.8, 3, 0)))
	end
	for i = 0, 3 do
		Q.galao(L(-17 + i * 2, 28):em(CFrame.new(0, 3, 0)))
	end
	Q.estanteDeGaloes(L(5.6, d - 1.1), 12)
	Q.estanteDeGaloes(L(20, d - 1.1), 14)
	Q.estanteDeGaloes(L(29.9, 26, 90), 13)
	for i, p in { { 18, 33 }, { 23.4, 33.4 } } do
		local g = L(p[1], p[2], i * 2)
		g:caixa("Palete", -2.6, 2.6, 0, 0.45, -1.8, 1.8, World.abeto, Enum.Material.Wood)
		for a = 0, 2 do
			for b = 0, 1 do
				Q.galao(g:em(CFrame.new(-1.7 + a * 1.7, 0.45, -0.85 + b * 1.7)))
			end
		end
	end
	Q.paleteira(L(12, 18, 160))
	L(5.6, d - 5.2):ponto("estoque", 0, 3, 0, 180)
	L(20, d - 5.2):ponto("estoque", 0, 3, 0, 180)
	L(25.6, 26):ponto("estoque", 0, 3, 0, -90)
end

-- Um depósito com porta de enrolar; `aberto` mostra o que guardaram dentro.
local function deposito(o: Kit.Obra, w: number, fundo: number, cor: Color3, aberto: boolean, semente: number)
	local m = w / 2
	o:caixa("Divisoria", -m - 0.15, -m + 0.15, 0, 9.6, 0, fundo, CLARA)
	o:caixa("Verga", -m, m, 8, 9.6, 0, 0.5, CLARA)
	for _, x in { -m, m - 0.6 } do
		o:caixa("Batente", x, x + 0.6, 0, 8, 0, 0.5, CLARA)
	end
	if aberto then
		o:enfeite("Porta", -m + 0.6, m - 0.6, 7.2, 8, 0.1, 0.5, cor)
		local s = Random.new(semente)
		for i = 0, 2 do
			local x = -m + 1.9 + i * 2.2
			local h = s:NextNumber(1.6, 2.6)
			o:caixa("Caixa", x - 1, x + 1, 0, h, fundo - 2.6, fundo - 0.6, Q.PAPELAO)
			if i ~= 1 then
				o:caixa("Caixa", x - 0.8, x + 0.8, h, h + 1.5, fundo - 2.4, fundo - 0.8, World.arenito)
			end
		end
		o:caixa("Bau", -m + 1.2, -m + 3.8, 0, 1.8, 2, 3.6, World.abeto, Enum.Material.Wood)
	else
		o:caixa("Porta", -m + 0.6, m - 0.6, 0, 8, 0.15, 0.4, cor)
		for y = 1, 7 do
			o:enfeite("Friso", -m + 0.6, m - 0.6, y - 0.06, y + 0.06, 0.08, 0.15, cor:Lerp(World.preto, 0.25))
		end
		o:enfeite("Trinco", m - 1.6, m - 1, 3, 3.4, -0.02, 0.15, E.ACO)
	end
end

DENTRO["empresa-5"] = function(L, _, d)
	-- fila dos fundos, de frente para a rua
	local w = 62 / 7
	for i = 0, 6 do
		deposito(L(-31 + (i + 0.5) * w, d - 9), w, 8, World.laranja, i == 2 or i == 5, i + 1)
	end
	L(0, d - 9):caixa("Teto", -31, 31, 9.6, 10, 0, 8, CLARA)
	-- fila do meio, de costas para o salão
	local v = 44 / 5
	for i = 0, 4 do
		deposito(L(-31 + (i + 0.5) * v, 28, 180), v, 7.6, World.laranja, i == 1, i + 11)
	end
	local meio = L(-9, 28, 180)
	meio:caixa("Teto", -22, 22, 9.6, 10, 0, 7.9, CLARA)
	meio:caixa("Fundo", -22, 22, 0, 9.6, 7.6, 7.9, CLARA)
	for _, s in { -1, 1 } do
		meio:caixa("Lateral", s * 22 - 0.15, s * 22 + 0.15, 0, 9.6, 0, 7.6, CLARA)
	end
	-- armários pequenos nas costas da fila do meio, virados para o salão
	local a = L(-9, 20.1)
	a:caixa("Armarios", -20, 20, 0, 7, -1.6, 0, GRAFITE)
	for i = 0, 15 do
		for k = 0, 2 do
			local x, y = -19.8 + i * 2.48, 0.4 + k * 2.2
			local cor = if (i * 3 + k * 5) % 7 == 0 then World.laranja else CLARA
			a:enfeite("PortaDoArmario", x, x + 2.36, y, y + 2.08, -1.7, -1.6, cor)
			a:enfeite("Trinco", x + 1.9, x + 2.1, y + 0.8, y + 1.2, -1.76, -1.7, World.preto)
		end
	end
	Q.paleteira(L(19, 15, 170))
	C.palete(L(27.6, 16), 2, 3)
	C.palete(L(27.6, 21), 1, 4)
	Q.carrinhoDeRoupa(L(3, 33.6, 60), World.arenito)
	L(-31 + 2.5 * w, d - 7):ponto("estoque", 0, 3, -3.6, 180)
	L(-31 + 5.5 * w, d - 7):ponto("estoque", 0, 3, -3.6, 180)
	L(-31 + 1.5 * v, 30.4):ponto("estoque", 0, 3, 0, 0)
end

-- Embalagens: a onduladeira, da bobina à chapa, e as caixas prontas.
DENTRO["empresa-6"] = function(L, _, d)
	local z = 32
	J.bobina(L(-26.6, z, 90))
	J.bobina(L(-26.6, z + 7, 90))
	J.bobina(L(-21.6, z + 7, 90))
	local papel = L(0, z)
	papel:enfeite("Papel", -26, 8, 4, 4.06, -1.8, 1.8, Q.PAPELAO)
	for i, x in { -20, -12.6, -5.2 } do
		local g = L(x, z)
		local cor = if i == 2 then World.verde else World.verde:Lerp(World.cinza, 0.4)
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, 2.2, 3)
			g:caixa("Prensa", -2.4, 2.4, 0, 7.6, a, b, cor)
		end
		g:caixa("Prensa", -2.4, 2.4, 7.6, 8.4, -3, 3, GRAFITE)
		for k, y in { 2.6, 5.2 } do
			Q.deitado(g, "Rolo", "z", 2, 4.4, if k == 1 then -0.8 else 0.8, y, 0, E.ACO)
		end
		g:enfeite("Tela", -1, 1, 5, 6.2, -3.1, -3, World.ciano, Mat.light)
	end
	Q.esteira(L(5, z), 14, 3.9)
	-- chapas empilhadas na saída e no chão
	for i, p in { { 14.6, z, 5 }, { 20, z + 0.4, 8 }, { 25.4, z, 3 } } do
		local g = L(p[1], p[2], i)
		g:caixa("Palete", -2.2, 2.2, 0, 0.45, -2, 2, World.abeto, Enum.Material.Wood)
		for k = 0, p[3] - 1 do
			local r = k % 2 * 0.12
			g:caixa("Chapas", -2.1 + r, 2.1 - r, 0.45 + k * 0.5, 0.92 + k * 0.5, -1.9 + r, 1.9 - r, Q.PAPELAO)
		end
	end
	Q.portaPaletes(L(-15.4, d - 1.1), 27, 3, 4.6, { "caixa" }, 61)
	Q.portaPaletes(L(14.6, d - 1.1), 27, 3, 4.6, { "caixa", "filme" }, 62)
	Q.maquina(L(26.6, 23, 90), 7, 5.6, 4, World.verde)
	Q.empilhadeira(L(9.6, 21.6, 60), World.laranja)
	local e = L(0, d - 8)
	e:ponto("estoque", -15.4, 3, 0.8, 180)
	e:ponto("estoque", 14.6, 3, 0.8, 180)
	L(20, z - 4.6):ponto("estoque", 0, 3, 0, 180)
end

-- Vidraçaria: cavaletes de chapas, mesas de corte, lapidadora e a ponte rolante.
DENTRO["empresa-7"] = function(L, f, d)
	local tons = { World.azulClaro:Lerp(World.quartzo, 0.45), World.lima:Lerp(World.quartzo, 0.55), World.quartzo }
	local vivos = { World.laranja, World.azul, World.verde }
	for i, x in { -23, -11.4, 0.4 } do
		Q.cavalete(L(x, d - 4.4), 9.6, if i == 2 then vivos else tons)
	end
	Q.cavalete(L(-23.6, 18), 9, tons)
	for i, p in { { -20, 29 }, { -4, 29 } } do
		local g = L(p[1], p[2])
		Q.mesaDeCorte(g, 11, 6.4, if i == 1 then World.verde else World.azul)
		local v = g:enfeite("Chapa", -1.6, 4.8, 3.2, 3.3, -2.6, 2.6, tons[i], Mat.glass)
		v.Transparency = 0.4
	end
	Q.maquina(L(14, 29.6), 9, 5, 4.4, World.ciano)
	Q.maquina(L(26, 25, 90), 7, 6.2, 4.4, World.cinzaClaro)
	Q.talha(L(0, 29), f.x - 1.2, 13.8, -12, 7.6, World.vermelho)
	-- espelhos e boxes prontos na parede dos fundos
	for i = 0, 3 do
		local g = L(11.4 + i * 4.8, d - 1.1)
		local w, h = 1.7, 5.6 + i % 2 * 1.4
		g:enfeite("Moldura", -w - 0.2, w + 0.2, 0.8, h + 1.2, -0.2, 0, if i % 2 == 0 then World.latao else World.preto)
		local e = g:enfeite("Espelho", -w, w, 1, h + 1, -0.28, -0.2, World.vidro, Mat.glass)
		e.Reflectance = 0.45
	end
	Q.bancada(L(-28.9, 29, -90), 9, World.ciano)
	local e = L(0, d - 8.6)
	e:ponto("estoque", -23, 3, 0, 180)
	e:ponto("estoque", -11.4, 3, 0, 180)
	e:ponto("estoque", 0.4, 3, 0, 180)
end

-- Estofaria: costura, corte, espumas e sofás em obra.
DENTRO["empresa-8"] = function(L, _, d)
	local cores = { World.vermelho, World.azul, World.verde, World.laranja, World.marrom, World.roxo, World.quartzo }
	Q.rolosDeTecido(L(-15, d - 1.1), 12, cores)
	Q.rolosDeTecido(L(-2, d - 1.1), 12, { World.cinza, World.marrom, World.arenito, World.preto, World.abeto })
	for i, x in { -19, -12.6, -6.2 } do
		Q.costura(L(x, 18), cores[i * 2])
	end
	local mesa = L(-13, 28)
	Q.mesaDeCorte(mesa, 13, 5, World.quartzo)
	mesa:enfeite("Tecido", -1, 6, 3.16, 3.24, -2.2, 2.7, World.azul, Enum.Material.Fabric)
	Q.sofaEmObra(L(3.6, 23, 15), false, World.vermelho)
	Q.sofaEmObra(L(3.6, 30, -10), true, World.vermelho)
	M.poltrona(L(11.4, 20, 200), World.verde)
	M.poltrona(L(11.4, 26, 160), World.laranja)
	Moveis.sofa(L(17.4, 30.6, 0), 6, World.azul)
	Q.espumas(L(9.2, d - 3.6), 8)
	Q.espumas(L(16.8, d - 3.4), 5)
	Q.bancada(L(21.4, 22, 90), 9, World.vermelho)
	L(-15, d - 4.8):ponto("estoque", 0, 3, 0, 180)
	L(-2, d - 4.8):ponto("estoque", 0, 3, 0, 180)
	L(12.6, d - 7.4):ponto("estoque", 0, 3, 0, 180)
end

-- Gelo: compressores, tanque, esteira e a câmara fria.
DENTRO["empresa-9"] = function(L, f, d)
	Q.compressor(L(-24, d - 4.4))
	Q.compressor(L(-15, d - 4.4))
	Q.tanque(L(-7.4, d - 4.6), 4.8, 10.6, World.quartzo)
	Q.tanque(L(-26, 28), 5, 9, World.azul)
	local cano = L(-16, d - 4)
	Q.deitado(cano, "Cano", "x", 0.6, 20, 0, 11.6, 0, World.ciano)
	Q.deitado(cano, "Cano", "x", 0.6, 20, 0, 12.6, 0, World.quartzo)
	for _, x in { -8, 1 } do
		cano:coluna("Cano", x, 0, 5.4, 11.6, 0.5, World.ciano, false)
	end
	-- fabricadora e esteira que leva os blocos até a câmara
	Q.maquina(L(-17.4, 27), 8, 7.8, 5, World.ciano)
	local linha = L(-6.2, 27)
	Q.esteira(linha, 14, 3)
	for i = 0, 3 do
		Q.gelo(linha, -6 + i * 3.4, -4.2 + i * 3.4, 3, 4.6, -0.9, 0.9)
	end
	-- câmara fria: caixa branca com porta larga, cortina de tiras e gelo dentro
	local g = L(16.5, d - 1)
	local m, z0 = 12.4, -20
	local vao: Kit.Vao = { -4, 4, 0, 9 }
	g:parede("x", z0, -m, m, 0, 11, 0.8, World.quartzo, { vao })
	for _, s in { -1, 1 } do
		g:parede("z", s * (m - 0.4), z0 + 0.4, 0, 0, 11, 0.8, World.quartzo)
	end
	g:caixa("Teto", -m, m, 11, 11.6, z0 - 0.4, 0, World.quartzo)
	g:enfeite("Piso", -m + 0.8, m - 0.8, 0, 0.06, z0 + 0.4, 0, World.azulClaro:Lerp(World.quartzo, 0.55))
	g:enfeite("Friso", -m - 0.05, m + 0.05, 9.6, 10.4, z0 - 0.5, z0 - 0.4, World.azul)
	for i = 0, 7 do
		local x = -4 + i
		if i < 2 or i > 5 then
			local p = g:enfeite("Tira", x + 0.05, x + 0.95, 1.2, 9, z0 - 0.05, z0 + 0.05, World.azulClaro, Mat.glass)
			p.Transparency = 0.5
		end
	end
	g:caixa("PortaDaCamara", 4.6, 12, 0.2, 9.2, z0 - 1.1, z0 - 0.5, E.ACO)
	g:enfeite("Puxador", 5.2, 5.6, 3.4, 5.2, z0 - 1.5, z0 - 1.1, World.preto)
	for i, x in { -9, -4.4, 4.4, 9 } do
		Q.paleteDeGelo(g:em(CFrame.new(x, 0, -3)), 2 + i % 3)
	end
	for _, x in { -9.2, 9.2 } do
		Q.paleteDeGelo(g:em(CFrame.new(x, 0, -9)), 3)
	end
	g:caixa("Evaporador", -4, 4, 8.6, 10.8, -2.4, 0, E.ACO)
	for _, x in { -2, 2 } do
		Q.deitado(g, "Ventilador", "z", 1.8, 0.2, x, 9.7, -2.45, World.preto)
	end
	g:luminaria(0, 11, -10, 6, 1, 24, 0.6, true)
	for _, x in { -9.2, 0, 9.2 } do
		g:ponto("estoque", x, 3, if x == 0 then -6.6 else -13.4, 180)
	end
	Q.paleteira(L(3.6, 20, 100))
	-- geada nos cantos da entrada
	Q.paleteDeGelo(L(27 * (f.x / 30), 17), 1)
end

-- Entreposto de pescado: bancas de gelo, linha de limpeza e câmara fria com as caixas.
DENTRO["empresa-10"] = function(L, _, d)
	-- câmara fria no fundo, do lado do escritório
	local g = L(-17.6, d - 1)
	local m, z0 = 11.4, -19
	local vao: Kit.Vao = { -4, 4, 0, 9 }
	g:parede("x", z0, -m, m, 0, 11, 0.8, World.quartzo, { vao })
	for _, s in { -1, 1 } do
		g:parede("z", s * (m - 0.4), z0 + 0.4, 0, 0, 11, 0.8, World.quartzo)
	end
	g:caixa("Teto", -m, m, 11, 11.6, z0 - 0.4, 0, World.quartzo)
	g:enfeite("Friso", -m - 0.05, m + 0.05, 9.6, 10.4, z0 - 0.5, z0 - 0.4, World.laranja)
	g:enfeite("Piso", -m + 0.8, m - 0.8, 0, 0.06, z0 + 0.4, 0, World.azulClaro:Lerp(World.quartzo, 0.55))
	g:caixa("PortaDaCamara", 4.6, 11, 0.2, 9.2, z0 - 1.1, z0 - 0.5, E.ACO)
	g:enfeite("Puxador", 5.2, 5.6, 3.4, 5.2, z0 - 1.5, z0 - 1.1, World.preto)
	for i, x in { -8.4, -4.8, 4.8, 8.4 } do
		Lazer.pilhaDeCaixas(g:em(CFrame.new(x, 0, -2.4)), 3 + i % 3, World.azulClaro, i)
	end
	for i, x in { -8.4, 8.4 } do
		Lazer.pilhaDeCaixas(g:em(CFrame.new(x, 0, -8)), 4, World.quartzo, i * 2)
		Q.paleteDeGelo(g:em(CFrame.new(x, 0, -14)), 2)
	end
	g:caixa("Evaporador", -3, 3, 8.6, 10.8, -2.4, 0, E.ACO)
	for _, x in { -1.5, 1.5 } do
		Q.deitado(g, "Ventilador", "z", 1.6, 0.2, x, 9.7, -2.45, World.preto)
	end
	g:luminaria(0, 11, -9, 6, 1, 24, 0.6, true)
	g:ponto("estoque", 0, 3, -5.6, 180)

	-- linha de limpeza: esteira, bancadas, pias e a balança
	local linha = L(19, d - 12, 90)
	Q.esteira(linha, 20, 3)
	for i = 0, 5 do
		Lazer.peixe(linha:em(CFrame.new(-8 + i * 3.2, 3, -0.2) * CFrame.Angles(0, i * 0.5, 0)), 2.4, i)
	end
	Lazer.bancada(L(28, d - 12, 90), 18, 1)
	local b = L(7, d - 2.6)
	Lazer.bancada(b, 14, 0)
	b:ponto("estoque", 0, 3, -4.4, 180)
	for i = 0, 2 do
		Lazer.pilhaDeCaixas(
			L(3.4 + i * 4, d - 14, i * 7),
			3 + i % 2,
			if i == 1 then World.laranja else World.azulClaro,
			i
		)
	end
	-- balança de chão e gelo perto do portão
	local p = L(26, 11)
	p:caixa("Balanca", -2.2, 2.2, 0, 0.35, -2, 2, E.ACO)
	p:coluna("Haste", 0, 1.7, 0.35, 4.6, 0.3, World.cinza)
	p:enfeite("Visor", -0.9, 0.9, 4.4, 5.6, 1.4, 1.7, World.preto)
	p:enfeite("Tela", -0.7, 0.7, 4.7, 5.3, 1.34, 1.4, World.lima, Mat.light)
	Lazer.caixaDePeixe(p:em(CFrame.new(0, 0.35, 0)), World.azulClaro, 3)
	Q.paleteira(L(8, 20, 60))
	Q.tanque(L(-3, d - 5), 4.6, 8, World.azul)
	-- banca de mostra na recepção
	Lazer.banca(L(2.4, 19.4), 9, 2)
end

function Empresas.construir(id: string, modelo: Model, cf: CFrame)
	local f = Empresas.FICHAS[id]
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -f.fundo / 2))
	E.construir(o, f)
	local dentro = o:grupo("Interior")
	local function L(x: number, z: number, graus: number?): Kit.Obra
		return P.em(dentro, f.s * x, PISO, f.z0 + z, f.s * (graus or 0))
	end
	recepcao(L, f)
	DENTRO[id](L, f, f.z1 - f.z0)
end

return Empresas
