--!strict
-- Ponte de içamento (VOX-25, fase 2): o vão do meio sobe na vertical entre duas torres de
-- aço para os barcos passarem. Monta o vão móvel (asfalto, calçadas, faixas, treliças), as
-- torres (pernas, contraventamento, polias, casa de máquinas, farol), os contrapesos e os
-- cabos, os pilares na água e, nas duas cabeceiras, cancelas e sinais vermelhos. Quem
-- move é o módulo Bridge (src/modules/Bridge), pelos nomes do Layout.
--
-- Coordenadas locais: `a` ao longo da via (0 = meio do vão), `l` para o lado (normal da
-- via), `y` acima do perfil da via no meio do vão.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Bridge"):WaitForChild("Layout")) :: any
local Pecas = require(script.Parent.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Levadica = {}

Levadica.VAO = 56 -- comprimento do vão móvel
Levadica.ALTURA = 30 -- quanto o vão sobe
Levadica.TORRE = 8 -- profundidade de cada torre (ao longo da via)
Levadica.CANCELA = 44 -- distância do meio do vão até as cancelas
Levadica.TAG_LUZ = "LuzNoturna"

local CORES = {
	aco = World.verde,
	concreto = World.cinzaClaro,
	contrapeso = World.cinza,
	cabo = World.preto,
	casa = World.quartzo,
	telhado = World.vermelho,
	asfalto = World.cinza,
	calcada = World.cinzaClaro,
	branco = World.branco,
	amarelo = World.amarelo,
	vermelho = World.vermelho,
	poste = World.cinza,
}

export type Opcoes = {
	asfalto: number, -- largura do asfalto
	calcada: number, -- largura de cada calçada
	faixas: number, -- faixas por sentido
	faixa: number, -- largura de cada faixa
	topoAsfalto: number,
	topoCalcada: number,
	topoTinta: number,
	fundo: number, -- Y do fundo dos pilares (no mundo)
	-- ponto do eixo da via a `ds` studs do meio do vão (Y = perfil)
	pontoEm: (ds: number) -> Vector3,
}

function Levadica.construir(pai: Instance, opcoes: Opcoes): Model
	local up = Vector3.yAxis
	local p0 = opcoes.pontoEm(0)
	local frenteV = opcoes.pontoEm(1) - opcoes.pontoEm(-1)
	local dir = Vector3.new(frenteV.X, 0, frenteV.Z).Unit
	local n = Pecas.normalEm(dir.X, dir.Z)
	local eixoZ = dir:Cross(up).Unit
	local base = CFrame.fromMatrix(Vector3.zero, dir, up, eixoZ)
	local function ponto(a: number, l: number, y: number): Vector3
		return p0 + dir * a + n * l + up * y
	end

	local W2 = opcoes.asfalto / 2
	local T2 = W2 + opcoes.calcada -- meia largura total (asfalto e calçadas)
	local V2 = Levadica.VAO / 2
	local LIFT = Levadica.ALTURA
	local yFundo = opcoes.fundo - p0.Y -- fundo dos pilares, no Y local

	local ponte = Instance.new("Model")
	ponte.Name = "Ponte Levadiça"
	ponte:SetAttribute(Layout.LIFT, LIFT)
	local luzes = Instance.new("Model")
	luzes.Name = "Iluminacao"

	local function caixa(
		pasta: Instance,
		nome: string,
		a0: number,
		a1: number,
		l0: number,
		l1: number,
		y0: number,
		y1: number,
		cor: Color3,
		material: Enum.Material?,
		colide: boolean?
	): Part
		local centro = ponto((a0 + a1) / 2, (l0 + l1) / 2, (y0 + y1) / 2)
		return Pecas.nova(
			pasta,
			nome,
			Vector3.new(math.abs(a1 - a0), math.abs(y1 - y0), math.abs(l1 - l0)),
			base + centro,
			cor,
			material or Mat.built,
			colide ~= false
		)
	end
	local function barra(pasta: Instance, nome: string, a: Vector3, b: Vector3, grossura: number, cor: Color3)
		return Pecas.viga(pasta, nome, a, b, grossura, grossura, cor, Mat.built, true)
	end

	-------------------------------------------------------------------------------------
	-- Vão móvel
	local vao = Instance.new("Model")
	vao.Name = Layout.SPAN
	local tAsf, tCal, tTinta = opcoes.topoAsfalto, opcoes.topoCalcada, opcoes.topoTinta
	local asfalto = caixa(vao, "Asfalto", -V2, V2, -W2, W2, tAsf - 1.6, tAsf, CORES.asfalto, Mat.street)
	for _, s in { 1, -1 } do
		caixa(vao, "Calcada", -V2, V2, s * W2, s * T2, tCal - 2.4, tCal, CORES.calcada, Mat.sidewalk)
		-- guarda-corpo na beira da calçada
		caixa(vao, "GuardaCorpo", -V2, V2, s * (T2 - 0.6), s * T2, tCal, tCal + 3, CORES.aco)
	end
	-- sinalização: duas linhas amarelas no meio e o tracejado branco entre as faixas
	for _, l in { -0.6, 0.6 } do
		caixa(vao, "Faixa", -V2, V2, l - 0.25, l + 0.25, tTinta - 0.1, tTinta, CORES.amarelo, Mat.built, false)
	end
	for f = 1, opcoes.faixas - 1 do
		for _, s in { 1, -1 } do
			local l = s * f * opcoes.faixa
			local a = -V2 + 4
			while a + 8 <= V2 - 2 do
				caixa(vao, "Faixa", a, a + 8, l - 0.25, l + 0.25, tTinta - 0.1, tTinta, CORES.branco, Mat.built, false)
				a += 16
			end
		end
	end
	-- tabuleiro, travessas das pontas e as treliças dos lados
	local yBaixo = tAsf - 1.6
	caixa(vao, "Tabuleiro", -V2, V2, -T2 - 2, T2 + 2, yBaixo - 2.4, yBaixo, CORES.concreto)
	for _, a in { -V2 + 1, V2 - 1 } do
		caixa(vao, "Travessa", a - 1, a + 1, -T2 - 3, T2 + 3, yBaixo - 3.4, yBaixo - 1, CORES.aco)
	end
	local lT = T2 + 1.5 -- plano das treliças
	local yT0, yT1 = yBaixo - 1, 11 -- banzo de baixo e de cima
	local painel = Levadica.VAO / 8
	for _, s in { 1, -1 } do
		local l = s * lT
		caixa(vao, "Banzo", -V2, V2, l - 0.8, l + 0.8, yT0 - 1.2, yT0 + 1, CORES.aco)
		caixa(vao, "Banzo", -V2, V2, l - 0.7, l + 0.7, yT1 - 1.2, yT1, CORES.aco)
		for k = 0, 8 do
			local a = -V2 + k * painel
			local largura = if k == 0 or k == 8 then 1.4 else 0.8
			caixa(vao, "Montante", a - largura / 2, a + largura / 2, l - 0.6, l + 0.6, yT0, yT1 - 1.2, CORES.aco)
			if k < 8 then
				-- diagonais descendo para o meio (Pratt)
				local a1 = a + painel
				local alto, baixo = if a < 0 then a else a1, if a < 0 then a1 else a
				barra(vao, "Diagonal", ponto(alto, l, yT1 - 1.4), ponto(baixo, l, yT0 + 0.6), 0.6, CORES.aco)
			end
		end
		-- suporte dos cabos, nas pontas, para fora da treliça
		for _, a in { -V2 + 0.5, V2 - 0.5 } do
			caixa(vao, "Olhal", a - 0.7, a + 0.7, s * (lT - 0.6), s * (T2 + 3), yT1 - 1.2, yT1, CORES.aco)
		end
	end
	-- contraventamento por cima (entre as treliças, só em cima da altura dos caminhões)
	for k = 0, 7 do
		local a0, a1 = -V2 + k * painel, -V2 + (k + 1) * painel
		barra(vao, "Contravento", ponto(a0, -lT, yT1 - 0.6), ponto(a1, lT, yT1 - 0.6), 0.4, CORES.aco)
	end
	for k = 0, 8 do
		local a = -V2 + k * painel
		caixa(vao, "Travessa", a - 0.4, a + 0.4, -lT, lT, yT1 - 1, yT1 - 0.2, CORES.aco)
	end
	vao.PrimaryPart = asfalto
	vao.Parent = ponte

	-------------------------------------------------------------------------------------
	-- Torres, pilares, polias, contrapesos e cabos
	local torres = Instance.new("Model")
	torres.Name = "Torres"
	local lPerna = T2 + 5 -- pernas fora da via
	local lCabo = T2 + 2.3 -- plano dos cabos e dos contrapesos
	local yPilar = -7 -- topo dos pilares na água
	local yTopo = LIFT + 16 -- topo das torres
	local yPolia = yTopo + 3
	local raioPolia = 3
	for _, sig in { 1, -1 } do
		local aFrente, aTras = sig * (V2 + 0.6), sig * (V2 + Levadica.TORRE - 0.4)
		local aPolia = sig * (V2 + raioPolia)
		-- pilar de concreto na água
		caixa(
			torres,
			"Pilar",
			sig * (V2 - 1),
			sig * (V2 + Levadica.TORRE + 1.5),
			-lPerna - 3,
			lPerna + 3,
			yFundo,
			yPilar,
			CORES.concreto
		)
		caixa(
			torres,
			"Defensa",
			sig * (V2 - 1.5),
			sig * (V2 + Levadica.TORRE + 2),
			-lPerna - 3.5,
			lPerna + 3.5,
			yPilar - 3,
			yPilar - 1.5,
			World.carvalho
		)
		for _, s in { 1, -1 } do
			local l = s * lPerna
			-- pernas
			for _, a in { aFrente, aTras } do
				caixa(torres, "Perna", a - 1.2, a + 1.2, l - 1.2, l + 1.2, yPilar, yTopo, CORES.aco)
			end
			-- contraventamento em X na face de fora e travessas
			local niveis = { yPilar, 6, 19, 32, yTopo - 3 }
			for i = 1, #niveis - 1 do
				local y0, y1 = niveis[i], niveis[i + 1]
				barra(torres, "Contravento", ponto(aFrente, l, y0), ponto(aTras, l, y1), 0.6, CORES.aco)
				barra(torres, "Contravento", ponto(aFrente, l, y1), ponto(aTras, l, y0), 0.6, CORES.aco)
				caixa(torres, "Travessa", aFrente, aTras, l - 0.5, l + 0.5, y1 - 0.5, y1 + 0.5, CORES.aco)
			end
			-- polia e mancal
			caixa(
				torres,
				"Mancal",
				aPolia - 1.5,
				aPolia + 1.5,
				s * lCabo - 1,
				s * lCabo + 1,
				yTopo,
				yTopo + 0.6,
				CORES.contrapeso
			)
			local centroPolia = ponto(aPolia, s * lCabo, yPolia)
			Pecas.cilindro(
				torres,
				"Polia",
				raioPolia * 2,
				1.2,
				CFrame.fromMatrix(centroPolia, n, up, n:Cross(up)),
				CORES.contrapeso,
				Mat.built,
				false
			)
			-- contrapeso (desce quando o vão sobe)
			local contrapeso = Instance.new("Model")
			contrapeso.Name = Layout.COUNTERWEIGHT
			local aPeso = aPolia + sig * raioPolia
			local topoPeso = yTopo - 2
			local peso = caixa(
				contrapeso,
				"Peso",
				aPeso - 1.5,
				aPeso + 1.5,
				s * lCabo - 1.5,
				s * lCabo + 1.5,
				topoPeso - 10,
				topoPeso,
				CORES.contrapeso
			)
			contrapeso.PrimaryPart = peso
			contrapeso.Parent = ponte
			-- cabos: da polia até a ponta do vão e até o contrapeso
			local function cabo(topo: Vector3, baixo: Vector3, grupo: string)
				local parte = barra(ponte, Layout.CABLE, baixo, topo, 0.35, CORES.cabo)
				if parte then
					parte.CanCollide = false
					parte.CanQuery = false
					parte:SetAttribute(Layout.TOP, topo)
					parte:SetAttribute(Layout.BOTTOM, baixo)
					parte:SetAttribute(Layout.GROUP, grupo)
				end
			end
			cabo(
				ponto(aPolia - sig * raioPolia, s * lCabo, yPolia),
				ponto(sig * (V2 - 0.5), s * lCabo, yT1),
				Layout.SPAN
			)
			cabo(ponto(aPeso, s * lCabo, yPolia), ponto(aPeso, s * lCabo, topoPeso), Layout.COUNTERWEIGHT)
		end
		-- pórticos de cima (atravessam a via, acima do vão erguido)
		for _, a in { aFrente, aTras } do
			caixa(torres, "Portico", a - 1, a + 1, -lPerna - 1.2, lPerna + 1.2, yTopo - 3, yTopo, CORES.aco)
		end
		for _, s in { 1, -1 } do
			barra(
				torres,
				"Contravento",
				ponto(aFrente, s * lPerna, yTopo - 1.5),
				ponto(aTras, -s * lPerna, yTopo - 1.5),
				0.6,
				CORES.aco
			)
		end
		-- casa de máquinas no meio do topo, com farol vermelho
		local c0, c1 = sig * (V2 + 1), sig * (V2 + Levadica.TORRE - 1)
		caixa(torres, "Laje", aFrente, aTras, -lPerna, lPerna, yTopo, yTopo + 0.5, CORES.concreto)
		caixa(torres, "CasaDeMaquinas", c0, c1, -9, 9, yTopo + 0.5, yTopo + 7, CORES.casa)
		caixa(torres, "Telhado", c0 - sig * 0.6, c1 + sig * 0.6, -9.6, 9.6, yTopo + 7, yTopo + 7.8, CORES.telhado)
		for _, l in { -5, 0, 5 } do
			local aVidro = if sig > 0 then math.min(c0, c1) - 0.1 else math.max(c0, c1) + 0.1
			caixa(
				torres,
				"Janela",
				aVidro - 0.1,
				aVidro + 0.1,
				l - 1.2,
				l + 1.2,
				yTopo + 3,
				yTopo + 5.5,
				World.vidro,
				Mat.glass
			)
		end
		local farol = caixa(
			luzes,
			"Farol",
			sig * (V2 + 3.5),
			sig * (V2 + 4.5),
			-0.5,
			0.5,
			yTopo + 7.8,
			yTopo + 8.8,
			CORES.vermelho,
			Mat.built,
			false
		)
		Pecas.lampada(farol, 14, 1.5, Color3.fromRGB(255, 50, 40), "point")
	end
	torres.Parent = ponte

	-------------------------------------------------------------------------------------
	-- Cancelas e sinais nas cabeceiras
	local sinais = Instance.new("Model")
	sinais.Name = "Sinais"
	for _, sig in { 1, -1 } do
		local ds = sig * Levadica.CANCELA
		local pc = opcoes.pontoEm(ds)
		local fora = dir * sig -- de quem vem de terra, olhando para o vão
		for _, s in { 1, -1 } do
			local lado = n * s
			local dobradica = pc + lado * (T2 - 1.2) + up * (tCal + 4)
			caixa(
				sinais,
				"PosteCancela",
				ds - 0.6,
				ds + 0.6,
				s * (T2 - 1.8),
				s * (T2 - 0.6),
				pc.Y - p0.Y + tCal,
				pc.Y - p0.Y + tCal + 4.4,
				CORES.poste
			)
			-- braço: listras brancas e vermelhas, gira em volta da dobradiça
			local braco = Instance.new("Model")
			braco.Name = Layout.GATE
			local comprimento = T2 - 2
			local fechada = CFrame.lookAt(dobradica, dobradica - lado)
			local aberta = fechada * CFrame.Angles(math.pi / 2, 0, 0)
			local barraPrincipal = Pecas.nova(
				braco,
				"Braco",
				Vector3.new(0.5, 0.5, comprimento),
				fechada * CFrame.new(0, 0, -comprimento / 2),
				CORES.branco,
				Mat.built,
				true
			)
			local x = 2
			while x + 2 <= comprimento do
				Pecas.nova(
					braco,
					"Listra",
					Vector3.new(0.56, 0.56, 2),
					fechada * CFrame.new(0, 0, -(x + 1)),
					CORES.vermelho,
					Mat.built,
					false
				)
				x += 4
			end
			braco.PrimaryPart = barraPrincipal
			braco.WorldPivot = fechada
			braco:SetAttribute(Layout.OPEN, aberta)
			braco:SetAttribute(Layout.CLOSED, fechada)
			braco:PivotTo(aberta)
			braco.Parent = ponte
			-- sinal: poste na calçada, antes da cancela, com duas luzes viradas para quem chega
			local aSinal = ds + sig * 4
			local ps = opcoes.pontoEm(aSinal)
			local yBase = ps.Y - p0.Y + tCal
			local lSinal = s * (T2 - 3)
			caixa(
				sinais,
				"PosteSinal",
				aSinal - 0.3,
				aSinal + 0.3,
				lSinal - 0.3,
				lSinal + 0.3,
				yBase,
				yBase + 9,
				CORES.poste
			)
			local cabeca = ponto(aSinal, lSinal, yBase + 8)
			Pecas.nova(
				sinais,
				"Sinal",
				Vector3.new(3.2, 1.6, 0.8),
				CFrame.lookAt(cabeca, cabeca + fora),
				World.preto,
				Mat.built,
				true
			)
			for _, dx in { -0.8, 0.8 } do
				local centro = cabeca + fora * 0.45 + n * dx
				local luz = Pecas.cilindro(
					sinais,
					Layout.SIGNAL,
					1.1,
					0.2,
					CFrame.fromMatrix(centro, fora, up, fora:Cross(up)),
					Layout.SIGNAL_OFF,
					Mat.built,
					false
				)
				local brilho = Instance.new("PointLight")
				brilho.Range = 10
				brilho.Brightness = 2
				brilho.Color = Layout.SIGNAL_ON
				brilho.Enabled = false
				brilho.Parent = luz
			end
		end
	end
	sinais.Parent = ponte
	-- barreiras invisíveis nas pontas fixas (o módulo liga quando o vão sai do lugar)
	for _, sig in { 1, -1 } do
		local barreira =
			caixa(ponte, Layout.BARRIER, sig * (V2 + 0.2), sig * (V2 + 0.6), -T2 - 1, T2 + 1, -2, 14, CORES.branco)
		barreira.Transparency = 1
		barreira.CanCollide = false
		barreira.CanQuery = false
		barreira.CanTouch = false
		barreira.CastShadow = false
	end

	CollectionService:AddTag(luzes, Levadica.TAG_LUZ)
	luzes.Parent = ponte
	ponte.PrimaryPart = asfalto
	CollectionService:AddTag(ponte, Layout.TAG)
	ponte.Parent = pai
	return ponte
end

return Levadica
