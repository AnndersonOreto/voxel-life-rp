--!strict
-- Luzes da pista do aeroporto (VOX-33), como num aeroporto de verdade: aproximação, soleira
-- verde, zona de toque, eixo, bordas, PAPI, fim de pista vermelho e as azuis do táxi. Mesmas
-- coordenadas da Pista: x ao longo da pista, z = 0 no eixo, y = 0 na altura da calçada.
--
-- As luzes de aproximação saem da cabeceira leste para o mar, em cima de um píer. Os
-- "coelhos" (o clarão que corre até a pista) têm a etiqueta LuzSequencial: quem os acende em
-- ordem é o módulo Time (src/modules/Time/Client/Sequence.luau).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = A.LUZ
local em = P.em

local L = {}

L.TAG_SEQUENCIA = "LuzSequencial"
L.PASSO = 15 -- entre as barras de aproximação
L.BARRAS = 28 -- na aproximação completa (leste)
L.CURTA = 8 -- na simples (oeste)
L.TRAVESSA = 10 -- a barra da travessa larga; até ela vão as fileiras vermelhas
L.TRAVESSA_CURTA = 5
L.PIER = -1.4 -- piso do píer

-- meia: metade do comprimento da pista; borda: meia largura; topo: piso da pista
-- terra: da soleira até a água, a leste e a oeste; saidas: x das ligações com o táxi, em -Z.
export type Medidas = {
	meia: number,
	borda: number,
	topo: number,
	toque: number,
	terra: { number },
	saidas: { number },
}

-- Uma barra de lâmpadas (n) atravessada na aproximação.
local function barra(
	o: Kit.Obra,
	x: number,
	y: number,
	z: number,
	n: number,
	passo: number,
	cor: Color3,
	alcance: number?
)
	for i = 1, n do
		local q = z + (i - (n + 1) / 2) * passo
		local meio = i == math.ceil(n / 2)
		A.foco(o, x, y, q, 0.8, 0.5, 1, cor, if meio then alcance else nil, 1.1)
	end
	local w = (n * passo) / 2
	o:enfeite("Suporte", x - 0.15, x + 0.15, y - 0.25, y, z - w, z + w, A.ESCURO)
end

-- Aproximação para quem pousa vindo de +X: a obra tem a cabeceira em x = 0.
local function aproximacao(o: Kit.Obra, m: Medidas, completa: boolean, terra: number)
	local g = o:grupo(if completa then "AproximacaoLeste" else "AproximacaoOeste")
	local y = m.topo + 0.3
	local n = if completa then L.BARRAS else L.CURTA
	local fim = n * L.PASSO
	local coelhos = Instance.new("Model")
	coelhos.Name = "Coelhos"
	local c = Kit.nova(coelhos, g.cf)
	for i = 1, n do
		local x = i * L.PASSO
		barra(g, x, y, 0, 5, 1.7, LUZ.branca, if i % 2 == 0 then 22 else nil)
		if completa and i < L.TRAVESSA then
			for _, s in { -1, 1 } do
				barra(g, x, y, s * 15, 4, 1.7, LUZ.vermelha, if i % 3 == 1 then 20 else nil)
			end
		end
		-- as pernas: na terra, um poste; no mar, o píer
		if x < terra and i > 2 then
			g:enfeite("Poste", x - 0.2, x + 0.2, -1.6, y, -0.2, 0.2, A.ESCURO)
			if completa and i < L.TRAVESSA then
				for _, z in { -15, 15 } do
					g:enfeite("Poste", x - 0.2, x + 0.2, -1.6, y, z - 0.2, z + 0.2, A.ESCURO)
				end
			end
		end
		if i > 3 then
			local f = c:enfeite("Coelho", x + 0.9, x + 1.8, y + 0.2, y + 1.1, -0.6, 0.6, World.branco, Mat.light)
			f.Transparency = 1
			f.CastShadow = false
			f:SetAttribute("Ordem", n - i + 1) -- corre do mar para a pista
		end
	end
	CollectionService:AddTag(coelhos, L.TAG_SEQUENCIA)
	coelhos.Parent = g.pai
	-- as travessas
	if completa then
		for _, s in { -1, 1 } do
			barra(g, L.TRAVESSA_CURTA * L.PASSO, y, s * 8, 4, 1.7, LUZ.branca, 20)
			barra(g, L.TRAVESSA * L.PASSO, y, s * 13.4, 10, 1.7, LUZ.branca, 24)
			for _, z in { 7, 13, 20 } do
				local x = L.TRAVESSA * L.PASSO
				g:enfeite("Poste", x - 0.2, x + 0.2, -1.6, y, s * z - 0.2, s * z + 0.2, A.ESCURO)
			end
		end
	else
		for _, s in { -1, 1 } do
			barra(g, 4 * L.PASSO, y, s * 9, 5, 1.7, LUZ.branca, 20)
		end
	end
	-- píer estreito sobre o mar, com estacas, até passar da última barra
	local p = g:grupo("Pier")
	local x0, x1 = terra - 10, fim + 8
	p:caixa("Piso", x0, x1, L.PIER - 0.5, L.PIER, -2.6, 2.6, A.CONCRETO, Mat.sidewalk)
	for _, z in { -2.3, 2.3 } do
		p:caixa("Viga", x0, x1, L.PIER - 1.4, L.PIER - 0.5, z - 0.35, z + 0.35, A.CONCRETO:Lerp(World.cinza, 0.25))
	end
	for x = terra + 14, x1 - 2, 30 do
		for _, z in { -2.3, 2.3 } do
			p:coluna("Estaca", x, z, -46, L.PIER - 1.2, 1.6, A.CONCRETO:Lerp(World.cinza, 0.3))
			p:coluna("Craca", x, z, -14.6, -12, 1.75, World.verde:Lerp(World.preto, 0.45), false)
		end
		p:enfeite("Travessa", x - 0.5, x + 0.5, L.PIER - 2.2, L.PIER - 1.3, -3.2, 3.2, A.CONCRETO)
	end
	for i = 1, n do
		local x = i * L.PASSO
		if x > terra then
			for _, z in { -3.4, 3.4 } do
				p:enfeite("Haste", x - 0.12, x + 0.12, L.PIER - 0.4, y, z - 0.12, z + 0.12, A.ESCURO)
			end
		end
	end
	PatioPecas.noite(g)
