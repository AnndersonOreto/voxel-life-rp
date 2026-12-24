--!strict
-- Os ambientes montados da loja de móveis Aconchego (VOX-31): salas, cozinhas, quartos,
-- banheiros e escritórios completos, para o jogador andar por dentro e ver cada móvel no lugar.
-- As paredes e o piso são do prédio (LojaDeMoveis); aqui ficam só os móveis.
--
-- Cada função recebe a obra no meio do ambiente, no piso: o lado aberto (o corredor) fica em -Z
-- e o fundo em z = d / 2. Nos ambientes da vitrine o fundo é o vidro da rua, então os móveis
-- altos vão nas paredes dos lados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric
local em = P.em

local A = {}

A.CLARA = World.carvalho:Lerp(World.betula, 0.6) -- madeira clara, a cor da loja
A.BRANCO = World.quartzo:Lerp(World.branco, 0.4)
A.SALVIA = World.folha:Lerp(World.quartzo, 0.55)
A.BARRO = World.terracota:Lerp(World.arenito, 0.3)
A.AZUL = World.azul:Lerp(World.cinza, 0.45)
A.AREIA = World.arenito:Lerp(World.quartzo, 0.5)
A.GRAFITE = World.cinza:Lerp(World.preto, 0.25)
A.MOSTARDA = World.amarelo:Lerp(World.carvalho, 0.45)
A.NOGUEIRA = World.abeto:Lerp(World.marrom, 0.35)

local CLARA, BRANCO, SALVIA, BARRO, AZUL = A.CLARA, A.BRANCO, A.SALVIA, A.BARRO, A.AZUL
local AREIA, GRAFITE, MOSTARDA, NOGUEIRA = A.AREIA, A.GRAFITE, A.MOSTARDA, A.NOGUEIRA
local QUENTE = World.betula

---------------------------------------------------------------------------------------------
-- Móveis só da loja

local function rack(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Rack", -m, m, 0.6, 2, -0.9, 0.9, cor, LENHO)
	o:enfeite("Rack", -m + 0.3, m - 0.3, 0, 0.6, -0.6, 0.6, GRAFITE)
	o:enfeite("Porta", -m + 0.2, -0.1, 0.8, 1.8, -0.98, -0.9, BRANCO)
	o:enfeite("Porta", 0.1, m - 0.2, 0.8, 1.8, -0.98, -0.9, BRANCO)
	o:enfeite("Vaso", m - 1.4, m - 0.7, 2, 3, -0.35, 0.35, BARRO)
	o:enfeite("Folhagem", m - 1.6, m - 0.5, 3, 4, -0.5, 0.5, World.folha, Enum.Material.Grass)
end

local function abajurDePe(o: Kit.Obra, cor: Color3)
	o:coluna("Abajur", 0, 0, 0, 0.2, 1.6, GRAFITE, false)
	o:coluna("Abajur", 0, 0, 0.2, 5.6, 0.16, GRAFITE, false)
	o:coluna("Abajur", 0, 0, 5.4, 6.9, 1.9, cor, false)
	o:coluna("Lampada", 0, 0, 5.3, 5.42, 1.5, QUENTE, false).Material = Mat.light
end

-- Luminária pendente de cúpula: `forma` 1 cúpula, 2 bola, 3 cilindro.
local function pendente(o: Kit.Obra, y: number, teto: number, cor: Color3, forma: number)
	o:enfeite("Fio", -0.04, 0.04, y + 0.8, teto, -0.04, 0.04, GRAFITE)
	if forma == 1 then
		o:coluna("Pendente", 0, 0, y + 0.5, y + 1, 1.1, cor, false)
		o:coluna("Pendente", 0, 0, y, y + 0.5, 2.3, cor, false)
		o:coluna("Lampada", 0, 0, y - 0.1, y, 1.8, QUENTE, false).Material = Mat.light
	elseif forma == 2 then
		local b = o:enfeite("Lampada", -0.8, 0.8, y - 0.4, y + 1.2, -0.8, 0.8, QUENTE, Mat.light)
		b.Shape = Enum.PartType.Ball
	else
		o:coluna("Pendente", 0, 0, y - 0.4, y + 1.2, 0.8, cor, false)
		o:coluna("Lampada", 0, 0, y - 0.5, y - 0.4, 0.6, QUENTE, false).Material = Mat.light
	end
end

local function cadeira(o: Kit.Obra, cor: Color3, madeira: Color3)
	o:caixa("Cadeira", -0.95, 0.95, 1.6, 1.95, -0.95, 0.95, cor)
	o:caixa("Cadeira", -0.95, 0.95, 2.6, 4.7, 0.7, 0.95, madeira, LENHO)
	for _, x in { -0.75, 0.75 } do
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.6, -0.85, -0.6, madeira)
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 2.6, 0.7, 0.95, madeira)
	end
