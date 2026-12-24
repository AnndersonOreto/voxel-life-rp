--!strict
-- Móveis e decoração dos prédios com interior (VOX-29). Cada função recebe a obra já no
-- lugar do móvel: origem no piso, no meio do móvel, com a frente dele em -Z.
--
--   Moveis.sofa(o:em(CFrame.new(10, PISO, 20) * CFrame.Angles(0, math.pi, 0)), 8, World.verde)

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Moveis = {}

function Moveis.cadeira(o: Kit.Obra, cor: Color3)
	o:caixa("Cadeira", -1.1, 1.1, 1.4, 1.9, -1.1, 1.1, cor)
	o:caixa("Cadeira", -1.1, 1.1, 1.9, 4.6, 0.75, 1.1, cor)
	o:enfeite("Pe", -0.2, 0.2, 0.2, 1.4, -0.2, 0.2, World.latao)
	o:enfeite("Pe", -0.9, 0.9, 0, 0.2, -0.9, 0.9, World.latao)
end

function Moveis.sofa(o: Kit.Obra, comprimento: number, cor: Color3)
	local m = comprimento / 2
	o:caixa("Sofa", -m, m, 0.5, 1.7, -1.6, 1.6, cor)
	o:caixa("Sofa", -m, m, 1.7, 3.9, 0.8, 1.6, cor)
	o:caixa("Sofa", -m, -m + 0.7, 1.7, 2.7, -1.6, 0.8, cor)
	o:caixa("Sofa", m - 0.7, m, 1.7, 2.7, -1.6, 0.8, cor)
	o:enfeite("Pe", -m + 0.2, m - 0.2, 0, 0.5, -1.3, 1.3, World.latao)
	local n = math.max(1, math.floor((comprimento - 1.4) / 2.6))
	local w = (comprimento - 1.4) / n
	for i = 1, n do
		local x = -m + 0.7 + (i - 0.5) * w
		o:enfeite("Almofada", x - w / 2 + 0.08, x + w / 2 - 0.08, 1.7, 2, -1.5, 0.7, cor:Lerp(World.branco, 0.12))
	end
end

function Moveis.mesaDeCentro(o: Kit.Obra, lx: number, lz: number)
	o:caixa("Mesa", -lx / 2, lx / 2, 1.3, 1.6, -lz / 2, lz / 2, World.quartzo, Enum.Material.Marble)
	o:enfeite("Pe", -lx / 2 + 0.4, lx / 2 - 0.4, 0, 1.3, -lz / 2 + 0.4, lz / 2 - 0.4, World.latao)
	o:enfeite("Livro", -0.9, 0.3, 1.6, 1.8, -0.5, 0.4, World.vermelho)
end

