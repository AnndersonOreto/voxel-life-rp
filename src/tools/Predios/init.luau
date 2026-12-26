--!strict
-- Gerador dos prédios (VOX-29): constrói, em cada lote do mapa (Workspace.Lotes), o prédio
-- dele. Lote com planta própria (Predios.PLANTAS) ganha o prédio com interior; lote do tipo
-- "fachada" ganha um prédio de fachada, sempre o mesmo para o mesmo lote.
--
--   local Predios = require(game.ServerStorage.Ferramentas.Predios)
--   Predios.gerar({ ids = { "banco", "fachada-9" } })   -- só estes lotes
--   Predios.gerar({ ids = { "banco" }, refazer = true }) -- constrói de novo
--
-- Fica em Workspace.Predios/<distrito>/<id>. Prédio que já existe não é tocado (retoques à
-- mão ficam), a não ser com refazer = true. A placa do lote construído fica invisível.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Academia = require(script.Academia)
local AeroportoEstacionamento = require(script.AeroportoEstacionamento)
local Agencia = require(script.Agencia)
local AreaVerde = require(script.AreaVerde)
local Balada = require(script.Balada)
local Banco = require(script.Banco)
local BarDaPraia = require(script.BarDaPraia)
local BaseDeCombustivel = require(script.BaseDeCombustivel)
local BaseJump = require(script.BaseJump)
local CabineDeCaixa = require(script.CabineDeCaixa)
local CarroForte = require(script.CarroForte)
local CasaDoReality = require(script.CasaDoReality)
local Casas = require(script.Casas)
local Cenarios = require(script.Cenarios)
local CentroDeCargas = require(script.CentroDeCargas)
local Chales = require(script.Chales)
local Concessionaria = require(script.Concessionaria)
local Delegacia = require(script.Delegacia)
local Empresa = require(script.Empresa)
local Empresas = require(script.Empresas)
local EstacaoCentro = require(script.EstacaoCentro)
local EstacaoIndustrial = require(script.EstacaoIndustrial)
local EstacaoLeste = require(script.EstacaoLeste)
local EstacaoMontanha = require(script.EstacaoMontanha)
local EstacaoOeste = require(script.EstacaoOeste)
local Estacionamento = require(script.Estacionamento)
local EstacionamentoDaPraia = require(script.EstacionamentoDaPraia)
local EstudioMaletas = require(script.EstudioMaletas)
local EstudioMilhao = require(script.EstudioMilhao)
local Estudios = require(script.Estudios)
local Fachada = require(script.Fachada)
local Faculdade = require(script.Faculdade)
local Favela = require(script.Favela)
local FavelaBase = require(script.FavelaBase)
local Fazendas = require(script.Fazendas)
local Floresta = require(script.Floresta)
local Forum = require(script.Forum)
local Galeria = require(script.Galeria)
local Hangar = require(script.Hangar)
local HeliportoCivil = require(script.HeliportoCivil)
local Hospital = require(script.Hospital)
local Hotel = require(script.Hotel)
local Igreja = require(script.Igreja)
local Imobiliaria = require(script.Imobiliaria)
local Jornal = require(script.Jornal)
local Lanchonete = require(script.Lanchonete)
local LargoDoTeatro = require(script.LargoDoTeatro)
local LojaDeArmas = require(script.LojaDeArmas)
local LojaDeMoveis = require(script.LojaDeMoveis)
local LojaDePesca = require(script.LojaDePesca)
local Loteamento = require(script.Loteamento)
local Lotes = require(script.Parent.Lotes)
local Madeireira = require(script.Madeireira)
local Mansoes = require(script.Mansoes)
local Marina = require(script.Marina)
local MataDaEncosta = require(script.MataDaEncosta)
local MataDaRuaNorte = require(script.MataDaRuaNorte)
local Mercado = require(script.Mercado)
local Minas = require(script.Minas)
local Mineradora = require(script.Mineradora)
local NaturezaDaSerra = require(script.NaturezaDaSerra)
local Oficina = require(script.Oficina)
local PalcoDaPraia = require(script.PalcoDaPraia)
local ParqueDasMansoes = require(script.ParqueDasMansoes)
local PasseioDaAvenida = require(script.PasseioDaAvenida)
local Pier = require(script.Pier)
local Pista = require(script.Pista)
local Pontos = require(script.Pontos)
local Porto = require(script.Porto)
local Posto = require(script.Posto)
local PostoDaPraia = require(script.PostoDaPraia)
local PostoIndustrial = require(script.PostoIndustrial)
local Praca = require(script.Praca)
local Praia = require(script.Praia)
local Prefeitura = require(script.Prefeitura)
local QuadraDoForum = require(script.QuadraDoForum)
local RestauranteDaPraia = require(script.RestauranteDaPraia)
local Serra = require(script.Serra)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Teatro = require(script.Teatro)
local Terminal = require(script.Terminal)
local TerrenoDaFavela = require(script.TerrenoDaFavela)
local Terrenos = require(script.Terrenos)
local TorreDeControle = require(script.TorreDeControle)
local VerdeDoAeroporto = require(script.VerdeDoAeroporto)
local VerdeDoViaduto = require(script.VerdeDoViaduto)
local VerdeIndustrial = require(script.VerdeIndustrial)