end

-- Mesa de jantar posta, com `n` cadeiras de cada lado.
local function mesaDeJantar(o: Kit.Obra, comprimento: number, n: number, madeira: Color3, assento: Color3)
	local m = comprimento / 2
	o:caixa("Mesa", -m, m, 2.7, 3.05, -2, 2, madeira, LENHO)
	for _, x in { -m + 1, m - 1 } do
		o:caixa("Pe", x - 0.25, x + 0.25, 0, 2.7, -1.5, 1.5, madeira, LENHO)
	end
	o:enfeite("Caminho", -m + 0.8, m - 0.8, 3.05, 3.09, -0.55, 0.55, AREIA, TECIDO)
	for i = 1, n do
		local x = -m + (i - 0.5) * comprimento / n
		for _, s in { -1, 1 } do
			cadeira(em(o, x, 0, s * 2.7, if s > 0 then 0 else 180), assento, madeira)
			o:coluna("Prato", x, s * 1.3, 3.05, 3.12, 1.1, World.branco, false)
		end
	end
	o:enfeite("Vaso", -0.35, 0.35, 3.05, 4, -0.35, 0.35, BRANCO)
	o:enfeite("Folhagem", -0.6, 0.6, 4, 5, -0.6, 0.6, World.folha, Enum.Material.Grass)
end

local function aparador(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Aparador", -m, m, 0.5, 3.2, -0.9, 0.7, cor, LENHO)
	o:enfeite("Pe", -m + 0.4, m - 0.4, 0, 0.5, -0.6, 0.5, GRAFITE)
	local n = math.max(2, math.floor(largura / 2.6))
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		o:enfeite("Porta", x - largura / n / 2 + 0.1, x + largura / n / 2 - 0.1, 0.7, 3, -0.98, -0.9, BRANCO)
		o:enfeite("Puxador", x - 0.3, x + 0.3, 2.5, 2.62, -1.08, -0.98, NOGUEIRA)
	end
	for i, x in { -m + 1, -m + 2, m - 1.4 } do
		o:coluna("Louca", x, -0.1, 3.2, 3.8 + i * 0.4, 0.8, if i == 2 then BARRO else BRANCO, false)
	end
end

local function puff(o: Kit.Obra, cor: Color3)
	o:coluna("Puff", 0, 0, 0, 1.6, 2.6, cor)
	o:coluna("Puff", 0, 0, 1.6, 1.75, 2.3, cor:Lerp(World.branco, 0.12), false)
end

local function poltrona(o: Kit.Obra, cor: Color3)
	M.poltrona(o, cor)
end

local function camaDeSolteiro(o: Kit.Obra, madeira: Color3, manta: Color3, y: number?)
	local b = y or 0
	o:caixa("Cama", -2.1, 2.1, b + 0.5, b + 1.4, -3.7, 3.7, madeira, LENHO)
	o:caixa("Colchao", -2, 2, b + 1.4, b + 2.2, -3.6, 3.5, World.branco)
	o:enfeite("Manta", -2.05, 2.05, b + 1.3, b + 2.32, -3.68, 1.2, manta, TECIDO)
	o:enfeite("Travesseiro", -1.3, 1.3, b + 2.2, b + 2.8, 1.8, 3.2, World.branco)
	o:caixa("Cabeceira", -2.1, 2.1, b, b + 4, 3.6, 3.9, madeira, LENHO)
	for _, x in { -1.9, 1.9 } do
		o:enfeite("Pe", x - 0.2, x + 0.2, b, b + 0.5, -3.6, -3.2, madeira)
	end
end

-- Nichos na parede (+Z), com coisas dentro.
local function nichos(o: Kit.Obra, y: number, cor: Color3)
	for i, q in { { -3, 0 }, { 0, 1.2 }, { 3, 0.2 } } do
		o:enfeite("Nicho", q[1] - 1.1, q[1] + 1.1, y + q[2], y + q[2] + 0.2, -1, 0, cor, LENHO)
		o:enfeite("Nicho", q[1] - 1.1, q[1] + 1.1, y + q[2] + 1.8, y + q[2] + 2, -1, 0, cor, LENHO)
		for _, s in { -1, 1 } do
			o:enfeite("Nicho", q[1] + s * 1, q[1] + s * 1.2, y + q[2], y + q[2] + 2, -1, 0, cor, LENHO)
		end
		local t = ({ MOSTARDA, SALVIA, AZUL })[i]
		o:enfeite("Enfeite", q[1] - 0.6, q[1] + 0.1, y + q[2] + 0.2, y + q[2] + 1.3, -0.8, -0.2, t)
		o:enfeite("Enfeite", q[1] + 0.2, q[1] + 0.6, y + q[2] + 0.2, y + q[2] + 1, -0.8, -0.2, BRANCO)
	end
end

---------------------------------------------------------------------------------------------
-- Salas

-- Vitrine: sofá cinza-claro de frente para a TV.
function A.salaClara(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 0.6, 0, 0), 11, 12, AREIA)
	Moveis.sofa(em(o, w / 2 - 2.4, 0, 0, 90), 11, World.cinzaClaro)
	o:caixa("MesaDeCentro", -0.6, 2.2, 1.2, 1.5, -2.6, 2.6, CLARA, LENHO)
	o:enfeite("Pe", -0.2, 1.8, 0, 1.2, -2.1, 2.1, GRAFITE)
	rack(em(o, -w / 2 + 1.4, 0, 0, -90), 10, CLARA)
	Moveis.tv(em(o, -w / 2 + 0.3, 0, 0, -90), 5.8, 7.4)
	poltrona(em(o, 1.4, 0, d / 2 - 3, 0), SALVIA)
	abajurDePe(em(o, w / 2 - 2, 0, d / 2 - 2.4), BRANCO)
	M.jardineira(em(o, -w / 2 + 2.2, 0, d / 2 - 2.4), 2.6, 7.4, 3.4)
	Moveis.quadro(em(o, w / 2 - 0.25, 0, 0, 90), 6.4, 6, 2.6, 0)
