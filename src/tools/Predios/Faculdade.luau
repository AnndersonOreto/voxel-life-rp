--!strict
-- Faculdade (VOX-29): prédio clássico de tijolo, com pórtico de colunas e torre do relógio.
--
--   Térreo    saguão alto com a recepção; secretaria e biblioteca na frente; informática e
--             cantina (com saída para o pátio) atrás.
--   2º andar  as salas dos quatro cursos: Medicina, Direito, Pedagogia e Ciência Política.
--   3º andar  laboratório, sala de provas, sala dos professores e reitoria.
--
-- Coordenadas do prédio: o meio dele em (0, 0), que é (0, 12) no lote; z negativo = Rua Leste
-- da Praça. As salas ficam dos dois lados de um corredor ao longo de x; o meio (x de -15 a 15)
-- tem o saguão na frente e escada, elevador e banheiros atrás. Lado de fora: FaculdadePatio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local F = require(script.Parent.FaculdadeMoveis)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.FaculdadePatio)
local PatioPecas = require(script.Parent.PatioPecas)
local Salas = require(script.Parent.FaculdadeSalas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks

local Faculdade = {}

Faculdade.LARGURA = 120
Faculdade.FUNDO = 100
Faculdade.ALEM = Patio.ALEM
Faculdade.MEIO = 12 -- z do meio do prédio no lote

local PISO, A2, A3, COB = 2, 16, 30, 44
local LAJE = 1
Faculdade.NIVEIS = { terreo = PISO, a2 = A2, a3 = A3 }

local X, Z = 53.2, 34.2 -- eixo das paredes de fora
local HALL = 15.2 -- paredes entre o meio e as alas
local COR = 4.2 -- paredes do corredor
local SALA_X, SALA_Z = 34.1, 19.1 -- meio de cada sala
local NUCLEO = 16.4 -- frente do elevador e da escada
local ESCADA = { 1.4, 14.6, NUCLEO + 0.3, Z - 0.5 }
local VAZIO = { -HALL + 0.3, HALL - 0.3, -Z + 0.5, -COR + 0.3 }
local ELEVADOR = -3.3

local em, lados = P.em, P.lados
local vao, porta = M.vao, M.porta
local TIJOLO, PEDRA, PAREDE, AZUL = F.TIJOLO, F.PEDRA, F.PAREDE, F.AZUL

---------------------------------------------------------------------------------------------
-- Casca

local JANELA = { 3, 7.8 } -- peitoril e altura

local function janelas(o: Kit.Obra, eixo: string, pos: number, vaos: { Kit.Vao })
	for _, v in vaos do
		o:janela(eixo, pos, v, World.branco, PEDRA)
	end
end

local function casca(o: Kit.Obra)
	o:laje("Base", -X - 0.5, X + 0.5, -Z - 0.5, Z + 0.5, -1, PISO, World.cinzaClaro)
	for _, y in { A2, A3 } do
		o:laje("Laje", -X + 0.5, X - 0.5, -Z + 0.5, Z - 0.5, y - LAJE, y, World.branco, { ESCADA, VAZIO })
	end
	o:laje("Laje", -X - 1.8, X + 1.8, -Z - 1.8, Z + 1.8, COB - LAJE, COB, PEDRA)

	for i, y in { PISO, A2, A3 } do
		local y1 = if y == A3 then COB - LAJE else y + 14
		-- frente e fundos: três janelas por sala
		for _, s in { -1, 1 } do
			local vaos: { Kit.Vao } = {}
			for _, a in { -1, 1 } do
				for _, d in { -11, 0, 11 } do
					local x = a * SALA_X + d
					if not (s == 1 and i == 1 and a == 1 and d == 0) then
						table.insert(vaos, vao(x - 3.2, x + 3.2, y + JANELA[1], JANELA[2]))
					end
				end
			end
			local todos = table.clone(vaos)
			local saida = vao(SALA_X - 3, SALA_X + 3, y, 9)
			if s == 1 and i == 1 then
				table.insert(todos, saida)
			end
			if s == 1 then
				-- janela da escada, na altura do patamar
				local v = vao(5, 11, y + (if y == A3 then 3 else 9.4), if y == A3 then 7.8 else 3.4)
				table.insert(vaos, v)
				table.insert(todos, v)
				-- janelinhas altas dos banheiros
				for _, x in { -12.6, -7.6, -2.6 } do
					local w = vao(x - 1.5, x + 1.5, y + 7.2, 3.4)
					table.insert(vaos, w)
					table.insert(todos, w)
				end
			end
			if s == -1 then
				-- o meio da frente é o saguão: três janelas altas em cima da porta
				if i == 1 then
					for _, x in { -10, 10 } do
						local v = vao(x - 2.2, x + 2.2, y + 3, 7.8)
						table.insert(vaos, v)
						table.insert(todos, v)
					end
					table.insert(todos, vao(-5, 5, y, 10))
				elseif i == 2 then
					for _, x in { -9.6, 0, 9.6 } do
						local v = vao(x - 2.8, x + 2.8, y, 11.6)
						table.insert(vaos, v)
						table.insert(todos, v)
					end
				end
			end
			local dentro, fora = PAREDE, TIJOLO
			if s == -1 then
				dentro, fora = fora, dentro
			end
			o:parede("x", s * Z, -X - 0.5, X + 0.5, y, y1, 1, dentro, todos, fora)
			janelas(o, "x", s * Z, vaos)
			if s == 1 and i == 1 then
				M.portaDeVidro(o, "x", Z, saida, true)
			end
		end
		-- lados: duas janelas por sala e o fim do corredor
		for _, s in { -1, 1 } do
			local vaos: { Kit.Vao } = {}
			for _, z in { -26.1, -12.1, 12.1, 26.1 } do
				table.insert(vaos, vao(z - 2.8, z + 2.8, y + JANELA[1], JANELA[2]))
			end
			local todos = table.clone(vaos)
			local ponta = vao(-2.6, 2.6, y, 9)
			if i == 1 then
				table.insert(todos, ponta)
			else
				ponta = vao(-2.6, 2.6, y + JANELA[1], JANELA[2])
				table.insert(vaos, ponta)
				table.insert(todos, ponta)
			end
			local dentro, fora = PAREDE, TIJOLO
			if s == -1 then
				dentro, fora = fora, dentro
			end
			o:parede("z", s * X, -Z + 0.5, Z - 0.5, y, y1, 1, dentro, todos, fora)
			janelas(o, "z", s * X, vaos)
			if i == 1 then
				o:portaNoVao("z", s * X, ponta, AZUL, PEDRA, true, s == -1)
			end
		end
	end

	-- faixas de pedra em cada andar, embasamento e cunhais
	for _, f in { { -1, PISO, 0.35 }, { A2 - 1, A2 - 0.2, 0.3 }, { A3 - 1, A3 - 0.2, 0.3 }, { COB - 3, COB - 1, 0.6 } } do
		local e = f[3]
		for _, s in { -1, 1 } do
			local a, b = lados(s, Z + 0.5, Z + 0.5 + e)
			for _, r in
				if s == -1 and f[1] < COB - 3
					then { { -X - 0.5 - e, -14.6 }, { 14.6, X + 0.5 + e } }
					else { { -X - 0.5 - e, X + 0.5 + e } }
			do
				o:enfeite("Faixa", r[1], r[2], f[1], f[2], a, b, PEDRA)
			end
			a, b = lados(s, X + 0.5, X + 0.5 + e)
			o:enfeite("Faixa", a, b, f[1], f[2], -Z - 0.5, Z + 0.5, PEDRA)
		end
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			for i = 0, 12 do
				local w = if i % 2 == 0 then 2.6 else 1.7
				local y = PISO + 0.4 + i * 3
				local xa, xb = lados(sx, X + 0.7 - w, X + 0.7)
				local za, zb = lados(sz, Z + 0.5, Z + 0.7)
				o:enfeite("Cunhal", xa, xb, y, y + 2.5, za, zb, PEDRA)
				-- uma placa por face, para a pedra não aparecer dentro das salas
				xa, xb = lados(sx, X + 0.5, X + 0.7)
				za, zb = lados(sz, Z + 0.7 - (4.3 - w), Z + 0.5)
				o:enfeite("Cunhal", xa, xb, y, y + 2.5, za, zb, PEDRA)
			end
		end
	end
end

-- Telhado de duas águas, com a cumeeira ao longo de x e empenas de tijolo.
local function telhado(o: Kit.Obra)
	local alto, beira = 12, Z + 1.6
	for _, s in { -1, 1 } do
		-- `frontao` com uma água só: a cunha sobe para o meio do prédio
		local t = em(o, 0, COB, 0, if s == 1 then 180 else 0)
		local peca = Instance.new("WedgePart")
		peca.Name = "Telhado"
		peca.Anchored = true
		peca.Size = Vector3.new(X * 2 + 2.6, alto, beira)
		peca.CFrame = t.cf * CFrame.new(0, alto / 2, -beira / 2)
		peca.Color = F.TELHA
		peca.Material = Mat.built
		peca.TopSurface = Enum.SurfaceType.Smooth
		peca.BottomSurface = Enum.SurfaceType.Smooth
		peca.Parent = o.pai
		-- empenas dos lados
		local e = em(o, s * (X + 1.35), COB, 0, 90)
		e:frontao(-beira + 1.4, beira - 1.4, 0, alto - 0.6, -0.12, 0.12, TIJOLO)
		local j = em(o, s * (X + 1.5), COB + 5, 0, -s * 90)
		j:disco("Oculo", 0, 0, -0.1, 4.4, 0.24, PEDRA)
		j:disco("Oculo", 0, 0, -0.24, 3.4, 0.24, World.vidroEscuro)
	end
	o:enfeite("Cumeeira", -X - 1.3, X + 1.3, COB + alto - 0.3, COB + alto + 0.35, -0.6, 0.6, F.METAL)
	-- águas-furtadas na frente e atrás
	for _, s in { -1, 1 } do
		for _, x in { -40, -26, 26, 40 } do
			local a = em(o, x, COB, s * 25, if s == 1 then 180 else 0)
			a:caixa("Mansarda", -3, 3, 1, 8.4, -3.4, 14, TIJOLO)
			a:enfeite("Janela", -1.9, 1.9, 3.6, 7.4, -3.55, -3.4, World.vidroEscuro, Mat.glass)
			a:enfeite("Moldura", -2.3, 2.3, 3.2, 3.6, -3.7, -3.4, PEDRA)
			a:enfeite("Moldura", -2.3, 2.3, 7.4, 7.8, -3.7, -3.4, PEDRA)
			a:enfeite("Moldura", -0.12, 0.12, 3.6, 7.4, -3.65, -3.4, PEDRA)
			a:frontao(-3.6, 3.6, 8.4, 11, -3.9, 22, F.TELHA)
		end
	end
end

local function torre(o: Kit.Obra)
	local t = em(o, 0, 0, -24)
	t:caixa("Torre", -7, 7, COB, 68, -7, 7, TIJOLO)
	for _, y in { 54, 67.4 } do
		t:caixa("Cornija", -7.7, 7.7, y, y + 1.2, -7.7, 7.7, PEDRA)
	end
	for i = 0, 3 do
		local f = t:em(CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -7))
		F.relogio(f, 61.4, 9)
		for _, x in { -6.4, 6.4 } do
			f:enfeite("Cunhal", x - 0.75, x + 0.75, 55.2, 67.4, -0.25, 0.1, PEDRA)
		end
	end
	-- campanário aberto e cúpula de cobre
	for _, x in { -5, 5 } do
		for _, z in { -5, 5 } do
			t:coluna("Coluna", x, z, 68.6, 77, 1.5, PEDRA)
		end
	end
	t:coluna("Sino", 0, 0, 72.4, 75, 3, World.latao, false)
	t:coluna("Sino", 0, 0, 71.8, 72.4, 3.8, World.latao, false)
	t:caixa("Cornija", -6.6, 6.6, 77, 78.4, -6.6, 6.6, PEDRA)
	for i = 0, 7 do
		local a = i / 8 * math.pi / 2
		t:coluna(
			"Cupula",
			0,
			0,
			78.4 + math.sin(a) * 6.4,
			78.4 + math.sin((i + 1) / 8 * math.pi / 2) * 6.4,
			11.6 * math.cos(a),
			F.COBRE
		)
	end
	t:coluna("Agulha", 0, 0, 84.4, 90, 0.5, World.latao, false)
