--!strict
-- Peças do Aeroporto (VOX-33): lâmpadas de pista, biruta, placas de táxi, jato, avião de hélice,
-- helicóptero, escada de embarque e carrinhos de bagagem. Os aviões ficam com o nariz em -Z e
-- as rodas em y = 0.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local A = {}

A.BRANCO = World.branco:Lerp(World.quartzo, 0.5)
A.CONCRETO = World.cinzaClaro:Lerp(World.quartzo, 0.34)
A.METAL = World.cinza:Lerp(World.branco, 0.45)
A.ESCURO = World.cinza:Lerp(World.preto, 0.35)
A.AZUL = World.azul:Lerp(World.preto, 0.3)
A.VIDRO = World.vidroEscuro:Lerp(World.preto, 0.35)

A.LUZ = {
	branca = Color3.fromRGB(255, 244, 220),
	verde = Color3.fromRGB(40, 255, 150),
	vermelha = Color3.fromRGB(255, 45, 35),
	azul = Color3.fromRGB(50, 90, 255),
	amarela = Color3.fromRGB(255, 190, 60),
}

---------------------------------------------------------------------------------------------
-- Luzes e sinais

-- Lâmpada que acende à noite, com o topo em y + alto. O grupo de quem chama leva a etiqueta
-- (PatioPecas.noite). `alcance`: também ilumina o chão em volta.
function A.foco(
	o: Kit.Obra,
	x: number,
	y: number,
	z: number,
	lx: number,
	alto: number,
	lz: number,
	cor: Color3,
	alcance: number?,
	brilho: number?
): Part
	local p = o:enfeite("Lampada", x - lx / 2, x + lx / 2, y, y + alto, z - lz / 2, z + lz / 2, cor)
	p.CastShadow = false
	p:SetAttribute("Lampada", true)
	if alcance then
		local luz = Instance.new("PointLight")
		luz.Range = alcance
		luz.Brightness = brilho or 0.8
		luz.Color = cor
		luz.Enabled = false
		luz.Parent = p
	end
	return p
end

-- Biruta: mastro e a manga listrada, voltada para +X.
function A.biruta(o: Kit.Obra, alto: number)
	o:caixa("Sapata", -1.2, 1.2, -1.5, 0.4, -1.2, 1.2, A.CONCRETO, Mat.sidewalk)
	o:coluna("Mastro", 0, 0, 0.4, alto, 0.5, World.branco)
	local d, x = 2.6, 0.5
	for i = 0, 4 do
		local w = 2.3
		local cor = if i % 2 == 0 then World.laranja else World.branco
		em(o, x + w / 2, alto - 0.9 - i * i * 0.13, 0, 90):disco("Biruta", 0, 0, 0, d, w + 0.1, cor)
		x += w
		d -= 0.36
	end
end

-- Placa baixa de pista, lida dos dois lados. `vermelha`: antes de entrar na pista.
function A.placaDePista(o: Kit.Obra, texto: string, vermelha: boolean?)
	local w = 1.6 + #texto * 1.05
	local fundo = if vermelha then World.vermelho else World.amarelo
	for _, x in { -w / 2 + 0.5, w / 2 - 0.5 } do
		o:enfeite("Pe", x - 0.15, x + 0.15, -1, 1.2, -0.15, 0.15, A.ESCURO)
	end
	o:caixa("Placa", -w / 2 - 0.2, w / 2 + 0.2, 1, 3.4, -0.35, 0.35, A.ESCURO)
	for _, g in { 0, 180 } do
		em(o, 0, 0, 0, g):letreiro(texto, 0, 2.2, -0.34, w, 2, fundo, if vermelha then World.branco else World.preto)
	end
end

