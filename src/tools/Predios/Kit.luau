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

-- O que o módulo de portas precisa saber das portas de uma obra:
--   Acesso: a regra de quem abre ("policia", "funcionarios"...); sem ela, a porta é pública;
--   Grupo e Numero: portões que abrem um de cada vez, pela sala de controle.
export type Portas = { Acesso: string?, Grupo: string?, Numero: number? }

export type Obra = typeof(setmetatable({} :: { pai: Instance, cf: CFrame, portas: Portas? }, Kit))

function Kit.nova(pai: Instance, cf: CFrame, portas: Portas?): Obra
	return setmetatable({ pai = pai, cf = cf, portas = portas }, Kit)
end

-- A mesma obra, em que toda porta nova nasce com esta regra ({} volta a ser pública).
function Kit.comPortas(self: Obra, portas: Portas): Obra
	return Kit.nova(self.pai, self.cf, portas)
end

-- A mesma obra, com outra origem (ex.: a parede dos fundos, girada).
function Kit.em(self: Obra, rel: CFrame): Obra
	return Kit.nova(self.pai, self.cf * rel, self.portas)
end

-- As próximas peças vão para um Model com este nome.
function Kit.grupo(self: Obra, nome: string): Obra
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = self.pai
	return Kit.nova(m, self.cf, self.portas)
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

-- Um vão num retângulo: intervalo no primeiro eixo (a) e no segundo (b).
export type Vao = { number } -- { a0, a1, b0, b1 }

-- Retângulo (a0..a1, b0..b1) menos os vãos, cortado em retângulos cheios (o menor número de
-- faixas em pé). Serve para paredes com portas e janelas e para lajes com furos.
function Kit.recortar(a0: number, a1: number, b0: number, b1: number, vaos: { Vao }): { Vao }
	local cortes = { a0, a1 }
	for _, v in vaos do
		for _, a in { v[1], v[2] } do
			if a > a0 and a < a1 then
				table.insert(cortes, a)
			end
		end
	end
	table.sort(cortes)
	local saida: { Vao } = {}
	local abertos: { Vao } = {} -- faixas da coluna anterior, que podem continuar
	for i = 1, #cortes - 1 do
		local x0, x1 = cortes[i], cortes[i + 1]
		if x1 - x0 < 0.001 then
			continue
		end
		local meio = (x0 + x1) / 2
		local furos = {}
		for _, v in vaos do
			-- vão fora desta altura não conta
			if meio > v[1] and meio < v[2] and v[3] < b1 and v[4] > b0 then
				table.insert(furos, { math.max(v[3], b0), math.min(v[4], b1) })
			end
		end
		table.sort(furos, function(p, q)
			return p[1] < q[1]
		end)
		local faixas = {}
		local y = b0
		for _, f in furos do
			if f[1] > y + 0.001 then
				table.insert(faixas, { y, f[1] })
			end
			y = math.max(y, f[2])
		end
		if y < b1 - 0.001 then
			table.insert(faixas, { y, b1 })
		end
		local agora: { Vao } = {}
		for _, f in faixas do
			local igual: Vao? = nil
			for _, v in abertos do
				if math.abs(v[3] - f[1]) < 0.001 and math.abs(v[4] - f[2]) < 0.001 then
					igual = v
				end
			end
			if igual then
				igual[2] = x1
				table.insert(agora, igual)
			else
				local v = { x0, x1, f[1], f[2] }
				table.insert(saida, v)
				table.insert(agora, v)
			end
		end
		abertos = agora
	end
	return saida
end

-- Parede reta com vãos. eixo "x": corre em x, com o meio em z = pos; eixo "z": corre em z,
-- com o meio em x = pos. `outra`: cor do lado de +pos (parede de duas cores).
function Kit.parede(
	self: Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	espessura: number,
	cor: Color3,
	vaos: { Vao }?,
	outra: Color3?
)
	local camadas = { { pos - espessura / 2, pos + espessura / 2, cor } } :: { any }
	if outra then
		camadas = { { pos - espessura / 2, pos, cor }, { pos, pos + espessura / 2, outra } }
	end
	for _, r in Kit.recortar(a0, a1, y0, y1, vaos or {}) do
		for _, c in camadas do
			if eixo == "x" then
				Kit.caixa(self, "Parede", r[1], r[2], r[3], r[4], c[1], c[2], c[3])
			else
				Kit.caixa(self, "Parede", c[1], c[2], r[3], r[4], r[1], r[2], c[3])
			end
		end
	end
end

