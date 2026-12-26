--!strict
-- Que tipo de piso é este? Na ordem:
--   1. o atributo "Passo" da peça ou do modelo dela (para mudar à mão no Studio);
--   2. o material, no terreno e nas peças com textura;
--   3. o nome, nas peças lisas (o gerador do mapa dá o mesmo nome a peças iguais).
-- Peça lisa de nome desconhecido usa o som neutro. Ferramentas.Passos lista essas peças.

local Floors = {}

Floors.ATTRIBUTE = "Passo"
Floors.NEUTRAL = "interno"
Floors.WATER = "agua"

Floors.KINDS = {
	"grama",
	"terra",
	"areia",
	"asfalto",
	"calcada",
	"madeira",
	"metal",
	"interno",
	"pedra",
	"agua",
	"tapete",
}

local MATERIALS: { [string]: { Enum.Material } } = {
	grama = { Enum.Material.Grass, Enum.Material.LeafyGrass },
	terra = { Enum.Material.Ground, Enum.Material.Mud },
	-- Sandstone é o fundo do mar.
	areia = { Enum.Material.Sand, Enum.Material.Sandstone, Enum.Material.Salt, Enum.Material.Snow },
	asfalto = { Enum.Material.Asphalt },
	calcada = {
		Enum.Material.Concrete,
		Enum.Material.Pavement,
		Enum.Material.Brick,
		Enum.Material.Cobblestone,
		Enum.Material.Limestone,
		Enum.Material.Plaster,
		Enum.Material.RoofShingles,
		Enum.Material.ClayRoofTiles,
	},
	madeira = { Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Cardboard },
	metal = {
		Enum.Material.Metal,
		Enum.Material.DiamondPlate,
		Enum.Material.CorrodedMetal,
		Enum.Material.Foil,
	},
	interno = {
		Enum.Material.Marble,
		Enum.Material.Granite,
		Enum.Material.CeramicTiles,
		Enum.Material.Glass,
		Enum.Material.Ice,
		Enum.Material.Glacier,
	},
	-- Pebble é a brita do trilho.
	pedra = {
		Enum.Material.Rock,
		Enum.Material.Slate,
		Enum.Material.Basalt,
		Enum.Material.CrackedLava,
		Enum.Material.Pebble,
	},
	agua = { Enum.Material.Water },
	tapete = { Enum.Material.Carpet, Enum.Material.Fabric, Enum.Material.Leather, Enum.Material.Rubber },
}

-- Os nomes que os geradores usam nas peças lisas.
local NAMES: { [string]: string } = {
	interno = [[Piso Laje Base Degrau Rampa Patamar Quadra Soleira Mezanino Terraco Galeria Podio Plataforma
		Sacada Marquise Varanda Forro Teto Exposicao PalcoDoDj Pista BaseDaPista Ilha Pia Bancada Vaso Geladeira
		Freezer Fogao Lavadora Maquina ATM Esteira Balcao Casca TetoDaSala Escada Assoalho]],
	calcada = [[Meio-fio Embasamento Mureta Muro Solo Cobertura Manta Platibanda Telhado Telha Fundacao Fita Dente
		Guia Calcadinha Borda Cornija Heliponto Contencao Parede FundoDaPiscina FundoDoEspelho Floreira Frontao
		Moldura Pilar Tabuleiro PassagemDeNivel Mansarda Cumeeira CaixaDagua Ameia Paredao Concha Arco Fundo
		Chamine Encontro Sapata Fonte Entablamento Testeira Coroa Tampa Alvo Pedestal Lareira LajeDaCaixa
		Rodape Topo Torre Revestimento Capa Frente Beira Doca Friso Letra]],
	madeira = [[Dormente Tablado Palco Mesa Cadeira Banco BancoDePraca Tabuas Tabua Caixote Prancha Armario Estante
		Prateleira Gavetas Tampo Tronco Toco Batente Folha Banqueta Caixa Piano Armarios Deque Deck Palete Miolo
		Verga Travessa Quadro Carrinho Gondola Pedaco]],
	metal = [[Trilho Viga Corpo Chassi Lataria Capo Cabine Carro Passarela Passadico Tanque Fuselagem Asa Furgao Haste
		Tambor Bau Vagao Defensa Ponte Banzo Tubo Casco Lanca Corrimao CasaDeMaquinas ArCondicionado Ar Coifa Portico
		GuardaCorpo Guarda Bomba Motor Truque Carga RaioX Estabilizador Bobina Barco PlacaSolar Caixilho Braco
		Perna Balanca Arquivo Suporte Lamina Tela]],
	tapete = [[Sofa Cama Colchao Poltrona Assento Encosto Maca Espreguicadeira Saco Borracha Pneu Papelao Ringue
		Berco Dossel Mala Case]],
	grama = [[Canteiro Feno Fardo Gramado]],
}

-- Exceções do material: peças com textura cujo nome diz melhor o que são.
local OVERRIDES: { [string]: string } = {
	Asfalto = "asfalto", -- o asfalto claro da via expressa e dos pátios é de concreto
}

local byMaterial: { [Enum.Material]: string } = {}
for kind, list in MATERIALS do
	for _, material in list do
		byMaterial[material] = kind
	end
end

local byName: { [string]: string } = {}
for kind, names in NAMES do
	for name in string.gmatch(names, "%S+") do
		byName[name] = kind
	end
end

local function written(item: Instance?): string?
	local value = item and item:GetAttribute(Floors.ATTRIBUTE)
	return if type(value) == "string" and value ~= "" then value else nil
end

-- O tipo do piso, ou nil se ninguém disse qual é.
function Floors.find(part: Instance, material: Enum.Material): string?
	local kind = written(part) or written(part:FindFirstAncestorOfClass("Model"))
	if kind then
		return kind
	end
	if material == Enum.Material.Concrete and OVERRIDES[part.Name] then
		return OVERRIDES[part.Name]
	end
	return byMaterial[material] or byName[part.Name]
end

function Floors.kind(part: Instance, material: Enum.Material): string
	return Floors.find(part, material) or Floors.NEUTRAL
end

return Floors
