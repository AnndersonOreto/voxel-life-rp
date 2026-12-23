--!strict
-- Lojas do Shopping (VOX-29). Cada uma recebe a obra com a origem no meio da vitrine, no
-- piso: x de -15 a 15, z de 0 (vitrine, no corredor) até o fundo. Quem entra anda para +Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Galeria = require(script.Parent.Galeria)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks
local MARMORE = Enum.Material.Marble
local TECIDO = Enum.Material.Fabric

local em = P.em
local balcao = Galeria.balcao

local GRAFITE = World.preto:Lerp(World.cinza, 0.45)
local ACO = World.cinzaClaro
local CORES = { World.vermelho, World.azulClaro, World.amarelo, World.verde, World.laranja, World.roxo, World.quartzo }

local Lojas = {}

export type Loja = {
	nome: string,
	cor: Color3,
	piso: Color3,
	tabua: boolean?,
	dentro: (Kit.Obra) -> (),
}

-- Prateleiras encostadas em +Z, com caixas coloridas (produtos).
local function prateleiras(o: Kit.Obra, largura: number, altura: number, cor: Color3, semente: number, alto: number?)
	local m = largura / 2
	o:caixa("Estante", -m, m, 0, altura, -0.2, 0, cor)
	local n = math.floor((altura - 0.6) / 2.3)
	for i = 0, n - 1 do
		local y = 0.6 + i * 2.3
		o:caixa("Prateleira", -m, m, y, y + 0.2, -1.8, -0.2, cor)
		local k = math.floor(largura / 1.7)
		for j = 1, k do
			local x = -m + (j - 0.5) * largura / k
			local s = (j * 5 + i * 3 + semente) % 7
			o:enfeite(
				"Produto",
				x - 0.55,
				x + 0.55,
				y + 0.2,
				y + 0.2 + (alto or 1) + s % 3 * 0.25,
				-1.5,
				-0.4,
				CORES[s + 1]
			)
		end
	end
end

-- Mesa de exposição no meio da loja.
local function ilha(o: Kit.Obra, lx: number, lz: number, cor: Color3)
	o:caixa("Ilha", -lx / 2, lx / 2, 2.6, 3, -lz / 2, lz / 2, cor, LENHO)
	for _, x in { -lx / 2 + 0.5, lx / 2 - 0.5 } do
		o:caixa("Pe", x - 0.3, x + 0.3, 0, 2.6, -lz / 2 + 0.3, lz / 2 - 0.3, GRAFITE)
	end
end

local function tapete(o: Kit.Obra, lx: number, lz: number, cor: Color3)
	o:enfeite("Tapete", -lx / 2, lx / 2, 0.06, 0.12, -lz / 2, lz / 2, cor, TECIDO)
end

---------------------------------------------------------------------------------------------

local function eletronicos(o: Kit.Obra)
	for i, x in { -6.5, 6.5 } do
		for k = 0, 1 do
			local t = em(o, x, 0, 8 + k * 8)
			ilha(t, 8, 3, World.betula)
			for j = 0, 3 do
				local a = em(t, -3 + j * 2, 3, 0)
				if (i + k) % 2 == 0 then
					a:enfeite("Celular", -0.35, 0.35, 0.3, 1.6, -0.1, 0.05, GRAFITE)
					a:enfeite("Tela", -0.3, 0.3, 0.4, 1.5, -0.14, -0.1, CORES[j + 2], Mat.light)
					a:enfeite("Apoio", -0.1, 0.1, 0, 0.9, 0.05, 0.4, ACO)
				else
					a:enfeite("Notebook", -0.75, 0.75, 0, 0.12, -0.6, 0.5, ACO)
					a:enfeite("Notebook", -0.75, 0.75, 0.12, 1.2, 0.45, 0.55, GRAFITE)
					a:enfeite("Tela", -0.65, 0.65, 0.2, 1.1, 0.4, 0.45, World.azulClaro, Mat.light)
				end
			end
		end
	end
	-- parede de TVs à esquerda, som e videogames à direita
	for i = 0, 2 do
		local t = em(o, -14.9, 0, 7 + i * 8, -90)
		t:enfeite("TV", -3, 3, 4.6, 8.2, -0.3, 0, World.preto)
		t:enfeite("Tela", -2.8, 2.8, 4.8, 8, -0.36, -0.3, ({ World.azul, World.ciano, World.roxo })[i + 1], Mat.light)
		t:enfeite("Tela", -2.8, 2.8, 4.8, 5.8, -0.4, -0.36, ({ World.lima, World.arenito, World.rosa })[i + 1])
		t:caixa("Rack", -3, 3, 0, 1.6, -1.6, 0, World.betula, LENHO)
	end
	prateleiras(em(o, 14.9, 0, 12, 90), 18, 9.4, World.quartzo, 2)
	balcao(em(o, 0, 0, 26.5), 14, World.quartzo, "loja_de_eletronicos")
	em(o, 0, 0, 32.4):letreiro("CELULARES", 0, 8.2, 0, 12, 2, World.azulClaro, World.branco)
