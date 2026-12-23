--!strict
-- Peças da Faculdade (VOX-29): cores, carteiras, lousas, estantes e o material de cada curso.
-- Cada função recebe a obra já no lugar: origem no piso, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local GRAMA = Enum.Material.Grass

local F = {}

F.NOME = "FACULDADE VOXEL LIFE"
F.TIJOLO = World.tijolo
F.PEDRA = World.quartzo
F.TELHA = World.cinza:Lerp(World.azul, 0.14)
F.AZUL = World.azul:Lerp(World.preto, 0.45)
F.PAREDE = World.quartzo:Lerp(World.betula, 0.12)
F.MADEIRA = World.carvalho:Lerp(World.abeto, 0.3)
F.METAL = World.cinza
F.COBRE = World.ciano:Lerp(World.verde, 0.35):Lerp(World.cinzaClaro, 0.3)

local em = P.em

function F.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, F.AZUL, World.quartzo)
end

-- Carteira de aluno: o aluno senta em +Z e olha para -Z.
function F.carteira(o: Kit.Obra, cor: Color3)
	o:caixa("Carteira", -1.5, 1.5, 2.6, 2.85, -1.5, 0.3, F.MADEIRA, LENHO)
	for _, x in { -1.3, 1.3 } do
		o:enfeite("Pe", x - 0.1, x + 0.1, 0, 2.6, -1.4, -1.2, F.METAL)
		o:enfeite("Pe", x - 0.1, x + 0.1, 0, 2.6, 0, 0.2, F.METAL)
	end
	o:enfeite("Caderno", -0.9, 0.3, 2.85, 2.95, -1, -0.1, World.branco)
	o:caixa("Cadeira", -0.95, 0.95, 1.5, 1.8, 0.5, 2.2, cor)
	o:caixa("Cadeira", -0.95, 0.95, 1.8, 4.1, 2, 2.2, cor)
	o:enfeite("Pe", -0.8, 0.8, 0, 1.5, 1.2, 1.4, F.METAL)
end

-- Lousa na parede (+Z): quadro verde com moldura, riscos de giz e a prateleira.
function F.lousa(o: Kit.Obra, largura: number, titulo: string)
	local m = largura / 2
	local verde = World.verde:Lerp(World.preto, 0.55)
	o:enfeite("Moldura", -m - 0.4, m + 0.4, 3, 9.6, -0.2, 0, F.MADEIRA, LENHO)
	o:letreiro(titulo, 0, 8.4, -0.1, math.min(largura - 2, 14), 1.6, verde, World.branco)
	o:enfeite("Lousa", -m, m, 3.4, 9.2, -0.3, -0.2, verde)
	for i = 0, 4 do
		local w = 2.4 + (i * 7) % 5 * 0.9
		o:enfeite("Giz", -m + 1.2, -m + 1.2 + w, 6.8 - i * 0.65, 6.92 - i * 0.65, -0.34, -0.3, World.branco)
	end
	o:enfeite("Giz", m - 6, m - 1.6, 4.4, 4.52, -0.34, -0.3, World.amarelo)
	o:enfeite("Giz", m - 6, m - 5.88, 4.4, 7, -0.34, -0.3, World.amarelo)
	for i = 0, 3 do
		o:enfeite("Giz", m - 5.4 + i * 1, m - 4.8 + i * 1, 4.52, 5 + i * 0.5, -0.34, -0.3, World.azulClaro)
	end
	o:enfeite("Prateleira", -m, m, 3.1, 3.3, -0.7, -0.2, F.MADEIRA, LENHO)
	o:enfeite("Apagador", -0.5, 0.5, 3.3, 3.6, -0.65, -0.3, World.vermelho)
end

-- Relógio de parede (+Z).
function F.relogio(o: Kit.Obra, y: number, diametro: number)
	o:disco("Relogio", 0, y, -0.1, diametro, 0.2, World.preto)
	o:disco("Relogio", 0, y, -0.2, diametro * 0.88, 0.2, World.branco)
	local r = diametro / 2
	for i = 0, 11 do
		local a = i * math.pi / 6
		local f = o:em(CFrame.new(0, y, -0.32) * CFrame.Angles(0, 0, a))
		f:enfeite("Hora", -r * 0.03, r * 0.03, r * 0.66, r * 0.82, -0.04, 0.04, World.preto)
	end
	for _, p in { { 125, 0.5, 0.05 }, { 0, 0.74, 0.035 } } do
		local f = o:em(CFrame.new(0, y, -0.36) * CFrame.Angles(0, 0, math.rad(p[1])))
		f:enfeite("Ponteiro", -r * p[3], r * p[3], -r * 0.1, r * p[2], -0.05, 0.05, World.preto)
	end
end

