--!strict
-- Elevador (VOX-29): uma cabine igual em cada andar, com porta de duas folhas, botão de
-- chamar, visor e o painel com um botão por andar. Quem abre as portas e leva as pessoas é o
-- módulo Elevator (src/modules/Elevator), pelos nomes do Layout.
--
-- Coordenadas da obra: (0, 0) no meio da cabine, com a porta em -Z. A torre ocupa
-- Elevador.LARGURA x Elevador.FUNDO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Layout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Elevator"):WaitForChild("Layout")) :: any
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local CollectionService = game:GetService("CollectionService")

local World = Style.World
local Mat = Style.Material

local Elevador = {}

Elevador.ETIQUETA = Layout.TAG
Elevador.LARGURA = 7.6
Elevador.FUNDO = 7

local MX, MZ = Elevador.LARGURA / 2, Elevador.FUNDO / 2
local PAREDE = 0.6
local PORTA, ALTURA = 2.4, 8 -- meia largura e altura do vão
local TETO = 9.2 -- forro da cabine

-- y: piso do andar; teto: até onde a torre sobe nesse andar.
export type Andar = { nome: string, sigla: string, y: number, teto: number }

-- As cores por dentro: a cabine de mármore dos prédios e a gaiola de madeira das Minas.
local LUXO = { piso = World.quartzo, chao = Enum.Material.Marble, forro = World.quartzo, metal = World.latao }
local RUSTICO = { piso = World.abeto, chao = Enum.Material.WoodPlanks, forro = World.marrom, metal = World.cinza }