function A.cone(o: Kit.Obra)
	o:enfeite("Cone", -0.55, 0.55, 0, 0.15, -0.55, 0.55, World.preto)
	o:coluna("Cone", 0, 0, 0.15, 0.8, 0.8, World.laranja, false)
	o:coluna("Cone", 0, 0, 0.8, 1.3, 0.55, World.branco, false)
	o:coluna("Cone", 0, 0, 1.3, 1.8, 0.35, World.laranja, false)
end

---------------------------------------------------------------------------------------------
-- Formas

-- Elipsoide liso (fuselagem, nariz, cabine). Sem colisão.
function A.ovo(
	o: Kit.Obra,
	nome: string,
	x: number,
	y: number,
	z: number,
	tam: Vector3,
	cor: Color3,
	mat: Enum.Material?
): Part
	local p = o:enfeite(
		nome,
		x - tam.X / 2,
		x + tam.X / 2,
		y - tam.Y / 2,
		y + tam.Y / 2,
		z - tam.Z / 2,
		z + tam.Z / 2,
		cor,
		mat
	)
	local malha = Instance.new("SpecialMesh")
	malha.MeshType = Enum.MeshType.Sphere
	malha.Parent = p
	return p
end

-- Chapa de quatro pontas (asa, leme): a, b, c, d em volta.
function A.chapa(o: Kit.Obra, nome: string, q: { Vector3 }, esp: number, cor: Color3)
	local cf = o.cf
	Pecas.triangulo(o.pai, nome, cf * q[1], cf * q[2], cf * q[3], esp, cor, Mat.built)
	Pecas.triangulo(o.pai, nome, cf * q[1], cf * q[3], cf * q[4], esp, cor, Mat.built)
end

local function roda(o: Kit.Obra, x: number, z: number, d: number, larg: number)
	local r = em(o, x, d / 2, z, 90)
	r:disco("Roda", 0, 0, 0, d, larg, World.preto)
	r:disco("Roda", 0, 0, 0, d * 0.5, larg + 0.06, A.METAL)
end

---------------------------------------------------------------------------------------------
-- Aviões

A.JATO = { comprimento = 52, envergadura = 50, porta = -13, piso = 5 } -- porta: z da porta da frente