end

local function portico(o: Kit.Obra)
	local z0, z1 = -Z - 8.4, -Z - 0.5
	o:caixa("Patamar", -16, 16, -1, PISO, z0, z1, PEDRA, MARMORE)
	o:lance(-13, 13, z0 - 3.4, z0, 0, PISO, -1, PEDRA, nil)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 13, 16)
		o:caixa("Mureta", a, b, -1, PISO + 1, z0 - 3.4, z0, PEDRA)
		local v = em(o, s * 14.5, PISO + 1, z0 - 1.7)
		v:coluna("Vaso", 0, 0, 0, 1.6, 2, World.terracota)
		v:enfeite("Folhagem", -1, 1, 1.6, 3.6, -1, 1, M.VERDES[1], Enum.Material.Grass)
	end
	for _, x in { -13.4, -7.4, 7.4, 13.4 } do
		o:caixa("BaseDaColuna", x - 1.6, x + 1.6, PISO, PISO + 0.9, z0 + 0.5, z0 + 3.7, PEDRA)
		o:coluna("Coluna", x, z0 + 2.1, PISO + 0.9, 29, 2.4, PEDRA)
		o:caixa("Capitel", x - 1.6, x + 1.6, 29, 30, z0 + 0.5, z0 + 3.7, PEDRA)
	end
	o:caixa("Entablamento", -16.4, 16.4, 30, 34, z0, z1, PEDRA)
	o:enfeite("Friso", -16.8, 16.8, 33.4, 34.2, z0 - 0.4, z1, PEDRA)
	o:frontao(-17, 17, 34.2, 41.6, z0 - 0.4, z1, PEDRA)
	em(o, 0, 37.2, z0 - 0.4):disco("Brasao", 0, 0, -0.1, 4, 0.2, AZUL)
	em(o, 0, 37.2, z0 - 0.4):letreiro("F", 0, 0, -0.1, 2, 2.4, AZUL, World.latao)
	local nome = o:letreiro(F.NOME, 0, 31.7, z0 + 0.1, 29, 2.4, AZUL, World.quartzo)
	for _, g in nome:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.PixelsPerStud = 24
		end
	end
	o:portaNoVao("x", -Z, vao(-5, 5, PISO, 10), AZUL, PEDRA, true)
	-- lanternas
	local g = o:grupo("LuzDaEntrada")
	for _, x in { -6.4, 6.4 } do
		g:enfeite("Lanterna", x - 0.5, x + 0.5, 11, 11.3, -Z - 1.6, -Z - 0.5, World.preto)
		PatioPecas.luz(g:enfeite("Lampada", x - 0.4, x + 0.4, 9.4, 11, -Z - 1.5, -Z - 0.7, World.betula), 16, 0.18)
	end
	for _, x in { -10.4, 0, 10.4 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1, x + 1, 29.7, 30, z0 + 3.8, z0 + 4.8, World.betula), 26, 0.1)
	end
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- Meio: escada, elevador e banheiros