end

-- Vitrine: dois sofás em L, cor de barro, com puffs.
function A.salaEmL(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, -0.6, 0, 0.6), 13, 11, MOSTARDA:Lerp(AREIA, 0.6))
	Moveis.sofa(em(o, -w / 2 + 2.4, 0, 0, -90), 11, BARRO)
	Moveis.sofa(em(o, 0.6, 0, d / 2 - 2.8), 9, BARRO)
	puff(em(o, 4.8, 0, -1.6), MOSTARDA)
	puff(em(o, 1.4, 0, -4.4), SALVIA)
	o:coluna("MesaDeCentro", -0.4, 0.6, 1.3, 1.6, 4.6, NOGUEIRA)
	o:coluna("Pe", -0.4, 0.6, 0, 1.3, 1, GRAFITE, false)
	o:coluna("Vaso", -0.4, 0.6, 1.6, 2.6, 0.8, BRANCO, false)
	Moveis.estante(em(o, w / 2 - 1.2, 0, 0.4, 90), 9, 7.6, NOGUEIRA)
	abajurDePe(em(o, -w / 2 + 1.8, 0, d / 2 - 2.2), MOSTARDA)
	Moveis.quadro(em(o, -w / 2 + 0.25, 0, 0, -90), 6.4, 6, 2.6, 1)
end

function A.jantar(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 0, 0, -0.6), 14, 9.6, AREIA)
	mesaDeJantar(em(o, 0, 0, -0.6), 10, 3, CLARA, SALVIA)
	aparador(em(o, 0, 0, d / 2 - 1.2), 9, CLARA)
	Moveis.quadro(em(o, 0, 0, d / 2 - 0.3), 6.6, 6, 2.8, 3)
	for _, x in { -3, 0, 3 } do
		pendente(em(o, x, 0, -0.6), 7.4, 12.8, BARRO, 1)
	end
	Moveis.planta(em(o, w / 2 - 2, 0, d / 2 - 2), 7)
end

function A.cinema(o: Kit.Obra, _w: number, d: number)
	Moveis.tapete(em(o, 0, 0, 0), 13, 10, GRAFITE)
	o:enfeite("Painel", -7, 7, 0, 8.6, d / 2 - 0.4, d / 2 - 0.1, NOGUEIRA, LENHO)
	Moveis.tv(em(o, 0, 0, d / 2 - 0.4), 5.6, 10)
	rack(em(o, 0, 0, d / 2 - 1.5), 12, GRAFITE)
	for _, x in { -6.4, 6.4 } do
		o:caixa("CaixaDeSom", x - 0.6, x + 0.6, 0, 4.6, d / 2 - 1.8, d / 2 - 0.6, World.preto)
	end
	Moveis.sofa(em(o, 0, 0, -3.6, 180), 11, AZUL)
	puff(em(o, -4.4, 0, 1), World.cinzaClaro)
	puff(em(o, 4.4, 0, 1), World.cinzaClaro)
	for _, x in { -6.8, 6.8 } do
		o:enfeite("Filete", x - 0.1, x + 0.1, 0.4, 8.4, d / 2 - 0.5, d / 2 - 0.4, QUENTE, Mat.light)
	end
end