-- Jato de passageiros de dois motores.
function A.jato(o: Kit.Obra, cor: Color3, faixa: Color3)
	local g = o:grupo("Jato")
	local D, y = 6.4, 7.2
	g:disco("Fuselagem", 0, y, -2, D, 29, A.BRANCO, true)
	A.ovo(g, "Nariz", 0, y - 0.05, -16.4, Vector3.new(D, D, 16.4), A.BRANCO)
	-- a cauda afina e sobe
	local cauda = g:em(CFrame.new(0, y + 0.55, 12.4) * CFrame.Angles(math.rad(-3.5), 0, 0))
	A.ovo(cauda, "Cauda", 0, 0, 0, Vector3.new(D - 0.1, D - 0.7, 31), A.BRANCO)
	-- para-brisa, a barriga cinza e a faixa da companhia
	A.ovo(g, "Vidro", 0, y + 1.12, -20.3, Vector3.new(4.6, 2.5, 6.6), A.VIDRO)
	g:enfeite("Teto", -1.6, 1.6, y + 2.2, y + 2.85, -20.4, -16, A.BRANCO)
	A.ovo(g, "Barriga", 0, y - 1.5, -0.5, Vector3.new(5.6, 4.6, 20), A.METAL)
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, D / 2 - 0.16, D / 2 + 0.03)
		g:enfeite("Faixa", x0, x1, y - 0.75, y - 0.3, -16.4, 12, cor)
		g:enfeite("Faixa", x0, x1, y - 1.05, y - 0.85, -16.4, 12, faixa)
		for i = 0, 15 do
			local z = -11 + i * 1.45
			g:enfeite("Janela", x0, x1, y + 0.35, y + 1.05, z - 0.27, z + 0.27, A.VIDRO)
		end
		-- portas: a da frente e a de trás
		for _, z in { A.JATO.porta, 13 } do
			local a, b = P.lados(s, D / 2 - 0.3, D / 2 + 0.05)
			g:enfeite("Porta", a, b, y - 2, y + 1.9, z - 1.25, z + 1.25, A.METAL:Lerp(A.BRANCO, 0.6))
			a, b = P.lados(s, D / 2 - 0.3, D / 2 + 0.08)
			g:enfeite("Porta", a, b, y + 0.4, y + 1.1, z - 0.3, z + 0.3, A.VIDRO)
		end
		-- asa enflechada, com a ponta dobrada para cima
		A.chapa(g, "Asa", {
			Vector3.new(s * 2.4, y - 1.3, -6.5),
			Vector3.new(s * 24, y + 0.3, 4.6),
			Vector3.new(s * 24, y + 0.3, 7.6),
			Vector3.new(s * 2.4, y - 1.3, 6.2),
		}, 0.7, A.METAL)
		A.chapa(g, "Ponta", {
			Vector3.new(s * 23.9, y + 0.1, 4.8),
			Vector3.new(s * 25, y + 3.4, 7.2),
			Vector3.new(s * 25, y + 3.4, 8.6),
			Vector3.new(s * 23.9, y + 0.1, 7.6),
		}, 0.35, cor)
		A.chapa(g, "Estabilizador", {
			Vector3.new(s * 0.8, y + 1.6, 19.5),
			Vector3.new(s * 9.6, y + 2.3, 24.6),
			Vector3.new(s * 9.6, y + 2.3, 27),
			Vector3.new(s * 0.8, y + 1.6, 25.4),
		}, 0.5, A.METAL)
		-- motor
		local m = em(g, s * 9.4, y - 3.35, -2.4)
		m:disco("Motor", 0, 0, 0, 3.5, 5.6, A.BRANCO, true)
		m:disco("Motor", 0, 0, -2.9, 3.7, 0.7, A.METAL)
		m:disco("Motor", 0, 0, -3.2, 3, 0.2, World.preto)
		m:disco("Helice", 0, 0, -3.32, 1, 0.3, A.METAL)
		m:disco("Motor", 0, 0, 3.6, 2.5, 2, A.ESCURO)
		m:enfeite("Pilone", -0.3, 0.3, 1.4, 2.7, -1.4, 3.4, A.METAL)
		-- trem de pouso principal
		g:enfeite("Trem", s * 3.6 - 0.25, s * 3.6 + 0.25, 1, y - 1.6, 2.4, 2.9, A.METAL)
		roda(g, s * 3.1, 2.6, 2.3, 0.7)
		roda(g, s * 4.1, 2.6, 2.3, 0.7)
	end
	-- leme da cor da companhia
	A.chapa(g, "Leme", {
		Vector3.new(0, y + 2.4, 15.5),
		Vector3.new(0, y + 12, 24),
		Vector3.new(0, y + 12, 27.6),
		Vector3.new(0, y + 2.2, 25.6),
	}, 0.6, cor)
	A.chapa(g, "Leme", {
		Vector3.new(0.02, y + 7.4, 19.95),
		Vector3.new(0.02, y + 9, 21.4),
		Vector3.new(0.02, y + 9, 26.75),
		Vector3.new(0.02, y + 7.4, 26.5),
	}, 0.7, faixa)
	g:enfeite("Trem", -0.25, 0.25, 0.9, y - 2.4, -15.3, -14.8, A.METAL)
	roda(g, -0.45, -15, 1.8, 0.5)
	roda(g, 0.45, -15, 1.8, 0.5)
end

