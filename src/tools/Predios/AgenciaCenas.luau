--!strict
-- As cenas dos expositores da Agência de Empregos (VOX-29): um manequim vestido para o
-- trabalho e os objetos da profissão. Cada cena recebe a obra com a origem no tablado, no
-- meio da borda da frente: quem olha está em -Z, a parede do fundo fica em z = FUNDO e a
-- cena usa x de -3.6 a 3.6 (o +x fica à esquerda de quem olha).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LUZ = Style.Material.light
local GRAMA = Enum.Material.Grass
local TERRA = Enum.Material.Ground
local TABUA = Enum.Material.WoodPlanks

local em = P.em

local Cenas = {}
Cenas.FUNDO = 6.4

type Roupa = {
	camisa: Color3,
	calca: Color3,
	sapato: Color3?,
	pele: Color3?,
	cabelo: Color3?,
	colete: Color3?,
	manga: Color3?, -- cor da ponta da manga (sem ela, a mão e o antebraço ficam de fora)
	gravata: Color3?,
	chapeu: string?, -- capacete, quepe, palha, bone, touca ou aba
	corDoChapeu: Color3?,
	direito: number?, -- graus do braço direito dele para a frente
	esquerdo: number?,
}

local PELES = {
	Color3.fromRGB(224, 172, 128),
	Color3.fromRGB(141, 91, 60),
	Color3.fromRGB(198, 140, 98),
	Color3.fromRGB(96, 62, 42),
}

-- Manequim de 5,4 studs (a altura de um jogador), de frente para -Z.
function Cenas.manequim(o: Kit.Obra, r: Roupa)
	local pele = r.pele or PELES[1]
	local sapato = r.sapato or World.preto
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, 0.04, 0.96)
		o:enfeite("Manequim", x0, x1, 0, 0.45, -0.7, 0.45, sapato)
		o:enfeite("Manequim", x0, x1, 0.45, 2.1, -0.45, 0.45, r.calca)
		local graus = (if s < 0 then r.direito else r.esquerdo) or 4
		local braco = o:em(CFrame.new(s * 1.45, 3.9, 0) * CFrame.Angles(math.rad(graus), 0, 0))
		braco:enfeite("Manequim", -0.42, 0.42, -0.9, 0.15, -0.44, 0.44, r.camisa)
		braco:enfeite("Manequim", -0.4, 0.4, -1.5, -0.9, -0.42, 0.42, r.manga or pele)
		braco:enfeite("Manequim", -0.38, 0.38, -1.95, -1.5, -0.4, 0.4, pele)
	end
	o:caixa("Manequim", -1, 1, 2.1, 4.05, -0.5, 0.5, r.camisa)
	o:enfeite("Manequim", -1.03, 1.03, 2.05, 2.3, -0.53, 0.53, World.preto)
	if r.colete then
		o:enfeite("Manequim", -1.06, 1.06, 2.35, 3.95, -0.6, 0.6, r.colete)
	end
	if r.gravata then
		o:enfeite("Manequim", -0.36, 0.36, 2.9, 4.06, -0.56, -0.5, World.branco)
		o:enfeite("Manequim", -0.13, 0.13, 2.6, 3.95, -0.66, -0.56, r.gravata)
	end
	o:enfeite("Manequim", -0.3, 0.3, 4.05, 4.2, -0.3, 0.3, pele)
	o:enfeite("Manequim", -0.6, 0.6, 4.2, 5.35, -0.6, 0.6, pele)
	for _, x in { -0.26, 0.26 } do
		o:enfeite("Manequim", x - 0.08, x + 0.08, 4.72, 4.92, -0.64, -0.6, World.preto)
	end
	local cor = r.corDoChapeu or World.preto
	local cabelo = r.cabelo or World.preto:Lerp(World.marrom, 0.6)
	if r.chapeu ~= "touca" then
		o:enfeite("Manequim", -0.66, 0.66, 4.6, 5.35, 0.1, 0.68, cabelo)
	end
	if r.chapeu == "capacete" then
		o:enfeite("Manequim", -0.72, 0.72, 5.15, 5.75, -0.72, 0.72, cor)
		o:enfeite("Manequim", -0.2, 0.2, 5.75, 5.87, -0.6, 0.6, cor)
		o:enfeite("Manequim", -0.7, 0.7, 5.15, 5.27, -1.1, -0.72, cor)
	elseif r.chapeu == "quepe" then
		o:enfeite("Manequim", -0.66, 0.66, 5.15, 5.45, -0.66, 0.66, cor)
		o:enfeite("Manequim", -0.82, 0.82, 5.45, 5.75, -0.82, 0.82, cor)
		o:enfeite("Manequim", -0.6, 0.6, 5.12, 5.22, -1.05, -0.66, World.preto)
		o:enfeite("Manequim", -0.16, 0.16, 5.35, 5.68, -0.88, -0.8, World.latao)
	elseif r.chapeu == "bone" then
		o:enfeite("Manequim", -0.68, 0.68, 5.1, 5.6, -0.68, 0.68, cor)
		o:enfeite("Manequim", -0.55, 0.55, 5.1, 5.22, -1.2, -0.68, cor)
	elseif r.chapeu == "palha" or r.chapeu == "aba" then
		local raio = if r.chapeu == "palha" then 2.6 else 2.1
		o:coluna("Manequim", 0, 0, 5.12, 5.26, raio, cor, false)
		o:enfeite("Manequim", -0.66, 0.66, 5.26, 5.85, -0.66, 0.66, cor)
		o:enfeite("Manequim", -0.69, 0.69, 5.26, 5.42, -0.69, 0.69, World.preto)
	elseif r.chapeu == "touca" then
		-- cobre o rosto e deixa os olhos de fora
		o:enfeite("Manequim", -0.66, 0.66, 5, 5.45, -0.66, 0.66, cor)
		o:enfeite("Manequim", -0.66, 0.66, 4.15, 4.64, -0.66, 0.66, cor)
		o:enfeite("Manequim", -0.66, 0.66, 4.64, 5, -0.5, 0.66, cor)
	else
		o:enfeite("Manequim", -0.66, 0.66, 5.25, 5.6, -0.64, 0.68, cabelo)
	end
end

local function caixote(o: Kit.Obra, x: number, y: number, z: number, t: number, cor: Color3, fita: Color3?)
	local m = t / 2
	o:caixa("Caixa", x - m, x + m, y, y + t, z - m, z + m, cor)
	o:enfeite(
		"Fita",
		x - m - 0.02,
		x + m + 0.02,
		y + t * 0.42,
		y + t * 0.58,
		z - m - 0.03,
		z + m + 0.03,
		fita or cor:Lerp(World.preto, 0.3)
	)
end

-- Ripas em volta de um caixote de madeira.
local function engradado(o: Kit.Obra, x: number, y: number, z: number, lx: number, ly: number, lz: number)
	local a, b = lx / 2, lz / 2
	o:caixa("Engradado", x - a, x + a, y, y + ly, z - b, z + b, World.carvalho, TABUA)
	for _, yy in { y, y + ly - 0.3 } do
		o:enfeite("Ripa", x - a - 0.08, x + a + 0.08, yy, yy + 0.3, z - b - 0.08, z + b + 0.08, World.abeto)
	end
	for _, s in { -1, 1 } do
		o:enfeite("Ripa", x + s * a - 0.18, x + s * a + 0.18, y, y + ly, z - b - 0.1, z - b + 0.1, World.abeto)
	end