local Predios = {}

Predios.PASTA = "Predios"

-- Planta própria de um lote. `construir` recebe o modelo e o CFrame do meio do lote, na
-- altura da calçada. `semChao`: a planta faz o próprio calçamento. `subsolo`: caixas
-- { x0, x1, y0, y1, z0, z1 } tiradas do terreno (em coordenadas da obra). `agua`: caixas que,
-- depois disso, ficam cheias de água de verdade, para nadar (piscina). `alem`: áreas
-- { x0, x1, z0, z1 } fora do lote que a planta também ocupa (perdem a grama do terreno).
-- `terreno`: função que desenha o chão de todo o `alem` (parque): recebe (x, z) da obra e
-- devolve a altura (0 = calçada; nil = não mexe ali), o material e o nível da água, se houver.
-- `natural`: sem construção: a grama do lote fica.
-- `chao`: o material que troca a grama do lote e do `alem` (padrão: concreto).
-- `calcada`: distância da frente do lote até a calçada que dá a altura do piso (padrão: 7).
-- `rua`: em vez disso, o ponto { x, z } do mundo, em cima de uma calçada, que dá essa altura.
-- `altura`: em vez disso, a altura do piso no mundo (terreno íngreme).
-- `faixa`: de onde até onde (contado do piso) o `terreno` é redesenhado; padrão -24 a 16.
-- `esculpir`: função que mexe direto no terreno (as cavernas das Minas), com o CFrame do lote.
-- `limpar`: caixas de onde só se tira a terra (o morro por cima da calçada).
-- `lotes`: lotes-área da mesma quadra, sem prédio próprio (a placa deles some junto).
export type Planta = {
	construir: (Model, CFrame) -> (),
	semChao: boolean?,
	subsolo: { { number } }?,
	agua: { { number } }?,
	alem: { { number } }?,
	terreno: ((x: number, z: number) -> (number?, Enum.Material, number?))?,
	natural: boolean?,
	chao: Enum.Material?,
	calcada: number?,
	rua: { number }?,
	altura: number?,
	limpar: { { number } }?,
	faixa: { number }?,
	esculpir: ((CFrame, Terrain) -> ())?,
	lotes: { string }?,
}