-- Avião pequeno de uma hélice, asa baixa.
function A.monomotor(o: Kit.Obra, cor: Color3)
	local g = o:grupo("Monomotor")
	local y = 3.8
	g:disco("Fuselagem", 0, y, -2.4, 3.4, 7.4, A.BRANCO, true)
	A.ovo(g, "Capo", 0, y - 0.1, -6.2, Vector3.new(3.3, 3.2, 7), cor)
	A.ovo(g, "Cauda", 0, y + 0.3, 1.4, Vector3.new(3.2, 3, 20), A.BRANCO)
	A.ovo(g, "Vidro", 0, y + 1.35, -1.6, Vector3.new(2.9, 2.6, 7.4), A.VIDRO)
	g:enfeite("Arco", -1.5, 1.5, y + 1.2, y + 2.62, -1.9, -1.5, A.BRANCO)
	for _, s in { -1, 1 } do
		A.chapa(g, "Asa", {
			Vector3.new(s * 1.2, y - 1.1, -4.2),
			Vector3.new(s * 16, y - 0.2, -3.2),
			Vector3.new(s * 16, y - 0.2, -0.4),
			Vector3.new(s * 1.2, y - 1.1, 0.8),
		}, 0.5, A.BRANCO)
		A.chapa(g, "Ponta", {
			Vector3.new(s * 13.4, y - 0.32, -3.36),
			Vector3.new(s * 16.05, y - 0.16, -3.25),
			Vector3.new(s * 16.05, y - 0.16, -0.35),
			Vector3.new(s * 13.4, y - 0.32, -0.2),
		}, 0.6, cor)
		A.chapa(g, "Estabilizador", {
			Vector3.new(s * 0.3, y + 0.8, 7.6),
			Vector3.new(s * 5, y + 0.9, 8.8),
			Vector3.new(s * 5, y + 0.9, 10.6),
			Vector3.new(s * 0.3, y + 0.8, 10.8),
		}, 0.3, A.BRANCO)
		local a, b = P.lados(s, 1.6, 1.74)
		g:enfeite("Faixa", a, b, y - 0.2, y + 0.2, -6, 1.2, cor)
		g:enfeite("Trem", s * 3.4 - 0.15, s * 3.4 + 0.15, 0.7, y - 0.9, -1.4, -1, A.METAL)
		roda(g, s * 3.4, -1.2, 1.5, 0.5)
	end
	A.chapa(g, "Leme", {
		Vector3.new(0, y + 1.3, 6.4),
		Vector3.new(0, y + 5.4, 9.2),
		Vector3.new(0, y + 5.4, 10.9),
		Vector3.new(0, y + 0.7, 11.2),
	}, 0.35, cor)
	g:enfeite("Trem", -0.14, 0.14, 0.7, y - 1.4, -6.7, -6.4, A.METAL)
	roda(g, 0, -6.55, 1.3, 0.45)
	-- hélice de três pás
	A.ovo(g, "Cone", 0, y - 0.1, -9.8, Vector3.new(1, 1, 1.8), A.METAL)
	for i = 0, 2 do
		local p = g:em(CFrame.new(0, y - 0.1, -9.9) * CFrame.Angles(0, 0, i * math.pi * 2 / 3 + 0.3))
		p:enfeite("Pa", -0.22, 0.22, 0.3, 3, -0.06, 0.06, A.ESCURO)
		p:enfeite("Pa", -0.22, 0.22, 2.5, 3.05, -0.07, 0.07, World.amarelo)
	end
end