end

-- A metade da frente de um carro, saindo da parede do fundo.
local function frenteDeCarro(o: Kit.Obra, cor: Color3, faixa: Color3?)
	local z1 = Cenas.FUNDO
	o:caixa("Carro", -2.1, 2.1, 0.7, 1.9, 1.2, z1, cor)
	o:enfeite("Carro", -1.8, 1.8, 1.9, 3.1, 4.6, z1, cor)
	o:enfeite("Vidro", -1.65, 1.65, 1.95, 2.95, 4.5, z1, World.vidroEscuro)
	o:enfeite("Grade", -0.9, 0.9, 1, 1.5, 1.12, 1.2, World.preto)
	o:enfeite("ParaChoque", -2.15, 2.15, 0.55, 0.9, 1, 1.4, World.cinza)
	for _, s in { -1, 1 } do
		o:enfeite("Farol", s * 1.5 - 0.35, s * 1.5 + 0.35, 1.15, 1.6, 1.1, 1.2, World.betula, LUZ)
		em(o, s * 2, 0.75, 2.9, 90):disco("Roda", 0, 0, 0, 1.5, 0.5, World.preto)
		em(o, s * 2.05, 0.75, 2.9, 90):disco("Calota", 0, 0, 0, 0.75, 0.5, World.cinzaClaro)
	end
	if faixa then
		o:enfeite("Faixa", -2.13, 2.13, 1.35, 1.6, 1.6, z1, faixa)
	end
end

local function tora(o: Kit.Obra, x: number, y: number, z: number, d: number, comprimento: number)
	o:disco("Tora", x, y, z, d, comprimento, World.marrom, true)
	o:disco("Tora", x, y, z, d * 0.74, comprimento + 0.1, World.betula)
end

local cenas: { [string]: (Kit.Obra) -> () } = {}

function cenas.desempregado(o)
	o:enfeite("Chao", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.lima, GRAMA)
	o:enfeite("Calcada", -3.6, 3.6, 0, 0.12, 0.6, 2.4, World.cinzaClaro)
	Moveis.bancoDePraca(em(o, -1.1, 0.08, 4))
	o:enfeite("Jornal", -2.2, -0.8, 2.05, 2.15, 3.3, 4.3, World.branco)
	o:enfeite("Jornal", -2, -1, 2.15, 2.18, 3.5, 3.8, World.cinza)
	Cenas.manequim(em(o, 2.3, 0.1, 2.6, -8), { camisa = World.cinza, calca = World.azul, sapato = World.branco })
end

function cenas.pescador(o)
	o:enfeite("Agua", -3.6, 0.2, 0.02, 0.12, 0.6, 6.3, World.azulClaro, Enum.Material.Glass)
	o:caixa("Pier", 0.2, 3.6, 0, 0.5, 0.6, 6.3, World.carvalho, TABUA)
	for _, z in { 1, 6 } do
		o:coluna("Estaca", 0.35, z, 0, 1.5, 0.5, World.abeto, false)
	end
	Cenas.manequim(em(o, 2.1, 0.5, 3.4, 12), {
		camisa = World.verde,
		calca = World.arenito,
		colete = World.abeto,
		chapeu = "aba",
		corDoChapeu = World.arenito,
		pele = PELES[3],
		direito = 62,
	})
	o:barra("Vara", Vector3.new(0.7, 3.2, 2), Vector3.new(-2.4, 5.9, 1.5), 0.12, 0.12, World.marrom)
	o:barra("Linha", Vector3.new(-2.4, 5.9, 1.5), Vector3.new(-2.5, 1.1, 1.7), 0.04, 0.04, World.branco)
	-- o peixe na linha
	local p = em(o, -2.5, 0.75, 1.7)
	p:enfeite("Peixe", -0.24, 0.24, -0.45, 0.45, -0.14, 0.14, World.laranja)
	p:enfeite("Peixe", -0.36, 0.36, -0.75, -0.5, -0.08, 0.08, World.laranja)
	o:coluna("Balde", 3, 1.4, 0.5, 1.5, 1, World.cinzaClaro, false)
	o:enfeite("Peixe", 2.8, 3.1, 1.3, 1.9, 1.3, 1.5, World.ciano)
	engradado(o, -1.4, 0.1, 5.2, 2.4, 1.3, 1.6)
	for i = 0, 3 do
		o:enfeite(
			"Peixe",
			-2.3 + i * 0.5,
			-1.95 + i * 0.5,
			1.4,
			1.6,
			4.7,
			5.8,
			if i % 2 == 0 then World.ciano else World.rosa
		)
	end
end

function cenas.lenhador(o)
	o:enfeite("Chao", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.marrom, TERRA)
	for n = 0, 2 do
		for i = 0, 2 - n do
			tora(o, -2.8 + i * 1.2 + n * 0.6, 0.65 + n * 1.04, 4.9, 1.16, 2.6)
		end
	end
	o:coluna("Toco", -1.6, 1.9, 0, 1.1, 1.6, World.marrom)
	o:coluna("Toco", -1.6, 1.9, 1.1, 1.16, 1.3, World.betula, false)
	o:barra("Cabo", Vector3.new(-1.5, 1.2, 1.9), Vector3.new(-0.3, 2.9, 1.7), 0.18, 0.18, World.carvalho)
	o:enfeite("Lamina", -1.75, -1.25, 1, 1.75, 1.78, 2.02, World.pedra)
	-- pinheiro atrás
	o:coluna("Tronco", 2.5, 5.6, 0, 1.6, 0.5, World.marrom, false)
	for i, r in { 1, 0.75, 0.45 } do
		o:enfeite("Folhas", 2.5 - r, 2.5 + r, 0.6 + i * 1.1, 1.7 + i * 1.1, 5.4 - r * 0.7, 5.4 + r, World.folha, GRAMA)
	end
	Cenas.manequim(em(o, 1.6, 0.08, 2.6, 6), {
		camisa = World.vermelho,
		manga = World.vermelho,
		calca = World.azul,
		sapato = World.marrom,
		chapeu = "capacete",
		corDoChapeu = World.laranja,
	})
end