Predios.PLANTAS = {
	academia = {
		construir = Academia.construir,
		semChao = true,
		alem = Academia.ALEM,
		lotes = { "academia-praca" },
	},
	agencia = { construir = Agencia.construir, alem = { Agencia.ALEM } },
	["agencia-estacionamento"] = {
		construir = function(modelo: Model, cf: CFrame)
			Estacionamento.construir(modelo, cf, "Agência")
		end,
	},
	banco = { construir = Banco.construir, semChao = true, subsolo = { Banco.SUBSOLO } },
	["banco-estacionamento"] = {
		construir = function(modelo: Model, cf: CFrame)
			Estacionamento.construir(modelo, cf, "Banco")
		end,
	},
	delegacia = {
		construir = Delegacia.construir,
		semChao = true,
		subsolo = { Delegacia.SUBSOLO },
		alem = Delegacia.ALEM,
		lotes = { "delegacia-patio", "delegacia-prisao" },
	},
	["empresa-3"] = {
		construir = function(modelo: Model, cf: CFrame)
			Empresa.construir(modelo, cf, Empresa.LAVANDERIA)
		end,
	},
	["empresa-4"] = {
		construir = function(modelo: Model, cf: CFrame)
			Empresa.construir(modelo, cf, Empresa.GRAFICA)
		end,
	},
	faculdade = {
		construir = Faculdade.construir,
		semChao = true,
		alem = Faculdade.ALEM,
		lotes = { "faculdade-campus" },
	},
	favela = {
		construir = Favela.construir,
		semChao = true,
		natural = true,
		altura = 13,
		esculpir = Favela.esculpir,
	},
	["base-da-faccao"] = { construir = FavelaBase.construir, semChao = true, natural = true, altura = 88 },
	galeria = { construir = Galeria.construir, semChao = true },
	hospital = { construir = Hospital.construir, semChao = true },
	hotel = {
		construir = Hotel.construir,
		semChao = true,
		subsolo = Hotel.SUBSOLO,
		agua = Hotel.AGUA,
		alem = Hotel.ALEM,
		lotes = { "hotel-fundos" },
	},
	igreja = {
		construir = Igreja.construir,
		semChao = true,
		alem = Igreja.ALEM,
		terreno = Igreja.terreno,
		faixa = { -12, 8 },
	},
	jornal = { construir = Jornal.construir, semChao = true, alem = Jornal.ALEM },
	lanchonete = { construir = Lanchonete.construir, semChao = true, calcada = 15 },
	["loja-de-armas"] = { construir = LojaDeArmas.construir, semChao = true, alem = LojaDeArmas.ALEM },
	["mata-rua-norte"] = {
		construir = MataDaRuaNorte.construir,
		semChao = true,
		natural = true,
		alem = MataDaRuaNorte.ALEM,
		terreno = MataDaRuaNorte.terreno,
		calcada = 3.5,
		lotes = { "mata-rua-norte-2" },
	},
	mercado = {
		construir = Mercado.construir,
		semChao = true,
		alem = Mercado.ALEM,
		lotes = { "mercado-estacionamento", "mercado-acesso" },
	},
	["estacao-centro"] = {
		construir = EstacaoCentro.construir,
		semChao = true,
		alem = EstacaoCentro.ALEM,
		terreno = EstacaoCentro.terreno,
		lotes = { "estacao-extensao", "estacao-mata-oeste", "estacao-mata-leste" },
	},
	["estacao-leste"] = EstacaoLeste.planta(),
	["estacao-industrial"] = EstacaoIndustrial.planta(),
	["estacao-montanha"] = EstacaoMontanha.planta(),
	["estacao-oeste"] = EstacaoOeste.planta(),
	porto = Porto.planta(),
	-- aeroporto (VOX-33)
	pista = Pista.planta(),
	terminal = Terminal.planta(),
	["torre-de-controle"] = TorreDeControle.planta(),
	hangar = Hangar.planta(),
	heliponto = HeliportoCivil.planta(),
	["aeroporto-estacionamento"] = AeroportoEstacionamento.planta(),
	["verde-do-aeroporto"] = VerdeDoAeroporto.planta(),
	["posto-1"] = {
		construir = Posto.construir,
		semChao = true,
		alem = Posto.ALEM,
		lotes = { "posto-1-quadra" },
	},
	["posto-2"] = PostoIndustrial.planta(),
	["posto-3"] = PostoDaPraia.planta(),
	["area-verde"] = AreaVerde.planta(),
	loteamento = Loteamento.planta(),
	["passeio-da-avenida"] = PasseioDaAvenida.planta(),
	["mata-da-encosta"] = MataDaEncosta.planta(),
	["base-jump"] = BaseJump.planta(),
	floresta = Floresta.planta(),
	madeireira = Madeireira.planta(),
	minas = Minas.planta(),
	mineradora = Mineradora.planta(),
	serra = Serra.planta(),
	["natureza-da-serra"] = NaturezaDaSerra.planta(),
	["terreno-da-favela"] = TerrenoDaFavela.planta(),
	["verde-do-viaduto"] = VerdeDoViaduto.planta(),
	["verde-industrial"] = VerdeIndustrial.planta(),
	-- a praia do sudoeste
	praia = Praia.planta(),
	pier = Pier.planta(),
	["artigos-de-pesca"] = LojaDePesca.planta(),
	restaurante = { construir = RestauranteDaPraia.construir, semChao = true, chao = Enum.Material.Sand },
	bar = { construir = BarDaPraia.construir, semChao = true, chao = Enum.Material.Sand },
	club = Balada.planta(),
	marina = Marina.planta(),
	palco = PalcoDaPraia.planta(),
	["praia-estacionamento"] = { construir = EstacionamentoDaPraia.construir, semChao = true },
	concessionaria = { construir = Concessionaria.construir, semChao = true, alem = Concessionaria.ALEM },
	oficina = { construir = Oficina.construir, semChao = true },
	deposito = { construir = CentroDeCargas.construir, semChao = true },
	["carro-forte"] = { construir = CarroForte.construir, semChao = true },
	["base-de-combustivel"] = {
		construir = BaseDeCombustivel.construir,
		semChao = true,
		alem = BaseDeCombustivel.ALEM,
		calcada = BaseDeCombustivel.RECUO + 4,
	},
	fazendas = Fazendas.planta(),
	["loja-de-moveis"] = { construir = LojaDeMoveis.construir, semChao = true, alem = LojaDeMoveis.ALEM },
	imobiliaria = { construir = Imobiliaria.construir, semChao = true, alem = Imobiliaria.ALEM },
	["parque-das-mansoes"] = { construir = ParqueDasMansoes.construir, semChao = true, natural = true },
	praca = { construir = Praca.construir, semChao = true, alem = Praca.ALEM, terreno = Praca.terreno },
	prefeitura = { construir = Prefeitura.construir, semChao = true, subsolo = Prefeitura.SUBSOLO },
	forum = { construir = Forum.construir, semChao = true },
	["quadra-do-forum"] = {
		construir = QuadraDoForum.construir,
		semChao = true,
		alem = QuadraDoForum.ALEM,
		calcada = 128, -- a calçada da Rua Leste, do outro lado do Fórum
		lotes = { "central-de-taxi", "central-de-taxi-patio" },
	},
	-- o terreno de todo o campus sai do lote "estudios"; os prédios dele só medem a calçada
	estudios = {
		construir = Estudios.construir,
		semChao = true,
		alem = Estudios.ALEM,
		terreno = Estudios.terreno,
		rua = { 226, 2 },
		lotes = { "estudios-sul", "estudios-arena", "estudios-mata" },
	},
	["estudio-1"] = { construir = EstudioMilhao.construir, semChao = true, rua = { 226, -49 } },
	["estudio-2"] = { construir = EstudioMaletas.construir, semChao = true, rua = { 226, 53 } },
	["casa-do-reality"] = { construir = CasaDoReality.construir, semChao = true, rua = { 226, 42 } },
	teatro = { construir = Teatro.construir, semChao = true, alem = Teatro.ALEM },
	["largo-do-teatro"] = {
		construir = LargoDoTeatro.construir,
		semChao = true,
		natural = true,
		alem = LargoDoTeatro.ALEM,
		terreno = LargoDoTeatro.terreno,
		rua = { -284, 166 }, -- a calçada em frente ao largo, que faz uma curva
	},
} :: { [string]: Planta }

