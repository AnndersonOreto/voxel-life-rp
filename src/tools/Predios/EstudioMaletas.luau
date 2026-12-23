--!strict
-- Estúdio 2 (VOX-29): o programa das maletas. Escadaria com 26 maletas numeradas, mesa com o
-- botão vermelho e o telefone, os dois painéis de valores, o sofá da torcida e a cabine do
-- banqueiro no alto, com janela para o palco. Os valores e as maletas têm atributos, para o
-- módulo dos eventos. É um jogo de sorte: só em evento gratuito da staff, sem aposta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Base = require(script.Parent.EstudioBase)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local Nomes = require(script.Parent.EstudiosNomes)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light

local em = P.em

local Maletas = {}

Maletas.LARGURA, Maletas.FUNDO = Base.LARGURA, Base.FUNDO
Maletas.FILEIRAS = { 8, 7, 6, 5 } -- maletas em cada degrau, de baixo para cima

local VINHO = World.vermelho:Lerp(World.preto, 0.35)
local OURO = World.amarelo

Maletas.VALORES = {
	{ "$ 0,50", "$ 1", "$ 5", "$ 10", "$ 25", "$ 50", "$ 75", "$ 100", "$ 200", "$ 300", "$ 400", "$ 500", "$ 750" },
	{
		"$ 1.000",
		"$ 5.000",
		"$ 10.000",
		"$ 25.000",
		"$ 50.000",
		"$ 75.000",
		"$ 100.000",
		"$ 200.000",
		"$ 300.000",
		"$ 400.000",
		"$ 500.000",
		"$ 750.000",
		"$ 1.000.000",
	},
}

local INICIO, FUNDO_DEGRAU, ALTO = 17, 4.4, 1.4

local function maleta(o: Kit.Obra, n: number)
	-- suporte fino com a maleta fechada, virada para o palco
	o:caixa("Suporte", -0.35, 0.35, 0, 2.7, -0.35, 0.35, World.latao)
	o:caixa("Suporte", -1.3, 1.3, 2.7, 2.85, -0.6, 0.6, World.latao)
	local m = o:grupo("Maleta")
	m.pai:SetAttribute("numero", n)
	m:caixa("Maleta", -1.35, 1.35, 2.85, 4.7, -0.4, 0.4, E.ACO:Lerp(World.quartzo, 0.4), Enum.Material.Metal)
	m:enfeite("Friso", -1.4, 1.4, 3.7, 3.82, -0.44, 0.44, World.cinza)
	m:enfeite("Alca", -0.5, 0.5, 4.7, 4.95, -0.1, 0.1, World.preto)
	m:letreiro(tostring(n), 0, 3.85, -0.44, 1.5, 1.4, World.quartzo, World.preto)
	o:ponto("maleta", 0, 3, 2.2, 0):SetAttribute("numero", n)
end

local function escadaria(o: Kit.Obra)
	local n = 0
	for i, quantas in Maletas.FILEIRAS do
		local z0 = INICIO + (i - 1) * FUNDO_DEGRAU
		local fim = if i == #Maletas.FILEIRAS then 35.6 else z0 + FUNDO_DEGRAU
		o:caixa("Degrau", -19.6, 19.6, 0, i * ALTO, z0, fim, VINHO)
		o:enfeite("LuzDoDegrau", -19.6, 19.6, i * ALTO - 0.4, i * ALTO - 0.15, z0 - 0.08, z0, OURO, LUZ)
		o:enfeite("Friso", -19.6, 19.6, (i - 1) * ALTO + 0.2, (i - 1) * ALTO + 0.3, z0 - 0.06, z0, World.quartzo, LUZ)
		for k = 1, quantas do
			n += 1
			-- quem olha da plateia lê os números da esquerda para a direita
			local x = ((quantas + 1) / 2 - k) * 4.8
			maleta(em(o, x, i * ALTO, z0 + 0.8), n)
		end
	end
	-- fundo: leque de painéis e o nome
	local f = em(o, 0, 0, 35.8)
	for i = -5, 5 do
		local alto = 19 - math.abs(i) * 0.9
		local cor = if i % 2 == 0 then VINHO else World.laranja:Lerp(World.vermelho, 0.55)
		f:enfeite("Leque", i * 3.5 - 1.65, i * 3.5 + 1.65, 5.6, alto, -0.4, 0, cor)
		f:enfeite("Luz", i * 3.5 - 1.8, i * 3.5 - 1.65, 5.6, alto, -0.5, 0, OURO, LUZ)
	end
	f:letreiroGrande(Nomes.maletas, 0, 14.4, -0.5, 26, 3.6, World.preto, OURO)
end