end

-- Soleira: a fileira verde de quem chega, com as asas para fora, e o vermelho de quem decola
-- para este lado. A obra tem a cabeceira em x = 0 e a pista em -X.
local function soleira(o: Kit.Obra, m: Medidas)
	local g = o:grupo("Soleira")
	local n = 22
	for i = 0, n do
		local z = -m.borda + 2 * m.borda * i / n
		A.foco(g, 1.7, m.topo, z, 0.7, 0.45, 0.9, LUZ.verde, if i % 4 == 2 then 20 else nil, 1)
		if i % 3 == 0 then
			A.foco(g, 0.8, m.topo, z, 0.5, 0.4, 0.9, LUZ.vermelha)
		end
	end
	for _, s in { -1, 1 } do
		for i = 0, 6 do
			local z = s * (m.borda + 3 + i * 2)
			A.foco(g, 1.7, m.topo - 0.2, z, 0.7, 0.65, 0.9, LUZ.verde, if i == 3 then 18 else nil, 1)
		end
		g:enfeite(
			"Suporte",
			1.2,
			2.2,
			m.topo - 0.5,
			m.topo - 0.2,
			s * (m.borda + 9) - 7,
			s * (m.borda + 9) + 7,
			A.CONCRETO
		)
	end
	PatioPecas.noite(g)
end

-- Zona de toque: três lâmpadas de cada lado do eixo, da soleira até depois do ponto de toque.
local function toque(o: Kit.Obra, m: Medidas)
	local g = o:grupo("ZonaDeToque")
	for i = 1, 20 do
		for _, s in { -1, 1 } do
			for k = 0, 2 do
				A.foco(g, -i * L.PASSO, m.topo, s * (13 + k * 1.7), 0.7, 0.16, 0.8, LUZ.branca)
			end
		end
	end
	PatioPecas.noite(g)
end

-- PAPI: quatro caixas à esquerda de quem pousa, na altura do ponto de toque. Duas brancas e
-- duas vermelhas = na rampa certa.
local function papi(o: Kit.Obra, m: Medidas)
	local g = o:grupo("Papi")
	for i = 0, 3 do
		local z = m.borda + 9 + i * 4.2
		g:caixa("Laje", -m.toque - 1.6, -m.toque + 1.6, -2, -1, z - 1.6, z + 1.6, A.CONCRETO, Mat.sidewalk)
		g:caixa("Caixa", -m.toque - 1.2, -m.toque + 1.2, -0.5, 0.7, z - 1.3, z + 1.3, World.laranja)
		for _, d in { -0.9, 0.9 } do
			g:enfeite("Pe", -m.toque - 0.8, -m.toque + 0.8, -1, -0.5, z + d - 0.12, z + d + 0.12, A.ESCURO)
		end
		local cor = if i < 2 then LUZ.vermelha else LUZ.branca
		A.foco(g, -m.toque + 1.3, -0.3, z, 0.3, 0.8, 2, cor, 18, 1.2)
	end
	PatioPecas.noite(g)
end

-- Uma luz de borda: pé, corpo e a lâmpada.
local function borda(g: Kit.Obra, x: number, y: number, z: number, cor: Color3, alcance: number?)
	g:enfeite("Pe", x - 0.45, x + 0.45, y - 0.5, y + 0.12, z - 0.45, z + 0.45, A.ESCURO)
	A.foco(g, x, y + 0.12, z, 0.62, 0.75, 0.62, cor, alcance, 0.9)
end

function L.pista(o: Kit.Obra, m: Medidas)
	local b = o:grupo("LuzesDeBorda")
	local passo = 26
	local n = math.floor(m.meia / passo)
	for i = -n, n do
		local saida = false
		for _, x in m.saidas do
			saida = saida or math.abs(i * passo - x) < 15
		end
		for _, s in if saida then { 1 } else { -1, 1 } do
			borda(b, i * passo, m.topo, s * (m.borda + 1.6), LUZ.branca, if i % 2 == 0 then 22 else nil)
		end
	end
	PatioPecas.noite(b)
	local c = o:grupo("LuzesDoEixo")
	for x = -m.meia + 13, m.meia - 13, 13 do
		A.foco(c, x, m.topo, 0.9, 0.9, 0.14, 0.6, LUZ.branca)
	end
	PatioPecas.noite(c)
	for i, s in { 1, -1 } do
		local q = em(o, s * m.meia, 0, 0, if s > 0 then 0 else 180)
		aproximacao(q, m, i == 1, m.terra[i])
		soleira(q, m)
		toque(q, m)
		papi(q, m)
	end
end

-- Luzes azuis na beira do táxi: por pontos { x, z }.
function L.taxi(o: Kit.Obra, pontos: { { number } }, topo: number)
	local g = o:grupo("LuzesDoTaxi")
	for i, p in pontos do
		borda(g, p[1], topo, p[2], LUZ.azul, if i % 3 == 0 then 14 else nil)
	end
	PatioPecas.noite(g)
end

return L