-- os cenários no lugar das últimas fachadas (VOX-119)
for id, planta in Cenarios.plantas() do
	Predios.PLANTAS[id] = planta :: any
end

for id in Empresas.FICHAS do
	Predios.PLANTAS[id] = {
		construir = function(modelo: Model, cf: CFrame)
			Empresas.construir(id, modelo, cf)
		end,
	}
end
for _, id in CabineDeCaixa.IDS do
	Predios.PLANTAS[id] = CabineDeCaixa.planta(id)
end
for _, plantas in { Mansoes.plantas(), Chales.plantas(), Casas.plantas(), Terrenos.plantas() } do
	for id, planta in plantas do
		Predios.PLANTAS[id] = planta
	end
end

export type Opcoes = { ids: { string }?, refazer: boolean?, raiz: Instance? }

-- Número fixo a partir do id do lote.
function Predios.semente(id: string): number
	local n = 7
	for i = 1, #id do
		n = (n * 31 + string.byte(id, i)) % 2147483647
	end
	return n
end

-- Altura da calçada na frente do lote (sem calçada por perto: o chão do lote).
local function piso(lote: Lotes.Lote): number
	local fixa = Predios.PLANTAS[lote.id]
	if fixa and fixa.altura then
		return fixa.altura
	end
	local ruas = workspace:FindFirstChild("Ruas")
	if ruas then
		local filtro = RaycastParams.new()
		filtro.FilterType = Enum.RaycastFilterType.Include
		filtro.FilterDescendantsInstances = { ruas }
		local planta = Predios.PLANTAS[lote.id]
		local longe = planta and planta.calcada or 7
		local de = (lote.cf * CFrame.new(0, 40, -lote.fundo / 2 - longe)).Position
		if planta and planta.rua then
			de = Vector3.new(planta.rua[1], lote.cf.Position.Y + 40, planta.rua[2])
		end
		local r = workspace:Raycast(de, Vector3.new(0, -80, 0), filtro)
		if r and math.abs(r.Position.Y - lote.cf.Position.Y) < 6 then
			return r.Position.Y
		end
	end
	return lote.cf.Position.Y + 0.6
