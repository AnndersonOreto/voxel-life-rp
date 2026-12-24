--!strict
-- Peças do Hotel (VOX-29): cores, móveis dos quartos e do restaurante, vidraças,
-- jardins verticais e as coisas da piscina. Os jogos do terraço ficam em HotelJogos.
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

-- Paleta do hotel: mármore claro, grafite, madeira clara e um só destaque (petróleo).
M.NOME = "HOTEL VOXEL"
M.CLARO = World.quartzo:Lerp(World.cinzaClaro, 0.22)
M.PAREDE = World.quartzo:Lerp(World.branco, 0.35)
M.DESTAQUE = World.ciano:Lerp(World.preto, 0.6)
M.METAL = World.cinza
M.GRAFITE = World.cinza:Lerp(World.pedra, 0.12)
M.MADEIRA = World.carvalho:Lerp(World.abeto, 0.45)
M.BRANCO = World.quartzo
M.VERDES = { World.folha, World.verde:Lerp(World.folha, 0.45), World.folha:Lerp(World.lima, 0.4) }

local em = P.em

-- Placa pequena de parede.
function M.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, M.DESTAQUE, World.quartzo)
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
-- Vãos, portas e vidros

function M.vao(a: number, b: number, y: number, altura: number?): Kit.Vao
	return { math.min(a, b), math.max(a, b), y, y + (altura or 8.4) }
end

function M.porta(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, M.MADEIRA, M.METAL, false, inverte)
end

function M.portaDeVidro(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, M.METAL, M.METAL, true, inverte)
end

-- Vidro com montantes finos num vão da parede. `portas`: passagens abertas no vidro.
function M.vidraca(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, passo: number?, portas: { Kit.Vao }?)
	for _, r in Kit.recortar(v[1], v[2], v[3], v[4], portas or {}) do
		local f = o:naParede(eixo, pos, (r[1] + r[2]) / 2)
		-- num eixo z a obra corre ao contrário, mas o trecho é simétrico
		P.azulado(f, -(r[2] - r[1]) / 2, (r[2] - r[1]) / 2, r[3], r[4], -0.12, 0.12)
	end
	local n = math.max(1, math.floor((v[2] - v[1]) / (passo or 4.6) + 0.5))
	for i = 0, n do
		local a = v[1] + (v[2] - v[1]) * i / n
		local y0 = v[3]
		for _, q in portas or {} do
			if a > q[1] + 0.1 and a < q[2] - 0.1 then
				y0 = q[4]
			end
		end
		o:naParede(eixo, pos, a):enfeite("Montante", -0.12, 0.12, y0, v[4], -0.35, 0.35, M.METAL)
	end
	for _, q in portas or {} do
		for _, a in { q[1], q[2] } do
			o:naParede(eixo, pos, a):enfeite("Batente", -0.2, 0.2, q[3], q[4], -0.4, 0.4, M.METAL)
		end
		local f = o:naParede(eixo, pos, (q[1] + q[2]) / 2)
		f:enfeite("Batente", -(q[2] - q[1]) / 2, (q[2] - q[1]) / 2, q[4], q[4] + 0.35, -0.4, 0.4, M.METAL)
	end
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	f:enfeite("Montante", -(v[2] - v[1]) / 2, (v[2] - v[1]) / 2, v[4] - 0.3, v[4], -0.35, 0.35, M.METAL)
end

-- Vidro de vitrine: mais claro que o das janelas, para ver o interior da rua.
function M.clarear(g: Kit.Obra, transparencia: number?)
	for _, p in g.pai:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Vidro" then
			p.Transparency = transparencia or 0.78
			p.Color = World.vidro
		end
	end
end

-- Jardim vertical encostado na parede (+Z): blocos de folhagem de três verdes.
function M.jardimVertical(o: Kit.Obra, largura: number, y0: number, y1: number)
	local m = largura / 2
	o:enfeite("JardimVertical", -m, m, y0, y1, -0.4, 0, M.VERDES[2], GRAMA)
	local nx, ny = math.max(1, math.floor(largura / 3.4)), math.max(1, math.floor((y1 - y0) / 3.2))
	local w, h = largura / nx, (y1 - y0) / ny
	for i = 1, nx do
		for k = 1, ny do
			local t = (i * 7 + k * 5 + i * k * 3) % 11
			local x, y = -m + (i - 1) * w, y0 + (k - 1) * h
			local sobra = 0.1 + t % 3 * 0.12
			o:enfeite(
				"Folhagem",
				x + sobra,
				x + w - sobra,
				y + sobra,
				y + h - sobra,
				-0.6 - t * 0.07,
				-0.3,
				M.VERDES[t % 3 + 1],
				GRAMA
			)
		end
	end
