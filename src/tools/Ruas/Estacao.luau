--!strict
-- Modelo de uma estação de trem (VOX-25, fase 2): low poly, mas com cara de estação de
-- verdade. Plataforma com borda branca e faixa tátil, cobertura de aço com colunas e luzes,
-- bancos, lixeiras, placas com o nome, escadas nas pontas e o prédio da bilheteria (tijolo,
-- frisos brancos, telhado de duas águas) com uma porta para a plataforma e outra para a
-- cidade, com escada até o chão.
--
-- Coordenadas locais: `ao` ao longo do trilho (0 = meio da estação), `lado` a partir do eixo
-- do trilho na direção da plataforma, `y` acima do perfil do trilho.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pecas = require(script.Parent.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Estacao = {}

-- Medidas (studs)
Estacao.PLATAFORMA_DE = 5.5 -- borda da plataforma, a partir do eixo do trilho
Estacao.PLATAFORMA_ATE = 17.5
Estacao.PLATAFORMA_TOPO = 3
Estacao.PLATAFORMA_COMPRIMENTO = 110
Estacao.PREDIO_ATE = 30.5 -- fundo do prédio
Estacao.PREDIO_COMPRIMENTO = 30
Estacao.ESCADA_ATE = 35 -- a escada da porta da cidade termina aqui
Estacao.COMPRIMENTO_TOTAL = 124 -- plataforma e escadas das pontas
Estacao.TAG_LUZ = "LuzNoturna"

local CORES = {
	plataforma = World.cinzaClaro,
	borda = World.quartzo,
	tatil = World.amarelo,
	aco = World.verde,
	cobertura = World.cinzaClaro,
	parede = World.tijolo,
	friso = World.quartzo,
	telhado = World.cinza,
	vidro = World.vidro,
	madeira = World.carvalho,
	ferro = World.cinza,
	placa = World.azul,
	texto = World.branco,
}

-- fundo: onde começa a via mais perto atrás da plataforma (nil = longe). Se ela estiver
-- perto, o prédio fica mais raso e a escada da porta desce até o chão dela (chaoFora, Y
-- acima do perfil do trilho).
-- muro: altura do chão (acima do perfil do trilho) no fundo da clareira, a cada
-- MURO_PASSO studs ao longo da estação, a partir de -COMPRIMENTO_TOTAL/2; muroEm: a que
-- distância do trilho fica esse fundo. Onde o chão é mais alto, um muro de arrimo de pedra
-- segura o corte (como na estação da Montanha, encostada no pé da montanha).
export type Opcoes = {
	nome: string,
	tag: string,
	fundo: number?,
	chaoFora: number?,
	muro: { number }?,
	muroEm: number?,
}

Estacao.MURO_PASSO = 8
Estacao.MURO_MINIMO = 2.5 -- abaixo disso o chão só encosta, sem muro

-- Monta a estação. p: ponto do eixo do trilho no meio da estação (Y = perfil do trilho);
-- dir: direção do trilho; n: normal horizontal; lado: 1 ou -1 (de que lado de n fica a
-- plataforma).
function Estacao.construir(pai: Instance, p: Vector3, dir: Vector3, n: Vector3, lado: number, opcoes: Opcoes): Model
	local up = Vector3.yAxis
	local ladoV = n * lado
	local eixoZ = dir:Cross(up).Unit
	local base = CFrame.fromMatrix(Vector3.zero, dir, up, eixoZ)
	local function ponto(ao: number, l: number, y: number): Vector3
		return p + dir * ao + ladoV * l + up * y
	end
	local modelo = Instance.new("Model")
	modelo.Name = "Estação " .. opcoes.nome
	modelo:SetAttribute("Nome", opcoes.nome)
	local luzes = Instance.new("Model")
	luzes.Name = "Iluminacao"

	-- Caixa alinhada com o trilho, dada pelos intervalos em cada eixo local.
	local function caixa(
		pasta: Instance,
		nome: string,
		ao0: number,
		ao1: number,
		l0: number,
		l1: number,
		y0: number,
		y1: number,
		cor: Color3,
		material: Enum.Material?,
		colide: boolean?
	): Part
		local centro = ponto((ao0 + ao1) / 2, (l0 + l1) / 2, (y0 + y1) / 2)
		return Pecas.nova(
			pasta,
			nome,
			Vector3.new(math.abs(ao1 - ao0), math.abs(y1 - y0), math.abs(l1 - l0)),
			base + centro,
			cor,
			material or Mat.built,
			colide ~= false
		)
	end

	-- Placa com o nome, virada para `normal` (o texto sai nas duas faces).
	local function placa(centro: Vector3, normal: Vector3, largura: number, altura: number)
		local peca = Pecas.nova(
			modelo,
			"Placa",
			Vector3.new(largura, altura, 0.3),
			CFrame.lookAt(centro, centro + normal),
			CORES.placa,
			Mat.built,
			false
		)
		Pecas.escrever(peca, "Estação " .. opcoes.nome, CORES.texto)
		-- moldura
		Pecas.nova(
			modelo,
			"Moldura",
			Vector3.new(largura + 0.4, altura + 0.4, 0.2),
			CFrame.lookAt(centro, centro + normal),
			CORES.friso,
			Mat.built,
			false
		)
	end

	local P0, P1, TOPO = Estacao.PLATAFORMA_DE, Estacao.PLATAFORMA_ATE, Estacao.PLATAFORMA_TOPO
	local meio = Estacao.PLATAFORMA_COMPRIMENTO / 2

	-- Plataforma: laje, borda branca, faixa tátil e o rodapé escuro virado para o trilho
	local plataforma = caixa(modelo, "Plataforma", -meio, meio, P0, P1, -1, TOPO, CORES.plataforma, Mat.sidewalk)
	caixa(modelo, "Borda", -meio, meio, P0, P0 + 1, TOPO - 0.2, TOPO + 0.05, CORES.borda)
	caixa(modelo, "FaixaTatil", -meio, meio, P0 + 1.8, P0 + 2.6, TOPO, TOPO + 0.06, CORES.tatil, Mat.built, false)
	caixa(modelo, "Rodape", -meio, meio, P0 - 0.15, P0, -0.6, TOPO - 0.2, World.cinza)

	-- Escadas nas pontas da plataforma (descem para o chão ao longo do trilho)
	local degraus = 5
	for _, sinal in { 1, -1 } do
		for k = 1, degraus do
			local topo = TOPO - k * (TOPO / degraus)
			local a0 = meio + (k - 1) * 1.2
			caixa(
				modelo,
				"Degrau",
				sinal * a0,
				sinal * (a0 + 1.2),
				P1 - 9,
				P1 - 1,
				-1,
				topo,
				CORES.plataforma,
				Mat.sidewalk
			)
		end
		-- corrimão dos dois lados da escada
		for _, l in { P1 - 9, P1 - 1 } do
			Pecas.viga(
				modelo,
				"Corrimao",
				ponto(sinal * meio, l, TOPO + 3),
				ponto(sinal * (meio + degraus * 1.2), l, 3),
				0.3,
				0.3,
				CORES.ferro,
				Mat.built,
				true
			)
			for _, ao in { meio, meio + degraus * 1.2 } do
				local alturaPe = if ao == meio then TOPO else 0
				caixa(
					modelo,
					"Pe",
					sinal * ao - 0.15,
					sinal * ao + 0.15,
					l - 0.15,
					l + 0.15,
					alturaPe,
					alturaPe + 3,
					CORES.ferro
				)
			end
		end
	end

	-- Cobertura: colunas de aço, vigas em balanço, telhado inclinado, friso e luzes
	local cobAo = 45
	local frente, fundo = P0 + 1.5, P1 + 0.5
	local alturaFrente, alturaFundo = 13.2, 12.2
	local colunaL = P1 - 2
	local passoColuna = 15
	local function alturaCob(l: number): number
		return alturaFundo + (alturaFrente - alturaFundo) * ((l - fundo) / (frente - fundo))
	end
	local ao = -cobAo
	while ao <= cobAo + 0.1 do
		-- sem coluna na frente da porta do prédio
		if math.abs(ao) < 1 then
			ao += passoColuna
			continue
		end
		caixa(modelo, "Coluna", ao - 0.4, ao + 0.4, colunaL - 0.4, colunaL + 0.4, TOPO, alturaFundo + 0.3, CORES.aco)
		caixa(modelo, "BaseColuna", ao - 0.7, ao + 0.7, colunaL - 0.7, colunaL + 0.7, TOPO, TOPO + 0.5, CORES.aco)
		Pecas.viga(
			modelo,
			"Mao",
			ponto(ao, fundo, alturaFundo - 0.4),
			ponto(ao, frente, alturaFrente - 0.4),
			0.6,
			0.8,
			CORES.aco,
			Mat.built,
			false
		)
		Pecas.viga(
			modelo,
			"MaoFrancesa",
			ponto(ao, colunaL, alturaFundo - 3.5),
			ponto(ao, colunaL - 4, alturaCob(colunaL - 4) - 0.6),
			0.4,
			0.4,
			CORES.aco,
			Mat.built,
			false
		)
		ao += passoColuna
	end
	local telhado = Pecas.viga(
		modelo,
		"Cobertura",
		ponto(0, fundo, alturaFundo + 0.25),
		ponto(0, frente, alturaFrente + 0.25),
		cobAo * 2 + 4,
		0.5,
		CORES.cobertura,
		Mat.built,
		true
	)
	if telhado then
		telhado.CastShadow = true
	end
	caixa(
		modelo,
		"Friso",
		-cobAo - 2,
		cobAo + 2,
		frente - 0.3,
		frente,
		alturaFrente - 0.8,
		alturaFrente + 0.6,
		CORES.aco
	)
	caixa(modelo, "Calha", -cobAo - 2, cobAo + 2, fundo, fundo + 0.4, alturaFundo - 0.2, alturaFundo + 0.6, CORES.aco)
	for a = -cobAo + 7.5, cobAo - 7.5, passoColuna do
		local yLuz = alturaCob(11) - 0.15
		local luz =
			caixa(luzes, "Luminaria", a - 2, a + 2, 10.7, 11.3, yLuz - 0.25, yLuz, CORES.borda, Mat.built, false)
		Pecas.lampada(luz, 18, 1.2, nil, "surface")
	end

	-- Placas penduradas na cobertura (lidas do trem e da plataforma)
	for _, a in { -30, 30 } do
		local centro = ponto(a, 11, 9.6)
		placa(centro, ladoV, 12, 1.8)
		for _, d in { -4, 4 } do
			Pecas.viga(
				modelo,
				"Haste",
				ponto(a + d, 11, 10.5),
				ponto(a + d, 11, alturaCob(11)),
				0.15,
				0.15,
				CORES.ferro,
				Mat.built,
				false
			)
		end
	end

	-- Bancos (assentos de verdade) e lixeiras
	for _, a in { -37.5, -22.5, 22.5, 37.5 } do
		local l = P1 - 4.5
		local assento = Instance.new("Seat")
		assento.Name = "Banco"
		assento.Anchored = true
		assento.Size = Vector3.new(5, 0.4, 1.4)
		assento.Color = CORES.madeira
		assento.Material = Mat.built
		assento.TopSurface = Enum.SurfaceType.Smooth
		-- o assento olha para o trilho
		local posAssento = ponto(a, l, TOPO + 1.6)
		assento.CFrame = CFrame.lookAt(posAssento, posAssento - ladoV)
		assento.Parent = modelo
		caixa(modelo, "Encosto", a - 2.5, a + 2.5, l + 0.6, l + 0.9, TOPO + 1.9, TOPO + 3.4, CORES.madeira)
		for _, d in { -2, 2 } do
			caixa(modelo, "PeBanco", a + d - 0.2, a + d + 0.2, l - 0.5, l + 0.8, TOPO, TOPO + 1.4, CORES.ferro)
		end
	end
	for _, a in { -30, 30 } do
		local lixeira = Pecas.nova(
			modelo,
			"Lixeira",
			Vector3.new(2.2, 1.3, 1.3),
			CFrame.new(ponto(a, P1 - 1.5, TOPO + 1.1)) * CFrame.Angles(0, 0, math.pi / 2),
			CORES.aco,
			Mat.built,
			true
		)
		lixeira.Shape = Enum.PartType.Cylinder
	end

	-- Prédio da bilheteria, atrás da plataforma
	local fundoLivre = opcoes.fundo or math.huge
	local B0, B1 = P1, math.min(Estacao.PREDIO_ATE, fundoLivre - 0.5)
	local chaoFora = if fundoLivre < Estacao.ESCADA_ATE then (opcoes.chaoFora or 0) else 0
	local meioPredio = Estacao.PREDIO_COMPRIMENTO / 2
	local piso, teto = TOPO, TOPO + 11
	local predio = Instance.new("Model")
	predio.Name = "Bilheteria"
	predio.Parent = modelo
	-- base de pedra até o chão e o piso
	caixa(predio, "Base", -meioPredio - 0.5, meioPredio + 0.5, B0, B1, -2, piso, World.pedra)
	caixa(predio, "Piso", -meioPredio + 1, meioPredio - 1, B0 + 1, B1 - 1, piso - 0.2, piso + 0.05, CORES.madeira)
	-- paredes compridas (plataforma e cidade), com porta no meio
	local porta, alturaPorta = 3.5, 8.5
	for _, l in { B0, B1 - 1 } do
		caixa(predio, "Parede", -meioPredio, -porta, l, l + 1, piso, teto, CORES.parede)
		caixa(predio, "Parede", porta, meioPredio, l, l + 1, piso, teto, CORES.parede)
		caixa(predio, "Parede", -porta, porta, l, l + 1, piso + alturaPorta, teto, CORES.parede)
		-- batentes e verga da porta
		local fora = if l == B0 then l - 0.25 else l + 1.25
		caixa(
			predio,
			"Friso",
			-porta - 0.6,
			-porta,
			fora - 0.25,
			fora + 0.25,
			piso,
			piso + alturaPorta + 0.6,
			CORES.friso
		)
		caixa(
			predio,
			"Friso",
			porta,
			porta + 0.6,
			fora - 0.25,
			fora + 0.25,
			piso,
			piso + alturaPorta + 0.6,
			CORES.friso
		)
		caixa(
			predio,
			"Friso",
			-porta - 0.6,
			porta + 0.6,
			fora - 0.25,
			fora + 0.25,
			piso + alturaPorta,
			piso + alturaPorta + 0.6,
			CORES.friso
		)
		-- janelas dos dois lados da porta
		for _, a in { -10, 10 } do
			caixa(
				predio,
				"Janela",
				a - 2,
				a + 2,
				fora - 0.1,
				fora + 0.1,
				piso + 3,
				piso + 8,
				CORES.vidro,
				Mat.glass,
				true
			)
			caixa(predio, "Friso", a - 2.4, a + 2.4, fora - 0.25, fora + 0.25, piso + 2.5, piso + 3, CORES.friso)
			caixa(predio, "Friso", a - 2.4, a + 2.4, fora - 0.25, fora + 0.25, piso + 8, piso + 8.5, CORES.friso)
			caixa(predio, "Friso", a - 0.15, a + 0.15, fora - 0.2, fora + 0.2, piso + 3, piso + 8, CORES.friso)
		end
	end
	-- paredes das pontas, com uma janela
	for _, sinal in { 1, -1 } do
		local a0 = sinal * meioPredio
		local a1 = a0 - sinal * 1
		caixa(predio, "Parede", a0, a1, B0, B1, piso, teto, CORES.parede)
		local fora = a0 + sinal * 0.25
		local lj = (B0 + B1) / 2
		caixa(
			predio,
			"Janela",
			fora - 0.1,
			fora + 0.1,
			lj - 2,
			lj + 2,
			piso + 3,
			piso + 8,
			CORES.vidro,
			Mat.glass,
			true
		)
		caixa(predio, "Friso", fora - 0.25, fora + 0.25, lj - 2.4, lj + 2.4, piso + 2.5, piso + 3, CORES.friso)
		caixa(predio, "Friso", fora - 0.25, fora + 0.25, lj - 2.4, lj + 2.4, piso + 8, piso + 8.5, CORES.friso)
	end
	-- cantos (pilastras) e cornija
	for _, a in { -meioPredio, meioPredio } do
		for _, l in { B0, B1 } do
			caixa(predio, "Pilastra", a - 0.7, a + 0.7, l - 0.7, l + 0.7, piso - 0.5, teto, CORES.friso)
		end
	end
	caixa(
		predio,
		"Cornija",
		-meioPredio - 0.8,
		meioPredio + 0.8,
		B0 - 0.8,
		B1 + 0.8,
		teto - 0.2,
		teto + 0.6,
		CORES.friso
	)
	-- telhado de duas águas: placas inclinadas e as empenas (triângulos de tijolo)
	local cumeeira = (B0 + B1) / 2
	local meiaLargura = (B1 - B0) / 2 + 1.5
	local subida = 4.5
	for _, s in { 1, -1 } do
		local beiral = cumeeira + s * meiaLargura
		Pecas.viga(
			predio,
			"Telhado",
			ponto(0, beiral, teto + 0.6),
			ponto(0, cumeeira, teto + 0.6 + subida),
			Estacao.PREDIO_COMPRIMENTO + 3,
			0.6,
			CORES.telhado,
			Mat.built,
			true
		)
		-- empena: cunha com a parte alta na cumeeira
		for _, sinal in { 1, -1 } do
			local a = sinal * (meioPredio - 0.5)
			local paraCumeeira = -ladoV * s
			local centro = ponto(a, cumeeira + s * (meiaLargura - 1.5) / 2, teto + 0.6 + (subida - 0.6) / 2)
			Pecas.cunha(
				predio,
				"Empena",
				Vector3.new(1, subida - 0.6, meiaLargura - 1.5),
				CFrame.fromMatrix(centro, up:Cross(paraCumeeira), up, paraCumeeira),
				CORES.parede,
				Mat.built,
				true
			)
		end
	end
	caixa(
		predio,
		"Cumeeira",
		-meioPredio - 1.5,
		meioPredio + 1.5,
		cumeeira - 0.4,
		cumeeira + 0.4,
		teto + subida + 0.4,
		teto + subida + 0.9,
		CORES.telhado
	)
	-- balcão da bilheteria
	caixa(predio, "Balcao", -6, 6, B1 - 6, B1 - 4.6, piso, piso + 3.6, CORES.madeira)
	caixa(predio, "Tampo", -6.3, 6.3, B1 - 6.2, B1 - 4.4, piso + 3.6, piso + 3.9, CORES.friso)
	local lustre = caixa(
		luzes,
		"Luminaria",
		-1,
		1,
		cumeeira - 1,
		cumeeira + 1,
		teto - 0.6,
		teto - 0.3,
		CORES.borda,
		Mat.built,
		false
	)
	Pecas.lampada(lustre, 20, 1, nil, "point")
	-- placas com o nome em cima das duas portas
	placa(ponto(0, B0 - 0.45, piso + alturaPorta + 1.8), -ladoV, 12, 1.6)
	placa(ponto(0, B1 + 0.45, piso + alturaPorta + 1.8), ladoV, 12, 1.6)
	-- escada da porta da cidade até o chão (ou até a calçada da via logo atrás)
	local queda = TOPO - chaoFora
	local degrausFora = math.max(1, math.ceil(queda / 0.6))
	for k = 1, degrausFora do
		local topo = TOPO - k * (queda / degrausFora)
		local l0 = B1 + (k - 1) * 0.9
		caixa(predio, "Degrau", -porta - 1, porta + 1, l0, l0 + 0.9, chaoFora - 1, topo, World.pedra)
	end
	-- luz em cima da porta da cidade
	local arandela = caixa(
		luzes,
		"Arandela",
		-0.6,
		0.6,
		B1 + 0.5,
		B1 + 1.3,
		piso + alturaPorta + 3.4,
		piso + alturaPorta + 4,
		CORES.borda,
		Mat.built,
		false
	)
	Pecas.lampada(arandela, 16, 1, nil, "point")

	-- muro de arrimo no fundo da clareira, onde o chão fica alto
	local muro, muroEm = opcoes.muro, opcoes.muroEm
	if muro and muroEm then
		local inicio = -Estacao.COMPRIMENTO_TOTAL / 2 - 2
		for k = 1, #muro - 1 do
			local h = math.max(muro[k], muro[k + 1])
			if h > Estacao.MURO_MINIMO then
				local a0 = inicio + (k - 1) * Estacao.MURO_PASSO
				local a1 = a0 + Estacao.MURO_PASSO
				local topo = h + 0.6
				caixa(modelo, "MuroDeArrimo", a0, a1, muroEm, muroEm + 2.5, -3, topo, World.pedra)
				caixa(modelo, "Coroamento", a0, a1, muroEm - 0.3, muroEm + 2.8, topo, topo + 0.6, World.cinzaClaro)
			end
		end
	end

	CollectionService:AddTag(luzes, Estacao.TAG_LUZ)
	luzes.Parent = modelo
	modelo.PrimaryPart = plataforma
	CollectionService:AddTag(modelo, opcoes.tag)
	modelo.Parent = pai
	return modelo
end

return Estacao