-- Escrivaninha com computador; quem trabalha senta em +Z.
function Moveis.escrivaninha(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Mesa", -m, m, 2.7, 3.1, -1.6, 1.6, cor)
	o:enfeite("Filete", -m - 0.05, m + 0.05, 2.62, 2.72, -1.65, 1.65, World.latao)
	o:caixa("Mesa", -m + 0.2, -m + 1.6, 0, 2.7, -1.4, 1.4, cor)
	o:caixa("Mesa", m - 1.6, m - 0.2, 0, 2.7, -1.4, 1.4, cor)
	o:caixa("Mesa", -m + 1.6, m - 1.6, 0.8, 2.7, -1.3, -1.1, cor)
	o:enfeite("Tela", m - 3.4, m - 1.2, 3.6, 4.9, -0.7, -0.5, World.preto)
	o:enfeite("Tela", m - 2.45, m - 2.15, 3.1, 3.7, -0.7, -0.5, World.cinza)
	o:enfeite("Teclado", m - 3.1, m - 1.5, 3.1, 3.2, 0.1, 0.6, World.cinza)
	o:enfeite("Papel", -m + 0.9, -m + 2, 3.1, 3.16, -0.4, 0.9, World.branco)
	o:enfeite("Luminaria", -m + 0.5, -m + 0.7, 3.1, 4.6, -0.9, -0.7, World.latao)
	o:enfeite("Luminaria", -m + 0.1, -m + 1.1, 4.4, 5, -1.2, -0.4, World.verde)
end

-- Mesa comprida de reunião (ao longo de x) com cadeiras em volta.
function Moveis.mesaDeReuniao(o: Kit.Obra, comprimento: number, largura: number, cor: Color3, cadeiras: Color3)
	local m, l = comprimento / 2, largura / 2
	o:caixa("Mesa", -m, m, 2.7, 3.1, -l, l, cor)
	o:enfeite("Filete", -m - 0.06, m + 0.06, 2.6, 2.7, -l - 0.06, l + 0.06, World.latao)
	for _, x in { -m * 0.6, m * 0.6 } do
		o:caixa("Pe", x - 1, x + 1, 0, 2.7, -l * 0.5, l * 0.5, cor)
	end
	local n = math.floor((comprimento - 1) / 3.4)
	for i = 1, n do
		local x = -m + (i - 0.5) * comprimento / n
		Moveis.cadeira(o:em(CFrame.new(x, 0, l + 0.9)), cadeiras)
		Moveis.cadeira(o:em(CFrame.new(x, 0, -l - 0.9) * CFrame.Angles(0, math.pi, 0)), cadeiras)
		o:enfeite("Papel", x - 0.5, x + 0.5, 3.1, 3.15, l - 1.6, l - 0.3, World.branco)
		o:enfeite("Papel", x - 0.5, x + 0.5, 3.1, 3.15, -l + 0.3, -l + 1.6, World.branco)
	end
	Moveis.cadeira(o:em(CFrame.new(m + 0.9, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)), cadeiras)
end

-- Estante de livros encostada na parede (+Z).
function Moveis.estante(o: Kit.Obra, largura: number, altura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Estante", -m, m, 0, altura, 0.2, 0.8, cor)
	o:caixa("Estante", -m, -m + 0.3, 0, altura, -0.8, 0.2, cor)
	o:caixa("Estante", m - 0.3, m, 0, altura, -0.8, 0.2, cor)
	local n = math.floor(altura / 2.3)
	local cores = { World.vermelho, World.verde, World.azul, World.marrom, World.latao }
	for i = 0, n do
		local y = i * (altura - 0.3) / n
		o:enfeite("Prateleira", -m, m, y, y + 0.3, -0.8, 0.2, cor)
		if i < n then
			-- blocos de livros: poucas peças, tamanhos diferentes
			local x = -m + 0.4
			local k = i
			while x < m - 1.4 do
				local w = 1 + (k * 7 % 4) * 0.45
				w = math.min(w, m - 0.4 - x)
				local h = 1.3 + (k * 5 % 3) * 0.18
				o:enfeite("Livros", x, x + w, y + 0.3, y + 0.3 + h, -0.6, 0.2, cores[k * 3 % 5 + 1])
				x += w + (if k % 4 == 3 then 0.9 else 0.08)
				k += 1
			end
		end
	end
end

-- Quadro na parede (+Z), com a altura do meio em y.
function Moveis.quadro(o: Kit.Obra, y: number, largura: number, altura: number, variante: number)
	local w, h = largura / 2, altura / 2
	local temas = {
		{ World.azulClaro, World.verde, World.amarelo },
		{ World.laranja, World.marrom, World.vermelho },
		{ World.ciano, World.quartzo, World.azul },
		{ World.arenito, World.terracota, World.verde },
	}
	local t = temas[variante % #temas + 1]
	o:enfeite("Moldura", -w - 0.35, w + 0.35, y - h - 0.35, y + h + 0.35, -0.15, 0, World.latao)
	o:enfeite("Tela", -w, w, y - h, y + h, -0.22, -0.1, t[1])
	o:enfeite("Tela", -w, w, y - h, y - h * 0.25, -0.26, -0.1, t[2])
	o:disco("Tela", w * 0.4, y + h * 0.35, -0.25, math.min(w, h) * 0.6, 0.06, t[3])
end

function Moveis.planta(o: Kit.Obra, altura: number)
	o:coluna("Vaso", 0, 0, 0, 1.8, 2.2, World.quartzo)
	o:coluna("Vaso", 0, 0, 1.5, 1.85, 2.5, World.latao, false)
	o:coluna("Tronco", 0, 0, 1.8, altura * 0.6, 0.35, World.marrom, false)
	for i, r in { 1.5, 1.15, 0.75 } do
		local y = altura * (0.5 + i * 0.13)
		local p = o:enfeite("Folhas", -r, r, y - r * 0.6, y + r * 0.6, -r, r, World.folha, Enum.Material.Grass)
		p.CFrame *= CFrame.Angles(0, i * 0.7, 0)
	end
end

function Moveis.tapete(o: Kit.Obra, lx: number, lz: number, cor: Color3)
	o:enfeite("Tapete", -lx / 2, lx / 2, 0.06, 0.12, -lz / 2, lz / 2, World.latao, Enum.Material.Fabric)
	o:enfeite("Tapete", -lx / 2 + 0.4, lx / 2 - 0.4, 0.06, 0.16, -lz / 2 + 0.4, lz / 2 - 0.4, cor, Enum.Material.Fabric)
end

function Moveis.arquivo(o: Kit.Obra, n: number)
	for i = 1, n do
		local x = (i - (n + 1) / 2) * 2.4
		o:caixa("Arquivo", x - 1.15, x + 1.15, 0, 5.4, -1.2, 1.2, World.cinza)
		for k = 0, 2 do
			o:enfeite("Gaveta", x - 0.95, x + 0.95, 0.3 + k * 1.7, 1.8 + k * 1.7, -1.35, -1.2, World.pedra)
			o:enfeite("Puxador", x - 0.35, x + 0.35, 1.1 + k * 1.7, 1.25 + k * 1.7, -1.5, -1.35, World.latao)
		end
	end
end

function Moveis.tv(o: Kit.Obra, y: number, largura: number)
	local w, h = largura / 2, largura * 0.28
	o:enfeite("TV", -w, w, y - h, y + h, -0.3, 0, World.preto)
	o:enfeite("TV", -w + 0.2, w - 0.2, y - h + 0.2, y + h - 0.2, -0.35, -0.2, World.vidroEscuro, Mat.glass)
end

-- Lustre: corrente até o teto (y1), dois aros dourados e lâmpadas.
function Moveis.lustre(o: Kit.Obra, y: number, y1: number, diametro: number, alcance: number, brilho: number?)
	o:enfeite("Corrente", -0.12, 0.12, y, y1, -0.12, 0.12, World.latao)
	-- dois aros vazados (o de baixo é menor), presos por barras até a corrente
	local n = 12
	for k, aro in { { y, diametro / 2 }, { y - 2, diametro * 0.28 } } do
		for i = 1, n do
			local a, b = (i - 0.5) * 2 * math.pi / n, (i + 0.5) * 2 * math.pi / n
			local r = aro[2]
			o:barra(
				"Aro",
				Vector3.new(math.cos(a) * r, aro[1], math.sin(a) * r),
				Vector3.new(math.cos(b) * r, aro[1], math.sin(b) * r),
				0.4,
				0.4,
				World.latao
			)
			if i % 3 == 0 then
				local t = i * 2 * math.pi / n
				local borda = Vector3.new(math.cos(t) * r, aro[1], math.sin(t) * r)
				o:barra("Tirante", borda, Vector3.new(0, y + 3.4 - k * 0.8, 0), 0.15, 0.15, World.latao)
			end
		end
	end
	o:enfeite("Corrente", -0.12, 0.12, y - 2, y, -0.12, 0.12, World.latao)
	for i = 1, n do
		local a = i * 2 * math.pi / n
		local r = diametro / 2
		local x, z = math.cos(a) * r, math.sin(a) * r
		o:enfeite("Lampada", x - 0.3, x + 0.3, y + 0.2, y + 1.1, z - 0.3, z + 0.3, World.betula, Mat.light)
	end
	local centro = o:enfeite("Lampada", -0.7, 0.7, y - 3, y - 1.8, -0.7, 0.7, World.betula, Mat.light)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho or 0.5
	luz.Color = Color3.fromRGB(255, 230, 190)
	luz.Parent = centro
end

-- Caixa eletrônico encostado na parede (+Z), com o ponto de uso na frente.
function Moveis.caixaEletronico(o: Kit.Obra)
	o:caixa("ATM", -1.9, 1.9, 0, 7.4, -1.2, 1.4, World.azul)
	o:enfeite("ATM", -1.6, 1.6, 6, 7.1, -1.35, -1.2, World.latao)
	o:enfeite("TelaDoATM", -1.2, 1.2, 4, 5.7, -1.3, -1.2, World.ciano, Mat.light)
	o:caixa("ATM", -1.6, 1.6, 2.9, 3.3, -2, -1.2, World.cinzaClaro)
	o:enfeite("Teclado", -0.6, 0.6, 3.3, 3.4, -1.9, -1.35, World.preto)
	o:enfeite("SaidaDeNotas", -1, 1, 2, 2.4, -1.3, -1.2, World.preto)
	o:enfeite("Cartao", 1.3, 1.6, 4.4, 5.2, -1.3, -1.2, World.verde)
	o:ponto("atm", 0, 3, -4, 180)
end

-- Banco de praça.
function Moveis.bancoDePraca(o: Kit.Obra)
	o:caixa("BancoDePraca", -3, 3, 1.4, 1.8, -1, 1, World.abeto)
	o:caixa("BancoDePraca", -3, 3, 2.2, 3.8, 0.8, 1.1, World.abeto)
	for _, x in { -2.5, 2.5 } do
		o:caixa("Pe", x - 0.2, x + 0.2, 0, 3.8, 0.75, 1.05, World.preto)
		o:enfeite("Pe", x - 0.2, x + 0.2, 0, 1.4, -0.9, 0.75, World.preto)
	end
end

-- Poste de jardim: acende à noite (módulo Time).
function Moveis.poste(o: Kit.Obra, altura: number)
	local g = o:grupo("PosteDeJardim")
	g:coluna("Haste", 0, 0, 0, 0.8, 1.4, World.preto)
	g:coluna("Haste", 0, 0, 0.8, altura, 0.45, World.preto)
	g:enfeite("Haste", -0.9, 0.9, altura + 1.8, altura + 2.1, -0.9, 0.9, World.preto)
	local l = g:enfeite("Lampada", -0.6, 0.6, altura, altura + 1.8, -0.6, 0.6, World.betula)
	l:SetAttribute("Lampada", true)
	local luz = Instance.new("PointLight")
	luz.Range = 26
	luz.Brightness = 0.7
	luz.Color = Color3.fromRGB(255, 226, 180)
	luz.Enabled = false
	luz.Parent = l
	CollectionService:AddTag(g.pai, Kit.TAG_LUZ)
end

function Moveis.arvore(o: Kit.Obra, altura: number, copa: number)
	o:coluna("Tronco", 0, 0, -1, altura * 0.6, 1.3, World.marrom)
	for i, t in { { 0, 0.55, 0, 1 }, { 0.22, 0.78, -0.12, 0.8 }, { -0.12, 0.98, 0.14, 0.55 } } do
		local r = copa / 2 * t[4]
		local c = o:em(CFrame.new(t[1] * copa, altura * t[2], t[3] * copa) * CFrame.Angles(0, i * 0.6, 0))
		c:enfeite("Folhas", -r, r, -r * 0.75, r * 0.75, -r, r, World.folha, Enum.Material.Grass)
	end
end

-- Canteiro com flores (fileiras de blocos coloridos).
function Moveis.canteiro(o: Kit.Obra, lx: number, lz: number, cores: { Color3 })
	o:caixa("Canteiro", -lx / 2, lx / 2, 0, 0.6, -lz / 2, lz / 2, World.quartzo)
	o:enfeite(
		"Terra",
		-lx / 2 + 0.3,
		lx / 2 - 0.3,
		0.5,
		0.7,
		-lz / 2 + 0.3,
		lz / 2 - 0.3,
		World.marrom,
		Enum.Material.Ground
	)
	local nx, nz = math.max(1, math.floor((lx - 0.8) / 1.5)), math.max(1, math.floor((lz - 0.8) / 1.5))
	for i = 1, nx do
		for k = 1, nz do
			local x = -lx / 2 + 0.4 + (i - 0.5) * (lx - 0.8) / nx
			local z = -lz / 2 + 0.4 + (k - 0.5) * (lz - 0.8) / nz
			local h = 1.3 + ((i * 3 + k * 5) % 3) * 0.2
			o:enfeite("Folhagem", x - 0.4, x + 0.4, 0.7, h, z - 0.4, z + 0.4, World.folha, Enum.Material.Grass)
			o:enfeite("Flor", x - 0.32, x + 0.32, h, h + 0.5, z - 0.32, z + 0.32, cores[(i + k) % #cores + 1])
		end
	end
end

function Moveis.fonte(o: Kit.Obra, diametro: number)
	local agua = World.azulClaro
	o:coluna("Fonte", 0, 0, 0, 1.9, diametro, World.quartzo)
	local a = o:coluna("Agua", 0, 0, 1.9, 1.95, diametro - 1.4, agua, false)
	a.Material = Mat.glass
	o:coluna("Fonte", 0, 0, 1.9, 5, 1.8, World.quartzo)
	o:coluna("Fonte", 0, 0, 5, 5.8, diametro * 0.42, World.quartzo)
	local b = o:coluna("Agua", 0, 0, 5.8, 5.85, diametro * 0.42 - 0.8, agua, false)
	b.Material = Mat.glass
	o:coluna("Jato", 0, 0, 5.8, 8.2, 0.6, World.branco, false).Transparency = 0.4
	for i = 0, 5 do
		local t = i * math.pi / 3
		local r = diametro * 0.21
		local x, z = math.cos(t) * r, math.sin(t) * r
		o:enfeite("Jato", x - 0.15, x + 0.15, 1.9, 5.6, z - 0.15, z + 0.15, World.branco).Transparency = 0.5
	end
end

-- Parede de cofres particulares encostada em +Z: chapa com frestas.
function Moveis.gavetas(o: Kit.Obra, largura: number, altura: number)
	local m = largura / 2
	o:caixa("Gavetas", -m, m, 0, altura, -1.4, 0, World.cinzaClaro)
	for i = 0, math.floor(altura / 1.8) do
		local y = math.min(i * 1.8, altura - 0.12)
		o:enfeite("Fresta", -m, m, y, y + 0.12, -1.44, -1.38, World.preto)
	end
	local n = math.floor(largura / 2.6)
	for i = 0, n do
		local x = -m + i * (largura - 0.12) / n
		o:enfeite("Fresta", x, x + 0.12, 0, altura, -1.44, -1.38, World.preto)
	end
end

-- Mesa de aço com barras de ouro ou maços de dinheiro.
function Moveis.mesaDoCofre(o: Kit.Obra, ouro: boolean)
	o:caixa("Mesa", -4, 4, 2.4, 2.8, -2.5, 2.5, World.pedra)
	for _, x in { -3.6, 3.2 } do
		o:enfeite("Pe", x, x + 0.4, 0, 2.4, -2.2, 2.2, World.cinza)
	end
	if ouro then
		for n = 0, 2 do
			for i = 0, 3 - n do
				local x = -3 + i * 1.5 + n * 0.75
				o:enfeite("Ouro", x, x + 1.3, 2.8 + n * 0.7, 3.4 + n * 0.7, -1.5, 1.5, World.amarelo)
			end
		end
	else
		for i = 0, 3 do
			for k = 0, 2 do
				local x, z = -3.4 + i * 1.8, -1.9 + k * 1.4
				o:enfeite("Dinheiro", x, x + 1.4, 2.8, 3.6 + ((i + k) % 3) * 0.5, z, z + 0.9, World.verde)
			end
		end
	end
end

return Moveis
