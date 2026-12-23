--!strict
-- As 7 Mansões (VOX-30), na Rua das Mansões. Quatro casas diferentes (Mirante, Celeiro,
-- Cubos e Telhado), com cores, lado e jardim próprios: três de teto reto e quatro de telha
-- cinza-escura. Vazias por dentro, só com a cozinha e os banheiros prontos.
--
-- Cada uma: ponto `casa` na porta (o id dele, mansao-1-casa-1, é o da propriedade), 3 pontos
-- `garagem` e 1 `cozinha`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Celeiro = require(script.Parent.MansaoCeleiro)
local Cubos = require(script.Parent.MansaoCubos)
local Kit = require(script.Parent.Kit)
local Mirante = require(script.Parent.MansaoMirante)
local Patio = require(script.Parent.MansaoPatio)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Telhado = require(script.Parent.MansaoTelhado)

local World = Style.World

local Mansoes = {}

local CLARA = World.quartzo:Lerp(World.branco, 0.25)
local CARVALHO = World.carvalho:Lerp(World.abeto, 0.35)
local ESCURA = World.abeto:Lerp(World.marrom, 0.5)
local GRAFITE = World.cinza:Lerp(World.pedra, 0.2)

export type Mansao = {
	casa: any, -- a planta (Cubos, Telhado, Mirante, Celeiro)
	espelha: boolean, -- garagem do lado de +x
	piso: number, -- altura do piso da casa no mundo
	cores: Q.Cores,
	-- altura da calçada em cada x da planta (já espelhado), com 0 = piso da casa
	rua: (number) -> number,
	beira: { number }, -- a calçada acaba em z = b[1] + b[2] * x²
	limpar: number?, -- até que z tirar o morro de cima da rua (padrão -56)
	esquerda: string,
	direita: string,
	fundos: string,
	faixa: { number }?, -- de onde até onde o terreno é redesenhado, contado do piso
}

local function plana(altura: number): (number) -> number
	return function(_x: number): number
		return altura
	end
end

-- Rua plana até x = `de` e subindo daí para +x.
local function sobe(altura: number, de: number, inclina: number): (number) -> number
	return function(x: number): number
		return altura + math.max(0, x - de) * inclina
	end
end

local function reta(meio: number, inclina: number): (number) -> number
	return function(x: number): number
		return meio + x * inclina
	end
end

Mansoes.LISTA = {
	-- alto do morro: a rua passa de 8 a 18 studs abaixo da casa
	["mansao-1"] = {
		casa = Mirante,
		espelha = false,
		piso = 92.6,
		cores = { parede = CLARA, base = Q.PEDRA, madeira = CARVALHO },
		rua = reta(-13.15, -0.1155),
		beira = { -44.1, -0.001 },
		limpar = -88,
		esquerda = "cerca",
		direita = "guarda",
		fundos = "cerca",
	},
	-- ponta do penhasco, abaixo da rua, com a vista nos fundos
	["mansao-2"] = {
		casa = Celeiro,
		espelha = false,
		piso = 57.6,
		cores = { parede = CLARA, base = GRAFITE, madeira = CARVALHO },
		rua = reta(3.8, 0.1286),
		beira = { -46, 0.0024 },
		esquerda = "guarda",
		direita = "cerca",
		fundos = "guarda",
		faixa = { -52, 16 },
	},
	["mansao-3"] = {
		casa = Cubos,
		espelha = true,
		piso = 52.8,
		cores = { parede = CLARA, base = GRAFITE, madeira = CARVALHO },
		rua = sobe(0.4, 7, 0.095),
		beira = { -44.2, -0.0028 },
		esquerda = "cerca",
		direita = "cerca",
		fundos = "cerca",
	},
	-- ponta do penhasco, acima da rua
	["mansao-4"] = {
		casa = Telhado,
		espelha = false,
		piso = 50,
		cores = { parede = CLARA, base = Q.PEDRA, madeira = ESCURA },
		rua = reta(-2.2, -0.098),
		beira = { -44.2, -0.0037 },
		esquerda = "cerca",
		direita = "guarda",
		fundos = "guarda",
		faixa = { -44, 16 },
	},
	-- encostada na rocha
	["mansao-5"] = {
		casa = Cubos,
		espelha = false,
		piso = 13,
		cores = {
			parede = World.arenito:Lerp(World.quartzo, 0.45),
			base = Q.PEDRA:Lerp(World.cinza, 0.4),
			madeira = ESCURA,
		},
		rua = sobe(0.2, -10, 0.128),
		beira = { -44, 0.0014 },
		esquerda = "cerca",
		direita = "cerca",
		fundos = "cerca",
		faixa = { -12, 48 },
	},
	["mansao-6"] = {
		casa = Celeiro,
		espelha = true,
		piso = 13,
		cores = { parede = GRAFITE:Lerp(World.pedra, 0.25), base = Q.PEDRA, madeira = CARVALHO },
		rua = sobe(0.2, -13, 0.12),
		beira = { -44.2, -0.0012 },
		esquerda = "cerca",
		direita = "cerca",
		fundos = "cerca",
	},
	["mansao-7"] = {
		casa = Telhado,
		espelha = true,
		piso = 13,
		cores = {
			parede = World.tijolo:Lerp(World.marrom, 0.35):Lerp(World.cinza, 0.25),
			base = World.quartzo:Lerp(World.cinzaClaro, 0.3),
			madeira = ESCURA,
		},
		rua = plana(0.2),
		beira = { -44, 0.0019 },
		esquerda = "cerca",
		direita = "cerca",
		fundos = "cerca",
	},
} :: { [string]: Mansao }

