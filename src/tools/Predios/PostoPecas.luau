--!strict
-- Peças comuns dos três postos (VOX-34): bombas, ilha, cobertura, totem, calibrador e as setas
-- do chão. A marca é uma só: vermelho, branco e um filete amarelo. y = 0 é o chão do pátio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Loja = require(script.Parent.PostoLoja)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em
local linha = PatioPecas.linha

local B = {}

B.VERMELHO = Loja.VERMELHO
B.ESCURO = World.preto:Lerp(World.cinza, 0.45)
B.ALTO = 15.6 -- por baixo da cobertura dos carros: o caminhão passa
B.ALTO_CAMINHAO = 18.6
local VERMELHO, ESCURO = B.VERMELHO, B.ESCURO

-- Bomba de dois lados (-Z e +Z), com tela, bicos e mangueiras.
function B.bomba(o: Kit.Obra, numero: number)
	o:caixa("Bomba", -1.7, 1.7, 0, 6.4, -0.9, 0.9, World.branco)
	o:enfeite("Bomba", -1.75, 1.75, 0, 0.8, -0.95, 0.95, ESCURO)
	o:enfeite("Bomba", -1.75, 1.75, 5.5, 6.45, -0.95, 0.95, VERMELHO)
	for lado = 0, 1 do
		local f = em(o, 0, 0, 0, lado * 180)
		f:enfeite("Tela", -1.1, 1.1, 4, 5.2, -1.02, -0.9, ESCURO)
		f:enfeite("Tela", -0.9, 0.9, 4.2, 5, -1.06, -1.02, World.ciano, Mat.light)
		for i, cor in { World.verde, World.amarelo, World.preto } do
			local x = -1.8 + i * 0.9
			f:enfeite("Suporte", x - 0.3, x + 0.3, 2.2, 3.6, -1.1, -0.9, cor)
			f:enfeite("Bico", x - 0.12, x + 0.12, 2.7, 3.3, -1.5, -1.1, World.cinza)
			f:barra("Mangueira", Vector3.new(x, 2.8, -1.3), Vector3.new(x + 0.25, 1.1, -1.5), 0.14, 0.14, World.preto)
		end
		f:letreiro(tostring(numero + lado), 0, 6, -0.95, 1.4, 0.9, VERMELHO, World.branco)
		f:ponto("bomba", 0, 3, -3.6, 180):SetAttribute("numero", numero + lado)
	end
end

-- Ilha com duas bombas (4 lados), colunas da cobertura, protetores e lixeira.
function B.ilha(o: Kit.Obra, numero: number)
	o:caixa("Ilha", -17, 17, 0, 0.5, -1.7, 1.7, World.cinzaClaro)
	for _, s in { -1, 1 } do
		o:enfeite("Ilha", s * 17 - 0.1, s * 17 + 0.1, 0, 0.55, -1.75, 1.75, World.amarelo)
		B.bomba(em(o, s * 6, 0.5, 0), numero + (if s < 0 then 0 else 2))
		-- coluna, protetor e lixeira
		o:caixa("Coluna", s * 13.4 - 0.7, s * 13.4 + 0.7, 0.5, B.ALTO, -0.7, 0.7, World.branco)
		o:enfeite("Coluna", s * 13.4 - 0.75, s * 13.4 + 0.75, 0.5, 3.4, -0.75, 0.75, VERMELHO)
		local b0, b1 = P.lados(s, 15.6, 16)
		o:caixa("Protetor", b0, b1, 0.5, 3, -1.2, 1.2, World.amarelo)
	end
	o:caixa("Lixeira", -0.8, 0.8, 0.5, 3.4, -0.7, 0.7, ESCURO)
	o:enfeite("Balde", 1.6, 2.4, 0.5, 1.6, -0.4, 0.4, World.azul)
end