end

-- O ponto (no chão) fica dentro de algum outro lote?
local function ocupado(p: Vector3, lote: Lotes.Lote, lotes: { Lotes.Lote }): boolean
	for _, outro in lotes do
		if outro.id ~= lote.id and not outro.area and Lotes.distancia(outro, p.X, p.Z) <= 0 then
			return true
		end
	end
	return false
end

-- Lado do lote sem vizinho encostado (dá para abrir janelas).
function Predios.livre(lote: Lotes.Lote, lotes: { Lotes.Lote }, dx: number, dz: number): boolean
	for _, t in { -0.35, 0, 0.35 } do
		local p = lote.cf
			* CFrame.new(
				dx * (lote.largura / 2 + 3) + math.abs(dz) * t * lote.largura,
				0,
				dz * (lote.fundo / 2 + 3) + math.abs(dx) * t * lote.fundo
			)
		if ocupado(p.Position, lote, lotes) then
			return false
		end
	end
	return true
end

-- Troca a grama debaixo do prédio por concreto (só o material, o chão não muda de altura):
-- senão os tufos furam o piso.
local function tirarGrama(lote: Lotes.Lote, y: number, area: { number }, por: Enum.Material?)
	local cf = CFrame.new(0, y - lote.cf.Position.Y - 1, 0)
		* lote.cf
		* CFrame.new((area[1] + area[2]) / 2, 0, (area[3] + area[4]) / 2)
	local tamanho = Vector3.new(area[2] - area[1], 16, area[4] - area[3])
	local meio = cf.Position
	local meia = (cf - meio):VectorToWorldSpace(tamanho / 2)
	local outra = (cf - meio):VectorToWorldSpace(Vector3.new(-tamanho.X, tamanho.Y, tamanho.Z) / 2)
	local ext = Vector3.new(
		math.max(math.abs(meia.X), math.abs(outra.X)),
		tamanho.Y / 2,
		math.max(math.abs(meia.Z), math.abs(outra.Z))
	)
	local regiao = Region3.new(meio - ext, meio + ext):ExpandToGrid(4)
	local materiais, cheio = workspace.Terrain:ReadVoxels(regiao, 4)
	local canto = regiao.CFrame.Position - regiao.Size / 2
	local n = materiais.Size
	for i = 1, n.X do
		for k = 1, n.Y do
			local linha = materiais[i][k]
			for m = 1, n.Z do
				if linha[m] == Enum.Material.Grass or linha[m] == Enum.Material.LeafyGrass then
					local rel = cf:PointToObjectSpace(canto + Vector3.new(i - 0.5, k - 0.5, m - 0.5) * 4)
					if math.abs(rel.X) <= tamanho.X / 2 and math.abs(rel.Z) <= tamanho.Z / 2 then
						linha[m] = por or Enum.Material.Concrete
					end
				end
			end
		end
	end
	workspace.Terrain:WriteVoxels(regiao, 4, materiais, cheio)