end

-- Jardineira de mármore com árvore, para dentro e para fora.
function M.jardineira(o: Kit.Obra, lado: number, altura: number, copa: number)
	local m = lado / 2
	o:caixa("Jardineira", -m, m, 0, 1.7, -m, m, M.BRANCO, Enum.Material.Marble)
	o:enfeite("Terra", -m + 0.5, m - 0.5, 1.6, 1.8, -m + 0.5, m - 0.5, World.marrom, Enum.Material.Ground)
	o:coluna("Tronco", 0, 0, 1.7, altura * 0.62, 0.9, World.abeto)
	for i, t in { { 0, 0.6, 0, 1 }, { 0.2, 0.8, -0.14, 0.8 }, { -0.14, 0.97, 0.14, 0.58 } } do
		local r = copa / 2 * t[4]
		local c = o:em(CFrame.new(t[1] * copa, altura * t[2], t[3] * copa) * CFrame.Angles(0, i * 0.6, 0))
		c:enfeite("Folhas", -r, r, -r * 0.7, r * 0.7, -r, r, M.VERDES[i], GRAMA)
	end
	for i = 0, 5 do
		local t = i * math.pi / 3 + 0.4
		local x, z = math.cos(t) * (m - 1.2), math.sin(t) * (m - 1.2)
		local h = 2.5 + i % 3 * 0.35
		o:enfeite("Folhagem", x - 0.6, x + 0.6, 1.8, h, z - 0.6, z + 0.6, M.VERDES[i % 3 + 1], GRAMA)
	end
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
	o:enfeite("Puxador", -0.3, 0.3, 1.5, 1.65, -1, -0.9, M.METAL)
	o:enfeite("Abajur", -0.12, 0.12, 2.3, 3.4, -0.12, 0.12, M.METAL)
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
	o:enfeite("Puxador", 0.2, 0.35, 3.6, 5, -1.15, -1, M.METAL)
	o:enfeite("Cabideiro", -m + 0.25, 0, 7.2, 7.35, -0.1, 0.05, M.METAL)
	for i, cor in { World.branco, M.DESTAQUE, World.azul } do
		local x = -m + 0.2 + i * (m - 0.4) / 3.4
		o:enfeite("Roupa", x - 0.12, x + 0.12, 3.6, 7.1, -0.7, 0.5, cor, TECIDO)
	end
end

-- Baú do quarto (os itens de quem aluga).
function M.bau(o: Kit.Obra)
	o:caixa("Bau", -1.7, 1.7, 0, 1.5, -0.9, 0.9, World.carvalho, LENHO)
	o:caixa("Bau", -1.75, 1.75, 1.5, 2.1, -0.95, 0.95, M.MADEIRA, LENHO)
	for _, x in { -1.2, 1.2 } do
		o:enfeite("Cinta", x - 0.15, x + 0.15, 0, 2.15, -1, 1, M.METAL)
	end
	o:enfeite("Fecho", -0.3, 0.3, 1.1, 1.8, -1.05, -0.95, M.METAL)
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
		o:enfeite("Puxador", x - 0.4, x + 0.4, 1.7, 1.85, -1.1, -0.98, M.METAL)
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
	o:enfeite("Pe", -1.3, 1.3, 0, 0.5, -1.2, 1.2, M.METAL)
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
	o:enfeite("Trilho", -2, 2, 7, 7.2, -2.1, -1.9, M.METAL)
	o:enfeite("Chuveiro", -0.1, 0.1, 3, 8, 1.8, 2, M.METAL)
	o:enfeite("Chuveiro", -0.1, 0.1, 7.8, 8, 0.6, 1.8, M.METAL)
	o:enfeite("Chuveiro", -0.6, 0.6, 7.6, 7.8, 0, 1.2, M.METAL)
end