end

local function moda(o: Kit.Obra)
	for i, p in { { -9, 9 }, { 9, 9 }, { -9, 17 }, { 9, 17 } } do
		Galeria.arara(em(o, p[1], 0, p[2]), 8, i * 3)
	end
	local t = em(o, 0, 0, 12)
	ilha(t, 5, 9, World.carvalho)
	for i = 0, 7 do
		local x, z = -1.3 + i % 2 * 2.6, -3.6 + math.floor(i / 2) * 2.4
		t:enfeite("Dobrada", x - 0.8, x + 0.8, 3, 3.6 + i % 3 * 0.25, z - 0.8, z + 0.8, CORES[i % 7 + 1], TECIDO)
	end
	for i, x in { -12.5, -10, 10, 12.5 } do
		Galeria.manequim(em(o, x, 0, 3, 0), CORES[i], if i % 2 == 0 then World.azul else World.preto)
	end
	balcao(em(o, -8, 0, 25), 9, World.carvalho, "loja_de_roupas")
	-- provadores no fundo, à direita
	for i = 0, 3 do
		local x = 1.4 + i * 4.4
		o:caixa("Divisoria", x - 0.15, x + 0.15, 0, 8, 27, 33, World.quartzo)
		if i < 3 then
			o:enfeite("Varao", x, x + 4.4, 7.6, 7.8, 27, 27.2, GRAFITE)
			o:enfeite("Cortina", x + 0.2, x + 1.2, 0.5, 7.6, 26.95, 27.25, World.vermelho, TECIDO)
			local e = o:enfeite("Espelho", x + 1, x + 3.4, 1, 7, 32.8, 32.95, World.vidro, Mat.glass)
			e.Reflectance = 0.45
			o:ponto("provador", x + 2.2, 3, 30, 180)
		end
	end
end