function A.leitura(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 0, 0, -0.4), 11, 8, SALVIA)
	Moveis.estante(em(o, -4.9, 0, d / 2 - 1), 9.4, 8.6, CLARA)
	Moveis.estante(em(o, 4.9, 0, d / 2 - 1), 9.4, 8.6, CLARA)
	poltrona(em(o, -3.4, 0, 0.4, -35), MOSTARDA)
	poltrona(em(o, 3.4, 0, 0.4, 35), MOSTARDA)
	o:coluna("MesaDeCanto", 0, 0.6, 0, 2, 2, NOGUEIRA)
	o:enfeite("Livro", -0.6, 0.6, 2, 2.4, 0.1, 1.1, AZUL)
	abajurDePe(em(o, w / 2 - 2, 0, 1), BRANCO)
	puff(em(o, 0, 0, -3.6), BARRO)
end

function A.varanda(o: Kit.Obra, w: number, d: number)
	o:enfeite("Deck", -w / 2 + 0.4, w / 2 - 0.4, 0.05, 0.12, -d / 2, d / 2 - 0.2, World.carvalho, Mat.boardwalk)
	M.jardimVertical(em(o, 0, 0, d / 2 - 0.2), w - 2, 0.6, 8.4)
	-- sofá de madeira para fora de casa
	o:caixa("SofaDeFora", -5, 5, 0.8, 1.5, d / 2 - 4.4, d / 2 - 1.4, NOGUEIRA, LENHO)
	o:caixa("SofaDeFora", -5, 5, 1.5, 3.6, d / 2 - 1.8, d / 2 - 1.4, NOGUEIRA, LENHO)
	for i = -1, 1 do
		o:enfeite("Almofada", i * 3.2 - 1.5, i * 3.2 + 1.5, 1.5, 2.1, d / 2 - 4.3, d / 2 - 1.9, BRANCO, TECIDO)
		o:enfeite("Almofada", i * 3.2 - 1.1, i * 3.2 + 1.1, 2.1, 3.7, d / 2 - 2.4, d / 2 - 1.9, SALVIA, TECIDO)
	end
	o:caixa("MesaDeCentro", -2.4, 2.4, 1.1, 1.4, -0.9, 1.3, CLARA, LENHO)
	o:enfeite("Pe", -2, 2, 0.1, 1.1, -0.6, 1, GRAFITE)
	M.guardaSol(em(o, w / 2 - 4.8, 0, -2.6), BRANCO, SALVIA)
	for _, s in { -1, 1 } do
		cadeira(em(o, w / 2 - 4.8 + s * 2, 0, -2.6, s * 90), BRANCO, NOGUEIRA)
	end
	M.jardineira(em(o, -w / 2 + 2.4, 0, -2), 2.8, 7, 3.6)
end

---------------------------------------------------------------------------------------------
-- Cozinhas

function A.cozinhaBranca(o: Kit.Obra, w: number, d: number)
	Q.cozinha(em(o, 0, 0, d / 2 - 1.2), w - 3, BRANCO)
	Q.ilha(em(o, 0, 0, -1), 9, CLARA)
	for _, x in { -2.8, 0, 2.8 } do
		pendente(em(o, x, 0, -1.2), 7.4, 12.8, MOSTARDA, 1)
	end
end

function A.cozinhaSalvia(o: Kit.Obra, w: number, d: number)
	Q.cozinha(em(o, 0, 0, d / 2 - 1.2), w - 3, SALVIA)
	mesaDeJantar(em(o, 0, 0, -1.4), 7, 2, CLARA, BRANCO)
	pendente(em(o, 0, 0, -1.4), 7.2, 12.8, BRANCO, 2)
	Moveis.planta(em(o, -w / 2 + 2, 0, -2), 6)
end

function A.cozinhaEscura(o: Kit.Obra, w: number, d: number)
	Q.cozinha(em(o, 0, 0, d / 2 - 1.2), w - 3, NOGUEIRA)
	Q.ilha(em(o, 0, 0, -1), 10, GRAFITE)
	for _, x in { -3.6, -1.2, 1.2, 3.6 } do
		pendente(em(o, x, 0, -1.2), 7.6, 12.8, GRAFITE, 3)
	end
end

function A.cozinhaAzul(o: Kit.Obra, w: number, d: number)
	Q.cozinha(em(o, 0, 0, d / 2 - 1.2), w - 3, AZUL)
	-- canto do café, com banco e mesa redonda
	o:coluna("Mesa", 0, -1.6, 2.7, 3, 4.6, BRANCO)
	o:coluna("Pe", 0, -1.6, 0, 2.7, 0.6, GRAFITE)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3 + math.pi / 6
		local c = o:em(CFrame.new(0, 0, -1.6) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 3.1))
		cadeira(c, MOSTARDA, CLARA)
	end
	pendente(em(o, 0, 0, -1.6), 7.2, 12.8, MOSTARDA, 1)
end

---------------------------------------------------------------------------------------------
-- Quartos