function cenas.fazendeiro(o)
	o:enfeite("Terra", -3.6, 3.6, 0, 0.2, 0.6, 6.3, World.marrom, TERRA)
	for f = 0, 2 do
		local x = -3 + f * 1.3
		o:enfeite("Canteiro", x - 0.4, x + 0.4, 0.2, 0.45, 0.9, 6, World.marrom:Lerp(World.preto, 0.3), TERRA)
		for i = 0, 3 do
			local z = 1.4 + i * 1.3
			if f == 0 then
				o:enfeite("Milho", x - 0.12, x + 0.12, 0.4, 3.4, z - 0.12, z + 0.12, World.folha)
				o:enfeite("Milho", x - 0.5, x + 0.5, 1.6, 1.8, z - 0.12, z + 0.12, World.lima)
				o:enfeite("Milho", x - 0.2, x + 0.2, 2.2, 3, z - 0.3, z, World.amarelo)
			else
				local fruta = if f == 1 then World.vermelho else World.laranja
				o:enfeite("Folhas", x - 0.36, x + 0.36, 0.45, 1, z - 0.36, z + 0.36, World.folha, GRAMA)
				o:enfeite("Fruta", x - 0.18, x + 0.18, 0.75, 1.1, z - 0.48, z - 0.12, fruta)
			end
		end
	end
	o:caixa("Feno", 1.2, 3.5, 0.2, 1.7, 4.6, 6.2, World.amarelo:Lerp(World.arenito, 0.4), GRAMA)
	for _, x in { 1.8, 2.9 } do
		o:enfeite("Corda", x - 0.08, x + 0.08, 0.2, 1.75, 4.55, 6.25, World.marrom)
	end
	Cenas.manequim(em(o, 2.1, 0.2, 2.4), {
		camisa = World.vermelho,
		calca = World.azul,
		colete = World.azul,
		sapato = World.marrom,
		chapeu = "palha",
		corDoChapeu = World.betula,
		pele = PELES[2],
	})
	o:barra("Enxada", Vector3.new(0.45, 0.2, 1.9), Vector3.new(0.45, 5, 1.9), 0.16, 0.16, World.carvalho)
	o:enfeite("Enxada", 0.1, 0.8, 4.9, 5.1, 1.3, 1.9, World.pedra)
end

function cenas.transportador(o)
	-- traseira do caminhão aberta, cheia de caixas
	o:caixa("Bau", -3.6, 0.7, 1, 6, 5.6, 6.35, World.branco)
	o:enfeite("Bau", -3.3, 0.4, 1.3, 5.7, 5.5, 5.62, World.cinza)
	o:enfeite("ParaChoque", -3.6, 0.7, 0.6, 1, 5.3, 6.35, World.cinza)
	for _, x in { -3.2, 0.3 } do
		o:enfeite("Lanterna", x - 0.25, x + 0.25, 0.65, 0.95, 5.22, 5.3, World.vermelho, LUZ)
	end
	local papel = World.betula
	caixote(o, -2.4, 0, 4, 1.7, papel)
	caixote(o, -0.6, 0, 4.2, 1.5, papel)
	caixote(o, -2.3, 1.7, 4.1, 1.4, papel)
	caixote(o, -0.7, 1.5, 4.2, 1.1, papel)
	-- carrinho de mão com duas caixas
	local c = em(o, -1.9, 0, 1.5)
	c:enfeite("Carrinho", -0.7, 0.7, 0.2, 0.32, -0.6, 0.5, World.vermelho)
	for _, x in { -0.6, 0.6 } do
		c:enfeite("Carrinho", x - 0.08, x + 0.08, 0.2, 3.6, 0.45, 0.6, World.vermelho)
		em(c, x, 0.35, 0.8, 90):disco("Roda", 0, 0, 0, 0.7, 0.2, World.preto)
	end
	caixote(c, 0, 0.32, -0.1, 1.05, papel)
	caixote(c, 0, 1.37, -0.05, 0.9, papel)
	Cenas.manequim(em(o, 1.9, 0, 2.8), {
		camisa = World.marrom,
		calca = World.abeto,
		chapeu = "bone",
		corDoChapeu = World.marrom,
		pele = PELES[3],
		direito = 75,
		esquerdo = 75,
	})
	caixote(o, 1.9, 2.6, 1, 1.5, papel)
end

function cenas.taxista(o)
	o:enfeite("Asfalto", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza)
	local c = em(o, -1.4, 0.08, 0)
	frenteDeCarro(c, World.amarelo)
	for i = 0, 7 do
		c:enfeite("Xadrez", -2 + i * 0.5, -1.75 + i * 0.5, 1.92, 1.96, 2 + i % 2 * 0.3, 2.3 + i % 2 * 0.3, World.preto)
	end
	c:enfeite("Taxi", -0.8, 0.8, 3.1, 3.7, 5, 5.5, World.betula, LUZ)
	c:letreiro("TÁXI", 0, 3.4, 5, 1.5, 0.55, World.amarelo, World.preto)
	Cenas.manequim(em(o, 2.4, 0.08, 2.4), {
		camisa = World.branco,
		calca = World.preto,
		colete = World.preto,
		chapeu = "bone",
		corDoChapeu = World.preto,
		direito = 20,
	})
end

function cenas.mecanico(o)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza)
	-- armário de ferramentas e o painel de chaves
	o:caixa("Gaveteiro", -3.5, -0.6, 0, 2.8, 4.8, 6.2, World.vermelho)
	for i = 0, 3 do
		o:enfeite("Gaveta", -3.3, -0.8, 0.2 + i * 0.65, 0.7 + i * 0.65, 4.72, 4.8, World.cinzaClaro)
	end
	o:enfeite("Painel", -3.5, -0.6, 3.2, 5.8, 6.2, 6.35, World.abeto)
	for i = 0, 4 do
		local x = -3.1 + i * 0.52
		o:enfeite("Chave", x - 0.07, x + 0.07, 3.6, 5 - i * 0.2, 6.1, 6.2, World.cinzaClaro)
		o:enfeite("Chave", x - 0.18, x + 0.18, 4.9 - i * 0.2, 5.2 - i * 0.2, 6.1, 6.2, World.cinzaClaro)
	end
	-- motor pendurado na girafa
	o:barra("Girafa", Vector3.new(-0.3, 0.2, 4), Vector3.new(-0.3, 4.9, 4), 0.35, 0.35, World.laranja)
	o:barra("Girafa", Vector3.new(-0.3, 4.8, 4), Vector3.new(-2, 4.9, 2.3), 0.3, 0.3, World.laranja)
	o:enfeite("Corrente", -2.05, -1.95, 2.6, 4.8, 2.25, 2.35, World.preto)
	o:enfeite("Motor", -2.8, -1.2, 1.2, 2.3, 1.7, 2.9, World.pedra)
	o:enfeite("Motor", -2.6, -1.4, 2.3, 2.6, 1.9, 2.7, World.vermelho)
	for i = 0, 2 do
		o:enfeite("Motor", -2.6 + i * 0.5, -2.3 + i * 0.5, 1.4, 2.1, 1.55, 1.7, World.cinza)
	end
	for i = 0, 2 do
		o:coluna("Pneu", 2.7, 5, i * 0.62, i * 0.62 + 0.56, 1.7, World.preto)
	end
	Cenas.manequim(em(o, 1.4, 0.08, 2.5), {
		camisa = World.azul,
		manga = World.azul,
		calca = World.azul,
		chapeu = "bone",
		corDoChapeu = World.vermelho,
		direito = 50,
		pele = PELES[4],
	})
	o:barra("Chave", Vector3.new(-0.05, 2.6, 1), Vector3.new(-0.05, 3.7, 0.7), 0.16, 0.16, World.cinzaClaro)
end