local function joalheria(o: Kit.Obra)
	local escuro = World.preto:Lerp(World.azul, 0.25)
	tapete(em(o, 0, 0, 15), 12, 18, World.vermelho:Lerp(World.preto, 0.3))
	-- vitrines de vidro com joias, em volta da sala
	local function mostruario(q: Kit.Obra, largura: number)
		local m = largura / 2
		q:caixa("Mostruario", -m, m, 0, 2.6, -1.1, 1.1, escuro)
		q:enfeite("Friso", -m - 0.05, m + 0.05, 2.5, 2.7, -1.15, 1.15, World.latao)
		q:enfeite("Veludo", -m + 0.2, m - 0.2, 2.6, 2.75, -0.9, 0.9, World.quartzo, TECIDO)
		local v = q:caixa("Vidro", -m, m, 2.7, 4, -1.1, 1.1, World.vidro, Mat.glass)
		v.Transparency = 0.75
		v.CastShadow = false
		local n = math.floor(largura / 1.4)
		for i = 1, n do
			local x = -m + (i - 0.5) * largura / n
			q:enfeite("Busto", x - 0.25, x + 0.25, 2.75, 3.3, -0.2, 0.2, escuro)
			q:enfeite("Joia", x - 0.3, x + 0.3, 3.1, 3.25, -0.3, -0.1, World.amarelo)
			q:enfeite(
				"Pedra",
				x - 0.12,
				x + 0.12,
				2.9,
				3.12,
				-0.34,
				-0.2,
				({ World.azulClaro, World.vermelho, World.lima, World.branco })[i % 4 + 1],
				Mat.light
			)
		end
	end
	for _, s in { -1, 1 } do
		mostruario(em(o, s * 12, 0, 9, -s * 90), 9)
		mostruario(em(o, s * 12, 0, 20, -s * 90), 9)
		mostruario(em(o, s * 3.4, 0, 14, 90), 8)
		Moveis.planta(em(o, s * 13, 0, 2.6), 5)
	end
	mostruario(em(o, 0, 0, 25), 14)
	o:ponto("joalheria", 0, 3, 22.2, 180)
	-- cofre na parede do fundo
	local c = em(o, 9.6, 0, 32.6)
	c:caixa("Cofre", -2.4, 2.4, 0, 6.4, -1.6, 0, World.cinza)
	c:disco("Cofre", 0, 3.4, -1.7, 3, 0.2, ACO)
	c:disco("Cofre", 0, 3.4, -1.85, 1, 0.3, World.latao)
	o:ponto("cofre_da_joalheria", 9.6, 3, 28.8, 180)
	Moveis.lustre(em(o, 0, 0, 14), 11.4, 14.9, 4, 18)
	em(o, -3, 0, 32.7):letreiro("JOIAS E RELÓGIOS", 0, 8.4, 0, 15, 2, escuro, World.latao)
end

local function esportes(o: Kit.Obra)
	-- parede de tênis à esquerda
	local t = em(o, -14.9, 0, 15, -90)
	t:enfeite("Painel", -12, 12, 1, 10, -0.2, 0, GRAFITE)
	for i = 0, 3 do
		for j = 0, 8 do
			local x, y = -10.6 + j * 2.65, 1.8 + i * 2.1
			t:enfeite("Prateleira", x - 0.9, x + 0.9, y, y + 0.12, -1.2, -0.2, ACO)
			local cor = CORES[(i * 4 + j * 3) % 7 + 1]
			t:enfeite("Tenis", x - 0.75, x + 0.75, y + 0.12, y + 0.35, -0.95, -0.4, World.branco)
			t:enfeite("Tenis", x - 0.7, x + 0.45, y + 0.35, y + 0.65, -0.9, -0.45, cor)
			t:enfeite("Tenis", x - 0.7, x, y + 0.65, y + 1, -0.9, -0.45, cor)
		end
	end
	for _, z in { 10, 18 } do
		o:caixa("Banco", -9, -6.6, 1.2, 1.7, z - 3, z + 3, World.laranja, TECIDO)
		o:caixa("Pe", -8.6, -7, 0, 1.2, z - 2, z + 2, GRAFITE)
	end
	Galeria.arara(em(o, 2, 0, 9), 8, 1)
	Galeria.arara(em(o, 2, 0, 17), 8, 5)
	-- bolas numa grade e pranchas de surfe na parede da direita
	local b = em(o, 13.2, 0, 9, 90)
	for i = 0, 2 do
		b:caixa("Grade", -4, 4, 1 + i * 2.4, 1.2 + i * 2.4, -1.2, 1.2, GRAFITE)
		for j = 0, 3 do
			local p = b:enfeite(
				"Bola",
				-3.7 + j * 2,
				-2.1 + j * 2,
				1.2 + i * 2.4,
				2.8 + i * 2.4,
				-0.8,
				0.8,
				CORES[(i * 3 + j) % 7 + 1]
			)
			p.Shape = Enum.PartType.Ball
		end
	end
	for _, x in { -4.1, 4.1 } do
		b:caixa("Grade", x - 0.15, x + 0.15, 0, 8.2, -1.2, 1.2, GRAFITE)
	end
	for i = 0, 3 do
		local q = em(o, 14.6, 0, 16.6 + i * 2.7, 90)
		q:enfeite("Prancha", -0.95, 0.95, 1.4, 8, -0.2, 0, CORES[i + 1])
		q:enfeite("Prancha", -0.6, 0.6, 8, 9.2, -0.2, 0, CORES[i + 1])
		q:enfeite("Prancha", -0.6, 0.6, 0.6, 1.4, -0.2, 0, CORES[i + 1])
		q:enfeite("Faixa", -0.12, 0.12, 0.6, 9.2, -0.26, -0.2, World.branco)
	end
	balcao(em(o, 4, 0, 27), 12, World.cinza, "loja_de_esportes")