-- Vitrine do segundo andar: a cama vai numa parede do lado.
function A.quartoClaro(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 3, 0, 0), 11, 12, AREIA)
	M.cama(em(o, w / 2 - 4.3, 0, 0, 90), 6.4, SALVIA)
	M.criado(em(o, w / 2 - 1.4, 0, 4.6, 90))
	M.criado(em(o, w / 2 - 1.4, 0, -4.6, 90))
	M.comodaComTv(em(o, -w / 2 + 1.2, 0, 0, -90), 7)
	poltrona(em(o, -4.4, 0, d / 2 - 2.8, 0), BRANCO)
	Moveis.planta(em(o, -w / 2 + 2, 0, d / 2 - 2), 6)
end

function A.quartoDeBarro(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, -3, 0, 0), 11, 12, MOSTARDA:Lerp(AREIA, 0.5))
	M.cama(em(o, -w / 2 + 4.3, 0, 0, -90), 6.4, BARRO)
	M.criado(em(o, -w / 2 + 1.4, 0, 4.6, -90))
	M.criado(em(o, -w / 2 + 1.4, 0, -4.6, -90))
	M.guardaRoupa(em(o, w / 2 - 1.4, 0, 0, 90), 8)
	-- penteadeira de costas para a rua
	o:caixa("Penteadeira", 1.6, 6.4, 2.5, 2.8, d / 2 - 3.4, d / 2 - 1.6, CLARA, LENHO)
	o:enfeite("Pe", 1.8, 2.1, 0, 2.5, d / 2 - 3.2, d / 2 - 1.8, CLARA)
	o:enfeite("Pe", 5.9, 6.2, 0, 2.5, d / 2 - 3.2, d / 2 - 1.8, CLARA)
	o:disco("Espelho", 4, 4.8, d / 2 - 1.9, 3, 0.15, World.quartzo).Reflectance = 0.25
	puff(em(o, 4, 0, d / 2 - 5), BRANCO)
end

function A.quartoEscuro(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, -2, 0, 0), 12, 10, World.cinza)
	o:enfeite("Painel", -9.4, 5.4, 0, 8.4, d / 2 - 0.4, d / 2 - 0.1, NOGUEIRA, LENHO)
	M.cama(em(o, -2, 0, d / 2 - 4.5), 7, GRAFITE)
	M.criado(em(o, -7.2, 0, d / 2 - 1.6))
	M.criado(em(o, 3.2, 0, d / 2 - 1.6))
	for _, x in { -7.2, 3.2 } do
		pendente(em(o, x, 0, d / 2 - 1.6), 6.4, 12.8, MOSTARDA, 3)
	end
	M.guardaRoupa(em(o, w / 2 - 1.4, 0, 1.4, 90), 9)
	o:caixa("Recamier", -4.6, 0.6, 0.6, 1.8, -5, -3.4, AREIA, TECIDO)
	o:enfeite("Pe", -4.2, 0.2, 0, 0.6, -4.8, -3.6, NOGUEIRA)
end

function A.quartoDeSolteiro(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, -1, 0, -1), 8, 8, AZUL:Lerp(BRANCO, 0.4))
	camaDeSolteiro(em(o, w / 2 - 3, 0, d / 2 - 4.3), CLARA, AZUL)
	Moveis.escrivaninha(em(o, -w / 2 + 6, 0, d / 2 - 2.2, 180), 8, CLARA)
	cadeira(em(o, -w / 2 + 6, 0, d / 2 - 5, 180), BRANCO, CLARA)
	nichos(em(o, -w / 2 + 6, 0, d / 2 - 0.15), 5.6, CLARA)
	M.guardaRoupa(em(o, -w / 2 + 1.4, 0, -2.6, -90), 5.6)
	abajurDePe(em(o, w / 2 - 6.4, 0, d / 2 - 1.8), BRANCO)
end

function A.quartoInfantil(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, -1, 0, -1.4), 10, 8, SALVIA)
	-- cama em forma de casinha
	local c = em(o, w / 2 - 3.2, 0, d / 2 - 4.4)
	camaDeSolteiro(c, CLARA, MOSTARDA)
	for _, z in { -3.6, 3.7 } do
		for _, s in { -1, 1 } do
			c:enfeite("Casinha", s * 2.2 - 0.15, s * 2.2 + 0.15, 0, 6.4, z - 0.15, z + 0.15, CLARA)
			c:barra("Casinha", Vector3.new(s * 2.2, 6.3, z), Vector3.new(0, 8.4, z), 0.3, 0.3, CLARA)
		end
	end
	c:enfeite("Casinha", -0.15, 0.15, 8.2, 8.5, -3.7, 3.8, CLARA)
	-- estante baixa com caixas de brinquedo e mesinha
	for i, cor in { BARRO, SALVIA, AZUL, MOSTARDA } do
		local x = -w / 2 + 0.6 + i * 2.1
		o:caixa("Brinquedos", x - 1, x + 1, 0, 1.8, d / 2 - 2, d / 2 - 0.4, cor)
		o:enfeite("Brinquedos", x - 1, x + 1, 1.8, 2, d / 2 - 2.1, d / 2 - 0.3, CLARA, LENHO)
	end
	nichos(em(o, -w / 2 + 5.8, 0, d / 2 - 0.15), 5, CLARA)
	o:coluna("Mesinha", -2.4, -1, 0, 1.8, 3.4, BRANCO)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		o:coluna(
			"Banquinho",
			-2.4 + math.cos(a) * 2.8,
			-1 + math.sin(a) * 2.8,
			0,
			1.1,
			1.3,
			({ BARRO, AZUL, MOSTARDA })[i + 1]
		)
	end
