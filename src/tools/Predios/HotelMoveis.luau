--!strict
-- Peças do Hotel (VOX-29): cores, móveis dos quartos e do restaurante, palmeira, carro parado
-- e as coisas da piscina. Os jogos do terraço ficam em HotelJogos.
-- Cada função recebe a obra já no lugar: origem no piso, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TECIDO = Enum.Material.Fabric
local LENHO = Enum.Material.Wood
local GRAMA = Enum.Material.Grass

local M = {}

M.CREME = World.quartzo:Lerp(World.arenito, 0.3)
M.PAREDE = World.quartzo:Lerp(World.arenito, 0.16)
M.VINHO = World.vermelho:Lerp(World.preto, 0.35)
M.OURO = World.latao
M.MADEIRA = World.marrom
M.BRANCO = World.quartzo

local em = P.em

-- Placa pequena de parede.
function M.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, M.VINHO, World.quartzo)
end

-- Texto pintado no chão; graus 0: lê-se olhando para -Z.
function M.pintar(
	o: Kit.Obra,
	texto: string,
	x: number,
	y: number,
	z: number,
	larg: number,
	alt: number,
	graus: number,
	fundo: Color3,
	letra: Color3
)
	local p = o:enfeite("Pintura", -alt / 2, alt / 2, 0, 0.05, -larg / 2, larg / 2, fundo)
	p.CFrame = o.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus - 90), 0)
	Pecas.escrever(p, texto, letra, { Enum.NormalId.Top })
end

---------------------------------------------------------------------------------------------
-- Quartos

-- Cama de casal: cabeceira em +Z.
function M.cama(o: Kit.Obra, largura: number, manta: Color3)
	local m = largura / 2
	o:caixa("Cama", -m, m, 0.4, 1.4, -3.7, 3.7, M.MADEIRA, LENHO)
	o:caixa("Colchao", -m + 0.1, m - 0.1, 1.4, 2.4, -3.6, 3.6, World.branco)
	o:enfeite("Lencol", -m, m, 1.3, 2.55, -3.68, 1.5, World.quartzo, TECIDO)
	o:enfeite("Manta", -m - 0.05, m + 0.05, 1.2, 2.62, -3.75, -1.2, manta, TECIDO)
	for _, s in { -1, 1 } do
		o:enfeite("Travesseiro", s * m * 0.5 - 1.15, s * m * 0.5 + 1.15, 2.4, 3, 1.9, 3.3, World.branco)
	end
	o:enfeite("Almofada", -0.8, 0.8, 2.5, 3.3, 1.2, 1.7, manta)
	o:caixa("Cabeceira", -m - 2.4, m + 2.4, 0, 5.2, 3.7, 4, M.MADEIRA, LENHO)
	o:enfeite("Estofado", -m, m, 2.4, 4.9, 3.55, 3.7, manta:Lerp(World.quartzo, 0.55), TECIDO)
end

function M.criado(o: Kit.Obra)
	o:caixa("Criado", -1, 1, 0.3, 2.3, -0.9, 0.9, M.MADEIRA, LENHO)
	o:enfeite("Puxador", -0.3, 0.3, 1.5, 1.65, -1, -0.9, M.OURO)
	o:enfeite("Abajur", -0.12, 0.12, 2.3, 3.4, -0.12, 0.12, M.OURO)
	o:enfeite("Abajur", -0.55, 0.55, 3.3, 4.3, -0.55, 0.55, World.betula, Mat.light)
end