-- Ilha dos caminhões: duas bombas altas de diesel, de vazão rápida, com um lado para cada
-- pista. As bombas ficam em x = -`passo` e `passo`; o ponto olha para a bomba.
function B.ilhaDeCaminhao(o: Kit.Obra, numero: number, passo: number)
	local m = passo + 9
	o:caixa("Ilha", -m, m, 0, 0.7, -1.7, 1.7, World.cinzaClaro)
	for _, s in { -1, 1 } do
		o:enfeite("Ilha", s * m - 0.1, s * m + 0.1, 0, 0.75, -1.75, 1.75, World.amarelo)
		local b = o:grupo("BombaDeCaminhao"):em(CFrame.new(s * passo, 0.7, 0))
		local n = numero + (if s < 0 then 0 else 2)
		b:caixa("Bomba", -2.1, 2.1, 0, 8.4, -1.1, 1.1, World.branco)
		b:enfeite("Bomba", -2.15, 2.15, 0, 1, -1.15, 1.15, ESCURO)
		b:enfeite("Bomba", -2.15, 2.15, 7.2, 8.5, -1.15, 1.15, VERMELHO)
		for lado = 0, 1 do
			local f = em(b, 0, 0, 0, lado * 180)
			f:enfeite("Tela", -1.4, 1.4, 5, 6.7, -1.22, -1.1, ESCURO)
			f:enfeite("Tela", -1.2, 1.2, 5.2, 6.5, -1.26, -1.22, World.ciano, Mat.light)
			for _, x in { -1.1, 1.1 } do
				f:enfeite("Suporte", x - 0.5, x + 0.5, 2.4, 4.4, -1.35, -1.1, World.preto)
				f:enfeite("Bico", x - 0.18, x + 0.18, 2.9, 3.9, -1.85, -1.35, World.amarelo)
				f:barra("Mangueira", Vector3.new(x, 3, -1.6), Vector3.new(x * 1.7, 0.9, -1.7), 0.24, 0.24, World.preto)
			end
			f:letreiro(tostring(n + lado), 0, 7.85, -1.15, 1.7, 1.1, VERMELHO, World.branco)
			local p = f:ponto("bomba", 0, 2.4, -4, 180)
			p:SetAttribute("numero", n + lado)
			p:SetAttribute("combustivel", "diesel")
		end
		-- coluna da cobertura, protetores e o balde do vidro
		o:caixa("Coluna", s * (passo + 5) - 0.9, s * (passo + 5) + 0.9, 0.7, B.ALTO_CAMINHAO, -0.9, 0.9, World.branco)
		o:enfeite("Coluna", s * (passo + 5) - 0.95, s * (passo + 5) + 0.95, 0.7, 4.4, -0.95, 0.95, VERMELHO)
		for _, z in { -1.1, 1.1 } do
			o:coluna("Protetor", s * (m - 0.9), z, 0.7, 4.2, 0.7, World.amarelo)
		end
		o:caixa("Extintor", s * (passo - 4) - 0.6, s * (passo - 4) + 0.6, 0.7, 3.6, -0.5, 0.5, VERMELHO)
	end
	o:caixa("Lixeira", -0.9, 0.9, 0.7, 4, -0.8, 0.8, ESCURO)
end

-- Cobertura das bombas: testeira vermelha com filete amarelo, a marca na frente e na ponta de
-- -X, e painéis solares em cima. `area`: { x0, x1, z0, z1 }; `alto`: a altura livre por baixo.
function B.cobertura(o: Kit.Obra, area: { number }, alto: number)
	local c = area
	local g = o:grupo("Cobertura")
	g:caixa("Telhado", c[1], c[2], alto, alto + 0.8, c[3], c[4], World.branco)
	for _, r in
		{
			{ c[1] - 0.5, c[2] + 0.5, c[3] - 0.5, c[3] },
			{ c[1] - 0.5, c[2] + 0.5, c[4], c[4] + 0.5 },
			{ c[1] - 0.5, c[1], c[3], c[4] },
			{ c[2], c[2] + 0.5, c[3], c[4] },
		}
	do
		g:caixa("Testeira", r[1], r[2], alto - 0.4, alto + 2.6, r[3], r[4], VERMELHO)
		g:enfeite("Filete", r[1] - 0.06, r[2] + 0.06, alto - 0.4, alto, r[3] - 0.06, r[4] + 0.06, World.amarelo)
	end
	local mx, mz = (c[1] + c[2]) / 2, (c[3] + c[4]) / 2
	g:letreiro("POSTO VOXEL", mx, alto + 1.3, c[3] - 0.5, 20, 2.1, VERMELHO, World.branco)
	em(g, c[1] - 0.5, alto + 1.3, mz, 90):letreiro("POSTO VOXEL", 0, 0, 0, 20, 2.1, VERMELHO, World.branco)
	-- painéis solares no telhado
	local nx = math.max(1, math.floor((c[2] - c[1] - 1.6) / 10.6))
	local nz = math.max(1, math.floor((c[4] - c[3] - 12) / 11.5) + 1)
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local p = g:em(CFrame.new(c[1] + 6 + i * 10.6, alto + 1.5, c[3] + 8 + k * 11.5) * CFrame.Angles(0.16, 0, 0))
			p:enfeite("PainelSolar", -4.6, 4.6, 0, 0.2, -4, 4, World.azul:Lerp(World.preto, 0.6))
			p:enfeite("PainelSolar", -0.1, 0.1, 0.2, 0.25, -4, 4, World.cinzaClaro)
			p:enfeite("PainelSolar", -4.6, 4.6, 0.2, 0.25, -0.1, 0.1, World.cinzaClaro)
		end
	end