local function banheiro(o: Kit.Obra, y: number, teto: number)
	P.piso(o, -14.9, -7.1, NUCLEO + 0.6, Z - 0.5, y, World.cinzaClaro, MARMORE)
	P.piso(o, -7.1, 0.8, 23.4, Z - 0.5, y, World.cinzaClaro, MARMORE)
	for i = 0, 2 do
		local x = -12.6 + i * 5
		M.vaso(em(o, x, y, 31.8))
		o:caixa("Divisoria", x + 2.4, x + 2.6, y + 0.6, y + 6.6, 28.6, Z - 0.5, AZUL)
	end
	for _, z in { 21, 25.2 } do
		H.pia(em(o, -13.8, y, z, -90))
	end
	o:luminaria(-11, teto, 21, 2, 1, 14, 0.25, true)
	o:luminaria(-5, teto, 29, 5, 1, 17, 0.25, true)
end

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	for i, y in { PISO, A2, A3 } do
		local teto = if y == A3 then COB - LAJE else y + 13
		if y ~= A3 then
			local e = g:grupo("Escada")
			local ym = y + 7
			local fundo = if i == 1 then y else nil
			local z0, z1 = ESCADA[3], 28.5
			e:lance(1.4, 7.7, z0, z1, y, ym, fundo, World.branco, AZUL)
			e:lance(8.3, 14.6, z1, z0, ym, y + 14, fundo, World.branco, AZUL)
			e:caixa("Patamar", 1.4, 14.6, if i == 1 then y else ym - 0.8, ym, z1, Z - 0.5, World.branco)
			e:caixa("Divisa", 7.7, 8.3, y, y + 17.4, z0 + 0.7, z1, PAREDE)
			e:enfeite("Corrimao", 7.5, 8.5, y + 17.4, y + 17.7, z0 + 0.6, z1 + 0.1, F.MADEIRA)
			e:luminaria(8, ym + 5.8, 32.6, 5, 0.9, 17, 0.25)
		else
			g:guarda("x", ESCADA[3], 1.4, 7.7, y, World.latao)
		end
		g:parede("z", 1.1, NUCLEO, Z - 0.5, y, teto, 0.6, PAREDE)
		g:caixa("Parede", 0.5, 0.8, y, teto, NUCLEO, NUCLEO + 0.6, PAREDE)
		local wc = vao(-13, -9.4, y)
		g:parede("x", NUCLEO + 0.3, -14.9, -7.1, y, teto, 0.6, PAREDE, { wc })
		porta(g, "x", NUCLEO + 0.3, wc)
		g:caixa("Verga", 1.4, 14.9, y + 9.4, teto, NUCLEO, NUCLEO + 0.6, PAREDE)
		F.placa(g, "Banheiros", -11.2, y + 10.2, NUCLEO - 0.05, 0, 6)
		F.placa(g, "Escada", 8, y + 10.8, NUCLEO - 0.05, 0, 6)
		banheiro(g, y, teto)
	end
	Elevador.construir(em(g, ELEVADOR, 0, NUCLEO + Elevador.FUNDO / 2), "Faculdade", {
		{ nome = "Recepção", sigla = "T", y = PISO, teto = A2 - LAJE },
		{ nome = "Cursos", sigla = "2", y = A2, teto = A3 - LAJE },
		{ nome = "Provas e reitoria", sigla = "3", y = A3, teto = COB - LAJE },
	}, PAREDE)