-- Guarda-roupa encostado em +Z, com uma porta aberta mostrando os cabides.
function M.guardaRoupa(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:caixa("GuardaRoupa", -m, m, 0, 8.4, 0.7, 1.1, M.MADEIRA, LENHO)
	o:caixa("GuardaRoupa", -m, -m + 0.25, 0, 8.4, -1, 0.7, M.MADEIRA, LENHO)
	o:caixa("GuardaRoupa", m - 0.25, m, 0, 8.4, -1, 0.7, M.MADEIRA, LENHO)
	o:caixa("GuardaRoupa", -m + 0.25, m - 0.25, 8.1, 8.4, -1, 0.7, M.MADEIRA, LENHO)
	o:caixa("GuardaRoupa", -m + 0.25, m - 0.25, 0, 0.5, -1, 0.7, M.MADEIRA, LENHO)
	o:caixa("Porta", 0, m - 0.25, 0.5, 8.1, -1, -0.8, M.MADEIRA:Lerp(World.carvalho, 0.35), LENHO)
	o:enfeite("Puxador", 0.2, 0.35, 3.6, 5, -1.15, -1, M.OURO)
	o:enfeite("Cabideiro", -m + 0.25, 0, 7.2, 7.35, -0.1, 0.05, M.OURO)
	for i, cor in { World.branco, M.VINHO, World.azul } do
		local x = -m + 0.2 + i * (m - 0.4) / 3.4
		o:enfeite("Roupa", x - 0.12, x + 0.12, 3.6, 7.1, -0.7, 0.5, cor, TECIDO)
	end
end

-- Baú do quarto (os itens de quem aluga).
function M.bau(o: Kit.Obra)
	o:caixa("Bau", -1.7, 1.7, 0, 1.5, -0.9, 0.9, World.carvalho, LENHO)
	o:caixa("Bau", -1.75, 1.75, 1.5, 2.1, -0.95, 0.95, M.MADEIRA, LENHO)
	for _, x in { -1.2, 1.2 } do
		o:enfeite("Cinta", x - 0.15, x + 0.15, 0, 2.15, -1, 1, M.OURO)
	end
	o:enfeite("Fecho", -0.3, 0.3, 1.1, 1.8, -1.05, -0.95, M.OURO)
end

-- Cômoda com TV na parede de +Z.
function M.comodaComTv(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:caixa("Comoda", -m, m, 0.3, 2.8, -0.9, 0.8, M.MADEIRA, LENHO)
	o:enfeite("Tampo", -m - 0.1, m + 0.1, 2.8, 3, -1, 0.8, World.quartzo, Enum.Material.Marble)
	local n = math.max(2, math.floor(largura / 2.6))
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		o:enfeite("Gaveta", x - largura / n / 2 + 0.12, x + largura / n / 2 - 0.12, 0.6, 2.6, -0.98, -0.9, World.abeto)
		o:enfeite("Puxador", x - 0.4, x + 0.4, 1.7, 1.85, -1.1, -0.98, M.OURO)
	end
	o:enfeite("TV", -2.7, 2.7, 4.6, 7.8, 0.5, 0.8, World.preto)
	o:enfeite("TV", -2.55, 2.55, 4.75, 7.65, 0.45, 0.5, World.vidroEscuro, Mat.glass)
end

function M.poltrona(o: Kit.Obra, cor: Color3)
	o:caixa("Poltrona", -1.6, 1.6, 0.5, 1.7, -1.5, 1.5, cor)
	o:caixa("Poltrona", -1.6, 1.6, 1.7, 4, 0.8, 1.5, cor)
	for _, s in { -1, 1 } do
		o:caixa("Poltrona", s * 1.3 - 0.3, s * 1.3 + 0.3, 1.7, 2.6, -1.5, 0.8, cor)
	end
	o:enfeite("Pe", -1.3, 1.3, 0, 0.5, -1.2, 1.2, M.OURO)
end

function M.vaso(o: Kit.Obra)
	o:caixa("Vaso", -0.9, 0.9, 0, 1.5, -1.1, 0.5, World.branco)
	o:caixa("Vaso", -1, 1, 1.4, 3, 0.4, 1.1, World.branco)
	o:enfeite("Assento", -0.95, 0.95, 1.5, 1.62, -1.15, 0.4, World.quartzo)
end

-- Box do chuveiro (4 x 4), encostado em +Z; o vidro tem passagem na frente.
function M.box(o: Kit.Obra)
	o:enfeite("Piso", -2, 2, 0.06, 0.16, -2, 2, World.cinzaClaro)
	o:vidro(-2, -2 + 0.1, 0.1, 7, -2, 2)
	o:vidro(-2, -0.2, 0.1, 7, -2.05, -1.95)
	o:enfeite("Trilho", -2, 2, 7, 7.2, -2.1, -1.9, M.OURO)
	o:enfeite("Chuveiro", -0.1, 0.1, 3, 8, 1.8, 2, M.OURO)
	o:enfeite("Chuveiro", -0.1, 0.1, 7.8, 8, 0.6, 1.8, M.OURO)
	o:enfeite("Chuveiro", -0.6, 0.6, 7.6, 7.8, 0, 1.2, M.OURO)
end

function M.banheira(o: Kit.Obra, cx: number, cz: number)
	local x, z = cx / 2, cz / 2
	o:caixa("Banheira", -x, x, 0, 2, -z, -z + 0.5, World.quartzo, Enum.Material.Marble)
	o:caixa("Banheira", -x, x, 0, 2, z - 0.5, z, World.quartzo, Enum.Material.Marble)
	o:caixa("Banheira", -x, -x + 0.5, 0, 2, -z + 0.5, z - 0.5, World.quartzo, Enum.Material.Marble)
	o:caixa("Banheira", x - 0.5, x, 0, 2, -z + 0.5, z - 0.5, World.quartzo, Enum.Material.Marble)
	o:caixa("Fundo", -x + 0.5, x - 0.5, 0, 0.5, -z + 0.5, z - 0.5, World.branco)
	local a = o:enfeite("Agua", -x + 0.5, x - 0.5, 0.5, 1.6, -z + 0.5, z - 0.5, World.azulClaro, Mat.glass)
	a.Transparency = 0.45
	for _, k in { -0.5, 0.1, 0.6 } do
		o:enfeite("Espuma", x * k - 0.6, x * k + 0.6, 1.6, 1.85, -z * 0.4, z * 0.5, World.branco)
	end
end

-- Cortinas recolhidas nas pontas de uma janela de -m a m (parede em z = 0, quarto em +Z).
function M.cortinas(o: Kit.Obra, m: number, altura: number, cor: Color3)
	o:enfeite("Varao", -m - 0.8, m + 0.8, altura, altura + 0.2, 0.3, 0.5, M.OURO)
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			local x = s * (m + 0.5 - i * 0.55)
			o:enfeite("Cortina", x - 0.26, x + 0.26, 0.1, altura, 0.2 + i % 2 * 0.12, 0.55 + i % 2 * 0.12, cor, TECIDO)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Saguão, restaurante e bar

function M.arandela(o: Kit.Obra, y: number)
	o:enfeite("Arandela", -0.3, 0.3, y - 0.8, y + 0.8, -0.2, 0, M.OURO)
	o:enfeite("Arandela", -0.45, 0.45, y - 0.5, y + 0.6, -0.8, -0.2, World.betula, Mat.light)
end

-- Carrinho de malas dourado.
function M.carrinhoDeMalas(o: Kit.Obra)
	o:caixa("Carrinho", -1.6, 1.6, 0.7, 1, -2.6, 2.6, M.VINHO)
	for _, x in { -1.45, 1.45 } do
		for _, z in { -2.4, 2.4 } do
			o:enfeite("Carrinho", x - 0.1, x + 0.1, 0.2, 5.8, z - 0.1, z + 0.1, M.OURO)
		end
		o:enfeite("Carrinho", x - 0.1, x + 0.1, 5.7, 5.9, -2.4, 2.4, M.OURO)
	end
	for _, z in { -2.4, 2.4 } do
		o:enfeite("Carrinho", -1.45, 1.45, 5.7, 5.9, z - 0.1, z + 0.1, M.OURO)
	end
	o:caixa("Mala", -1.2, 1.2, 1, 2.6, -2.1, 0.2, World.azul)
	o:caixa("Mala", -1, 1, 1, 3.4, 0.4, 1.4, World.marrom)
	o:enfeite("Mala", -0.9, 0.9, 2.6, 3.6, -1.7, -0.1, World.vermelho)
end

-- Mesa posta: toalha, pratos e 4 cadeiras.
function M.mesaPosta(o: Kit.Obra, cadeira: Color3)
	o:coluna("Pe", 0, 0, 0, 2.7, 0.7, M.MADEIRA)
	o:coluna("Mesa", 0, 0, 2.7, 3, 5, World.quartzo)
	o:coluna("Toalha", 0, 0, 2, 2.75, 5.1, M.VINHO, false)
	o:enfeite("Vela", -0.15, 0.15, 3, 3.8, -0.15, 0.15, World.betula, Mat.light)
	for i = 0, 3 do
		local c = o:em(CFrame.Angles(0, i * math.pi / 2, 0))
		c:coluna("Prato", 0, 1.6, 3, 3.06, 1.2, World.branco, false)
		local k = em(c, 0, 0, 3.7)
		k:caixa("Cadeira", -0.95, 0.95, 1.5, 1.85, -0.95, 0.95, cadeira)
		k:caixa("Cadeira", -0.95, 0.95, 1.85, 4.6, 0.7, 0.95, M.MADEIRA)
		for _, x in { -0.75, 0.75 } do
			k:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.5, -0.8, -0.56, M.MADEIRA)
			k:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.5, 0.6, 0.84, M.MADEIRA)
		end
	end