end

-- Abre o espaço do subsolo no terreno.
local function cavar(lote: Lotes.Lote, y: number, s: { number })
	local cf = CFrame.new(0, y - lote.cf.Position.Y, 0) * lote.cf
	-- a terra em volta vira pedra: senão a grama brota no chão do buraco e fura o piso
	local meio = (cf * CFrame.new((s[1] + s[2]) / 2, 0, (s[5] + s[6]) / 2)).Position
	local d = Vector3.new((s[2] - s[1]) / 2, 0, (s[6] - s[5]) / 2)
	local p = (cf - cf.Position):VectorToWorldSpace(d)
	local q = (cf - cf.Position):VectorToWorldSpace(Vector3.new(-d.X, 0, d.Z))
	local ex = math.max(math.abs(p.X), math.abs(q.X)) + 8
	local ez = math.max(math.abs(p.Z), math.abs(q.Z)) + 8
	local alto, fundo = y - 4, y + s[3] - 12
	local regiao =
		Region3.new(Vector3.new(meio.X - ex, fundo, meio.Z - ez), Vector3.new(meio.X + ex, alto, meio.Z + ez))
			:ExpandToGrid(4)
	for _, m in { Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Ground } do
		workspace.Terrain:ReplaceMaterial(regiao, 4, m, Enum.Material.Rock)
	end
	workspace.Terrain:FillBlock(
		cf * CFrame.new((s[1] + s[2]) / 2, (s[3] + s[4]) / 2, (s[5] + s[6]) / 2),
		Vector3.new(s[2] - s[1], s[4] - s[3], s[6] - s[5]),
		Enum.Material.Air
	)
end

-- Enche uma caixa: de água (piscina já cavada) ou de ar (tira a terra dali).
local function encher(lote: Lotes.Lote, y: number, s: { number }, com: Enum.Material)
	local cf = CFrame.new(0, y - lote.cf.Position.Y, 0) * lote.cf
	workspace.Terrain:FillBlock(
		cf * CFrame.new((s[1] + s[2]) / 2, (s[3] + s[4]) / 2, (s[5] + s[6]) / 2),
		Vector3.new(s[2] - s[1], s[4] - s[3], s[6] - s[5]),
		com
	)
end