end

---------------------------------------------------------------------------------------------
-- Saguão e corredores

local function saguao(o: Kit.Obra)
	local y = PISO
	P.piso(o, -14.9, 14.9, -Z + 0.5, -COR, y, World.quartzo, MARMORE)
	for i = 0, 2 do
		for k = 0, 2 do
			if (i + k) % 2 == 1 then
				local x, z = -9.8 + i * 9.8, -28.6 + k * 9.4
				o:enfeite("Piso", x - 4.6, x + 4.6, y + 0.02, y + 0.09, z - 4.4, z + 4.4, World.cinzaClaro, MARMORE)
			end
		end
	end
	o:enfeite("Passadeira", -2.6, 2.6, y + 0.09, y + 0.16, -33, -14.4, AZUL, Enum.Material.Fabric)
	-- recepção, de frente para a porta
	local r = em(o, 0, y, -10.4)
	r:caixa("Balcao", -6, 6, 0, 3.2, -1, 1, F.MADEIRA, Enum.Material.Wood)
	r:caixa("Tampo", -6.4, 6.4, 3.2, 3.6, -1.4, 1.3, World.quartzo, MARMORE)
	r:letreiro("INFORMAÇÕES", 0, 1.7, -1, 8, 1.4, AZUL, World.quartzo)
	for _, x in { -3, 3 } do
		r:enfeite("Tela", x - 1, x + 1, 4.1, 5.4, 0, 0.2, World.preto)
		r:enfeite("Tela", x - 0.15, x + 0.15, 3.6, 4.2, 0, 0.2, World.cinza)
		Moveis.cadeira(em(r, x, 0, 3), World.preto)
	end
	r:ponto("recepcao", 0, 3, -4, 180)
	-- brasão no parapeito do 2º andar
	local b = em(o, 0, A2 - 0.6, -COR + 0.1)
	b:caixa("Viga", -14.9, 14.9, -1.6, 0.6, -0.2, 0.2, F.MADEIRA, Enum.Material.Wood)
	b:letreiro("SABER  •  TRABALHO  •  FUTURO", 0, -0.5, -0.2, 22, 1.3, F.MADEIRA, World.latao)
	-- bancos, plantas e vitrine de troféus
	for _, s in { -1, 1 } do
		Moveis.sofa(em(o, s * 13, y, -26, s * 90), 9, AZUL)
		M.jardineira(em(o, s * 12.6, y, -18.6), 3, 9, 4.4)
		Moveis.planta(em(o, s * 13, y, -32), 7)
		Moveis.quadro(em(o, s * 14.9, y, -26, s * 90), 9, 7, 4, if s == 1 then 0 else 3)
		F.bandeira(em(o, s * 8.6, y, -8.4), if s == 1 then AZUL else World.verde, World.latao)
	end
	Moveis.lustre(em(o, 0, 0, -19), 33, COB - LAJE, 12, 34)
	for _, s in { -1, 1 } do
		o:luminaria(s * 11, COB - LAJE, -12, 3, 3, 24, 0.18)
		o:luminaria(s * 11, COB - LAJE, -28, 3, 3, 24, 0.18)
	end