end

-- Balcão de bar reto, com banquetas na frente (-Z). Quem serve fica em +Z.
function M.balcaoDeBar(o: Kit.Obra, largura: number, bancos: number, cor: Color3, tampo: Color3)
	local m = largura / 2
	o:caixa("Balcao", -m, m, 0, 3.6, -0.7, 0.7, cor)
	o:caixa("Tampo", -m - 0.3, m + 0.3, 3.6, 3.95, -1.3, 0.9, tampo, Enum.Material.Marble)
	o:enfeite("Friso", -m, m, 0.5, 0.7, -0.8, -0.7, M.OURO)
	for i = 1, bancos do
		local x = -m + (i - 0.5) * largura / bancos
		o:coluna("Banqueta", x, -2.6, 0, 2.3, 0.3, M.OURO, false)
		o:coluna("Banqueta", x, -2.6, 0, 0.2, 1.5, M.OURO, false)
		o:coluna("Banqueta", x, -2.6, 2.3, 2.75, 1.8, M.VINHO)
	end
end

-- Prateleiras de garrafas encostadas em +Z.
function M.garrafas(o: Kit.Obra, largura: number, altura: number)
	local m = largura / 2
	o:caixa("Estante", -m, m, 0, 3, -1, 0.6, M.MADEIRA, LENHO)
	o:enfeite("Fundo", -m, m, 3, altura, 0.4, 0.6, World.vidroEscuro)
	local cores = { World.lima, World.laranja, World.azulClaro, World.vermelho, World.amarelo, World.rosa }
	for i = 0, math.floor((altura - 3.4) / 2) do
		local y = 3.4 + i * 2
		o:enfeite("Prateleira", -m, m, y - 0.2, y, -0.4, 0.4, M.OURO)
		local n = math.floor(largura / 1.3)
		for k = 1, n do
			local x = -m + (k - 0.5) * largura / n
			local h = 0.95 + (k * 7 + i) % 3 * 0.18
			o:enfeite("Garrafa", x - 0.2, x + 0.2, y, y + h, -0.25, 0.15, cores[(k * 5 + i) % #cores + 1])
			o:enfeite("Gargalo", x - 0.08, x + 0.08, y + h, y + h + 0.4, -0.13, 0.03, World.cinza)
		end
	end
end

-- Piano de cauda; o teclado fica em -Z.
function M.piano(o: Kit.Obra)
	local preto = World.preto
	o:caixa("Piano", -2.8, 2.8, 2.2, 3.4, -1.6, 1.4, preto)
	o:caixa("Piano", -2.8, 1.2, 2.2, 3.4, 1.4, 4, preto)
	o:caixa("Piano", -2.8, -0.6, 2.2, 3.4, 4, 5.6, preto)
	o:enfeite("Teclas", -2.4, 2.4, 2.8, 3, -2.5, -1.6, World.branco)
	for i = 0, 9 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			local x = -2.15 + i * 0.48
			o:enfeite("Teclas", x - 0.1, x + 0.1, 3, 3.08, -2.2, -1.6, preto)
		end
	end
	o:caixa("Piano", -2.8, 2.8, 2.3, 2.8, -2.6, -1.6, preto)
	local tampa = o:enfeite("Tampa", -2.7, 1, 0, 0.15, 0, 4.6, preto)
	tampa.CFrame = o.cf * CFrame.new(-0.9, 5, 2.6) * CFrame.Angles(0, 0, math.rad(-32))
	for _, p in { { -2.4, -1.2 }, { 2.4, -1.2 }, { -1.8, 4.6 } } do
		o:enfeite("Pe", p[1] - 0.2, p[1] + 0.2, 0, 2.2, p[2] - 0.2, p[2] + 0.2, preto)
	end
	o:caixa("Banco", -1.5, 1.5, 1.4, 1.8, -5, -3.8, M.VINHO)
	for _, x in { -1.3, 1.3 } do
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.4, -4.9, -3.9, preto)
	end
end

---------------------------------------------------------------------------------------------
-- Lado de fora

function M.palmeira(o: Kit.Obra, altura: number, giro: number)
	local q = em(o, 0, 0, 0, giro)
	q:coluna("Tronco", 0.1, 0, -0.6, 5, 1.3, World.carvalho)
	local a = Vector3.new(0, 1, 0)
	for i = 1, 3 do
		local t = i / 3
		local b = Vector3.new(t * t * 1.8, altura * t, 0)
		q:barra("Tronco", a, b, 1.35 - i * 0.18, 1.35 - i * 0.18, World.carvalho)
		a = b
	end
	local function folha(de: Vector3, ate: Vector3, largura: number)
		Pecas.viga(
			q.pai,
			"Folhas",
			q.cf:PointToWorldSpace(de),
			q.cf:PointToWorldSpace(ate),
			largura,
			0.25,
			World.folha,
			GRAMA,
			false
		)
	end
	for i = 0, 7 do
		local t = i * math.pi / 4 + 0.3
		local d = Vector3.new(math.cos(t), 0, math.sin(t))
		local sobe = 1.1 + i % 2 * 0.7
		local meio = a + d * 3 + Vector3.new(0, sobe, 0)
		folha(a, meio, 1.5)
		folha(meio, a + d * 6 + Vector3.new(0, sobe - 2.6, 0), 1.3)
	end
	q:enfeite("Cocos", a.X - 0.9, a.X + 0.9, a.Y - 0.8, a.Y - 0.1, -0.8, 0.8, World.abeto)
end

-- Vaso grande de concreto com palmeira baixa.
function M.vasoDePalmeira(o: Kit.Obra, giro: number)
	o:caixa("Vaso", -1.6, 1.6, 0, 2.2, -1.6, 1.6, World.quartzo)
	o:enfeite("Terra", -1.3, 1.3, 2.2, 2.25, -1.3, 1.3, World.marrom, Enum.Material.Ground)
	M.palmeira(em(o, 0, 2, 0), 7.5, giro)
end

function M.guardaSol(o: Kit.Obra, cor: Color3, outra: Color3)
	o:coluna("GuardaSol", 0, 0, 0, 9.2, 0.25, World.quartzo, false)
	o:coluna("GuardaSol", 0, 0, 8.2, 8.6, 9, cor, false)
	o:coluna("GuardaSol", 0, 0, 8.6, 9.1, 5.4, outra, false)
end

-- Espreguiçadeira: pés em -Z, encosto levantado em +Z.
function M.espreguicadeira(o: Kit.Obra, toalha: Color3)
	o:caixa("Espreguicadeira", -1.3, 1.3, 1, 1.3, -3.4, 1.2, World.branco)
	o:enfeite("Toalha", -1.1, 1.1, 1.3, 1.4, -3.3, 1.2, toalha, TECIDO)
	local e = o:em(CFrame.new(0, 1.15, 1.2) * CFrame.Angles(math.rad(-40), 0, 0))
	e:caixa("Encosto", -1.3, 1.3, -0.15, 0.15, 0, 3, World.branco)
	e:enfeite("Toalha", -1.1, 1.1, 0.15, 0.25, 0, 2.9, toalha, TECIDO)
	for _, z in { -3, 1 } do
		o:enfeite("Pe", -1.2, 1.2, 0, 1, z - 0.12, z + 0.12, World.branco)
	end
end

-- Carro parado (só o modelo): frente em -Z, 7 x 15,6.
function M.carro(o: Kit.Obra, cor: Color3)
	o:caixa("Chassi", -3.2, 3.2, 0.8, 1.5, -7.4, 7.4, World.preto)
	o:caixa("Capo", -3.4, 3.4, 1.5, 3.5, -7.6, -3, cor)
	o:caixa("Portas", -3.4, 3.4, 1.5, 3.8, -3, 4.4, cor)
	o:caixa("PortaMalas", -3.4, 3.4, 1.5, 3.6, 4.4, 7.6, cor)
	local tam = Vector3.new(6, 1.9, 2.2)
	Pecas.cunha(o.pai, "ParaBrisa", tam, o.cf * CFrame.new(0, 4.75, -2.1), World.vidroEscuro, Mat.glass, true)
	local tras = o.cf * CFrame.new(0, 4.75, 4.2) * CFrame.Angles(0, math.pi, 0)
	Pecas.cunha(o.pai, "VidroDeTras", tam, tras, World.vidroEscuro, Mat.glass, true)
	o:caixa("Cabine", -3, 3, 3.8, 5.7, -1, 3.1, World.vidroEscuro)
	o:caixa("Teto", -3.05, 3.05, 5.7, 6, -1.2, 3.3, cor)
	o:enfeite("Coluna", -3.04, 3.04, 3.8, 5.7, 0.95, 1.2, cor)
	o:enfeite("Grade", -1.7, 1.7, 2, 2.9, -7.7, -7.6, World.preto)
	o:enfeite("ParaChoque", -3.5, 3.5, 0.9, 1.6, -7.8, -7.3, World.cinza)
	o:enfeite("ParaChoque", -3.5, 3.5, 0.9, 1.6, 7.3, 7.8, World.cinza)
	o:enfeite("PlacaDoCarro", -0.9, 0.9, 1.8, 2.5, 7.6, 7.7, World.branco)
	for _, s in { -1, 1 } do
		o:enfeite("Farol", s * 2.6 - 0.6, s * 2.6 + 0.6, 2.2, 2.9, -7.72, -7.6, World.quartzo)
		o:enfeite("Lanterna", s * 2.6 - 0.7, s * 2.6 + 0.7, 2.3, 3, 7.6, 7.72, World.vermelho)
		for _, z in { -5, 5 } do
			local roda = o.cf * CFrame.new(s * 3, 1.25, z)
			Pecas.cilindro(o.pai, "Pneu", 2.5, 1, roda, World.preto, Mat.built, false)
			Pecas.cilindro(o.pai, "Calota", 1.4, 1.1, roda, World.pedra, Mat.built, false)
		end
	end
end

return M
