--!strict
-- Kit de peças dos prédios (VOX-29): caixas, vigas, letreiros, toldos, janelas, portas e
-- luzes, sempre em coordenadas da obra. Tudo o que é construído usa este kit, para a cidade
-- combinar: low poly, cores lisas do Style.World.
--
-- Coordenadas: x = largura (direita de quem olha da obra para a rua), y = altura a partir do
-- piso da calçada, z = fundo, com a frente (a rua) em -Z.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Kit = {}
Kit.__index = Kit

Kit.TAG_LUZ = "LuzNoturna"
Kit.TAG_PORTA = "Porta"
Kit.TAG_PONTO = "PontoDoPredio"

export type Obra = typeof(setmetatable({} :: { pai: Instance, cf: CFrame }, Kit))

function Kit.nova(pai: Instance, cf: CFrame): Obra
	return setmetatable({ pai = pai, cf = cf }, Kit)
end

-- A mesma obra, com outra origem (ex.: a parede dos fundos, girada).
function Kit.em(self: Obra, rel: CFrame): Obra
	return Kit.nova(self.pai, self.cf * rel)
end

-- As próximas peças vão para um Model com este nome.
function Kit.grupo(self: Obra, nome: string): Obra
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = self.pai
	return Kit.nova(m, self.cf)
end

-- Caixa pelos intervalos em cada eixo. Sem `colide`, colide.
function Kit.caixa(
	self: Obra,
	nome: string,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	cor: Color3,
	material: Enum.Material?,
	colide: boolean?
): Part
	return Pecas.nova(
		self.pai,
		nome,
		Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)),
		self.cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		cor,
		material or Mat.built,
		colide ~= false
	)
end

-- Enfeite: caixa sem colisão nem sombra.
function Kit.enfeite(
	self: Obra,
	nome: string,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	cor: Color3,
	material: Enum.Material?
): Part
	return Kit.caixa(self, nome, x0, x1, y0, y1, z0, z1, cor, material, false)
end

-- Vidro transparente (dá para ver o interior).
function Kit.vidro(self: Obra, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number): Part
	local p = Kit.caixa(self, "Vidro", x0, x1, y0, y1, z0, z1, World.vidro, Mat.glass)
	p.Transparency = 0.6
	p.CastShadow = false
	return p
end

-- Coluna redonda em pé.
function Kit.coluna(
	self: Obra,
	nome: string,
	x: number,
	z: number,
	y0: number,
	y1: number,
	diametro: number,
	cor: Color3,
	colide: boolean?
): Part
	return Pecas.cilindro(
		self.pai,
		nome,
		diametro,
		y1 - y0,
		self.cf * CFrame.new(x, (y0 + y1) / 2, z) * CFrame.Angles(0, 0, math.pi / 2),
		cor,
		Mat.built,
		colide ~= false
	)
end

-- Disco de frente para a rua (porta do cofre, relógio, ventilador).
function Kit.disco(
	self: Obra,
	nome: string,
	x: number,
	y: number,
	z: number,
	diametro: number,
	espessura: number,
	cor: Color3,
	colide: boolean?
): Part
	return Pecas.cilindro(
		self.pai,
		nome,
		diametro,
		espessura,
		self.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0),
		cor,
		Mat.built,
		colide == true
	)
end

-- Barra reta entre dois pontos da obra (corrimão, escada, mão-francesa).
function Kit.barra(self: Obra, nome: string, a: Vector3, b: Vector3, largura: number, altura: number, cor: Color3)
	Pecas.viga(
		self.pai,
		nome,
		self.cf:PointToWorldSpace(a),
		self.cf:PointToWorldSpace(b),
		largura,
		altura,
		cor,
		Mat.built,
		false
	)
end

-- Frontão: triângulo de frente para a rua, de x0 a x1, com a ponta em y1.
function Kit.frontao(self: Obra, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, cor: Color3)
	local meio, meia = (x0 + x1) / 2, (x1 - x0) / 2
	local tam = Vector3.new(z1 - z0, y1 - y0, meia)
	local y, z = (y0 + y1) / 2, (z0 + z1) / 2
	for _, lado in { 1, -1 } do
		-- a cunha sobe para o +Z dela, que aponta para o meio do frontão
		local cf = CFrame.fromMatrix(
			Vector3.new(meio - lado * meia / 2, y, z),
			Vector3.new(0, 0, -lado),
			Vector3.yAxis,
			Vector3.new(lado, 0, 0)
		)
		Pecas.cunha(self.pai, "Frontao", tam, self.cf * cf, cor, Mat.built, true)
	end
end