end

local ANDARES = {
	{
		y = PISO,
		salas = {
			{ nome = "Secretaria", faz = Salas.secretaria, lado = -1, frente = true },
			{ nome = "Biblioteca", faz = Salas.biblioteca, lado = 1, frente = true },
			{ nome = "Informática", faz = Salas.informatica, lado = -1, frente = false },
			{ nome = "Cantina", faz = Salas.cantina, lado = 1, frente = false },
		},
	},
	{
		y = A2,
		salas = {
			{ nome = "Medicina", faz = Salas.medicina, lado = -1, frente = true },
			{ nome = "Direito", faz = Salas.direito, lado = 1, frente = true },
			{ nome = "Pedagogia", faz = Salas.pedagogia, lado = -1, frente = false },
			{ nome = "Ciência Política", faz = Salas.politica, lado = 1, frente = false },
		},
	},
	{
		y = A3,
		salas = {
			{ nome = "Reitoria", faz = Salas.reitoria, lado = -1, frente = true },
			{ nome = "Laboratório", faz = Salas.laboratorio, lado = 1, frente = true },
			{ nome = "Professores", faz = Salas.professores, lado = -1, frente = false },
			{ nome = "Sala de provas", faz = Salas.provas, lado = 1, frente = false },
		},
	},
}
Faculdade.PORTA = SALA_X - 12.5 -- |x| das portas das salas no corredor