function M.banheira(o: Kit.Obra, cx: number, cz: number, semEspuma: boolean?)
	local x, z = cx / 2, cz / 2
	o:caixa("Banheira", -x, x, 0, 2, -z, -z + 0.5, World.quartzo, Enum.Material.Marble)
	o:caixa("Banheira", -x, x, 0, 2, z - 0.5, z, World.quartzo, Enum.Material.Marble)
	o:caixa("Banheira", -x, -x + 0.5, 0, 2, -z + 0.5, z - 0.5, World.quartzo, Enum.Material.Marble)
	o:caixa("Banheira", x - 0.5, x, 0, 2, -z + 0.5, z - 0.5, World.quartzo, Enum.Material.Marble)
	o:caixa("Fundo", -x + 0.5, x - 0.5, 0, 0.5, -z + 0.5, z - 0.5, World.branco)
	local a = o:enfeite("Agua", -x + 0.5, x - 0.5, 0.5, 1.6, -z + 0.5, z - 0.5, World.azulClaro, Mat.glass)
	a.Transparency = 0.45
	for _, k in if semEspuma then {} else { -0.5, 0.1, 0.6 } do
		o:enfeite("Espuma", x * k - 0.6, x * k + 0.6, 1.6, 1.85, -z * 0.4, z * 0.5, World.branco)
	end
end

-- Cortinas recolhidas nas pontas de uma janela de -m a m (parede em z = 0, quarto em +Z).
function M.cortinas(o: Kit.Obra, m: number, altura: number, cor: Color3)
	o:enfeite("Varao", -m - 0.8, m + 0.8, altura, altura + 0.2, 0.3, 0.5, M.METAL)
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			local x = s * (m + 0.5 - i * 0.55)
			o:enfeite("Cortina", x - 0.26, x + 0.26, 0.1, altura, 0.2 + i % 2 * 0.12, 0.55 + i % 2 * 0.12, cor, TECIDO)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Saguão, restaurante e bar

-- Carrinho de malas.
function M.carrinhoDeMalas(o: Kit.Obra)
	o:caixa("Carrinho", -1.6, 1.6, 0.7, 1, -2.6, 2.6, M.DESTAQUE)
	for _, x in { -1.45, 1.45 } do
		for _, z in { -2.4, 2.4 } do
			o:enfeite("Carrinho", x - 0.1, x + 0.1, 0.2, 5.8, z - 0.1, z + 0.1, M.METAL)
		end
		o:enfeite("Carrinho", x - 0.1, x + 0.1, 5.7, 5.9, -2.4, 2.4, M.METAL)
	end
	for _, z in { -2.4, 2.4 } do
		o:enfeite("Carrinho", -1.45, 1.45, 5.7, 5.9, z - 0.1, z + 0.1, M.METAL)
	end
	o:caixa("Mala", -1.2, 1.2, 1, 2.6, -2.1, 0.2, World.azul)
	o:caixa("Mala", -1, 1, 1, 3.4, 0.4, 1.4, World.marrom)
	o:enfeite("Mala", -0.9, 0.9, 2.6, 3.6, -1.7, -0.1, World.vermelho)
end

-- Mesa posta: toalha, pratos e 4 cadeiras.
function M.mesaPosta(o: Kit.Obra, cadeira: Color3)
	o:coluna("Pe", 0, 0, 0, 2.7, 0.7, M.MADEIRA)
	o:coluna("Mesa", 0, 0, 2.7, 3, 5, World.quartzo)
	o:coluna("Toalha", 0, 0, 2, 2.75, 5.1, M.DESTAQUE, false)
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
	o:enfeite("Friso", -m, m, 0.5, 0.7, -0.8, -0.7, M.METAL)
	for i = 1, bancos do
		local x = -m + (i - 0.5) * largura / bancos
		o:coluna("Banqueta", x, -2.6, 0, 2.3, 0.3, M.METAL, false)
		o:coluna("Banqueta", x, -2.6, 0, 0.2, 1.5, M.METAL, false)
		o:coluna("Banqueta", x, -2.6, 2.3, 2.75, 1.8, M.DESTAQUE)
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
		o:enfeite("Prateleira", -m, m, y - 0.2, y, -0.4, 0.4, M.METAL)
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
	o:caixa("Banco", -1.5, 1.5, 1.4, 1.8, -5, -3.8, M.DESTAQUE)
	for _, x in { -1.3, 1.3 } do
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.4, -4.9, -3.9, preto)
	end
end

---------------------------------------------------------------------------------------------
-- Lado de fora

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

return M