local function mesa(o: Kit.Obra)
	local c = em(o, 0, 0, 7.6)
	c:coluna("Tablado", 0, 0, 0, 0.6, 17, World.preto:Lerp(VINHO, 0.4))
	P.anel(c, 8.4, 0.2, 0.24, 0.3, 24, OURO, LUZ)
	c:caixa("Mesa", -1.9, 1.9, 0.6, 3.6, -1, 1, World.quartzo)
	c:enfeite("Friso", -2, 2, 2.4, 2.7, -1.1, 1.1, OURO, LUZ)
	c:caixa("Tampo", -2.3, 2.3, 3.6, 3.9, -1.3, 1.3, World.preto)
	-- o botão, com a tampa de vidro levantada
	c:coluna("Botao", 0.9, 0, 3.9, 4.1, 1.7, World.latao, false)
	c:coluna("Botao", 0.9, 0, 4.1, 4.45, 1.2, World.vermelho, false).Material = LUZ
	c:vidro(0.1, 1.7, 4.1, 5.3, 0.9, 1)
	-- telefone do banqueiro
	c:enfeite("Telefone", -1.7, -0.3, 3.9, 4.4, -0.6, 0.6, World.vermelho)
	c:enfeite("Telefone", -1.9, -0.1, 4.6, 4.9, -0.3, 0.3, World.vermelho)
	for _, x in { -1.7, -0.6 } do
		c:enfeite("Telefone", x, x + 0.3, 4.4, 4.6, -0.25, 0.25, World.preto)
	end
	c:ponto("botao_topa", -4, 3.6, 0, -90)
	c:ponto("telefone_do_banqueiro", 4, 3.6, 0, 90)
	-- a maleta do participante fica num pedestal
	local b = em(c, 0, 0.6, 5)
	b:coluna("Pedestal", 0, 0, 0, 2.6, 1.4, World.latao)
	b:coluna("Pedestal", 0, 0, 2.6, 2.9, 3, World.quartzo)
	b:ponto("maleta_do_participante", 0, 3.2, -2.6, 180)
end

local function valores(o: Kit.Obra)
	for i, lista in Maletas.VALORES do
		-- de frente: os menores à esquerda, os maiores à direita
		local s = if i == 1 then 1 else -1
		local t = em(o, s * 24.6, 0, 20.6, s * 40)
		t:caixa("Base", -3.8, 3.8, 0, 1, -0.6, 0.8, World.preto)
		t:caixa("Painel", -3.6, 3.6, 1, 18.4, 0, 0.5, World.preto)
		t:enfeite("Moldura", -3.9, 3.9, 18.4, 18.8, -0.2, 0.6, OURO, LUZ)
		for k, v in lista do
			local y = 18.4 - k * 1.3
			local fundo = if i == 1 then World.azul else World.vermelho
			local p = E.tela(t, "valor", v, 0, y, 0, 6.8, 1.12, fundo, World.quartzo)
			p:SetAttribute("ordem", (i - 1) * 13 + k)
		end
	end
end

local function torcida(o: Kit.Obra, s: number)
	local t = em(o, -s * 18.6, 0, 8, -s * 90)
	t:caixa("Tablado", -6, 6, 0, 0.5, -2.4, 3, VINHO)
	Moveis.sofa(em(t, 0, 0.5, 0.8), 9, OURO)
	t:ponto("torcida", 0, 3.5, -4.4, 180)
end

function Maletas.construir(modelo: Model, cf: CFrame)
	local s = -1
	local o = Base.construir(modelo, cf, {
		numero = 2,
		nome = Nomes.maletas,
		cor = VINHO,
		brilho = OURO,
		s = s,
		cabine = "cabine_do_banqueiro",
		-- a maleta com a interrogação
		icone = function(q: Kit.Obra)
			q:enfeite("Maleta", -4.4, 4.4, 3, 10, -0.6, 0, World.pedra)
			q:enfeite("Maleta", -4.4, 4.4, 6.3, 6.6, -0.7, -0.6, World.preto)
			q:enfeite("Alca", -1.6, 1.6, 11.4, 12, -0.5, 0, World.preto)
			for _, x in { -1.6, 1.2 } do
				q:enfeite("Alca", x, x + 0.4, 10, 11.4, -0.5, 0, World.preto)
			end
			for _, x in { -3, 2.2 } do
				q:enfeite("Fecho", x, x + 0.8, 6, 7, -0.8, -0.7, OURO)
			end
			q:letreiroGrande("?", 0, 6.4, -0.75, 3.4, 5, World.preto, OURO)
		end,
	})
	escadaria(o:grupo("Maletas"))
	mesa(o:grupo("Mesa"))
	valores(o:grupo("Valores"))
	torcida(o:grupo("Torcida"), s)
	-- a sala do banqueiro: escrivaninha, abajur e o telefone vermelho
	local b = em(o:grupo("Banqueiro"), 0, Base.CABINE, 0)
	Moveis.escrivaninha(em(b, s * 38.6, 0, 29.4, s * 90), 8, World.marrom)
	Moveis.cadeira(em(b, s * 41.6, 0, 29.4, s * 90), VINHO)
	b:enfeite("Telefone", s * 38.6 - 0.5, s * 38.6 + 0.5, 3.1, 3.7, 27, 28, World.vermelho)
	Moveis.estante(em(b, s * 45.4, 0, 35.6), 6, 7.4, World.marrom)
end

return Maletas