end

local function brinquedos(o: Kit.Obra)
	prateleiras(em(o, -14.9, 0, 14, -90), 22, 7.4, World.amarelo, 1, 1.2)
	prateleiras(em(o, 14.9, 0, 14, 90), 22, 7.4, World.azulClaro, 4, 1.2)
	-- castelo de blocos no meio
	tapete(em(o, 0, 0, 10), 13, 11, World.lima:Lerp(World.quartzo, 0.35))
	local c = em(o, 0, 0, 10)
	for _, x in { -3.4, 3.4 } do
		c:caixa("Castelo", x - 1.1, x + 1.1, 0, 6.4, -1.1, 1.1, World.rosa)
		for i = -1, 1, 2 do
			c:enfeite("Castelo", x + i * 0.8 - 0.3, x + i * 0.8 + 0.3, 6.4, 7, -1.1, 1.1, World.rosa)
		end
		c:enfeite("Janela", x - 0.4, x + 0.4, 3.6, 5, -1.16, -1.1, World.azul)
	end
	c:caixa("Castelo", -2.3, 2.3, 0, 4.4, -0.7, 0.7, World.quartzo)
	c:enfeite("Portao", -1.1, 1.1, 0, 2.9, -0.8, -0.7, World.abeto, TABUA)
	c:enfeite("Mastro", -0.1, 0.1, 4.4, 8.6, -0.1, 0.1, ACO)
	c:enfeite("Bandeira", 0.1, 1.9, 7.4, 8.5, -0.06, 0.06, World.vermelho, TECIDO)
	-- urso gigante e blocos de letras
	local u = em(o, -8.4, 0, 4.6, 200)
	u:caixa("Urso", -1.5, 1.5, 0, 3.2, -1.2, 1.2, World.carvalho, TECIDO)
	u:enfeite("Urso", -0.9, 0.9, 0.7, 2.6, -1.3, -1.2, World.betula, TECIDO)
	u:caixa("Urso", -1.2, 1.2, 3.2, 5.2, -1, 1, World.carvalho, TECIDO)
	for _, x in { -1.1, 1.1 } do
		u:enfeite("Urso", x - 0.45, x + 0.45, 4.9, 5.7, -0.3, 0.3, World.carvalho, TECIDO)
		u:enfeite("Olho", x * 0.45 - 0.15, x * 0.45 + 0.15, 4.3, 4.6, -1.06, -1, World.preto)
		u:caixa("Urso", x * 1.7 - 0.45, x * 1.7 + 0.45, 1.4, 3, -0.8, 0.5, World.carvalho, TECIDO)
		u:caixa("Urso", x - 0.55, x + 0.55, 0, 1.1, -2.6, -1.2, World.carvalho, TECIDO)
	end
	for i, letra in { "V", "O", "X" } do
		local q = em(o, 8 + (i - 2) * 2.1, 0, 5, i * 8)
		q:letreiro(letra, 0, 0.95, -0.55, 1.8, 1.8, CORES[i], World.branco)
		q:caixa("Bloco", -0.9, 0.9, 0.05, 1.85, -0.55, 0.95, CORES[i])
	end
	balcao(em(o, 0, 0, 23.5), 12, World.vermelho, "loja_de_brinquedos")
end