end

function A.beliche(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 1, 0, -1), 9, 8, MOSTARDA:Lerp(AREIA, 0.5))
	local c = em(o, -w / 2 + 3, 0, d / 2 - 4.4)
	camaDeSolteiro(c, NOGUEIRA, SALVIA)
	camaDeSolteiro(c, NOGUEIRA, BARRO, 4.8)
	for _, z in { -3.55, 3.75 } do
		for _, x in { -2.2, 2.2 } do
			c:caixa("Beliche", x - 0.2, x + 0.2, 0, 8.4, z - 0.2, z + 0.2, NOGUEIRA, LENHO)
		end
	end
	c:enfeite("Guarda", 2.1, 2.3, 7.4, 7.8, -1.6, 3.6, NOGUEIRA, LENHO)
	for i = 1, 5 do
		c:enfeite("Escadinha", 2.4, 2.6, i * 1.2 - 0.12, i * 1.2 + 0.12, -3.4, -1.8, NOGUEIRA)
	end
	Moveis.escrivaninha(em(o, 3.6, 0, d / 2 - 2.2, 180), 9, NOGUEIRA)
	cadeira(em(o, 3.6, 0, d / 2 - 5, 180), SALVIA, NOGUEIRA)
	nichos(em(o, 3.6, 0, d / 2 - 0.15), 5.6, NOGUEIRA)
	puff(em(o, 6.6, 0, -2.4), BARRO)
end

---------------------------------------------------------------------------------------------
-- Banheiros

local function banheiro(o: Kit.Obra, w: number, d: number, b: Q.Banheiro, cor: Color3, azulejo: Color3)
	o:enfeite("Azulejo", -w / 2 + 0.3, w / 2 - 0.3, 0, 8.8, d / 2 - 0.2, d / 2 - 0.1, azulejo, Enum.Material.Marble)
	Q.banheiro(em(o, 0, 0, d / 2 - 0.2), b, cor)
end

function A.banheiroClaro(o: Kit.Obra, w: number, d: number)
	banheiro(o, w, d, { pia = -5.4, larguraDaPia = 6, vaso = 0.4, box = 6.6 }, CLARA, BRANCO)
	o:enfeite("Tapete", -7, -3.8, 0.06, 0.16, 1, 3, SALVIA, TECIDO)
	Moveis.planta(em(o, 3, 0, d / 2 - 1.8), 5)
end

function A.banheiroVerde(o: Kit.Obra, w: number, d: number)
	banheiro(
		o,
		w,
		d,
		{ pia = -6.2, larguraDaPia = 4.4, vaso = -1.8, box = 7, banheira = { 1, -8.4, 8, 4 } },
		NOGUEIRA,
		SALVIA
	)
end

function A.banheiroEscuro(o: Kit.Obra, w: number, d: number)
	banheiro(o, w, d, { pia = 5, larguraDaPia = 6.4, vaso = -0.6, box = -6.6 }, NOGUEIRA, GRAFITE)
	for _, x in { 3, 7 } do
		pendente(em(o, x, 0, d / 2 - 1.4), 8.6, 12.8, MOSTARDA, 3)
	end
	o:caixa("Toalheiro", 1.4, 2, 0, 5, d / 2 - 1.6, d / 2 - 0.4, NOGUEIRA, LENHO)
end

function A.banheiroDeBarro(o: Kit.Obra, w: number, d: number)
	banheiro(
		o,
		w,
		d,
		{ pia = 6, larguraDaPia = 5, vaso = 1.6, box = -7, banheira = { -1, -8.4, 8, 4 } },
		CLARA,
		BARRO:Lerp(BRANCO, 0.35)
	)
end

---------------------------------------------------------------------------------------------
-- Escritórios e o resto