function cenas.minerador(o)
	o:enfeite("Chao", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza, TERRA)
	-- parede de rocha em degraus, com veios
	for i, r in
		{
			{ -3.6, -1.6, 0, 4.4, 4.8 },
			{ -1.6, 0.4, 0, 5.6, 5.3 },
			{ 0.4, 2.2, 0, 4.9, 5 },
			{ 2.2, 3.6, 0, 5.8, 4.6 },
			{ -3.6, 3.6, 4.4, 6, 5.7 },
		}
	do
		local cor = World.pedra:Lerp(World.preto, 0.25 + i % 2 * 0.12)
		o:caixa("Rocha", r[1], r[2], r[3], r[4], r[5], 6.35, cor, Enum.Material.Slate)
	end
	for _, v in
		{
			{ -3, 3.4, 4.8, World.amarelo },
			{ -2.3, 1.2, 4.8, World.preto },
			{ -0.9, 4.2, 5.3, World.terracota },
			{ 1, 3.9, 5, World.amarelo },
			{ 2.9, 4.8, 4.6, World.preto },
			{ 2.8, 2.2, 4.6, World.terracota },
		}
	do
		local x, y, z = v[1] :: number, v[2] :: number, v[3] :: number
		local cor = v[4] :: any
		o:enfeite("Minerio", x - 0.3, x + 0.3, y - 0.24, y + 0.24, z - 0.14, z + 0.1, cor)
		o:enfeite("Minerio", x + 0.2, x + 0.55, y - 0.5, y - 0.2, z - 0.1, z + 0.1, cor)
	end
	-- vagonete no trilho
	for i = 0, 5 do
		o:enfeite("Dormente", -3.4 + i * 0.72, -3.1 + i * 0.72, 0.08, 0.2, 1.3, 3.3, World.abeto)
	end
	for _, z in { 1.7, 2.9 } do
		o:enfeite("Trilho", -3.6, 0.5, 0.2, 0.34, z - 0.07, z + 0.07, World.cinzaClaro)
	end
	o:caixa("Vagonete", -3, -0.8, 0.8, 2, 1.5, 3.1, World.cinza)
	o:enfeite("Vagonete", -3.1, -0.7, 1.9, 2.08, 1.4, 3.2, World.terracota)
	for i, c in { World.amarelo, World.preto, World.amarelo, World.pedra } do
		o:enfeite(
			"Carga",
			-3.3 + i * 0.5,
			-2.75 + i * 0.5,
			1.9,
			2.4 + i % 2 * 0.15,
			1.8 + i % 2 * 0.4,
			2.5 + i % 2 * 0.4,
			c
		)
	end
	for _, x in { -2.5, -1.3 } do
		o:disco("Roda", x, 0.62, 1.6, 0.6, 0.2, World.preto)
	end
	Cenas.manequim(em(o, 1.7, 0.08, 2.6), {
		camisa = World.laranja,
		manga = World.laranja,
		calca = World.cinza,
		colete = World.amarelo,
		chapeu = "capacete",
		corDoChapeu = World.amarelo,
		direito = 40,
	})
	o:enfeite("Lanterna", 1.5, 1.9, 5.45, 5.75, 1.75, 1.9, World.betula, LUZ)
	o:barra("Picareta", Vector3.new(0.25, 0.3, 1.2), Vector3.new(0.25, 3.8, 1.5), 0.18, 0.18, World.carvalho)
	o:enfeite("Picareta", -0.75, 1.25, 3.7, 3.98, 1.4, 1.62, World.cinzaClaro)
end

function cenas.maquinista(o)
	o:enfeite("Brita", -3.6, 3.6, 0, 0.12, 0.6, 6.3, World.pedra, Enum.Material.Pebble)
	for i = 0, 5 do
		o:enfeite("Dormente", -3.4, 0.6, 0.12, 0.28, 0.8 + i * 0.95, 1.2 + i * 0.95, World.abeto)
	end
	for _, x in { -2.6, -0.2 } do
		o:enfeite("Trilho", x - 0.08, x + 0.08, 0.28, 0.46, 0.7, 6.3, World.cinzaClaro)
	end
	-- frente da locomotiva
	local l = em(o, -1.4, 0.46, 0)
	l:caixa("Trem", -1.8, 1.8, 0.5, 5.2, 4, 6.3, World.vermelho)
	l:enfeite("Trem", -1.7, 1.7, 5.2, 5.5, 4.3, 6.3, World.cinza)
	l:enfeite("Trem", -1.83, 1.83, 1.5, 2, 3.95, 6.3, World.amarelo)
	l:enfeite("Vidro", -1.5, -0.1, 3.3, 4.7, 3.9, 4, World.vidroEscuro)
	l:enfeite("Vidro", 0.1, 1.5, 3.3, 4.7, 3.9, 4, World.vidroEscuro)
	l:enfeite("Farol", -0.35, 0.35, 2.4, 2.9, 3.88, 4, World.betula, LUZ)
	for _, x in { -1.3, 1.3 } do
		l:enfeite("Farol", x - 0.25, x + 0.25, 1, 1.35, 3.88, 4, World.betula, LUZ)
	end
	l:enfeite("Limpa", -1.8, 1.8, 0, 0.6, 3.6, 4.4, World.preto)
	Cenas.manequim(em(o, 1.9, 0.12, 2.5), {
		camisa = World.azul,
		manga = World.azul,
		calca = World.cinza,
		chapeu = "quepe",
		corDoChapeu = World.azul,
		gravata = World.vermelho,
		pele = PELES[2],
	})
	-- sinal de cruzamento
	o:coluna("Sinal", 3.2, 5.4, 0, 5.6, 0.25, World.branco, false)
	for _, x in { 2.8, 3.6 } do
		o:disco("Sinal", x, 4.3, 5.2, 0.7, 0.2, World.preto)
		o:disco("Sinal", x, 4.3, 5.1, 0.45, 0.2, World.vermelho)
	end
end

function cenas.promoter(o)
	o:enfeite("Pista", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.preto)
	local cores = { World.magenta, World.ciano, World.amarelo, World.roxo }
	for i = 0, 5 do
		for k = 0, 1 do
			local x, z = -3 + i * 1.2, 0.9 + k * 0.9
			o:enfeite("Pista", x - 0.55, x + 0.55, 0.08, 0.14, z - 0.4, z + 0.4, cores[(i + k) % 4 + 1], LUZ)
		end
	end
	for _, x in { -2.9, 2.9 } do
		o:caixa("Som", x - 0.75, x + 0.75, 0, 4.4, 4.9, 6.2, World.cinza)
		for i, y in { 1.1, 2.6 } do
			o:disco("Som", x, y, 4.86, 1.2, 0.12, World.preto)
			o:disco("Som", x, y, 4.8, 0.5, 0.12, cores[i])
		end
		o:disco("Som", x, 3.8, 4.86, 0.6, 0.12, World.preto)
	end
	Cenas.manequim(em(o, 0, 0.08, 4.8), {
		camisa = World.preto,
		calca = World.preto,
		colete = World.magenta,
		direito = 58,
		esquerdo = 95,
		pele = PELES[3],
	})
	o:enfeite("Fone", -0.78, -0.6, 4.7, 5.2, 4.55, 5.05, World.ciano, LUZ)
	o:enfeite("Fone", 0.6, 0.78, 4.7, 5.2, 4.55, 5.05, World.ciano, LUZ)
	-- mesa do DJ
	o:caixa("Mesa", -2, 2, 0, 2.7, 2.8, 3.8, World.cinza)
	o:enfeite("Mesa", -1.8, 1.8, 0.5, 2.3, 2.74, 2.8, World.roxo, LUZ)
	for _, x in { -1.2, 1.2 } do
		o:coluna("Disco", x, 3.3, 2.7, 2.8, 0.85, World.preto, false)
		o:coluna("Disco", x, 3.3, 2.8, 2.84, 0.3, World.vermelho, false)
	end
	for i = 0, 3 do
		o:enfeite("Botao", -0.45 + i * 0.26, -0.3 + i * 0.26, 2.7, 2.82, 3, 3.5, cores[i + 1], LUZ)
	end