local function farmacia(o: Kit.Obra)
	local verde = World.verde:Lerp(World.lima, 0.5)
	for i, z in { 8, 15 } do
		for _, s in { -1, 1 } do
			local g = em(o, s * 7, 0, z)
			prateleiras(em(g, 0, 0, 0), 9, 5.4, World.quartzo, i + s, 0.9)
			prateleiras(em(g, 0, 0, 0, 180), 9, 5.4, World.quartzo, i + s + 3, 0.9)
		end
	end
	prateleiras(em(o, 0, 0, 28.8), 26, 9.8, World.quartzo, 5, 0.9)
	balcao(em(o, -5, 0, 23), 14, World.quartzo, "farmacia")
	-- cruz verde acima do balcão
	local c = em(o, -5, 11.8, 28.4)
	c:enfeite("Cruz", -0.7, 0.7, -1.8, 1.8, -0.3, 0, verde, Mat.light)
	c:enfeite("Cruz", -1.8, 1.8, -0.7, 0.7, -0.3, 0, verde, Mat.light)
	-- medir a pressão
	local p = em(o, 11.4, 0, 22.5, 90)
	p:caixa("Mesa", -1.6, 1.6, 2.6, 2.9, -1, 1, World.quartzo)
	p:caixa("Pe", -0.5, 0.5, 0, 2.6, -0.5, 0.5, ACO)
	p:enfeite("Aparelho", -0.6, 0.6, 2.9, 3.8, -0.3, 0.4, World.azulClaro)
	Moveis.cadeira(em(p, 0, 0, 2), verde)
	o:ponto("medir_pressao", 7.6, 3, 22.5, -90)
	for i = 0, 2 do
		Moveis.cadeira(em(o, -14, 0, 5 + i * 2.6, -90), verde)
	end
end

local function livraria(o: Kit.Obra)
	for i, z in { 8.5, 14.5 } do
		for _, s in { -1, 1 } do
			local g = em(o, s * 7, 0, z)
			Moveis.estante(em(g, 0, 0, -0.8, 180), 8, 5.4, World.carvalho)
			Moveis.estante(em(g, 0, 0, 0.8), 8, 5.4, World.carvalho)
		end
		_ = i
	end
	for _, s in { -1, 1 } do
		Moveis.estante(em(o, s * 14.1, 0, 14, s * 90), 20, 9.4, World.abeto)
	end
	local t = em(o, 0, 0, 5)
	ilha(t, 5, 2.4, World.carvalho)
	for i = 0, 4 do
		local x = -2.4 + i * 1.2
		t:enfeite("Livro", x - 0.45, x + 0.45, 3, 3.3 + i % 3 * 0.3, -0.7, 0.6, CORES[i + 1])
	end
	-- canto de leitura
	tapete(em(o, 8, 0, 23), 11, 8, World.verde)
	for _, x in { 5, 11 } do
		M.poltrona(em(o, x, 0, 24.6), World.vermelho:Lerp(World.marrom, 0.4))
	end
	Moveis.mesaDeCentro(em(o, 8, 0, 21.4), 3, 2)
	balcao(em(o, -6.6, 0, 23.5), 9, World.abeto, "livraria")
end

local function moveis(o: Kit.Obra)
	-- três ambientes montados: sala, quarto e escritório
	tapete(em(o, -8, 0, 9), 11, 10, World.ciano:Lerp(World.quartzo, 0.4))
	Moveis.sofa(em(o, -8, 0, 12.6), 8, World.cinza)
	Moveis.mesaDeCentro(em(o, -8, 0, 8.6), 4, 2)
	M.poltrona(em(o, -12.6, 0, 7, -90), World.laranja)
	tapete(em(o, 8.6, 0, 9), 11, 10, World.betula)
	M.cama(em(o, 9.6, 0, 9.6), 6, World.azulClaro)
	M.criado(em(o, 5, 0, 12.6))
	tapete(em(o, -8, 0, 22), 11, 9, World.verde)
	Moveis.escrivaninha(em(o, -9, 0, 21.4), 7, World.carvalho)
	Moveis.cadeira(em(o, -9, 0, 24.4), World.preto)
	Moveis.estante(em(o, -9, 0, 31.8), 10, 7.4, World.abeto)
	M.mesaPosta(em(o, 9, 0, 21), World.vermelho)
	for i, z in { 15.6, 28 } do
		Moveis.planta(em(o, 13, 0, z), 5 + i)
	end
	balcao(em(o, 5, 0, 28.6), 9, World.carvalho, "loja_de_moveis")
end