-- Toldo inclinado sobre a calçada: encosta na parede em z = 0 e desce até z = -avanco.
function Kit.toldo(self: Obra, x0: number, x1: number, y: number, avanco: number, cor: Color3, faixa: Color3)
	local cf =
		CFrame.lookAt(Vector3.new((x0 + x1) / 2, y - 0.9, -avanco / 2), Vector3.new((x0 + x1) / 2, y - 1.8, -avanco))
	local comprimento = math.sqrt(avanco ^ 2 + 1.8 ^ 2)
	Pecas.nova(self.pai, "Toldo", Vector3.new(x1 - x0, 0.25, comprimento), self.cf * cf, cor, Mat.built, false)
	-- listras
	local n = math.max(2, math.floor((x1 - x0) / 4))
	local passo = (x1 - x0) / n
	for i = 1, n, 2 do
		local x = x0 + (i - 0.5) * passo
		Pecas.nova(
			self.pai,
			"Listra",
			Vector3.new(passo, 0.3, comprimento + 0.04),
			self.cf * (cf + Vector3.new(x - (x0 + x1) / 2, 0.02, 0)),
			faixa,
			Mat.built,
			false
		)
	end
	-- aba da frente
	Kit.enfeite(self, "Aba", x0, x1, y - 2.8, y - 1.7, -avanco - 0.1, -avanco + 0.1, cor)
end

-- Placa com texto virado para a rua.
function Kit.letreiro(
	self: Obra,
	texto: string,
	x: number,
	y: number,
	z: number,
	largura: number,
	altura: number,
	fundo: Color3,
	letra: Color3
): Part
	local p = Kit.enfeite(
		self,
		"Letreiro",
		x - largura / 2,
		x + largura / 2,
		y - altura / 2,
		y + altura / 2,
		z - 0.4,
		z,
		fundo
	)
	Pecas.escrever(p, texto, letra, { Enum.NormalId.Front })
	return p
end

-- Folha de porta com dobradiça em (x, z), aberta `graus` para dentro. `lado` 1: a folha vai
-- da dobradiça para +x; -1: para -x. Os atributos guardam a dobradiça para o módulo de portas.
function Kit.porta(
	self: Obra,
	x: number,
	z: number,
	y0: number,
	largura: number,
	altura: number,
	lado: number,
	graus: number,
	cor: Color3,
	vidro: boolean?
): Model
	local m = Instance.new("Model")
	m.Name = "Porta"
	local fechada = self.cf * CFrame.new(x, y0, z)
	local folha = Kit.nova(m, fechada * CFrame.Angles(0, -lado * math.rad(graus), 0))
	local function x2(a: number, b: number): (number, number)
		return math.min(a * lado, b * lado), math.max(a * lado, b * lado)
	end
	local a, b = x2(0, largura)
	if vidro then
		folha:vidro(a, b, 0.8, altura - 0.6, -0.1, 0.1)
		folha:caixa("Quadro", a, b, 0, 0.8, -0.2, 0.2, cor)
		folha:caixa("Quadro", a, b, altura - 0.6, altura, -0.2, 0.2, cor)
		local c, d = x2(0, 0.5)
		folha:caixa("Quadro", c, d, 0.8, altura - 0.6, -0.2, 0.2, cor)
		c, d = x2(largura - 0.5, largura)
		folha:caixa("Quadro", c, d, 0.8, altura - 0.6, -0.2, 0.2, cor)
	else
		folha:caixa("Folha", a, b, 0, altura, -0.2, 0.2, cor)
	end
	local c, d = x2(largura - 1, largura - 0.7)
	folha:enfeite("Macaneta", c, d, altura * 0.38, altura * 0.62, -0.5, 0.5, World.latao)
	m:SetAttribute("Dobradica", fechada)
	m:SetAttribute("Lado", lado)
	m:SetAttribute("Aberta", graus)
	CollectionService:AddTag(m, Kit.TAG_PORTA)
	m.Parent = self.pai
	return m
end

-- Luminária de teto: sempre acesa (interior).
function Kit.luminaria(
	self: Obra,
	x: number,
	y: number,
	z: number,
	lx: number,
	lz: number,
	alcance: number,
	brilho: number?
)
	local p = Kit.enfeite(
		self,
		"Luminaria",
		x - lx / 2,
		x + lx / 2,
		y - 0.3,
		y,
		z - lz / 2,
		z + lz / 2,
		World.betula,
		Mat.light
	)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho or 0.4
	luz.Color = Color3.fromRGB(255, 236, 208)
	luz.Parent = p
end

-- Ponto de função do prédio (balcão, cofre, cama...): peça invisível que o módulo da
-- mecânica vai usar. A frente (LookVector) é para onde o jogador olha.
function Kit.ponto(self: Obra, tipo: string, x: number, y: number, z: number, graus: number?)
	local p = Kit.caixa(self, tipo, -1, 1, -1, 1, -1, 1, World.branco, nil, false)
	p.CFrame = self.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0)
	p.Transparency = 1
	p:SetAttribute("tipo", tipo)
	CollectionService:AddTag(p, Kit.TAG_PONTO)
end

return Kit