-- Laje com furos ({ x0, x1, z0, z1 }).
function Kit.laje(
	self: Obra,
	nome: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y0: number,
	y1: number,
	cor: Color3,
	furos: { Vao }?,
	material: Enum.Material?
)
	for _, r in Kit.recortar(x0, x1, z0, z1, furos or {}) do
		Kit.caixa(self, nome, r[1], r[2], y0, y1, r[3], r[4], cor, material)
	end
end

-- A obra vista de frente para um trecho de parede: x corre pela parede, +z é o lado de +pos.
function Kit.naParede(self: Obra, eixo: string, pos: number, a: number): Obra
	if eixo == "x" then
		return Kit.em(self, CFrame.new(a, 0, pos))
	end
	-- x da obra nova = -z; z da obra nova = +x
	return Kit.em(self, CFrame.new(pos, 0, a) * CFrame.Angles(0, math.pi / 2, 0))
end

-- Janela num vão da parede: vidro, moldura nas duas faces e caixilhos.
function Kit.janela(self: Obra, eixo: string, pos: number, vao: Vao, cor: Color3, moldura: Color3?)
	local w, y0, y1 = vao[2] - vao[1], vao[3], vao[4]
	local f = Kit.naParede(self, eixo, pos, (vao[1] + vao[2]) / 2)
	local m = w / 2
	f:vidro(-m, m, y0, y1, -0.1, 0.1)
	f:enfeite("Caixilho", -0.12, 0.12, y0, y1, -0.22, 0.22, cor)
	f:enfeite("Caixilho", -m, m, y0 + (y1 - y0) * 0.68, y0 + (y1 - y0) * 0.68 + 0.24, -0.22, 0.22, cor)
	if moldura then
		f:enfeite("Peitoril", -m - 0.5, m + 0.5, y0 - 0.5, y0, -0.95, 0.95, moldura)
		f:enfeite("Verga", -m - 0.5, m + 0.5, y1, y1 + 0.7, -0.75, 0.75, moldura)
		f:enfeite("Moldura", -m - 0.5, -m, y0, y1, -0.7, 0.7, moldura)
		f:enfeite("Moldura", m, m + 0.5, y0, y1, -0.7, 0.7, moldura)
	end
end

-- Porta num vão da parede, com batente. Abre para o lado de +pos (ou -pos, com `inverte`).
-- Vão de 6 studs ou mais: duas folhas.
function Kit.portaNoVao(
	self: Obra,
	eixo: string,
	pos: number,
	vao: Vao,
	cor: Color3,
	batente: Color3,
	vidro: boolean?,
	inverte: boolean?
)
	local f = Kit.naParede(self, eixo, pos, (vao[1] + vao[2]) / 2)
	if inverte then
		f = f:em(CFrame.Angles(0, math.pi, 0))
	end
	local m, y0, y1 = (vao[2] - vao[1]) / 2, vao[3], vao[4]
	f:enfeite("Batente", -m - 0.5, -m + 0.1, y0, y1 + 0.5, -0.65, 0.65, batente)
	f:enfeite("Batente", m - 0.1, m + 0.5, y0, y1 + 0.5, -0.65, 0.65, batente)
	f:enfeite("Batente", -m + 0.1, m - 0.1, y1 - 0.1, y1 + 0.5, -0.65, 0.65, batente)
	local altura = y1 - y0 - 0.15
	if m * 2 >= 6 then
		f:porta(-m + 0.1, 0.3, y0 + 0.05, m - 0.15, altura, 1, 88, cor, vidro)
		f:porta(m - 0.1, 0.3, y0 + 0.05, m - 0.15, altura, -1, 88, cor, vidro)
	else
		f:porta(-m + 0.1, 0.3, y0 + 0.05, m * 2 - 0.2, altura, 1, 88, cor, vidro)
	end
end

-- Lance de escada reto, de (z0, y0) a (z1, y1): degraus cheios até a `base` e uma rampa
-- invisível por cima, para o personagem subir liso.
function Kit.lance(
	self: Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y0: number,
	y1: number,
	base: number?,
	cor: Color3,
	passadeira: Color3?
)
	local n = math.ceil(math.abs(y1 - y0) / 1)
	local dz, dy = (z1 - z0) / n, (y1 - y0) / n
	local meio = (x0 + x1) / 2
	for i = 1, n do
		local a, b = z0 + (i - 1) * dz, z0 + i * dz
		local topo = y0 + i * dy
		local fundo = base or topo - math.abs(dy) - 1
		if topo - fundo < 0.05 then
			continue -- último degrau de quem desce: já é o piso
		end
		Kit.caixa(self, "Degrau", x0, x1, fundo, topo, math.min(a, b), math.max(a, b), cor)
		if passadeira then
			Kit.enfeite(
				self,
				"Passadeira",
				meio - (x1 - x0) * 0.3,
				meio + (x1 - x0) * 0.3,
				topo,
				topo + 0.06,
				math.min(a, b),
				math.max(a, b),
				passadeira
			)
		end
	end
	-- a rampa passa pelas quinas dos degraus: subindo, começa um degrau antes
	local antes = if y1 > y0 then dz else 0
	local de = Vector3.new(meio, y0, z0 - antes)
	local ate = Vector3.new(meio, y1, z1 - antes)
	local cf = CFrame.lookAt((de + ate) / 2, ate) * CFrame.new(0, -0.2, 0)
	local rampa = Pecas.nova(
		self.pai,
		"Rampa",
		Vector3.new(x1 - x0, 0.4, (ate - de).Magnitude),
		self.cf * cf,
		cor,
		Mat.built,
		true
	)
	rampa.Transparency = 1
	rampa.CastShadow = false