local ESPELHO = Vector3.new(-1, 1, 1)

-- O CFrame visto no espelho x -> -x da obra. As peças são simétricas no próprio X, então
-- basta espelhar a posição e os eixos.
local function espelhado(cf: CFrame, obra: CFrame): CFrame
	local r = obra:ToObjectSpace(cf)
	return obra
		* CFrame.fromMatrix(r.Position * ESPELHO, -(r.XVector * ESPELHO), r.YVector * ESPELHO, r.ZVector * ESPELHO)
end

function Mansoes.espelhar(modelo: Instance, obra: CFrame)
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = espelhado(p.CFrame, obra)
		elseif p:IsA("Model") and p:GetAttribute("Dobradica") then
			-- a folha da porta: a dobradiça passa para o outro lado
			p:SetAttribute("Dobradica", espelhado(p:GetAttribute("Dobradica") :: CFrame, obra))
			p:SetAttribute("Lado", -(p:GetAttribute("Lado") :: number))
		end
	end
end

local function caixaEspelhada(a: { number }, espelha: boolean): { number }
	if not espelha then
		return a
	end
	local b = table.clone(a)
	b[1], b[2] = -a[2], -a[1]
	return b
end

local function lotePara(id: string): Patio.Lote
	local m = Mansoes.LISTA[id]
	return {
		numero = tonumber(string.match(id, "%d+$")) or 1,
		cores = m.cores,
		rua = m.rua,
		beira = function(x: number): number
			return m.beira[1] + m.beira[2] * x * x
		end,
		esquerda = m.esquerda,
		direita = m.direita,
		fundos = m.fundos,
	}
end

function Mansoes.construir(id: string, modelo: Model, cf: CFrame)
	local m = Mansoes.LISTA[id]
	local o = Kit.nova(modelo, cf)
	m.casa.construir(o, m.cores)
	Patio.construir(o, m.casa.PLANTA, lotePara(id))
	for _, p in modelo:GetDescendants() do
		if p:GetAttribute("tipo") == "casa" then
			p:SetAttribute("classe", "luxo")
			p:SetAttribute("vagas", 3)
		end
	end
	if m.espelha then
		Mansoes.espelhar(modelo, cf)
	end
end

-- As plantas para Predios.PLANTAS.
function Mansoes.plantas(): { [string]: any }
	local plantas = {}
	for id, m in Mansoes.LISTA do
		local planta: Patio.Planta = m.casa.PLANTA
		local chao = Patio.terreno(planta, lotePara(id))
		local subsolo = { caixaEspelhada(Patio.buraco(planta.piscina), m.espelha) }
		for _, b in m.casa.SUBSOLO or {} do
			table.insert(subsolo, caixaEspelhada(b, m.espelha))
		end
		local limpar = {}
		for _, b in Patio.limpar(lotePara(id), m.limpar or -56) do
			table.insert(limpar, caixaEspelhada(b, m.espelha))
		end
		plantas[id] = {
			construir = function(modelo: Model, cf: CFrame)
				Mansoes.construir(id, modelo, cf)
			end,
			semChao = true,
			natural = true,
			altura = m.piso,
			faixa = m.faixa,
			limpar = limpar,
			subsolo = subsolo,
			agua = { caixaEspelhada(Patio.agua(planta.piscina), m.espelha) },
			alem = { { -Patio.X, Patio.X, -52, Patio.Z } },
			terreno = function(x: number, z: number): (number?, Enum.Material)
				return chao(if m.espelha then -x else x, z)
			end,
		}
	end
	return plantas
end

-- Uma pessoa precisa caber nestes lugares (para os testes), já espelhados.
function Mansoes.livres(id: string): { [string]: Vector3 }
	local m = Mansoes.LISTA[id]
	local lugares = {}
	for nome, onde in m.casa.LIVRES do
		lugares[nome] = if m.espelha then onde * ESPELHO else onde
	end
	return lugares
end

return Mansoes