local function andar(o: Kit.Obra, i: number)
	local a = ANDARES[i]
	local y = a.y
	local teto = if y == A3 then COB - LAJE else y + 13
	local h = teto - y
	P.piso(o, -X + 0.5, X - 0.5, -COR + 0.3, COR - 0.3, y, World.quartzo, MARMORE)
	o:enfeite("Passadeira", -X + 1, X - 1, y + 0.07, y + 0.12, -1.6, 1.6, AZUL, Enum.Material.Fabric)
	P.piso(o, -14.9, 14.9, COR - 0.3, NUCLEO, y, World.quartzo, MARMORE)
	for _, s in { -1, 1 } do
		o:parede("z", s * HALL, -Z + 0.5, -COR + 0.3, y, if y == A3 then teto else y + 14, 0.6, PAREDE)
		o:parede("z", s * HALL, COR - 0.3, Z - 0.5, y, teto, 0.6, PAREDE)
		for _, x in { 24, 36, 48 } do
			o:luminaria(s * x, teto, 0, 4, 0.9, 16, 0.18, true)
		end
		-- vãos do corredor, sem parede no saguão
		local vaos = {}
		local x0, x1 = lados(s, HALL + 0.3, X - 0.5)
		local pa, pb = lados(s, Faculdade.PORTA - 2, Faculdade.PORTA + 2)
		table.insert(vaos, vao(pa, pb, y))
		for _, c in { -COR, COR } do
			o:parede("x", c, x0, x1, y, teto, 0.6, PAREDE, vaos)
			porta(o, "x", c, vaos[1], c < 0)
		end
		-- armários dos alunos e bancos, encostados na parede de trás do corredor
		H.vestiario(em(o, s * 33, y, COR - 1.4), 6, AZUL, World.cinzaClaro)
		H.longarina(em(o, s * 45, y, COR - 1.6), 3, AZUL)
	end
	for _, s in a.salas do
		local g = o:grupo(string.gsub(s.nome, "[^%a]", ""))
		g.pai:SetAttribute("Sala", s.nome)
		local lado = s.lado
		local c = em(g, lado * SALA_X, y, if s.frente then -SALA_Z else SALA_Z, if s.frente then 180 else 0)
		s.faz(c, if s.frente then -lado else lado, h)
		local pz = if s.frente then -COR + 0.35 else COR - 0.35
		F.placa(o, s.nome, lado * Faculdade.PORTA, y + 10.2, pz, if s.frente then 180 else 0, 9)
	end
	-- estar atrás do corredor, na frente do elevador
	Moveis.planta(em(o, -13.4, y, 6.6), 6.6)
	Moveis.planta(em(o, 13.4, y, 6.6), 6.6)
	H.longarina(em(o, 13.4, y, 10.3, 90), 2, AZUL)
	o:luminaria(-7, teto, 10, 4, 1, 18, 0.2, true)
	o:luminaria(7, teto, 10, 4, 1, 18, 0.2, true)
	if y ~= PISO then
		o:guarda("x", -COR + 0.1, -14.9, 14.9, y, World.latao)
	else
		-- mural dos cursos
		local m = em(o, -14.9, y, 11, -90)
		m:enfeite("Mural", -4, 4, 3.4, 9.4, -0.25, 0, F.MADEIRA, TABUA)
		m:letreiro("CURSOS", 0, 8.4, -0.2, 7, 1.3, AZUL, World.quartzo)
		for k, t in
			{
				"Medicina  •  sala 201",
				"Direito  •  sala 202",
				"Pedagogia  •  sala 203",
				"Ciência Política  •  sala 204",
			}
		do
			m:letreiro(t, 0, 8.2 - k * 1.05, -0.2, 7, 0.9, World.quartzo, AZUL)
		end
		m:ponto("mural_de_cursos", 0, 3, -3.4, 180)
	end
end

function Faculdade.construir(modelo: Model, cf: CFrame)
	local lote = Kit.nova(modelo, cf)
	local o = em(lote, 0, 0, Faculdade.MEIO)
	local c = o:grupo("Casca")
	casca(c)
	telhado(o:grupo("Telhado"))
	torre(o:grupo("Torre"))
	portico(o:grupo("Portico"))
	nucleo(o)
	saguao(o:grupo("Saguao"))
	for i = 1, 3 do
		andar(o:grupo(`Andar{i}`), i)
	end
	Patio.construir(lote)
end

return Faculdade
