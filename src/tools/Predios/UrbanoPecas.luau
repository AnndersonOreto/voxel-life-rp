--!strict
-- Mobiliário de rua do Passeio da Avenida (VOX-30): floreira com bancos, poste moderno, lixeiras,
-- hidrante, armário de rede, bicicletário, mesa de xadrez, painel de arte, jatos de água no chão,
-- escultura, arquibancada, espreguiçadeira e pombos. O chão fica em y = 0. Nada tem texto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em = P.em

local GRAFITE = World.cinza:Lerp(World.preto, 0.35)
local CONCRETO = World.cinzaClaro:Lerp(World.quartzo, 0.45)
local MADEIRA = World.carvalho:Lerp(World.abeto, 0.35)
local ACO = World.laranja:Lerp(World.marrom, 0.62) -- aço enferrujado de propósito
local TABUA = Enum.Material.WoodPlanks
local TERRA = Enum.Material.Ground

local U = {}

-- Floreira comprida (ao longo de x) com um banco de madeira de cada lado.
function U.floreira(o: Kit.Obra, comprimento: number, s: Random)
	local m = comprimento / 2
	o:caixa("Floreira", -m, m, 0, 2, -1.5, 1.5, CONCRETO)
	o:enfeite("Terra", -m + 0.3, m - 0.3, 1.9, 2.08, -1.2, 1.2, World.marrom, TERRA)
	for _, k in { -1, 1 } do
		local a, b = P.lados(k, 1.5, 3.3)
		o:caixa("Banco", -m + 1, m - 1, 1.3, 1.7, a, b, MADEIRA, TABUA)
		for _, x in { -m + 2, 0, m - 2 } do
			o:enfeite("Pe", x - 0.2, x + 0.2, 0, 1.3, a + 0.2, b - 0.2, GRAFITE)
		end
	end
	local plantas = { "lavanda", "capim", "flores", "bola", "capim", "rosa" }
	local n = math.floor((comprimento - 1) / 2)
	for i = 1, n do
		local x = -m + 0.5 + (i - 0.5) * (comprimento - 1) / n
		J.PLANTAS[plantas[(i + math.floor(m)) % #plantas + 1]](em(o, x, 1.95, s:NextNumber(-0.3, 0.3)), s)
	end
end

-- Poste fino com dois braços: acende à noite.
function U.poste(o: Kit.Obra)
	local g = o:grupo("PosteModerno")
	g:coluna("Haste", 0, 0, -1, 0.4, 1.3, GRAFITE)
	g:caixa("Haste", -0.22, 0.22, 0.4, 13.6, -0.22, 0.22, GRAFITE)
	for _, k in { -1, 1 } do
		local a, b = P.lados(k, 0.2, 3.4)
		g:enfeite("Braco", -0.2, 0.2, 13.2, 13.5, a, b, GRAFITE)
		local c, d = P.lados(k, 1.6, 3.3)
		local l = g:enfeite("Lampada", -0.35, 0.35, 13.05, 13.2, c, d, World.betula:Lerp(World.quartzo, 0.4))
		PatioPecas.luz(l, 30, 0.6)
	end
	PatioPecas.noite(g)
end

-- Quatro lixeiras de reciclagem.
function U.lixeiras(o: Kit.Obra)
	for i, cor in { World.azulClaro, World.vermelho, World.verde, World.amarelo } do
		local x = (i - 2.5) * 1.9
		o:caixa("Lixeira", x - 0.8, x + 0.8, 0.3, 2.9, -0.7, 0.7, cor)
		o:enfeite("Lixeira", x - 0.9, x + 0.9, 2.9, 3.2, -0.8, 0.8, GRAFITE)
		o:enfeite("Boca", x - 0.5, x + 0.5, 2.3, 2.6, -0.74, -0.7, World.preto)
	end
	o:caixa("Suporte", -3.9, 3.9, 0, 0.3, -0.5, 0.5, GRAFITE)
end

function U.hidrante(o: Kit.Obra)
	local cor = World.vermelho
	o:coluna("Hidrante", 0, 0, 0, 0.3, 1.5, cor)
	o:coluna("Hidrante", 0, 0, 0.3, 2, 1, cor)
	o:coluna("Hidrante", 0, 0, 2, 2.25, 1.3, cor, false)
	o:coluna("Hidrante", 0, 0, 2.25, 2.7, 0.7, cor, false)
	o:disco("Bocal", 0, 1.4, 0, 0.6, 1.5, World.latao)
	em(o, 0, 0, 0, 90):disco("Bocal", 0, 1.4, 0, 0.5, 1.6, World.latao)
end

function U.bueiro(o: Kit.Obra)
	o:coluna("Bueiro", 0, 0, -0.1, 0.05, 2.6, GRAFITE, false)
	for i = -2, 2 do
		o:enfeite("Bueiro", -0.9, 0.9, 0.05, 0.08, i * 0.38 - 0.07, i * 0.38 + 0.07, World.pedra)
	end
end

-- Armário de rede elétrica, pintado por algum artista.
function U.armario(o: Kit.Obra, a: Color3, b: Color3)
	o:caixa("Armario", -1.4, 1.4, 0, 4.2, -0.8, 0.8, World.pedra)
	o:enfeite("Armario", -1.5, 1.5, 4.2, 4.4, -0.9, 0.9, GRAFITE)
	for i = 0, 5 do
		local cor = if i % 2 == 0 then a else b
		o:enfeite("Pintura", -1.4, 1.4, 0.2 + i * 0.62, 0.2 + (i + 1) * 0.62, -0.83, -0.8, cor)
	end
	o:enfeite("Fresta", -0.03, 0.03, 0.2, 4, -0.85, -0.8, World.preto)
end

-- Bicicleta de rua, com a frente em -Z.
function U.bicicleta(o: Kit.Obra, cor: Color3)
	for _, z in { -1.6, 1.6 } do
		local r = em(o, 0, 1.15, z, 90)
		r:disco("Pneu", 0, 0, 0, 2.3, 0.16, World.preto)
		r:disco("Aro", 0, 0, 0, 1.9, 0.2, World.cinzaClaro)
	end
	local v = Vector3.new
	local tras, pedal, selim, guidao, frente =
		v(0, 1.15, 1.6), v(0, 1.1, 0.25), v(0, 2.7, 0.75), v(0, 2.9, -1.1), v(0, 1.15, -1.6)
	for _, q in
		{
			{ tras, pedal },
			{ tras, selim },
			{ pedal, selim },
			{ selim, guidao },
			{ pedal, guidao },
			{ guidao, frente },
		}
	do
		o:barra("Quadro", q[1], q[2], 0.16, 0.16, cor)
	end
	o:enfeite("Selim", -0.25, 0.25, 2.85, 3.05, 0.4, 1.2, World.preto)
	o:enfeite("Guidao", -0.8, 0.8, 3.2, 3.35, -1.2, -1.05, World.preto)
	o:enfeite("Guidao", -0.08, 0.08, 2.8, 3.25, -1.2, -1.05, World.cinzaClaro)
	o:enfeite("Pedal", -0.5, 0.5, 1, 1.12, 0.1, 0.4, World.preto)
end

-- Arcos de prender bicicleta em fila (ao longo de x), com algumas bicicletas presas.
function U.bicicletario(o: Kit.Obra, vagas: number, cores: { Color3 })
	for i = 1, vagas do
		local x = (i - (vagas + 1) / 2) * 2.6
		for _, z in { -1.1, 1.1 } do
			o:caixa("Arco", x - 0.12, x + 0.12, 0, 2.6, z - 0.12, z + 0.12, World.cinzaClaro)
		end
		o:enfeite("Arco", x - 0.12, x + 0.12, 2.6, 2.84, -1.22, 1.22, World.cinzaClaro)
		local cor = cores[i]
		if cor and cor ~= World.preto then
			U.bicicleta(em(o, x + 0.55, 0, 0, if i % 2 == 0 then 180 else 0), cor)
		end
	end
end

-- Mesa de concreto com tabuleiro de xadrez e quatro banquinhos. `jogo`: com as peças.
function U.mesa(o: Kit.Obra, jogo: boolean)
	o:coluna("Mesa", 0, 0, 0, 2.5, 1.2, CONCRETO)
	o:caixa("Mesa", -1.9, 1.9, 2.5, 2.9, -1.9, 1.9, CONCRETO)
	o:enfeite("Tabuleiro", -1.4, 1.4, 2.9, 2.93, -1.4, 1.4, World.betula)
	for i = 0, 7 do
		for k = 0, 7 do
			if (i + k) % 2 == 1 then
				local x, z = -1.4 + i * 0.35, -1.4 + k * 0.35
				o:enfeite("Casa", x, x + 0.35, 2.93, 2.945, z, z + 0.35, World.abeto:Lerp(World.preto, 0.4))
			end
		end
	end
	if jogo then
		-- uma partida pela metade: { coluna, linha, altura }
		local pecas = {
			{ { 0, 7, 0.4 }, { 4, 7, 0.65 }, { 5, 6, 0.3 }, { 6, 5, 0.3 }, { 3, 4, 0.3 }, { 2, 5, 0.45 } },
			{ { 6, 0, 0.65 }, { 5, 0, 0.4 }, { 5, 1, 0.3 }, { 6, 1, 0.3 }, { 2, 2, 0.45 }, { 1, 3, 0.3 } },
		}
		for lado, lista in pecas do
			for _, q in lista do
				local x, z = -1.4 + (q[1] + 0.5) * 0.35, -1.4 + (q[2] + 0.5) * 0.35
				local cor = if lado == 1 then World.quartzo else World.preto
				o:coluna("Peca", x, z, 2.94, 2.94 + q[3], 0.2, cor, false)
			end
		end
	end
	for i = 0, 3 do
		local b = em(o, 0, 0, 0, i * 90)
		b:coluna("Banquinho", 0, -3.2, 0, 1.5, 1.1, CONCRETO)
		b:coluna("Banquinho", 0, -3.2, 1.5, 1.75, 1.6, MADEIRA, false)
	end
end

local PAREDAO = 7.6 -- altura dos painéis
local NOITE = World.azul:Lerp(World.preto, 0.45)

-- O que está pintado em cada painel; a pintura fica em z = -0.5, de -w a w. Poucas cores em
-- cada um, sem figura de desenho infantil.
local AREIA = World.arenito:Lerp(World.quartzo, 0.55)
local BARRO = World.terracota:Lerp(World.vermelho, 0.2)
local PETROLEO = World.ciano:Lerp(World.preto, 0.5)

local ARTES: { (o: Kit.Obra, w: number) -> () } = {
	-- círculos encostados embaixo, um dentro do outro, e faixas compridas
	function(o, w)
		o:enfeite("Pintura", -w, w, 0.4, PAREDAO, -0.53, -0.5, AREIA)
		local tons = { PETROLEO, AREIA, BARRO, AREIA, World.laranja:Lerp(World.marrom, 0.25), PETROLEO }
		for i, cor in tons do
			local d = 6.8 - (i - 1) * 1.16
			o:disco("Pintura", w * 0.34, 0.55 + d / 2, -0.53 - i * 0.02, d, 0.04, cor)
		end
		for i, q in { { 0.4, 1.1, 0.55 }, { 1.7, 0.45, 0.2 }, { 2.7, 0.8, 0.42 }, { 4.1, 0.3, 0.1 }, { 5, 1.2, 0.3 } } do
			local cor = if i % 2 == 0 then BARRO else PETROLEO
			o:enfeite("Pintura", -w, -w + 2 * w * q[3], q[1], q[1] + q[2], -0.7, -0.66, cor)
		end
	end,
	-- a cidade de noite, em azuis, com uma janela acesa aqui e ali
	function(o, w)
		o:enfeite("Pintura", -w, w, 0.4, PAREDAO, -0.53, -0.5, NOITE)
		o:disco("Pintura", -w * 0.5, 5.4, -0.53, 2.7, 0.06, AREIA)
		local alturas = { 2.6, 4.9, 3.4, 5.7, 4.2, 6.6, 3, 5.1, 3.9, 6, 2.8, 4.4 }
		for i, h in alturas do
			local x0 = -w + (i - 1) * w / 6
			local cor = PETROLEO:Lerp(World.ciano, i * 5 % 7 / 8)
			o:enfeite("Pintura", x0, x0 + w / 6, 0.4, h, -0.58, -0.53, cor)
			if i % 3 ~= 1 then
				local y = h - 0.9 - i % 2 * 0.8
				o:enfeite("Pintura", x0 + w / 20, x0 + w / 8, y, y + 0.45, -0.61, -0.58, World.laranja)
			end
		end
	end,
	-- azulejo: quadrados cortados na diagonal, em preto, barro e areia
	function(o, w)
		o:enfeite("Pintura", -w, w, 0.4, PAREDAO, -0.53, -0.5, AREIA)
		local cores = { GRAFITE, BARRO, GRAFITE, PETROLEO }
		local colunas = 10
		local lado, alto = 2 * w / colunas, (PAREDAO - 0.4) / 6
		for i = 0, colunas - 1 do
			for k = 0, 5 do
				local x0, y0 = -w + i * lado, 0.4 + k * alto
				local cor = cores[(i * 3 + k * 5) % #cores + 1]
				if (i * 7 + k * 3) % 5 < 2 then
					o:enfeite("Pintura", x0, x0 + lado, y0, y0 + alto, -0.58, -0.53, cor)
				elseif (i + k * 2) % 3 > 0 then
					-- meia peça: uma cunha deitada na parede
					local cunha = Instance.new("WedgePart")
					cunha.Name = "Pintura"
					cunha.Anchored = true
					cunha.CanCollide = false
					cunha.CastShadow = false
					cunha.Material = Mat.built
					cunha.Color = cor
					cunha.Size = Vector3.new(0.05, alto, lado)
					local vira = if (i + k) % 2 == 0 then 90 else -90
					cunha.CFrame = o.cf
						* CFrame.new(x0 + lado / 2, y0 + alto / 2, -0.555)
						* CFrame.Angles(0, math.rad(vira), 0)
					cunha.Parent = o.pai
				end
			end
		end
	end,
}
U.ARTES = #ARTES

-- Painel de concreto com uma pintura de cada lado.
function U.painel(o: Kit.Obra, largura: number, frente: number, verso: number)
	local w = largura / 2
	o:caixa("Painel", -w - 0.3, w + 0.3, -1.5, PAREDAO + 0.3, -0.5, 0.5, CONCRETO)
	ARTES[frente](o, w)
	ARTES[verso](em(o, 0, 0, 0, 180), w)
end

-- Jatos que saem do chão molhado: nx por nz bicos, com luz à noite.
function U.jatos(o: Kit.Obra, nx: number, nz: number, passo: number)
	local g = o:grupo("Jatos")
	for i = 1, nx do
		for k = 1, nz do
			local x, z = (i - (nx + 1) / 2) * passo, (k - (nz + 1) / 2) * passo
			local h = 3 + 2.6 * math.abs(math.sin(i * 1.1 + k * 0.8))
			g:coluna("Bico", x, z, -0.05, 0.1, 1, World.cinzaClaro, false)
			for n, t in { { 0.34, 1, 0.45 }, { 0.6, 0.55, 0.65 } } do
				local j = g:enfeite("Jato", -t[1] / 2, t[1] / 2, 0.1, h * t[2], -t[1] / 2, t[1] / 2, World.branco)
				j.CFrame = o.cf * CFrame.new(x, 0.1 + h * t[2] / 2, z) * CFrame.Angles(0, n * 0.8, 0)
				j.Transparency = t[3]
			end
			local poca = g:coluna("Poca", x, z, 0.05, 0.07, 2.6, World.azulClaro, false)
			poca.Material = Mat.glass
			poca.Transparency = 0.5
			if (i + k) % 2 == 0 then
				local l = g:coluna("Lampada", x, z, 0.1, 0.13, 0.7, World.quartzo, false)
				PatioPecas.luz(l, 9, 0.7)
			end
		end
	end
	PatioPecas.noite(g)
end

-- Escultura: quadros de aço em fila (ao longo de z), cada um girado um pouco mais. Dá para
-- atravessar por dentro.
function U.escultura(o: Kit.Obra, quadros: number)
	local r = 5
	for i = 1, quadros do
		local giro = (i - (quadros + 1) / 2) * math.rad(11)
		local q = o:em(CFrame.new(0, r + 1.1, (i - (quadros + 1) / 2) * 2.1) * CFrame.Angles(0, 0, giro))
		for k = 0, 3 do
			local b = q:em(CFrame.Angles(0, 0, k * math.pi / 2))
			b:enfeite("Aco", -r, r, r - 0.35, r + 0.35, -0.35, 0.35, ACO:Lerp(World.marrom, i % 3 * 0.12))
		end
	end
end

-- Arquibancada em meia-lua, aberta para -Z: `degraus` fileiras a partir do raio dado.
function U.arquibancada(o: Kit.Obra, raio: number, degraus: number)
	local n = 12
	for d = 1, degraus do
		local r0 = raio + (d - 1) * 3
		for i = 0, n - 1 do
			local a = math.pi * ((i + 0.5) / n - 0.5)
			local b = o:em(CFrame.Angles(0, a, 0) * CFrame.new(0, 0, r0))
			local meia = math.tan(math.pi / n / 2) * (r0 + 3) + 0.02
			b:caixa("Degrau", -meia, meia, -1.5, d * 1.3 - 0.2, 0, 3, CONCRETO, Enum.Material.Concrete)
			b:caixa("Assento", -meia + 0.15, meia - 0.15, d * 1.3 - 0.2, d * 1.3, 0.1, 1.9, MADEIRA, TABUA)
		end
	end
end

-- Espreguiçadeira larga de madeira, com os pés para -Z.
function U.espreguicadeira(o: Kit.Obra)
	o:caixa("Espreguicadeira", -1.6, 1.6, 0.5, 0.9, -3.4, 0.8, MADEIRA, TABUA)
	local e = o:em(CFrame.new(0, 0.7, 0.8) * CFrame.Angles(math.rad(-38), 0, 0))
	e:caixa("Espreguicadeira", -1.6, 1.6, -0.2, 0.2, 0, 3.2, MADEIRA, TABUA)
	for _, x in { -1.2, 1.2 } do
		o:enfeite("Pe", x - 0.15, x + 0.15, 0, 0.5, -3, 2.4, GRAFITE)
		o:enfeite("Pe", x - 0.12, x + 0.12, 0.5, 2.1, 2.2, 2.45, GRAFITE)
	end
end

function U.pombo(o: Kit.Obra, comendo: boolean)
	local cor = World.pedra:Lerp(World.azul, 0.12)
	o:enfeite("Pombo", -0.22, 0.22, 0.2, 0.6, -0.4, 0.4, cor)
	o:enfeite("Pombo", -0.16, 0.16, 0.36, 0.5, 0.4, 0.75, cor:Lerp(World.preto, 0.4))
	local y = if comendo then 0.12 else 0.62
	o:enfeite("Pombo", -0.14, 0.14, y, y + 0.28, -0.62, -0.32, World.ciano:Lerp(World.cinza, 0.5))
	o:enfeite("Pombo", -0.05, 0.05, y + 0.08, y + 0.16, -0.76, -0.62, World.laranja)
	for _, x in { -0.1, 0.1 } do
		o:enfeite("Pe", x - 0.03, x + 0.03, 0, 0.2, -0.05, 0.02, World.laranja)
	end
end

return U