end

-- Guarda-corpo de vidro com corrimão, de a até b (no chão, mesma altura).
function Kit.guarda(self: Obra, eixo: string, pos: number, a0: number, a1: number, y: number, cor: Color3)
	local f = Kit.naParede(self, eixo, pos, (a0 + a1) / 2)
	local m = (a1 - a0) / 2
	f:vidro(-m, m, y + 0.2, y + 3.2, -0.08, 0.08)
	f:enfeite("Corrimao", -m, m, y + 3.2, y + 3.6, -0.25, 0.25, cor)
	f:enfeite("Corrimao", -m, m, y, y + 0.25, -0.2, 0.2, cor)
	local n = math.max(1, math.floor((a1 - a0) / 7))
	for i = 0, n do
		local x = -m + (a1 - a0) * i / n
		f:enfeite("Balaustre", x - 0.15, x + 0.15, y, y + 3.3, -0.15, 0.15, cor)
	end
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

-- Letreiro de fachada, com letras altas: o texto do Roblox para em 100 pixels de altura, então
-- a placa usa menos pixels por stud.
function Kit.letreiroGrande(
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
	local p = Kit.letreiro(self, texto, x, y, z, largura, altura, fundo, letra)
	for _, gui in p:GetChildren() do
		if gui:IsA("SurfaceGui") then
			gui.PixelsPerStud = math.min(40, 100 / altura)
		end
	end
	return p
end

-- Registra uma folha que se mexe, montada FECHADA. `fechada` é a dobradiça dela; para abrir,
-- o módulo de portas gira `graus` em volta de Y (ou de Z, `eixo` "z", na cancela).
function Kit.marcarPorta(
	self: Obra,
	m: Model,
	fechada: CFrame,
	lado: number,
	graus: number,
	tipo: string?,
	eixo: string?
)
	-- o pivô é a dobradiça: se alguém mover o prédio à mão no Studio, ele vai junto
	m.WorldPivot = fechada
	m:SetAttribute("Dobradica", fechada)
	m:SetAttribute("Fechada", true)
	m:SetAttribute("Lado", lado)
	m:SetAttribute("Aberta", graus)
	m:SetAttribute("Tipo", tipo)
	m:SetAttribute("Eixo", eixo)
	for nome, valor in (self.portas or {}) :: { [string]: any } do
		m:SetAttribute(nome, valor)
	end
	CollectionService:AddTag(m, Kit.TAG_PORTA)
end

-- A peça é de uma folha de porta? Nos testes de caminho, porta conta como passagem.
function Kit.ehDePorta(peca: Instance): boolean
	local m = peca:FindFirstAncestorOfClass("Model")
	return m ~= nil and CollectionService:HasTag(m, Kit.TAG_PORTA)
end

-- Folha de porta com dobradiça em (x, z), montada fechada; abre `graus` para dentro. `lado` 1: a folha vai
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
	local folha = Kit.nova(m, fechada)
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
	Kit.marcarPorta(self, m, fechada, lado, graus)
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
	brilho: number?,
	fria: boolean? -- luz branca, para as cores não puxarem para o amarelo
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
		if fria then World.branco else World.betula,
		Mat.light
	)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho or 0.4
	luz.Color = if fria then Color3.fromRGB(240, 246, 255) else Color3.fromRGB(255, 236, 208)
	luz.Parent = p
end

-- Ponto de função do prédio (balcão, cofre, cama...): peça invisível que o módulo da
-- mecânica vai usar. A frente (LookVector) é para onde o jogador olha.
function Kit.ponto(self: Obra, tipo: string, x: number, y: number, z: number, graus: number?): Part
	local p = Kit.caixa(self, tipo, -1, 1, -1, 1, -1, 1, World.branco, nil, false)
	p.CFrame = self.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0)
	p.Transparency = 1
	p:SetAttribute("tipo", tipo)
	CollectionService:AddTag(p, Kit.TAG_PONTO)
	return p
end

return Kit