end

-- Refletores embaixo da cobertura: acendem à noite.
function B.luzDasBombas(o: Kit.Obra, xs: { number }, zs: { number }, alto: number)
	local luzes = o:grupo("LuzDasBombas")
	for _, x in xs do
		for _, z in zs do
			PatioPecas.luz(
				luzes:enfeite("Lampada", x - 1.6, x + 1.6, alto - 0.15, alto, z - 1.6, z + 1.6, World.branco),
				24,
				0.32
			)
		end
	end
	PatioPecas.noite(luzes)
end

-- Totem alto da beira da rua, lido dos dois lados.
function B.totem(o: Kit.Obra)
	local g = o:grupo("Totem")
	g:caixa("Base", -3.4, 3.4, 0, 1, -1.2, 1.2, World.pedra)
	for _, s in { -1, 1 } do
		g:caixa("Poste", s * 2.6 - 0.35, s * 2.6 + 0.35, 1, 20, -0.35, 0.35, World.cinza)
	end
	g:caixa("Painel", -3.4, 3.4, 8, 20.6, -0.6, 0.6, World.branco)
	g:enfeite("Painel", -3.5, 3.5, 17, 20.7, -0.7, 0.7, VERMELHO)
	for lado = 0, 1 do
		local f = em(g, 0, 0, 0, lado * 180)
		f:letreiro("POSTO", 0, 19.6, -0.5, 6, 1.6, VERMELHO, World.branco)
		f:letreiro("VOXEL", 0, 18, -0.5, 6, 1.6, VERMELHO, World.amarelo)
		for i, nome in { "GASOLINA", "ETANOL", "DIESEL" } do
			local y = 17.4 - i * 2.6
			f:enfeite("Cor", -3, -2.2, y - 0.8, y + 0.8, -0.8, -0.6, ({ World.verde, World.amarelo, World.preto })[i])
			f:letreiro(nome, 0.6, y, -0.5, 5, 1.6, ESCURO, World.lima)
		end
	end
	local l = g:enfeite("Lampada", -3, 3, 20.7, 20.9, -0.3, 0.3, World.branco)
	PatioPecas.luz(l, 14, 0.3)
	PatioPecas.noite(g)
end

function B.calibrador(o: Kit.Obra)
	o:caixa("Calibrador", -0.8, 0.8, 0, 4.6, -0.6, 0.6, World.azul)
	o:enfeite("Tela", -0.5, 0.5, 3.4, 4.2, -0.7, -0.6, World.ciano, Mat.light)
	o:coluna("Mangueira", 0, -0.8, 1.6, 1.9, 1.5, World.preto, false)
	o:letreiro("AR", 0, 5.2, 0, 1.6, 1.1, World.azul, World.branco)
	o:ponto("calibrador", 0, 3, -3.4, 180)
end

-- Seta pintada no chão, apontando para -Z.
function B.seta(o: Kit.Obra)
	linha(o, -0.3, 0.3, -2, 2.4)
	for _, k in { -1, 1 } do
		local t = o:enfeite("Linha", -0.3, 0.3, 0.03, 0.07, -1.1, 1.1, World.branco)
		t.CFrame = o.cf * CFrame.new(k * 0.75, 0.05, -1.4) * CFrame.Angles(0, math.rad(k * 45), 0)
	end
end

return B