-- Estante dupla da biblioteca, com livros dos dois lados.
function F.estanteDupla(o: Kit.Obra, largura: number, altura: number)
	Moveis.estante(em(o, 0, 0, -0.8), largura, altura, F.MADEIRA)
	Moveis.estante(em(o, 0, 0, 0.8, 180), largura, altura, F.MADEIRA)
	o:caixa("Topo", -largura / 2 - 0.1, largura / 2 + 0.1, altura, altura + 0.3, -1.8, 1.8, F.MADEIRA, LENHO)
end

-- Mesa de leitura com luminárias verdes e cadeiras dos dois lados.
function F.mesaDeLeitura(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:caixa("Mesa", -m, m, 2.6, 2.95, -2, 2, F.MADEIRA, LENHO)
	for _, x in { -m + 0.8, m - 0.8 } do
		o:caixa("Pe", x - 0.3, x + 0.3, 0, 2.6, -1.6, 1.6, F.MADEIRA, LENHO)
	end
	local n = math.max(1, math.floor(largura / 3.4))
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		Moveis.cadeira(em(o, x, 0, 2.7), F.AZUL)
		Moveis.cadeira(em(o, x, 0, -2.7, 180), F.AZUL)
		if i % 2 == 1 then
			o:enfeite("Luminaria", x - 0.1, x + 0.1, 2.95, 4.3, -0.1, 0.1, World.latao)
			o:enfeite("Luminaria", x - 0.9, x + 0.9, 4.2, 4.7, -0.4, 0.4, World.verde)
		else
			o:enfeite("Livro", x - 0.7, x + 0.7, 2.95, 3.15, -1.2, -0.3, World.vermelho)
		end
	end
end

-- Bancada de computadores: quem usa senta em +Z.
function F.computadores(o: Kit.Obra, n: number)
	local m = n * 2.1
	o:caixa("Mesa", -m, m, 2.6, 2.9, -1.3, 1.3, World.branco)
	for i = 0, n do
		local x = -m + 0.15 + i * (m * 2 - 0.3) / n
		o:caixa("Pe", x - 0.15, x + 0.15, 0, 2.6, -1.2, 1.2, F.METAL)
	end
	for i = 1, n do
		local x = -m + (i - 0.5) * 4.2
		o:enfeite("Monitor", x - 1.2, x + 1.2, 3.5, 5, -0.8, -0.6, World.preto)
		o:enfeite("Tela", x - 1.08, x + 1.08, 3.62, 4.88, -0.6, -0.55, World.azulClaro, Mat.light)
		o:enfeite("Monitor", x - 0.12, x + 0.12, 2.9, 3.6, -0.8, -0.6, F.METAL)
		o:enfeite("Teclado", x - 0.8, x + 0.8, 2.9, 3, 0, 0.5, World.cinza)
		Moveis.cadeira(em(o, x, 0, 2.3), F.AZUL)
	end
end

function F.globo(o: Kit.Obra, y: number)
	o:coluna("Globo", 0, 0, y, y + 0.2, 1, World.latao, false)
	o:enfeite("Globo", -0.08, 0.08, y + 0.2, y + 0.7, -0.08, 0.08, World.latao)
	local b = Pecas.nova(
		o.pai,
		"Globo",
		Vector3.one * 1.5,
		o.cf * CFrame.new(0, y + 1.4, 0),
		World.azulClaro,
		Mat.built,
		false
	)
	b.Shape = Enum.PartType.Ball
	o:enfeite("Globo", -0.5, 0.3, y + 1.3, y + 1.9, -0.74, -0.4, World.verde)
end

-- Esqueleto da aula de anatomia, num suporte com rodas.
function F.esqueleto(o: Kit.Obra)
	local osso = World.betula:Lerp(World.branco, 0.6)
	o:enfeite("Suporte", -0.9, 0.9, 0, 0.25, -0.9, 0.9, F.METAL)
	o:caixa("Suporte", -0.1, 0.1, 0.25, 6.2, 0.4, 0.6, F.METAL)
	for _, s in { -1, 1 } do
		o:enfeite("Osso", s * 0.45 - 0.11, s * 0.45 + 0.11, 0.6, 2.9, -0.1, 0.12, osso)
		o:enfeite("Osso", s * 0.95 - 0.09, s * 0.95 + 0.09, 2.4, 4.7, -0.1, 0.1, osso)
		o:enfeite("Osso", s * 0.45 - 0.25, s * 0.45 + 0.25, 0.4, 0.6, -0.6, 0.15, osso)
	end
	o:enfeite("Osso", -0.65, 0.65, 2.8, 3.2, -0.2, 0.2, osso)
	o:enfeite("Osso", -0.1, 0.1, 3.2, 5.2, 0, 0.2, osso)
	for i = 0, 3 do
		o:enfeite("Osso", -0.65, 0.65, 3.7 + i * 0.28, 3.83 + i * 0.28, -0.3, 0.2, osso)
	end
	o:enfeite("Osso", -1, 1, 4.7, 4.88, -0.1, 0.15, osso)
	o:enfeite("Cranio", -0.42, 0.42, 5.2, 6.1, -0.45, 0.4, osso)
	for _, x in { -0.2, 0.2 } do
		o:enfeite("Cranio", x - 0.12, x + 0.12, 5.6, 5.85, -0.48, -0.44, World.preto)
	end
end

-- Cartaz de estudo na parede (+Z): fundo claro, título e formas.
function F.cartaz(o: Kit.Obra, y: number, titulo: string, cor: Color3)
	o:enfeite("Cartaz", -1.9, 1.9, y - 2.6, y + 2.6, -0.1, 0, World.branco)
	o:letreiro(titulo, 0, y + 1.9, -0.05, 3.5, 0.9, cor, World.branco)
	o:disco("Cartaz", -0.6, y - 0.1, -0.13, 1.6, 0.06, cor)
	o:enfeite("Cartaz", 0.5, 1.5, y - 0.8, y + 0.8, -0.16, -0.1, cor:Lerp(World.branco, 0.45))
	for i = 0, 2 do
		o:enfeite("Cartaz", -1.5, 1.5 - i * 0.5, y - 1.5 - i * 0.35, y - 1.35 - i * 0.35, -0.13, -0.1, World.cinza)
	end
end

-- Diploma emoldurado na parede (+Z).
function F.diploma(o: Kit.Obra, y: number)
	o:enfeite("Moldura", -1.5, 1.5, y - 1.1, y + 1.1, -0.15, 0, World.latao)
	o:enfeite("Diploma", -1.3, 1.3, y - 0.9, y + 0.9, -0.2, -0.15, World.quartzo)
	for i = 0, 2 do
		o:enfeite(
			"Diploma",
			-0.9 + i * 0.1,
			0.9 - i * 0.1,
			y + 0.4 - i * 0.35,
			y + 0.5 - i * 0.35,
			-0.23,
			-0.2,
			World.cinza
		)
	end
	o:disco("Selo", 0.8, y - 0.55, -0.24, 0.5, 0.06, World.vermelho)
end

-- Bandeira num mastro de sala.
function F.bandeira(o: Kit.Obra, cor: Color3, outra: Color3)
	o:coluna("Mastro", 0, 0, 0, 0.3, 1.4, World.latao, false)
	o:coluna("Mastro", 0, 0, 0.3, 8.4, 0.2, World.latao, false)
	o:enfeite("Bandeira", 0.1, 1.3, 3.6, 8, -0.12, 0.12, cor, Enum.Material.Fabric)
	o:enfeite("Bandeira", 0.3, 0.9, 5.2, 6.6, -0.16, 0.16, outra, Enum.Material.Fabric)
end

-- Púlpito de madeira; quem fala fica em +Z.
function F.pulpito(o: Kit.Obra)
	o:caixa("Pulpito", -1.4, 1.4, 0, 3.6, -0.8, 0.8, F.MADEIRA, LENHO)
	o:enfeite("Pulpito", -1.7, 1.7, 3.6, 3.85, -1.1, 1, World.latao)
	o:disco("Brasao", 0, 2.2, -0.85, 1.6, 0.1, F.AZUL)
	o:enfeite("Microfone", -0.06, 0.06, 3.85, 5, -0.4, -0.28, World.preto)
end

-- Trecho reto de cerca-viva baixa, em qualquer ângulo, com mureta de tijolo.
function F.cercaBaixa(o: Kit.Obra, ax: number, az: number, bx: number, bz: number)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local m = (b - a).Magnitude / 2
	local c = o:em(CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	c:caixa("Mureta", -m, m, -0.6, 1.2, -0.7, 0.7, F.TIJOLO)
	c:enfeite("Friso", -m, m, 1.2, 1.45, -0.85, 0.85, F.PEDRA)
	local n = math.max(1, math.floor(m * 2 / 6 + 0.5))
	for i = 1, n do
		local x0, x1 = -m + (i - 1) * m * 2 / n, -m + i * m * 2 / n
		local h = 3.2 + (i * 5) % 3 * 0.16
		c:caixa("CercaViva", x0 + 0.08, x1 - 0.08, 1.45, h, -0.62, 0.62, M.VERDES[i % 3 + 1], GRAMA)
	end
end

function F.pilar(o: Kit.Obra, x: number, z: number, altura: number)
	o:caixa("Pilar", x - 1.2, x + 1.2, -0.6, altura, z - 1.2, z + 1.2, F.TIJOLO)
	o:enfeite("Pilar", x - 1.5, x + 1.5, altura, altura + 0.5, z - 1.5, z + 1.5, F.PEDRA)
end

return F