-- Desenha o chão de uma área, coluna por coluna (4 x 4 studs): morros, lago e trilhas. Como
-- em Ruas: um voxel cheio mostra o chão 2 studs acima do topo dele, daí o -0.5.
local function moldar(
	lote: Lotes.Lote,
	y: number,
	area: { number },
	chao: (x: number, z: number) -> (number?, Enum.Material, number?),
	faixa: { number }?
)
	local V = 4
	local cf = CFrame.new(0, y - lote.cf.Position.Y, 0) * lote.cf
	-- os quatro cantos: o lote pode estar girado
	local baixo, alto = y + (if faixa then faixa[1] else -24), y + (if faixa then faixa[2] else 16)
	local de, ate = Vector3.new(math.huge, baixo, math.huge), Vector3.new(-math.huge, alto, -math.huge)
	for _, x in { area[1], area[2] } do
		for _, z in { area[3], area[4] } do
			local p = cf:PointToWorldSpace(Vector3.new(x, 0, z))
			de = Vector3.new(math.min(de.X, p.X), de.Y, math.min(de.Z, p.Z))
			ate = Vector3.new(math.max(ate.X, p.X), ate.Y, math.max(ate.Z, p.Z))
		end
	end
	local regiao = Region3.new(de, ate):ExpandToGrid(V)
	local materiais, cheio = workspace.Terrain:ReadVoxels(regiao, V)
	local canto = regiao.CFrame.Position - regiao.Size / 2
	local n = materiais.Size
	for i = 1, n.X do
		for m = 1, n.Z do
			local rel = cf:PointToObjectSpace(canto + Vector3.new(i - 0.5, 0, m - 0.5) * V)
			if rel.X < area[1] or rel.X > area[2] or rel.Z < area[3] or rel.Z > area[4] then
				continue
			end
			local h, material, agua = chao(rel.X, rel.Z)
			if not h then
				continue
			end
			for k = 1, n.Y do
				local base = canto.Y + (k - 1) * V
				local o = (y + h - base) / V - 0.5
				local w = if agua then (y + agua - base) / V - 0.5 else 0
				local mat, occ = Enum.Material.Air, 0
				if o >= 1 or (o >= 0.5 and w > 0.02) then
					mat, occ = material, 1
					local velho = materiais[i][k][m]
					if o >= 3 and velho ~= Enum.Material.Air and velho ~= Enum.Material.Water then
						mat = velho
					elseif o >= 3 and faixa then
						mat = Enum.Material.Rock -- aterro alto: o lado do barranco é de pedra
					end
				elseif w > 0.02 then
					mat, occ = Enum.Material.Water, math.clamp(w, 0.05, 1)
				elseif o > 0 then
					mat, occ = material, math.max(o, 0.02)
				end
				materiais[i][k][m], cheio[i][k][m] = mat, occ
			end
		end
	end
	-- limpa antes: água gravada por cima de um voxel com terra não tira a terra
	for i = 1, n.X do
		for m = 1, n.Z do
			local rel = cf:PointToObjectSpace(canto + Vector3.new(i - 0.5, 0, m - 0.5) * V)
			local dentro = rel.X >= area[1] and rel.X <= area[2] and rel.Z >= area[3] and rel.Z <= area[4]
			if dentro and chao(rel.X, rel.Z) then
				local p = canto + Vector3.new(i - 0.5, n.Y / 2, m - 0.5) * V
				workspace.Terrain:FillBlock(CFrame.new(p), Vector3.new(V, n.Y * V, V), Enum.Material.Air)
			end
		end
	end
	workspace.Terrain:WriteVoxels(regiao, V, materiais, cheio)
end

local function filha(pai: Instance, nome: string): Instance
	local f = pai:FindFirstChild(nome)
	if not f then
		f = Instance.new("Folder")
		f.Name = nome
		f.Parent = pai
	end
	return f :: Instance
end

-- Monta o prédio de um lote (sem pôr no lugar). nil = lote sem planta.
function Predios.montar(lote: Lotes.Lote, lotes: { Lotes.Lote }, y: number): Model?
	local planta = Predios.PLANTAS[lote.id]
	if not planta and lote.tipo ~= "fachada" then
		return nil
	end
	local modelo = Instance.new("Model")
	modelo.Name = lote.id
	modelo:SetAttribute("Lote", lote.id)
	modelo:SetAttribute("Nome", lote.nome)
	local pos = lote.cf.Position
	local cf = CFrame.new(0, y - pos.Y, 0) * lote.cf
	if planta then
		planta.construir(modelo, cf)
		Pontos.identificar(modelo, lote.id, cf)
		if planta.semChao then
			return modelo
		end
	else
		Fachada.construir(modelo, cf, {
			largura = lote.largura,
			fundo = lote.fundo,
			semente = Predios.semente(lote.id),
			esquerda = Predios.livre(lote, lotes, -1, 0),
			direita = Predios.livre(lote, lotes, 1, 0),
			fundos = Predios.livre(lote, lotes, 0, 1),
		})
	end
	-- calçamento até a calçada da rua, para não sobrar grama entre os prédios
	local chao = Instance.new("Part")
	chao.Name = "Calcamento"
	chao.Anchored = true
	chao.Size = Vector3.new(lote.largura + 5, 3, lote.fundo + 6)
	-- alturas um pouco diferentes: placas vizinhas não piscam uma na outra
	chao.CFrame = cf * CFrame.new(0, -1.55 - (Predios.semente(lote.id) % 7) * 0.01, -1)
	chao.Color = Style.World.cinzaClaro
	chao.Material = Style.Material.sidewalk
	chao.TopSurface = Enum.SurfaceType.Smooth
	chao.Parent = modelo
	return modelo