local function andar(o: Kit.Obra, lista: { Andar }, i: number, fora: Color3, rustico: boolean?)
	local tom = if rustico then RUSTICO else LUXO
	local a = lista[i]
	local m = Instance.new("Model")
	m.Name = Layout.FLOOR
	m:SetAttribute(Layout.ORDER, i)
	m:SetAttribute(Layout.LABEL, a.nome)
	m:SetAttribute(Layout.SHORT, a.sigla)
	m.Parent = o.pai
	local q = Kit.nova(m, o.cf * CFrame.new(0, a.y, 0))
	m:SetAttribute(Layout.CENTER, q.cf)
	m:SetAttribute(Layout.SIZE, Vector3.new(MX * 2, TETO, MZ * 2))
	local h = a.teto - a.y

	-- torre
	q:caixa("Parede", -MX, MX, 0, h, MZ - PAREDE, MZ, fora)
	q:caixa("Parede", -MX, -MX + PAREDE, 0, h, -MZ, MZ - PAREDE, fora)
	q:caixa("Parede", MX - PAREDE, MX, 0, h, -MZ, MZ - PAREDE, fora)
	local z0, z1 = -MZ, -MZ + PAREDE
	q:caixa("Parede", -MX + PAREDE, -PORTA, 0, h, z0, z1, fora)
	q:caixa("Parede", PORTA, MX - PAREDE, 0, h, z0, z1, fora)
	q:caixa("Parede", -PORTA, PORTA, ALTURA, h, z0, z1, fora)

	-- cabine: piso de mármore, madeira com frisos, espelho no fundo e corrimão
	local x, z = MX - PAREDE, MZ - PAREDE
	q:enfeite("Piso", -x, x, 0, 0.08, -MZ, z, tom.piso, tom.chao)
	q:caixa("Forro", -x, x, TETO, TETO + 0.4, z1, z, tom.forro)
	q:enfeite("Lambri", -x, -x + 0.1, 0, TETO, z1, z, World.marrom, Enum.Material.Wood)
	q:enfeite("Lambri", x - 0.1, x, 0, TETO, z1, z, World.marrom, Enum.Material.Wood)
	q:enfeite("Lambri", -x, x, 0, 3.2, z - 0.1, z, World.marrom, Enum.Material.Wood)
	if not rustico then
		local espelho = q:enfeite("Espelho", -x + 0.3, x - 0.3, 3.6, TETO - 0.4, z - 0.12, z, World.vidro, Mat.glass)
		espelho.Reflectance = 0.45
	end
	for _, y in { 0.5, 3.3 } do
		q:enfeite("Friso", -x, x, y, y + 0.16, z - 0.2, z, tom.metal)
		q:enfeite("Friso", x - 0.2, x, y, y + 0.16, z1, z, tom.metal)
	end
	q:enfeite("Corrimao", -x + 0.4, x - 0.4, 2.7, 2.95, z - 0.5, z - 0.25, tom.metal)
	q:luminaria(0, TETO, 0, 3.4, 2.4, 9, 0.25)

	-- porta: as folhas guardam onde ficam fechadas; abertas, somem dentro da parede
	for _, s in { -1, 1 } do
		local folha = q:caixa(
			Layout.LEAF,
			math.min(0, s * PORTA),
			math.max(0, s * PORTA),
			0.05,
			ALTURA,
			-MZ + 0.18,
			-MZ + 0.42,
			World.pedra
		)
		folha.Material = Enum.Material.Metal
		folha:SetAttribute(Layout.CLOSED, folha.CFrame)
		folha:SetAttribute(Layout.WIDTH, PORTA)
		folha:SetAttribute(Layout.SIDE, s)
	end
	q:enfeite("Batente", -PORTA - 0.4, -PORTA, 0, ALTURA + 0.4, -MZ - 0.12, -MZ, tom.metal)
	q:enfeite("Batente", PORTA, PORTA + 0.4, 0, ALTURA + 0.4, -MZ - 0.12, -MZ, tom.metal)
	q:enfeite("Batente", -PORTA, PORTA, ALTURA, ALTURA + 0.4, -MZ - 0.12, -MZ, tom.metal)

	-- botão de chamar e visores (fora e dentro)
	q:enfeite("Placa", 2.95, 3.65, 3, 4.6, -MZ - 0.1, -MZ, tom.metal)
	local chamar = q:enfeite(Layout.CALL, 3.08, 3.52, 3.55, 4, -MZ - 0.2, -MZ - 0.1, World.quartzo)
	chamar.CanQuery = true
	for _, v in { { -MZ - 0.14, -MZ, Enum.NormalId.Front }, { z1, z1 + 0.14, Enum.NormalId.Back } } :: { any } do
		local visor = q:enfeite(Layout.DISPLAY, -1.5, 1.5, ALTURA + 0.5, TETO + 0.5, v[1], v[2], World.preto)
		if v[3] == Enum.NormalId.Back then
			visor.Size = Vector3.new(3, 0.7, 0.14)
			visor.CFrame = q.cf * CFrame.new(0, ALTURA + 0.6, (v[1] + v[2]) / 2)
		end
		Pecas.escrever(visor, a.sigla, World.amarelo, { v[3] })
	end

	-- painel dos andares, na parede à direita de quem entra
	local painel = q:em(CFrame.new(-x + 0.1, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0))
	local n = #lista
	painel:enfeite("Placa", -2.1, 2.1, 1.9, 2.3 + n * 0.74, -0.08, 0, tom.metal)
	for k, outro in lista do
		local y = 2.1 + (k - 1) * 0.74
		local botao = painel:enfeite(Layout.BUTTON, -1.95, 1.95, y, y + 0.62, -0.2, -0.08, World.cinza)
		botao.CanQuery = true
		botao:SetAttribute(Layout.TARGET, k)
		Pecas.escrever(botao, `{outro.sigla}  {outro.nome}`, World.branco, { Enum.NormalId.Front })
	end
end

function Elevador.construir(o: Kit.Obra, nome: string, lista: { Andar }, fora: Color3, rustico: boolean?)
	local m = Instance.new("Model")
	m.Name = "Elevador"
	m:SetAttribute(Layout.LABEL, nome)
	local q = Kit.nova(m, o.cf)
	for i, a in lista do
		-- a seta do visor sai da ordem: o primeiro da lista é o andar mais baixo
		assert(i == 1 or a.y > lista[i - 1].y, `elevador {nome}: andares fora de ordem`)
		andar(q, lista, i, fora, rustico)
	end
	CollectionService:AddTag(m, Layout.TAG)
	m.Parent = o.pai
end

return Elevador