Lojas.LISTA = {
	moveis = { nome = "LAR VOXEL", cor = World.ciano, piso = World.betula, tabua = true, dentro = moveis },
	eletronicos = {
		nome = "VOXEL TECH",
		cor = World.azulClaro:Lerp(World.preto, 0.35),
		piso = World.cinzaClaro,
		dentro = eletronicos,
	},
	moda = { nome = "ESTILO", cor = World.preto, piso = World.carvalho, tabua = true, dentro = moda },
	joalheria = {
		nome = "DIAMANTE",
		cor = World.azul:Lerp(World.preto, 0.6),
		piso = World.quartzo,
		dentro = joalheria,
	},
	esportes = { nome = "ARENA ESPORTES", cor = World.laranja, piso = World.betula, tabua = true, dentro = esportes },
	brinquedos = {
		nome = "BLOCOLÂNDIA",
		cor = World.vermelho,
		piso = World.arenito,
		dentro = brinquedos,
	},
	farmacia = {
		nome = "FARMÁCIA",
		cor = World.verde:Lerp(World.lima, 0.4),
		piso = World.quartzo,
		dentro = farmacia,
	},
	livraria = {
		nome = "PÁGINA VIRADA",
		cor = World.abeto:Lerp(World.preto, 0.2),
		piso = World.abeto,
		tabua = true,
		dentro = livraria,
	},
} :: { [string]: Loja }

-- Loja inteira: vitrine para o corredor (entrada de 9 no meio), chão, luzes e móveis.
-- `alto`: do piso ao teto.
Lojas.LARGURA = 30
Lojas.FUNDO = 33
function Lojas.montar(o: Kit.Obra, id: string, alto: number)
	local loja = Lojas.LISTA[id]
	local g = o:grupo(id)
	g.pai:SetAttribute("Loja", loja.nome)
	local m = Lojas.LARGURA / 2
	local chao =
		g:enfeite("Piso", -m + 0.1, m - 0.1, 0, 0.06, 0, Lojas.FUNDO, loja.piso, if loja.tabua then TABUA else MARMORE)
	if not loja.tabua then
		chao.Transparency = 0.3
	end
	for _, s in { -1, 1 } do
		local a, b = math.min(s * 4.5, s * (m - 0.1)), math.max(s * 4.5, s * (m - 0.1))
		g:caixa("Base", a, b, 0, 0.8, -0.3, 0.3, GRAFITE)
		M.vidraca(g, "x", 0, { a, b, 0.8, 10.4 }, 5)
		g:caixa("Batente", s * 4.5 - 0.35, s * 4.5 + 0.35, 0, 10.4, -0.5, 0.5, loja.cor)
	end
	g:caixa("Testeira", -m + 0.1, m - 0.1, 10.4, alto, -0.5, 0.5, loja.cor)
	local claro = loja.cor.R + loja.cor.G + loja.cor.B > 1.9
	g:letreiro(loja.nome, 0, (10.4 + alto) / 2, -0.5, 18, 2.8, loja.cor, if claro then World.preto else World.branco)
	for _, z in { 7, 17, 27 } do
		for _, x in { -8, 8 } do
			g:luminaria(x, alto, z, 5, 1, 20, 0.34, true)
		end
	end
	-- parede do fundo na cor da loja, com o nome
	local fundo = Lojas.FUNDO
	g:enfeite("Fundo", -m + 0.1, m - 0.1, 0, alto, fundo - 0.12, fundo - 0.02, loja.cor:Lerp(World.quartzo, 0.12))
	em(g, 0, 0, fundo - 0.12):letreiroGrande(
		loja.nome,
		0,
		12.4,
		0,
		18,
		3,
		loja.cor,
		if claro then World.preto else World.branco
	)
	loja.dentro(g)
end

---------------------------------------------------------------------------------------------
-- Praça de alimentação: um quiosque de 15 (x) por 13 (z); o balcão fica em z = 0 e o
-- cliente em -Z.

export type Quiosque = { nome: string, cor: Color3, tipo: string }