end

function cenas.medico(o)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.branco)
	-- maca, soro e monitor
	o:caixa("Maca", -3.3, -0.1, 1.6, 1.9, 2.4, 4.2, World.cinzaClaro)
	o:enfeite("Maca", -3.2, -0.2, 1.9, 2.25, 2.5, 4.1, World.branco)
	o:enfeite("Lencol", -2.2, -0.15, 2.2, 2.32, 2.42, 4.18, World.azulClaro)
	o:enfeite("Travesseiro", -3.1, -2.4, 2.25, 2.5, 2.7, 3.9, World.branco)
	for _, x in { -3, -0.4 } do
		for _, z in { 2.6, 4 } do
			o:enfeite("Pe", x - 0.07, x + 0.07, 0.3, 1.6, z - 0.07, z + 0.07, World.cinza)
			o:disco("Roda", x, 0.25, z, 0.36, 0.14, World.preto)
		end
	end
	o:coluna("Soro", -3.2, 4.9, 0, 5, 0.12, World.cinzaClaro, false)
	o:enfeite("Soro", -3.4, -2.8, 4.9, 5, 4.85, 4.95, World.cinzaClaro)
	o:enfeite("Soro", -3.05, -2.65, 3.9, 4.8, 4.8, 5, World.vidro)
	o:caixa("Monitor", -1.6, 0, 0, 2.6, 5.2, 6.2, World.branco)
	o:enfeite("Monitor", -1.7, 0.1, 2.6, 4, 5.5, 6.1, World.cinza)
	o:enfeite("Monitor", -1.55, -0.05, 2.75, 3.85, 5.42, 5.5, World.preto)
	for i, y in { 3.2, 3.7, 2.95, 3.3 } do
		o:enfeite("Pulso", -1.75 + i * 0.34, -1.45 + i * 0.34, y, y + 0.1, 5.36, 5.42, World.lima, LUZ)
	end
	o:caixa("Armario", 1, 3.5, 0, 5.4, 5.3, 6.3, World.branco)
	o:enfeite("Cruz", 2.05, 2.45, 3.1, 4.7, 5.22, 5.3, World.verde)
	o:enfeite("Cruz", 1.45, 3.05, 3.7, 4.1, 5.2, 5.3, World.verde)
	Cenas.manequim(em(o, 1.7, 0.08, 2.5), {
		camisa = World.branco,
		manga = World.branco,
		calca = World.ciano,
		sapato = World.branco,
		direito = 45,
		pele = PELES[4],
	})
	local j = em(o, 1.7, 0.08, 2.5)
	j:enfeite("Jaleco", -1.03, 1.03, 1.2, 2.3, -0.54, 0.54, World.branco)
	j:enfeite("Estetoscopio", -0.4, -0.28, 3, 4.1, -0.58, -0.5, World.preto)
	j:enfeite("Estetoscopio", 0.28, 0.4, 3, 4.1, -0.58, -0.5, World.preto)
	j:enfeite("Estetoscopio", -0.4, 0.4, 2.9, 3.02, -0.58, -0.5, World.preto)
	j:enfeite("Prancheta", -1.9, -1, 2.3, 3.4, -1.7, -1.6, World.marrom)
	j:enfeite("Prancheta", -1.82, -1.08, 2.36, 3.3, -1.76, -1.7, World.branco)
end

function cenas.jornalista(o)
	-- banca com pilhas de jornal
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinzaClaro)
	o:caixa("Banca", -3.5, 0.3, 0, 1.6, 4.6, 6.2, World.azul)
	o:caixa("Banca", -3.5, 0.3, 1.6, 5.4, 5.9, 6.3, World.azul)
	o:enfeite("Banca", -3.7, 0.5, 5.3, 5.6, 4.4, 6.3, World.azul:Lerp(World.preto, 0.3))
	o:letreiro("JORNAL", -1.6, 4.75, 5.9, 3.2, 0.9, World.branco, World.preto)
	for i = 0, 2 do
		local x = -2.9 + i * 1.2
		o:enfeite("Jornais", x - 0.45, x + 0.45, 1.6, 2 + i % 2 * 0.25, 4.8, 5.8, World.branco)
		o:enfeite("Jornais", x - 0.4, x + 0.4, 2.8, 4, 5.8, 5.9, World.branco)
		o:enfeite("Manchete", x - 0.34, x + 0.34, 3.65, 3.85, 5.74, 5.8, World.preto)
		o:enfeite("Foto", x - 0.34, x + 0.34, 3, 3.5, 5.74, 5.8, World.cinzaClaro)
	end
	-- câmera no tripé
	local t = Vector3.new(-1.9, 3.3, 2.4)
	for _, d in { Vector3.new(-0.7, -3.2, -0.5), Vector3.new(0.7, -3.2, -0.5), Vector3.new(0, -3.2, 0.8) } do
		o:barra("Tripe", t, t + d, 0.12, 0.12, World.preto)
	end
	o:enfeite("Camera", -2.4, -1.4, 3.3, 4.2, 1.9, 3.2, World.cinza)
	o:disco("Lente", -1.9, 3.75, 1.75, 0.6, 0.4, World.preto)
	o:enfeite("Camera", -1.5, -1.38, 4, 4.12, 1.86, 1.9, World.vermelho, LUZ)
	Cenas.manequim(em(o, 1.9, 0.08, 2.7), {
		camisa = World.azulClaro,
		calca = World.arenito,
		colete = World.abeto,
		direito = 105,
	})
	o:barra("Microfone", Vector3.new(0.45, 3.5, 0.75), Vector3.new(0.45, 4.5, 0.75), 0.18, 0.18, World.preto)
	o:enfeite("Microfone", 0.2, 0.7, 4.4, 4.9, 0.5, 1, World.vermelho)
end