function A.helicoptero(o: Kit.Obra, cor: Color3, faixa: Color3)
	local g = o:grupo("Helicoptero")
	local y = 4.4
	A.ovo(g, "Cabine", 0, y, -1, Vector3.new(5.6, 5.6, 12.4), cor)
	A.ovo(g, "Vidro", 0, y + 0.3, -2.9, Vector3.new(5.2, 4.9, 9.4), A.VIDRO)
	g:caixa("Colisao", -2.2, 2.2, y - 2, y + 2, -5, 3.4, cor).Transparency = 1
	g:enfeite("Teto", -1.7, 1.7, y + 2.1, y + 3, -3.4, 3.6, cor)
	A.ovo(g, "Motor", 0, y + 2.9, 1.2, Vector3.new(3.2, 2.2, 7), faixa)
	g:enfeite("Coluna", -0.2, 0.2, y - 1.8, y + 2.2, -5.5, -5.2, cor)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 2.5, 2.78)
		g:enfeite("Porta", a, b, y - 1.7, y + 1.6, -1.5, 1.6, cor)
		a, b = P.lados(s, 2.6, 2.84)
		g:enfeite("Vidro", a, b, y + 0.1, y + 1.4, -1.1, 1.2, A.VIDRO)
		g:enfeite("Faixa", a, b, y - 0.5, y - 0.15, -1.5, 3, faixa)
		-- esquis
		g:barra("Esqui", Vector3.new(s * 2.9, 0.2, -5), Vector3.new(s * 2.9, 0.2, 4), 0.35, 0.35, A.ESCURO)
		g:barra("Esqui", Vector3.new(s * 2.9, 0.2, -5), Vector3.new(s * 2.9, 0.9, -6), 0.35, 0.35, A.ESCURO)
		for _, z in { -3, 2 } do
			g:barra("Perna", Vector3.new(s * 1.5, y - 2.1, z), Vector3.new(s * 2.9, 0.3, z), 0.3, 0.3, A.ESCURO)
		end
	end
	-- cauda, leme e o rotor de trás
	A.ovo(g, "Cauda", 0, y + 0.9, 9, Vector3.new(1.9, 1.9, 17), cor)
	A.chapa(g, "Leme", {
		Vector3.new(0, y + 0.6, 14),
		Vector3.new(0, y + 5, 17),
		Vector3.new(0, y + 5, 18.4),
		Vector3.new(0, y + 0.4, 17),
	}, 0.35, faixa)
	A.chapa(g, "Estabilizador", {
		Vector3.new(-3, y + 1, 12.6),
		Vector3.new(3, y + 1, 12.6),
		Vector3.new(3, y + 1, 14),
		Vector3.new(-3, y + 1, 14),
	}, 0.25, faixa)
	em(g, 0.5, y + 3.6, 17, 90):disco("Rotor", 0, 0, 0, 0.5, 0.5, A.METAL)
	for i = 0, 1 do
		local r = g:em(CFrame.new(0.7, y + 3.6, 17) * CFrame.Angles(0.5 + i * math.pi / 2, 0, 0))
		r:enfeite("Pa", -0.05, 0.05, -1.9, 1.9, -0.18, 0.18, A.ESCURO)
	end
	-- rotor principal
	g:coluna("Mastro", 0, 0, y + 3.6, y + 5.1, 0.5, A.METAL, false)
	g:coluna("Rotor", 0, 0, y + 4.7, y + 5.1, 1.6, A.ESCURO, false)
	for i = 0, 3 do
		local r = g:em(CFrame.new(0, y + 4.95, 0) * CFrame.Angles(0, i * math.pi / 2 + 0.4, 0))
		r:enfeite("Pa", -0.4, 0.4, -0.05, 0.05, 0.6, 13, A.ESCURO)
		r:enfeite("Pa", -0.4, 0.4, -0.06, 0.06, 12, 13.05, World.amarelo)
	end
end

---------------------------------------------------------------------------------------------
-- Pátio