end

function Predios.gerar(opcoes: Opcoes?): number
	local opts = opcoes or {}
	local lotes = Lotes.ler()
	local raiz = opts.raiz or filha(workspace, Predios.PASTA)
	local quais: { [string]: boolean }? = nil
	if opts.ids then
		local t: { [string]: boolean } = {}
		for _, id in opts.ids do
			t[id] = true
		end
		quais = t
	end
	local feitos, mantidos, pecas = 0, 0, 0
	for _, lote in lotes do
		if quais and not quais[lote.id] then
			continue
		end
		local pasta = filha(raiz, lote.distrito)
		local velho = pasta:FindFirstChild(lote.id)
		if velho and not opts.refazer then
			mantidos += 1
			continue
		end
		local y = piso(lote)
		local modelo = Predios.montar(lote, lotes, y)
		if not modelo then
			continue
		end
		if velho then
			velho:Destroy()
		end
		modelo.Parent = pasta
		local mx, mz = lote.largura / 2 + 4, lote.fundo / 2 + 4
		local planta = Predios.PLANTAS[lote.id]
		if not (planta and planta.natural) then
			tirarGrama(lote, y, { -mx, mx, -mz, mz }, planta and planta.chao)
		end
		if planta and planta.alem and not planta.natural then
			for _, area in planta.alem do
				tirarGrama(lote, y, area, planta.chao)
			end
		end
		if planta and planta.alem and planta.terreno then
			for _, area in planta.alem do
				moldar(lote, y, area, planta.terreno, planta.faixa)
			end
		end
		if planta and planta.subsolo then
			for _, caixa in planta.subsolo do
				cavar(lote, y, caixa)
				task.wait()
			end
		end
		if planta and planta.limpar then
			for _, caixa in planta.limpar do
				encher(lote, y, caixa, Enum.Material.Air)
			end
		end
		if planta and planta.esculpir then
			planta.esculpir(CFrame.new(0, y - lote.cf.Position.Y, 0) * lote.cf, workspace.Terrain)
		end
		if planta and planta.agua then
			for _, caixa in planta.agua do
				encher(lote, y, caixa, Enum.Material.Water)
			end
		end
		feitos += 1
		pecas += #modelo:GetDescendants()
		Lotes.esconder(lote.id, true)
		if planta and planta.lotes then
			for _, id in planta.lotes do
				Lotes.esconder(id, true)
			end
		end
		if feitos % 5 == 0 then
			task.wait()
		end
	end
	print(string.format("[Predios] %d construídos (%d objetos), %d mantidos", feitos, pecas, mantidos))
	return feitos
end

-- Confere os pontos de função de todos os prédios do mapa (veja Pontos.luau). `identificar`:
-- antes, dá os ids de novo (prédios construídos antes de os pontos terem id).
function Predios.conferirPontos(identificar: boolean?): { string }
	local raiz = workspace:FindFirstChild(Predios.PASTA)
	local problemas: { string } = {}
	local vistos: { [string]: boolean } = {}
	local feitos: { [string]: boolean } = {}
	local total = 0
	for _, lote in Lotes.ler() do
		local pasta = raiz and raiz:FindFirstChild(lote.distrito)
		local modelo = pasta and pasta:FindFirstChild(lote.id)
		if modelo then
			feitos[lote.id] = true
			if identificar then
				Pontos.identificar(modelo, lote.id, lote.cf)
			end
			for _, grupo in Pontos.doModelo(modelo) do
				total += #grupo
			end
			for _, p in Pontos.conferir(modelo, lote.id, vistos) do
				table.insert(problemas, p)
			end
		end
	end
	for id in Pontos.EXIGIDOS do
		if not feitos[id] then
			table.insert(problemas, `{id}: prédio não construído`)
		end
	end
	print(string.format("[Predios] %d pontos de função, %d problema(s)", total, #problemas))
	return problemas
end

return Predios