function cenas.advogado(o)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.abeto, TABUA)
	Moveis.estante(em(o, 0, 0.08, 5.6), 7, 5.6, World.marrom)
	-- mesa com a balança e o martelo
	o:caixa("Mesa", -3.4, 0, 2.2, 2.6, 2.2, 4, World.marrom)
	for _, x in { -3.2, -0.6 } do
		o:enfeite("Mesa", x, x + 0.4, 0, 2.2, 2.4, 3.8, World.marrom)
	end
	o:enfeite("Balanca", -2.9, -1.9, 2.6, 2.75, 2.8, 3.4, World.latao)
	o:enfeite("Balanca", -2.46, -2.34, 2.75, 4.7, 3.04, 3.16, World.latao)
	o:enfeite("Balanca", -3.3, -1.5, 4.55, 4.68, 3.04, 3.16, World.latao)
	for _, x in { -3.2, -1.6 } do
		o:enfeite("Balanca", x - 0.03, x + 0.03, 3.6, 4.6, 3.07, 3.13, World.latao)
		o:coluna("Balanca", x, 3.1, 3.5, 3.62, 0.8, World.latao, false)
	end
	o:enfeite("Martelo", -1.1, -0.5, 2.6, 2.75, 2.6, 3.2, World.abeto)
	o:enfeite("Martelo", -1, -0.6, 2.75, 3.1, 2.5, 3.3, World.abeto)
	o:enfeite("Processo", -1.3, -0.4, 2.6, 2.66, 3.4, 3.9, World.branco)
	Cenas.manequim(em(o, 1.8, 0.08, 2.4), {
		camisa = World.cinza,
		manga = World.cinza,
		calca = World.cinza,
		gravata = World.vermelho,
		pele = PELES[2],
	})
	o:enfeite("Maleta", 2.9, 3.35, 0.7, 1.9, 1.6, 3.2, World.marrom)
	o:enfeite("Maleta", 3, 3.25, 1.9, 2.05, 2.1, 2.7, World.latao)
end

function cenas.professor(o)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.carvalho, TABUA)
	o:enfeite("Lousa", -3.5, 1.4, 2.4, 5.8, 6.1, 6.35, World.carvalho)
	o:enfeite("Lousa", -3.3, 1.2, 2.6, 5.6, 6, 6.15, World.verde:Lerp(World.preto, 0.5))
	o:letreiro("2 + 2 = 4", -1.05, 4.7, 6.06, 3.6, 1, World.verde:Lerp(World.preto, 0.5), World.branco)
	for i, w in { 3.2, 2.4 } do
		o:enfeite("Giz", 0.9 - w, 0.9, 3.9 - i * 0.45, 3.98 - i * 0.45, 5.94, 6, World.branco)
	end
	o:caixa("Mesa", -3.4, 0, 2.1, 2.45, 2.4, 4.1, World.carvalho)
	for _, x in { -3.3, -0.4 } do
		o:enfeite("Mesa", x, x + 0.3, 0, 2.1, 2.6, 3.9, World.cinza)
	end
	for i, c in { World.vermelho, World.azul, World.verde } do
		o:enfeite("Livro", -1.5 + i * 0.06, -0.3 - i * 0.05, 2.15 + i * 0.3, 2.42 + i * 0.3, 2.7, 3.6, c)
	end
	o:enfeite("Maca", -1, -0.7, 3.35, 3.65, 3, 3.3, World.vermelho)
	-- globo
	o:coluna("Globo", -2.6, 3.2, 2.45, 2.6, 0.9, World.latao, false)
	o:enfeite("Globo", -2.66, -2.54, 2.6, 2.9, 3.14, 3.26, World.latao)
	o:enfeite("Globo", -3.1, -2.1, 2.9, 3.9, 2.7, 3.7, World.azulClaro)
	o:enfeite("Globo", -3.13, -2.6, 3.2, 3.7, 2.67, 3.3, World.lima)
	o:enfeite("Globo", -2.5, -2.07, 3, 3.4, 2.9, 3.73, World.lima)
	Cenas.manequim(em(o, 2, 0.08, 2.8), {
		camisa = World.branco,
		calca = World.marrom,
		colete = World.terracota,
		gravata = World.azul,
		cabelo = World.cinzaClaro,
		direito = 70,
	})
	o:enfeite("Livro", 0.1, 1.1, 3.2, 3.4, 0.6, 1.4, World.azul)
	o:enfeite("Livro", 0.15, 1.05, 3.4, 3.48, 0.65, 1.35, World.branco)
end

function cenas.aposentado(o)
	o:enfeite("Areia", -3.6, 3.6, 0, 0.14, 0.6, 6.3, World.arenito, Enum.Material.Sand)
	o:enfeite("Mar", -3.6, 3.6, 0.1, 2.4, 6.2, 6.35, World.azulClaro)
	-- espreguiçadeira
	local c = em(o, -1.6, 0.14, 2.9)
	c:caixa("Cadeira", -1, 1, 0.9, 1.15, -1.6, 1, World.vermelho)
	c:barra("Cadeira", Vector3.new(0, 1, 0.9), Vector3.new(0, 3.1, 2.3), 2, 0.22, World.branco)
	for _, x in { -0.9, 0.9 } do
		for _, z in { -1.4, 0.9 } do
			c:enfeite("Pe", x - 0.1, x + 0.1, 0, 0.95, z - 0.1, z + 0.1, World.carvalho)
		end
	end
	-- guarda-sol e coqueiro
	o:coluna("GuardaSol", -2.1, 4.4, 0, 5.2, 0.16, World.branco, false)
	P.casca(em(o, -2.1, 0, 4.4), { { 1.6, 4.7 }, { 0, 5.7 } }, 8, 0.1, World.laranja)
	o:barra("Coqueiro", Vector3.new(3.1, 0, 5.4), Vector3.new(2.6, 4.9, 5.5), 0.5, 0.5, World.marrom)
	for i = 0, 5 do
		local a = i * math.pi / 3
		local topo = Vector3.new(2.6, 5, 5.3)
		o:barra("Palma", topo, topo + Vector3.new(math.cos(a) * 1.3, -0.5, math.sin(a) * 0.9), 0.5, 0.12, World.folha)
	end
	o:coluna("Mesinha", 0.1, 1.6, 0.14, 1.4, 1, World.carvalho, false)
	o:coluna("Copo", 0.1, 1.6, 1.4, 2, 0.36, World.laranja, false)
	o:enfeite("Canudo", 0.16, 0.22, 1.9, 2.4, 1.6, 1.66, World.branco)
	Cenas.manequim(em(o, 1.9, 0.14, 2.6), {
		camisa = World.amarelo,
		calca = World.ciano,
		sapato = World.arenito,
		chapeu = "palha",
		corDoChapeu = World.betula,
		cabelo = World.branco,
		direito = 60,
	})
end

function cenas.policial(o)
	o:enfeite("Asfalto", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza)
	local c = em(o, -1.4, 0.08, 0)
	frenteDeCarro(c, World.branco, World.azul)
	c:enfeite("Giroflex", -1.3, 1.3, 3.1, 3.25, 5, 5.6, World.preto)
	c:enfeite("Giroflex", -1.2, -0.15, 3.25, 3.6, 5.05, 5.55, World.vermelho, LUZ)
	c:enfeite("Giroflex", 0.15, 1.2, 3.25, 3.6, 5.05, 5.55, World.azulClaro, LUZ)
	c:letreiro("POLÍCIA", 0, 1.2, 1.1, 1.7, 0.42, World.azul, World.branco)
	Cenas.manequim(em(o, 2.3, 0.08, 2.4), {
		camisa = World.azul,
		manga = World.azul,
		calca = World.preto,
		colete = World.preto,
		chapeu = "quepe",
		corDoChapeu = World.azul,
		pele = PELES[3],
	})
	local m = em(o, 2.3, 0.08, 2.4)
	m:enfeite("Distintivo", 0.3, 0.7, 3.2, 3.65, -0.68, -0.6, World.latao)
	m:enfeite("Radio", -0.8, -0.5, 3.1, 3.7, -0.72, -0.6, World.cinza)
	for _, z in { 1.2, 5.2 } do
		o:coluna("Cone", 3.4, z, 0, 0.7, 0.5, World.laranja, false)
		o:coluna("Cone", 3.4, z, 0.7, 1.2, 0.3, World.branco, false)
	end