Lojas.QUIOSQUES = {
	{ nome = "BURGER BLOCO", cor = World.vermelho, tipo = "lanche" },
	{ nome = "PIZZA QUADRADA", cor = World.verde, tipo = "pizza" },
	{ nome = "SUSHI VOXEL", cor = World.preto, tipo = "sushi" },
	{ nome = "GELATO", cor = World.rosa, tipo = "sorvete" },
} :: { Quiosque }

function Lojas.quiosque(o: Kit.Obra, q: Quiosque, alto: number)
	local m = 7.5
	o:enfeite("Piso", -m, m, 0, 0.06, 0, 13, World.cinzaClaro)
	o:caixa("Balcao", -m, m - 3, 0, 3.6, 0, 1.6, q.cor)
	o:caixa("Tampo", -m, m - 3, 3.6, 3.9, -0.3, 1.8, World.quartzo, MARMORE)
	o:caixa("Testeira", -m, m, 9, 12, 0, 1.2, q.cor)
	o:letreiro(q.nome, 0, 10.5, -0.02, 13, 2, q.cor, World.branco)
	o:caixa("Forro", -m, m, 12, 12.4, 0, 13, World.quartzo)
	o:caixa("Testeira", -m, m, 12, alto, 0, 0.6, World.quartzo)
	-- cardápio aceso, no fundo
	for i = 0, 2 do
		local x = -4.8 + i * 4.8
		o:enfeite("Cardapio", x - 2.1, x + 2.1, 6.4, 9, 12.6, 12.8, GRAFITE)
		o:enfeite("Prato", x - 1.7, x - 0.3, 7, 8.4, 12.5, 12.6, CORES[i + 3])
		for k = 0, 2 do
			o:enfeite("Linha", x + 0.1, x + 1.6, 8 - k * 0.6, 8.2 - k * 0.6, 12.5, 12.6, World.branco)
		end
	end
	o:caixa("Bancada", -m, m, 0, 3.2, 10.6, 12.8, ACO)
	if q.tipo == "lanche" then
		o:enfeite("Chapa", -6, -1, 3.2, 3.5, 10.8, 12.4, World.preto)
		for i = 0, 2 do
			local x = -5.2 + i * 1.6
			o:enfeite("Carne", x - 0.5, x + 0.5, 3.5, 3.8, 11.2, 12.1, World.marrom)
		end
		o:caixa("Fritadeira", 1, 5, 3.2, 4.4, 10.8, 12.6, World.cinza)
	elseif q.tipo == "pizza" then
		o:caixa("Forno", -5.6, 0.4, 3.2, 6.2, 10.6, 12.8, World.tijolo)
		o:enfeite("Fogo", -4, -1.2, 3.5, 5.1, 10.5, 10.6, World.laranja, Mat.light)
		for i = 0, 2 do
			o:coluna("Pizza", 2 + i * 1.9, 11.6, 3.2, 3.4, 1.7, World.amarelo, false)
		end
	elseif q.tipo == "sushi" then
		for i = 0, 5 do
			local x = -5.6 + i * 1.7
			o:enfeite("Sushi", x - 0.5, x + 0.5, 3.9, 4.3, 0.3, 1.1, World.branco)
			o:enfeite(
				"Sushi",
				x - 0.5,
				x + 0.5,
				4.3,
				4.55,
				0.3,
				1.1,
				if i % 2 == 0 then World.laranja else World.vermelho
			)
		end
	else
		for i = 0, 5 do
			local x = -6 + i * 1.7
			o:enfeite("Cuba", x - 0.7, x + 0.7, 3.9, 4.3, 0.1, 1.4, CORES[i + 1]:Lerp(World.branco, 0.4))
		end
	end
	o:enfeite("Registradora", 2, 3.6, 3.9, 4.9, 0.5, 1.2, GRAFITE)
	-- divisórias dos lados
	for _, x in { -m, m } do
		o:caixa("Divisoria", x - 0.2, x + 0.2, 0, 12, 0, 13, World.quartzo)
	end
	o:luminaria(0, 12, 6, 8, 1.4, 18, 0.3)
	o:ponto("praca_de_alimentacao", -1.5, 3, -2.6, 180):SetAttribute("quiosque", q.tipo)
	o:ponto("cozinha", -1.5, 3, 5.4, 0)
end

return Lojas