-- Escada de embarque sobre rodas: sobe de z = 11 (chão) até a porta do avião, em z = 0.
function A.escada(o: Kit.Obra, alto: number)
	local g = o:grupo("EscadaDeEmbarque")
	g:lance(-1.8, 1.8, 11, 2.6, 0, alto, nil, A.METAL)
	g:caixa("Patamar", -1.8, 1.8, alto - 0.5, alto, 0, 2.8, A.METAL)
	for _, s in { -1, 1 } do
		local x = s * 1.9
		g:barra("Corrimao", Vector3.new(x, 3, 11), Vector3.new(x, alto + 3, 2.6), 0.2, 0.25, A.AZUL)
		g:enfeite("Corrimao", x - 0.1, x + 0.1, alto + 2.9, alto + 3.1, 0, 2.6, A.AZUL)
		for _, q in { { 11, 0 }, { 6.8, alto / 2 }, { 2.6, alto }, { 0.2, alto } } do
			g:enfeite("Corrimao", x - 0.1, x + 0.1, q[2], q[2] + 3, q[1] - 0.1, q[1] + 0.1, A.AZUL)
		end
		g:enfeite("Pe", x - 0.2, x + 0.2, 0.6, alto - 0.4, 1, 1.4, A.ESCURO)
		roda(g, x, 1.2, 1.2, 0.5)
		roda(g, x, 7.5, 1.2, 0.5)
	end
end

local MALAS = { World.vermelho, World.azul, World.preto, World.verde, World.marrom, World.cinza, World.laranja }

function A.mala(o: Kit.Obra, i: number, deitada: boolean?)
	local cor = MALAS[i % #MALAS + 1]
	local alto = 1.9 + i % 3 * 0.3
	if deitada then
		o:enfeite("Mala", -alto / 2, alto / 2, 0, 0.8, -0.75, 0.75, cor)
		o:enfeite("Alca", -0.4, 0.4, 0.25, 0.55, -0.95, -0.75, World.preto)
	else
		o:enfeite("Mala", -0.75, 0.75, 0.15, alto, -0.4, 0.4, cor)
		o:enfeite("Alca", -0.4, -0.3, alto, alto + 0.9, -0.05, 0.05, World.preto)
		o:enfeite("Alca", 0.3, 0.4, alto, alto + 0.9, -0.05, 0.05, World.preto)
		o:enfeite("Alca", -0.4, 0.4, alto + 0.9, alto + 1.02, -0.07, 0.07, World.preto)
	end
end

-- Trator com `n` carretas de bagagem, em fila para +Z.
function A.bagagem(o: Kit.Obra, n: number)
	local g = o:grupo("Bagagem")
	g:caixa("Trator", -1.8, 1.8, 0.7, 2.2, -3, 2.4, World.amarelo)
	g:caixa("Trator", -1.8, 1.8, 2.2, 3.1, -3, -0.8, World.amarelo)
	g:enfeite("Banco", -1.2, 1.2, 2.2, 3.7, 1.3, 1.8, World.preto)
	g:barra("Volante", Vector3.new(0, 3, -0.8), Vector3.new(0, 3.8, -0.2), 0.7, 0.12, World.preto)
	for _, x in { -1.6, 1.6 } do
		roda(g, x, -1.8, 1.5, 0.6)
		roda(g, x, 1.2, 1.7, 0.6)
	end
	for i = 1, n do
		local c = em(g, 0, 0, -2 + i * 7.6)
		c:enfeite("Engate", -0.12, 0.12, 0.8, 1, -4.4, -2.8, A.ESCURO)
		c:caixa("Carreta", -1.9, 1.9, 1, 1.3, -2.8, 2.8, A.METAL)
		c:enfeite("Teto", -2, 2, 5.4, 5.6, -2.9, 2.9, A.AZUL)
		for _, x in { -1.8, 1.8 } do
			for _, z in { -2.7, 2.7 } do
				c:enfeite("Montante", x - 0.1, x + 0.1, 1.3, 5.4, z - 0.1, z + 0.1, A.METAL)
			end
			roda(c, x * 0.8, -1.8, 1, 0.4)
			roda(c, x * 0.8, 1.8, 1, 0.4)
		end
		for k = 0, 4 do
			A.mala(
				em(c, -0.8 + k % 2 * 1.6, 1.3 + math.floor(k / 4) * 0.8, -1.7 + math.floor(k / 2) % 2 * 1.8, 90),
				i * 3 + k,
				true
			)
		end
	end
end

return A