end

function cenas.politico(o)
	o:enfeite("Tapete", -3.6, 3.6, 0, 0.1, 0.6, 6.3, World.azul, Enum.Material.Fabric)
	-- fundo com cortina, brasão e bandeiras
	for i = 0, 11 do
		local x = -3.3 + i * 0.6
		o:enfeite(
			"Cortina",
			x - 0.3,
			x + 0.3,
			0,
			6,
			6 + i % 2 * 0.12,
			6.35,
			World.azul:Lerp(World.preto, 0.2 + i % 2 * 0.15)
		)
	end
	o:disco("Brasao", 0, 4.9, 5.95, 1.7, 0.12, World.latao)
	o:disco("Brasao", 0, 4.9, 5.88, 1.3, 0.12, World.verde)
	for _, b in { { -2.8, World.verde }, { 2.8, World.azul } } do
		local x = b[1] :: number
		o:coluna("Mastro", x, 5.2, 0, 5.8, 0.16, World.latao, false)
		o:enfeite("Bandeira", x - 0.7, x + 0.7, 2.6, 5.4, 5.05, 5.15, b[2] :: any)
		o:enfeite("Bandeira", x - 0.35, x + 0.35, 3.7, 4.4, 5, 5.05, World.amarelo)
	end
	Cenas.manequim(em(o, 0, 0.1, 4), {
		camisa = World.preto,
		manga = World.preto,
		calca = World.preto,
		gravata = World.azulClaro,
		cabelo = World.cinza,
		direito = 100,
		esquerdo = 55,
	})
	local v = em(o, 0, 0.1, 4)
	v:enfeite("Faixa", -0.7, -0.35, 2.4, 4.08, -0.6, -0.5, World.verde)
	v:enfeite("Faixa", -0.35, -0.2, 2.4, 4.08, -0.6, -0.5, World.amarelo)
	-- púlpito com microfones
	o:caixa("Pulpito", -1.3, 1.3, 0, 2.8, 1.8, 2.7, World.marrom)
	o:caixa("Pulpito", -1.6, 1.6, 2.8, 3, 1.6, 2.9, World.abeto)
	o:disco("Pulpito", 0, 1.6, 1.76, 1.3, 0.1, World.latao)
	for _, x in { -0.35, 0.35 } do
		o:barra("Microfone", Vector3.new(x, 3, 2.1), Vector3.new(x * 0.5, 3.7, 2.7), 0.08, 0.08, World.preto)
	end
end

function cenas.contrabandista(o)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza:Lerp(World.preto, 0.4))
	engradado(o, -2.3, 0, 4.9, 2.4, 2, 2)
	engradado(o, 0.2, 0, 5.1, 2.2, 1.8, 1.8)
	engradado(o, -1.3, 2, 5, 2.3, 1.7, 1.8)
	-- engradado aberto, com os aparelhos piratas
	o:caixa("Engradado", -3.2, -0.5, 0, 1.4, 1.4, 3, World.carvalho, TABUA)
	o:enfeite("Palha", -3, -0.7, 1.35, 1.5, 1.6, 2.8, World.betula, GRAMA)
	for i = 0, 3 do
		local x = -2.8 + i * 0.6
		o:enfeite("Aparelho", x - 0.2, x + 0.2, 1.4, 2.2, 2, 2.12, World.preto)
		o:enfeite("Aparelho", x - 0.16, x + 0.16, 1.5, 2.12, 1.96, 2, World.azulClaro, LUZ)
	end
	em(o, -1.85, 0, 3.4):barra("Tampa", Vector3.new(0, 0.2, 0), Vector3.new(0, 2.3, 0.5), 2.6, 0.14, World.abeto)
	-- máquina de embalar
	o:caixa("Maquina", 1.6, 3.5, 0, 2.6, 4.8, 6.2, World.cinzaClaro)
	o:enfeite("Maquina", 1.8, 3.3, 2.6, 3.8, 5.2, 6.2, World.terracota)
	o:enfeite("Maquina", 2, 2.5, 1.8, 2.2, 4.74, 4.8, World.vermelho, LUZ)
	o:enfeite("Maquina", 2.7, 3.2, 1.8, 2.2, 4.74, 4.8, World.lima, LUZ)
	o:enfeite("Fio", 0.96, 1.04, 5.3, 6.4, 3.4, 3.48, World.preto)
	o:enfeite("Lampada", 0.8, 1.2, 4.9, 5.3, 3.24, 3.64, World.amarelo, LUZ)
	Cenas.manequim(em(o, 1.7, 0.08, 2.4), {
		camisa = World.cinza,
		manga = World.cinza,
		calca = World.preto,
		colete = World.marrom,
		chapeu = "bone",
		corDoChapeu = World.preto,
		direito = 55,
	})
	caixote(o, 0.3, 2.3, 1, 0.8, World.betula, World.vermelho)
end

function cenas.assaltante(o)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza)
	-- cofre arrombado
	o:caixa("Cofre", -3.4, 0, 0, 3.8, 4.7, 6.3, World.cinza)
	o:enfeite("Cofre", -3.1, -0.3, 0.3, 3.5, 4.62, 4.72, World.preto)
	o:enfeite("Prateleira", -3.1, -0.3, 1.8, 1.95, 4.5, 4.7, World.cinzaClaro)
	for i = 0, 3 do
		local x = -2.8 + i * 0.66
		o:enfeite("Barra", x, x + 0.5, 1.95, 2.25, 4.35, 4.68, World.amarelo)
		o:enfeite("Notas", x, x + 0.5, 0.3, 0.8 + i % 2 * 0.3, 4.35, 4.68, World.lima)
	end
	local p = o:em(CFrame.new(0, 0, 4.7) * CFrame.Angles(0, math.rad(68), 0))
	p:enfeite("Porta", 0, 3, 0.2, 3.6, -0.4, 0, World.pedra)
	p:disco("Porta", 1.5, 1.9, -0.5, 1.1, 0.2, World.latao)
	-- sacos de dinheiro
	for _, s in { { -2.4, 2.6, 1.5 }, { -1, 2, 1.2 } } do
		local x, z, t = s[1], s[2], s[3]
		o:enfeite("Saco", x - t / 2, x + t / 2, 0.08, t * 0.9, z - t / 2, z + t / 2, World.betula)
		o:enfeite("Saco", x - t / 4, x + t / 4, t * 0.9, t * 1.2, z - t / 4, z + t / 4, World.betula)
		o:letreiro("$", x, t * 0.48, z - t / 2 + 0.3, t * 0.7, t * 0.7, World.betula, World.verde)
	end
	for i = 0, 4 do
		local n = em(o, -3 + i * 0.9, 0.1, 1 + i % 2 * 0.5, i * 40)
		n:enfeite("Nota", -0.35, 0.35, 0, 0.04, -0.18, 0.18, World.lima)
	end
	Cenas.manequim(em(o, 2.2, 0.08, 2.3), {
		camisa = World.preto,
		manga = World.preto,
		calca = World.cinza,
		chapeu = "touca",
		corDoChapeu = World.preto,
		direito = 30,
	})
	o:enfeite("Mochila", 1.4, 3, 2.5, 4.1, 2.8, 3.5, World.marrom)
