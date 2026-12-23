--!strict
-- Estúdio 1 (VOX-29): o programa de perguntas. Palco redondo com a mesa do apresentador e do
-- participante, telão com a pergunta e as quatro alternativas, tabela de prêmios até 1 milhão,
-- a bancada dos universitários e as cartas. As telas têm o atributo `tela`, para o módulo dos
-- eventos trocar os textos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Base = require(script.Parent.EstudioBase)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local Nomes = require(script.Parent.EstudiosNomes)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light

local em = P.em

local Milhao = {}

Milhao.LARGURA, Milhao.FUNDO = Base.LARGURA, Base.FUNDO

local AZUL = World.azul:Lerp(World.preto, 0.25)
local CLARO = World.azulClaro
local OURO = World.amarelo

-- do menor para o maior
Milhao.PREMIOS = {
	"1 MIL",
	"2 MIL",
	"3 MIL",
	"4 MIL",
	"5 MIL",
	"10 MIL",
	"20 MIL",
	"30 MIL",
	"40 MIL",
	"50 MIL",
	"100 MIL",
	"200 MIL",
	"300 MIL",
	"400 MIL",
	"500 MIL",
	"1 MILHÃO",
}

local CENTRO = 13 -- z do meio do palco

local function palco(o: Kit.Obra)
	local c = em(o, 0, 0, CENTRO)
	c:coluna("Tablado", 0, 0, 0, 0.5, 29, AZUL)
	P.anel(c, 14.4, 0.1, 0.24, 0.3, 32, CLARO, LUZ)
	c:coluna("Tablado", 0, 0, 0.5, 1, 21, World.preto:Lerp(AZUL, 0.5))
	P.anel(c, 10.4, 0.62, 0.22, 0.3, 28, OURO, LUZ)
	-- raios de luz no piso
	for i = 0, 11 do
		local f = c:em(CFrame.Angles(0, i * math.pi / 6, 0))
		f:enfeite("Raio", -0.14, 0.14, 1, 1.04, -10, -5.6, if i % 2 == 0 then CLARO else OURO, LUZ)
	end
	P.anel(c, 5.4, 1, 0.05, 0.3, 24, CLARO, LUZ)
	-- mesa: um de frente para o outro, de lado para a plateia
	c:coluna("Mesa", 0, 0, 1, 3.6, 2.4, AZUL)
	c:coluna("Mesa", 0, 0, 3.6, 3.95, 6, World.quartzo)
	P.anel(c, 3, 3.66, 0.2, 0.16, 20, OURO, LUZ)
	for _, s in { -1, 1 } do
		c:coluna("Banqueta", s * 4.6, 0, 1, 3, 0.4, World.latao, false)
		local a = c:coluna("Assento", s * 4.6, 0, 3, 3.4, 2.1, World.preto)
		a:AddTag(E.TAG_ASSENTO)
		c:caixa("Encosto", s * 5.5 - 0.15, s * 5.5 + 0.15, 3.4, 5.2, -0.9, 0.9, World.preto)
		-- monitor de cada um
		local m = em(c, s * 1.5, 3.95, 0, s * 90)
		m:enfeite("Monitor", -0.9, 0.9, 0.1, 1.2, -0.12, 0.12, World.preto)
		m:enfeite("Monitor", -0.8, 0.8, 0.2, 1.1, 0.12, 0.16, CLARO, LUZ)
	end
	c:ponto("apresentador", -7.2, 4, 0, -90)
	c:ponto("participante", 7.2, 4, 0, 90)
end

local function telao(o: Kit.Obra)
	local t = em(o, 0, 0, 34.6)
	t:enfeite("Moldura", -17.4, 17.4, 2.4, 20.6, -0.5, 0, OURO)
	t:enfeite("Fundo", -17, 17, 2.8, 20.2, -0.7, -0.5, AZUL)
	E.tela(t, "titulo", Nomes.milhao, 0, 18.4, -0.7, 26, 2.2, AZUL, OURO)
	E.tela(
		t,
		"pergunta",
		"Qual é a maior cidade do Brasil em população?",
		0,
		14.4,
		-0.7,
		31,
		4.4,
		World.preto,
		World.quartzo
	)
	for i, r in { "1  Rio de Janeiro", "2  São Paulo", "3  Salvador", "4  Brasília" } do
		-- de frente, a primeira fica em cima à esquerda (x cresce para a esquerda de quem olha)
		local x = if i % 2 == 1 then 8 else -8
		local y = if i <= 2 then 9.8 else 6
		t:enfeite("Borda", x - 7.7, x + 7.7, y - 1.55, y + 1.55, -0.8, -0.7, CLARO, LUZ)
		E.tela(t, `opcao{i}`, r, x, y, -0.8, 15, 2.7, World.azul, World.quartzo)
	end
	t:ponto("telao", 0, 4, -4, 180)
	-- colunas de luz dos dois lados e cortina de fitas
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			local x = s * (19 + k * 2.2)
			t:caixa("Coluna", x - 0.7, x + 0.7, 0, 22 - k * 3, -1.2, -0.2, AZUL)
			t:enfeite("Luz", x - 0.3, x + 0.3, 0.6, 21.4 - k * 3, -1.3, -1.2, if k % 2 == 0 then OURO else CLARO, LUZ)
		end
	end