-- Vitrine: escritório de casa, claro.
function A.escritorioClaro(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 0, 0, 0), 12, 10, AREIA)
	Moveis.escrivaninha(em(o, 1.4, 0, 0, -90), 9, CLARA)
	Moveis.cadeira(em(o, -1.6, 0, 0, -90), SALVIA)
	Moveis.estante(em(o, -w / 2 + 1.2, 0, 0, -90), 10, 7.6, CLARA)
	poltrona(em(o, w / 2 - 3, 0, -2.6, 90), BRANCO)
	poltrona(em(o, w / 2 - 3, 0, 2.6, 90), BRANCO)
	Moveis.planta(em(o, w / 2 - 2, 0, d / 2 - 2), 7)
	Moveis.quadro(em(o, w / 2 - 0.25, 0, 0, 90), 6.4, 6, 2.8, 2)
end

-- Vitrine: quarto de jogos, com três telas e luz colorida.
function A.setup(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 0, 0, 0), 12, 11, GRAFITE)
	local m = em(o, w / 2 - 2.4, 0, 0, 90)
	m:caixa("Mesa", -5, 5, 2.7, 3.05, -1.7, 1.6, World.preto)
	for _, x in { -4.4, 4.4 } do
		m:caixa("Pe", x - 0.3, x + 0.3, 0, 2.7, -1.2, 1.2, GRAFITE)
	end
	for i, q in { { -3.1, 18 }, { 0, 0 }, { 3.1, -18 } } do
		local t = m:em(CFrame.new(q[1], 0, 0.8 - math.abs(i - 2) * 0.4) * CFrame.Angles(0, math.rad(q[2]), 0))
		t:enfeite("Tela", -1.5, 1.5, 3.7, 5.5, 0, 0.2, World.preto)
		t:enfeite("Tela", -1.4, 1.4, 3.8, 5.4, -0.05, 0, if i == 2 then World.ciano else World.roxo, Mat.light)
		t:enfeite("Tela", -0.12, 0.12, 3.05, 3.8, 0.05, 0.25, GRAFITE)
	end
	m:enfeite("Teclado", -1.2, 1.2, 3.05, 3.2, -1.1, -0.4, World.preto)
	m:enfeite("Filete", -5, 5, 2.55, 2.68, 1.4, 1.6, World.ciano, Mat.light)
	m:caixa("Gabinete", 3.6, 4.6, 3.05, 5.4, -0.8, 1.2, World.preto)
	m:enfeite("Gabinete", 3.55, 3.6, 3.3, 5.2, -0.6, 1, World.roxo, Mat.light)
	-- cadeira gamer
	local c = em(o, w / 2 - 6, 0, 0, -90)
	c:caixa("Cadeira", -1.2, 1.2, 1.5, 2, -1.2, 1.2, World.preto)
	c:caixa("Cadeira", -1.1, 1.1, 2, 5.8, 0.8, 1.3, World.preto)
	c:enfeite("Cadeira", -0.4, 0.4, 2, 5.8, 0.74, 0.8, World.ciano)
	c:enfeite("Pe", -0.2, 0.2, 0.2, 1.5, -0.2, 0.2, GRAFITE)
	c:enfeite("Pe", -1, 1, 0, 0.2, -1, 1, GRAFITE)
	Moveis.sofa(em(o, -w / 2 + 2.4, 0, 0, -90), 8, World.roxo:Lerp(GRAFITE, 0.45))
	for i, cor in { World.ciano, World.roxo, World.rosa } do
		local y = 6 + i % 2 * 0.9
		em(o, -w / 2 + 0.3, 0, -3 + i * 1.6, -90):enfeite("Painel", -0.7, 0.7, y, y + 1.4, -0.12, 0, cor, Mat.light)
	end
	M.jardineira(em(o, -w / 2 + 2.2, 0, d / 2 - 2.2), 2.4, 6, 3)
end

function A.escritorioDeReuniao(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, 0, 0, -1), 15, 10, AZUL:Lerp(BRANCO, 0.25))
	Moveis.mesaDeReuniao(em(o, -0.6, 0, -1), 11, 4.4, NOGUEIRA, GRAFITE)
	Moveis.estante(em(o, -5, 0, d / 2 - 1), 8, 8, NOGUEIRA)
	Moveis.tv(em(o, 4, 0, d / 2 - 0.3), 5.6, 7)
	Moveis.planta(em(o, w / 2 - 2, 0, d / 2 - 2), 7)
end