end

function cenas.assassino(o)
	-- beco escuro: parede de tijolo, poste e o quadro de contratos
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.preto:Lerp(World.cinza, 0.5))
	local tijolo = World.tijolo:Lerp(World.preto, 0.55)
	o:enfeite("Parede", -3.6, 3.6, 0, 6, 6.1, 6.35, tijolo)
	for i = 0, 6 do
		o:enfeite("Junta", -3.6, 3.6, 0.6 + i * 0.8, 0.66 + i * 0.8, 6.06, 6.1, tijolo:Lerp(World.preto, 0.4))
	end
	o:enfeite("Quadro", -3.3, 0.3, 2.2, 5.3, 5.9, 6.06, World.abeto)
	o:letreiro("CONTRATOS", -1.5, 4.9, 5.9, 3, 0.6, World.abeto, World.branco)
	for i = 0, 2 do
		local x = -2.7 + i * 1.2
		o:enfeite("Contrato", x - 0.48, x + 0.48, 2.7, 4.4, 5.8, 5.9, World.arenito)
		o:enfeite("Silhueta", x - 0.18, x + 0.18, 3.7, 4.1, 5.74, 5.8, World.preto)
		o:enfeite("Silhueta", x - 0.32, x + 0.32, 3.2, 3.68, 5.74, 5.8, World.preto)
		o:enfeite("Preco", x - 0.34, x + 0.34, 2.85, 3, 5.74, 5.8, World.vermelho)
	end
	o:coluna("Poste", 3.2, 5.2, 0, 5.6, 0.25, World.preto, false)
	o:enfeite("Poste", 2, 3.3, 5.5, 5.7, 5.1, 5.3, World.preto)
	o:enfeite("Lampada", 1.9, 2.5, 5.2, 5.5, 4.95, 5.45, World.amarelo, LUZ)
	o:caixa("Lixeira", -3.3, -1.4, 0, 1.7, 3.4, 4.8, World.verde:Lerp(World.preto, 0.4))
	o:enfeite("Lixeira", -3.4, -1.3, 1.7, 1.9, 3.3, 4.9, World.preto)
	Cenas.manequim(em(o, 1.1, 0.08, 2.4), {
		camisa = World.preto,
		manga = World.preto,
		calca = World.preto,
		gravata = World.vermelho,
		chapeu = "aba",
		corDoChapeu = World.preto,
		pele = PELES[1],
	})
	local m = em(o, 1.1, 0.08, 2.4)
	m:enfeite("Sobretudo", -1.06, 1.06, 0.9, 2.3, -0.2, 0.62, World.preto)
	m:enfeite("Maleta", -2.7, -1.1, 0.6, 1.6, -0.3, 0.2, World.cinza)
	m:enfeite("Maleta", -2.1, -1.7, 1.6, 1.8, -0.15, 0.05, World.latao)
end

-- Lugar reservado: a silhueta de quem ainda vai chegar.
function Cenas.reserva(o: Kit.Obra)
	local sombra = World.cinza:Lerp(World.preto, 0.5)
	o:enfeite("Piso", -3.6, 3.6, 0, 0.08, 0.6, 6.3, World.cinza)
	local m = em(o, 0, 0.08, 3)
	Cenas.manequim(m, {
		camisa = sombra,
		manga = sombra,
		calca = sombra,
		sapato = sombra,
		pele = sombra,
		cabelo = sombra,
	})
	m:letreiro("?", 0, 3.1, -0.5, 1.7, 1.7, sombra, World.amarelo)
	engradado(o, -2.5, 0.08, 5, 1.9, 1.7, 1.9)
	engradado(o, 2.4, 0.08, 5.1, 2, 2.2, 1.8)
end

-- O piloto fica no palco do meio do saguão, visto por todos os lados.
function cenas.piloto(o)
	Cenas.manequim(o, {
		camisa = World.branco,
		calca = World.preto,
		gravata = World.preto,
		chapeu = "quepe",
		corDoChapeu = World.preto,
		direito = 8,
		pele = PELES[2],
	})
	for _, x in { -1.45, 1.45 } do
		o:enfeite("Galao", x - 0.45, x + 0.45, 3.95, 4.1, -0.3, 0.3, World.amarelo)
	end
	o:enfeite("Asas", 0.25, 0.85, 3.45, 3.6, -0.58, -0.5, World.amarelo)
	o:caixa("Mala", 2, 3.3, 0.25, 2.2, -0.5, 0.4, World.preto)
	o:enfeite("Mala", 2.4, 2.9, 2.2, 3.1, 0.1, 0.2, World.cinza)
end

-- Avião a jato executivo de 18 studs, pendurado no teto. Nariz em -Z.
function Cenas.aviao(o: Kit.Obra, y1: number)
	local ouro = World.amarelo:Lerp(World.latao, 0.35)
	o:disco("Aviao", 0, 0, 0.5, 2.6, 11, World.branco)
	o:disco("Aviao", 0, 0, -5.8, 2.2, 1.6, World.branco)
	o:disco("Aviao", 0, -0.1, -7.2, 1.5, 1.4, World.branco)
	o:disco("Aviao", 0, -0.2, -8.2, 0.8, 0.8, ouro)
	o:disco("Aviao", 0, 0.2, 7, 1.9, 2.4, World.branco)
	o:disco("Aviao", 0, 0.35, 8.8, 1.2, 1.6, World.branco)
	o:enfeite("Vidro", -0.8, 0.8, 0.35, 1.05, -6.7, -5.4, World.vidroEscuro)
	for _, s in { -1, 1 } do
		o:enfeite("Faixa", s * 1.3 - 0.06, s * 1.3 + 0.06, -0.3, 0, -4.8, 6, ouro)
		for i = 0, 6 do
			o:enfeite(
				"Janela",
				s * 1.2 - 0.12,
				s * 1.2 + 0.12,
				0.2,
				0.65,
				-3.8 + i * 1.2,
				-3.3 + i * 1.2,
				World.vidroEscuro
			)
		end
		o:barra("Asa", Vector3.new(s * 1, -0.7, -0.6), Vector3.new(s * 9, 0.1, 3), 3, 0.25, World.branco)
		o:enfeite("Asa", s * 9 - 0.12, s * 9 + 0.12, 0, 1.3, 1.8, 4.2, ouro)
		o:disco("Turbina", s * 1.9, 0.7, 5, 1.2, 2.8, World.cinzaClaro)
		o:disco("Turbina", s * 1.9, 0.7, 3.58, 0.9, 0.1, World.preto)
		o:barra("Leme", Vector3.new(0, 3.9, 8.8), Vector3.new(s * 3.2, 4, 9.8), 1.5, 0.2, World.branco)
		o:enfeite("Cabo", s * 3 - 0.04, s * 3 + 0.04, -0.4, y1, 0.8, 0.88, World.cinza)
	end
	o:barra("Leme", Vector3.new(0, 0.8, 7.6), Vector3.new(0, 4, 9.2), 0.25, 2.2, ouro)
end

Cenas.LISTA = cenas

return Cenas