end

local function premios(o: Kit.Obra, s: number)
	-- tabela virada para o meio do palco; o maior prêmio em cima
	local t = em(o, s * 24.4, 0, 20, s * 62)
	t:caixa("Base", -4.6, 4.6, 0, 0.8, -0.8, 1, AZUL)
	t:caixa("Painel", -4.4, 4.4, 0.8, 19.6, 0, 0.6, AZUL)
	t:enfeite("Moldura", -4.7, 4.7, 19.6, 20, -0.2, 0.7, OURO)
	for i, v in Milhao.PREMIOS do
		local y = 1.8 + (i - 1) * 1.12
		local marco = i == 5 or i == 10 or i == #Milhao.PREMIOS
		local fundo = if i == #Milhao.PREMIOS then OURO elseif marco then World.azulClaro else World.azul
		local p = E.tela(t, "premio", v, 0, y, 0, 8, 0.96, fundo, if i == 16 then World.preto else World.quartzo)
		p:SetAttribute("ordem", i)
	end
end

local function ajudas(o: Kit.Obra, s: number)
	-- universitários: três lugares, do lado oposto ao da tabela
	local u = em(o, -s * 22, 0, 23, -s * 55)
	u:caixa("Tablado", -8.6, 8.6, 0, 0.8, -3, 5.6, AZUL)
	for i = -1, 1 do
		local x = i * 5.4
		u:caixa("Bancada", x - 2.3, x + 2.3, 0.8, 3.9, -2.2, -1.4, World.azul)
		u:enfeite("Luz", x - 2.3, x + 2.3, 1.2, 1.4, -2.3, -2.2, OURO, LUZ)
		u:caixa("Tampo", x - 2.5, x + 2.5, 3.9, 4.15, -2.5, -0.6, World.quartzo)
		local t = E.tela(u, "universitario", tostring(i + 2), x, 2.7, -2.2, 1.8, 1.8, World.preto, OURO)
		t:SetAttribute("lugar", i + 2)
		E.assento(em(u, x, 0.8, 1), World.preto)
		u:ponto("universitario", x, 3.9, 1.2, 0)
	end
	local f = em(u, 0, 0, 5.6)
	f:caixa("Fundo", -8.6, 8.6, 0.8, 10.6, 0, 0.4, AZUL)
	f:letreiroGrande("UNIVERSITÁRIOS", 0, 9, 0, 16, 2, AZUL, OURO)
	-- cartas: quatro, viradas para o participante
	local c = em(o, -s * 19.6, 0, 8.6, -s * 90)
	c:caixa("Painel", -5.2, 5.2, 0, 4.4, 0, 0.6, AZUL)
	for i = 0, 3 do
		local x = -3.75 + i * 2.5
		c:enfeite("Carta", x - 1.05, x + 1.05, 0.6, 3.1, -0.2, 0, World.quartzo)
		c:enfeite("Carta", x - 0.85, x + 0.85, 0.8, 2.9, -0.26, -0.2, World.vermelho)
		c:enfeite("Carta", x - 0.4, x + 0.4, 1.5, 2.2, -0.32, -0.26, World.amarelo)
	end
	c:letreiro("CARTAS", 0, 3.75, 0, 5, 0.9, AZUL, World.quartzo)
	c:ponto("cartas", 0, 3, -3, 180)
	-- botões das ajudas, na frente do palco
	for i, t in { "CARTAS", "PLACAS", "PULAR" } do
		local b = em(o, (i - 2) * 6, 0, 31.6)
		b:caixa("Totem", -2.2, 2.2, 0, 2.4, -0.4, 0.4, World.preto)
		E.tela(b, "ajuda", t, 0, 1.4, -0.4, 4, 1.3, World.azulClaro, World.quartzo)
	end
end

function Milhao.construir(modelo: Model, cf: CFrame)
	local s = 1
	local o = Base.construir(modelo, cf, {
		numero = 1,
		nome = Nomes.milhao,
		cor = AZUL,
		brilho = OURO,
		s = s,
		cabine = "cabine_de_som",
		-- pilha de moedas e a interrogação
		icone = function(q: Kit.Obra)
			for i, n in { 1, 2, 3 } do
				local x = (i - 2) * 3.2
				for k = 0, n do
					q:enfeite("Moeda", x - 1.4, x + 1.4, k * 1.1, k * 1.1 + 0.9, -0.5 - k % 2 * 0.1, 0, OURO)
				end
			end
			q:letreiroGrande("?", 0, 10.4, 0, 8, 9, AZUL, OURO)
		end,
	})
	palco(o:grupo("Palco"))
	telao(o:grupo("Telao"))
	premios(o:grupo("Premios"), s)
	ajudas(o:grupo("Ajudas"), s)
end

return Milhao