function A.salaDeJogos(o: Kit.Obra, w: number, d: number)
	Moveis.tapete(em(o, -2.4, 0, -1), 11, 9, BARRO)
	-- pebolim
	local m = em(o, -2.4, 0, -1)
	m:caixa("Pebolim", -3.4, 3.4, 2, 3.4, -2, 2, NOGUEIRA, LENHO)
	m:enfeite("Campo", -3, 3, 3.36, 3.44, -1.6, 1.6, World.verde)
	for i = -3, 3 do
		m:enfeite("Vara", i * 0.85 - 0.05, i * 0.85 + 0.05, 3.7, 3.8, -2.9, 2.9, World.cinzaClaro)
		for _, z in { -0.8, 0, 0.8 } do
			local cor = if i % 2 == 0 then World.vermelho else World.azul
			m:enfeite("Boneco", i * 0.85 - 0.13, i * 0.85 + 0.13, 3.45, 4, z - 0.13, z + 0.13, cor)
		end
	end
	for _, x in { -3, 3 } do
		m:caixa("Pe", x - 0.25, x + 0.25, 0, 2, -1.6, 1.6, NOGUEIRA, LENHO)
	end
	Moveis.sofa(em(o, w / 2 - 2.4, 0, 0.4, 90), 9, MOSTARDA)
	Moveis.estante(em(o, -4, 0, d / 2 - 1), 10, 7.4, CLARA)
	pendente(em(o, -2.4, 0, -1), 8, 12.8, BARRO, 1)
end

-- Tapetes, espelhos, quadros, vasos e luminárias para completar a casa.
function A.decoracao(o: Kit.Obra, w: number, d: number)
	-- rolos de tapete em pé e tapetes pendurados
	for i, cor in { BARRO, SALVIA, AZUL, MOSTARDA } do
		local x = -w / 2 + 2 + (i - 1) * 3.6
		o:enfeite("TapeteExposto", x - 1.5, x + 1.5, 1.4, 8.4, d / 2 - 0.5, d / 2 - 0.2, cor, TECIDO)
		o:enfeite("TapeteExposto", x - 1.1, x + 1.1, 2, 7.8, d / 2 - 0.56, d / 2 - 0.5, cor:Lerp(BRANCO, 0.45), TECIDO)
		o:enfeite("Varao", x - 1.7, x + 1.7, 8.4, 8.6, d / 2 - 0.5, d / 2 - 0.2, NOGUEIRA)
	end
	for i, cor in { AREIA, World.vermelho, SALVIA, World.cinzaClaro, BARRO } do
		o:coluna("RoloDeTapete", -w / 2 + 1.6 + i * 1.2, d / 2 - 2.6, 0, 5.4 + i % 2, 1.1, cor)
	end
	-- quadros e espelhos
	for i = 0, 3 do
		Moveis.quadro(em(o, -2.6 + i * 3.5, 0, d / 2 - 0.2), 6.6 - i % 2 * 1.4, 2.4, 2.6, i)
	end
	for i = 0, 1 do
		o:disco("Espelho", 12.6 + i * 4, 6, d / 2 - 0.3, 3, 0.16, World.quartzo).Reflectance = 0.25
		o:disco("Moldura", 12.6 + i * 4, 6, d / 2 - 0.2, 3.4, 0.14, NOGUEIRA)
	end
	-- mesas com vasos, abajures e almofadas
	for i, x in { -9, 0, 9 } do
		local g = em(o, x, 0, -2)
		g:caixa("Mesa", -3, 3, 1.8, 2.1, -1.6, 1.6, CLARA, LENHO)
		g:enfeite("Pe", -2.6, 2.6, 0, 1.8, -1.2, 1.2, BRANCO)
		for k = 0, 3 do
			local cor = ({ BARRO, BRANCO, SALVIA, MOSTARDA, AZUL })[(i * 2 + k) % 5 + 1]
			local vx, vz = -2.1 + k * 1.4, if k % 2 == 0 then -0.7 else 0.6
			if i == 2 then
				g:enfeite("Almofada", vx - 0.6, vx + 0.6, 2.1, 3.2, vz - 0.3, vz + 0.3, cor, TECIDO)
			else
				g:coluna("Vaso", vx, vz, 2.1, 3 + (k * 3 + i) % 3 * 0.5, 0.9, cor, false)
			end
		end
	end
	for i = 0, 2 do
		abajurDePe(em(o, w / 2 - 2, 0, -4.6 + i * 3.2), ({ BRANCO, MOSTARDA, SALVIA })[i + 1])
	end
	-- nuvem de pendentes
	for i = 0, 8 do
		local x = -w / 2 + 3 + i * (w - 6) / 8
		pendente(
			em(o, x, 0, if i % 2 == 0 then -4.4 else 0.6),
			8 + i * 5 % 3 * 0.8,
			12.8,
			({
				BARRO,
				BRANCO,
				MOSTARDA,
				SALVIA,
			})[i % 4 + 1],
			i % 3 + 1
		)
	end
end

-- Um rolo deitado, para o depósito.
function A.rolo(o: Kit.Obra, comprimento: number, cor: Color3)
	Pecas.cilindro(o.pai, "Rolo", 1.2, comprimento, o.cf * CFrame.new(0, 0.6, 0), cor, TECIDO, false)
end

return A
