--!strict
-- Junta triângulos em malhas curvas (EditableMesh), uma por cor. Usado pelos carros.
-- Medidas em metros; a escala para studs entra só no final.

local AssetService = game:GetService("AssetService")

local Malha = {}

export type Tinta = { cor: Color3, material: Enum.Material, transparencia: number?, brilho: number? }
type Peca = { vertices: { Vector3 }, faces: { { number } }, achar: { [string]: number } }
export type Letreiro = { cf: CFrame, tamanho: Vector2, texto: string, cor: Color3 }
export type Obra = { pecas: { [string]: Peca }, letreiros: { Letreiro } }

function Malha.nova(): Obra
	return { pecas = {}, letreiros = {} }
end

local function peca(o: Obra, nome: string): Peca
	local p = o.pecas[nome]
	if p == nil then
		p = { vertices = {}, faces = {}, achar = {} }
		o.pecas[nome] = p
	end
	return p
end

-- Vértices do mesmo grupo no mesmo lugar viram um só: a luz passa lisa por eles.
local function vertice(p: Peca, grupo: string, v: Vector3): number
	local chave =
		string.format("%s|%d|%d|%d", grupo, math.round(v.X * 2000), math.round(v.Y * 2000), math.round(v.Z * 2000))
	local id = p.achar[chave]
	if id == nil then
		table.insert(p.vertices, v)
		id = #p.vertices
		p.achar[chave] = id
	end
	return id
end

-- Um triângulo virado para "fora" (a direção para onde ele deve olhar).
function Malha.triangulo(o: Obra, nome: string, grupo: string, a: Vector3, b: Vector3, c: Vector3, fora: Vector3)
	local n = (b - a):Cross(c - a)
	if n.Magnitude < 1e-7 then
		return
	end
	if n:Dot(fora) < 0 then
		b, c = c, b
	end
	local p = peca(o, nome)
	local i, j, k = vertice(p, grupo, a), vertice(p, grupo, b), vertice(p, grupo, c)
	if i ~= j and j ~= k and i ~= k then
		table.insert(p.faces, { i, j, k })
	end
end

-- Uma grade de pontos. "qual" diz a cor de cada quadro (nil: buraco); "fora", para onde ele olha.
function Malha.grade(
	o: Obra,
	grupo: string,
	g: { { Vector3 } },
	qual: (number, number) -> string?,
	fora: (Vector3, number, number) -> Vector3,
	facetas: boolean? -- cada quadro com a sua luz: chapa dobrada em vez de curva
)
	for i = 1, #g - 1 do
		for j = 1, #g[i] - 1 do
			local nome = qual(i, j)
			if nome then
				local a, b, c, d = g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]
				local f = fora((a + b + c + d) / 4, i, j)
				local grupoAqui = if facetas
					then string.format("%s:%d:%d:%d", grupo, i, j, if a.X < 0 then 0 else 1)
					else grupo
				-- corta pela diagonal mais curta: menos dobras nas curvas
				if (a - c).Magnitude <= (b - d).Magnitude then
					Malha.triangulo(o, nome, grupoAqui, a, b, c, f)
					Malha.triangulo(o, nome, grupoAqui, a, c, d, f)
				else
					Malha.triangulo(o, nome, grupoAqui, a, b, d, f)
					Malha.triangulo(o, nome, grupoAqui, b, c, d, f)
				end
			end
		end
	end
end

function Malha.espelho(g: { { Vector3 } }): { { Vector3 } }
	local novo = {}
	for i, linha in g do
		novo[i] = {}
		for j, v in linha do
			novo[i][j] = Vector3.new(-v.X, v.Y, v.Z)
		end
	end
	return novo
end

local conta = 0
local function grupoNovo(): string
	conta += 1
	return "g" .. conta
end

function Malha.caixa(o: Obra, nome: string, cf: CFrame, t: Vector3)
	local h = t / 2
	for _, n in { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis } do
		local u = if math.abs(n.Y) > 0.5 then Vector3.xAxis else Vector3.yAxis
		local v = n:Cross(u)
		local p = {}
		for _, s in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			table.insert(p, cf * ((n + u * s[1] + v * s[2]) * h))
		end
		local g, f = grupoNovo(), cf:VectorToWorldSpace(n)
		Malha.triangulo(o, nome, g, p[1], p[2], p[3], f)
		Malha.triangulo(o, nome, g, p[1], p[3], p[4], f)
	end
end

function Malha.elipsoide(o: Obra, nome: string, cf: CFrame, r: Vector3, voltas: number, faixas: number)
	local g = {}
	for i = 0, faixas do
		local a = math.pi * i / faixas
		g[i + 1] = {}
		for j = 0, voltas do
			local b = 2 * math.pi * j / voltas
			g[i + 1][j + 1] = cf
				* Vector3.new(r.X * math.sin(a) * math.cos(b), r.Y * math.sin(a) * math.sin(b), r.Z * math.cos(a))
		end
	end
	Malha.grade(o, grupoNovo(), g, function()
		return nome
	end, function(c)
		return c - cf.Position
	end)
end

-- Gira um perfil { {x, raio} } em volta do eixo X do cf. fora = 1 olha para longe do eixo.
function Malha.torno(o: Obra, nome: string, cf: CFrame, perfil: { { number } }, voltas: number, dir: Vector3?)
	local g = {}
	for i, p in perfil do
		g[i] = {}
		for j = 0, voltas do
			local a = 2 * math.pi * j / voltas
			g[i][j + 1] = cf * Vector3.new(p[1], p[2] * math.cos(a), p[2] * math.sin(a))
		end
	end
	Malha.grade(o, grupoNovo(), g, function()
		return nome
	end, function(c)
		if dir then
			return cf:VectorToWorldSpace(dir)
		end
		local q = cf:PointToObjectSpace(c)
		return cf:VectorToWorldSpace(Vector3.new(q.X * 0.4, q.Y, q.Z))
	end)
end

function Malha.triangulos(o: Obra): number
	local n = 0
	for _, p in o.pecas do
		n += #p.faces
	end
	return n
end

-- Monta o modelo no lugar pedido. Só no Studio: as malhas ainda não são arquivos do Roblox.
-- Uma malha de uma cor só, já virada em MeshPart. O centro da peça é o meio dela.
function Malha.parte(
	nome: string,
	vertices: { Vector3 },
	faces: { { number } },
	t: Tinta,
	escala: number,
	cf: CFrame
): MeshPart
	local menor, maior = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, v in vertices do
		menor, maior = menor:Min(v), maior:Max(v)
	end
	local meio = (menor + maior) / 2
	local m = AssetService:CreateEditableMesh()
	local ids = {}
	for i, v in vertices do
		ids[i] = m:AddVertex((v - meio) * escala)
	end
	for _, f in faces do
		m:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]])
	end
	local parte =
		AssetService:CreateMeshPartAsync(Content.fromObject(m), { CollisionFidelity = Enum.CollisionFidelity.Box })
	parte.Name = nome
	parte.Color = t.cor
	parte.Material = t.material
	parte.Transparency = t.transparencia or 0
	parte.Reflectance = t.brilho or 0
	parte.Anchored = true
	parte.CanCollide = false
	parte.CFrame = cf * CFrame.new(meio * escala)
	return parte
end

function Malha.montar(o: Obra, tintas: { [string]: Tinta }, escala: number, cf: CFrame): Model
	local modelo = Instance.new("Model")
	for _, l in o.letreiros do
		local placa = Instance.new("Part")
		placa.Name = "Letreiro"
		placa.Size = Vector3.new(l.tamanho.X * escala, l.tamanho.Y * escala, 0.05)
		placa.CFrame = cf * CFrame.new(l.cf.Position * escala) * l.cf.Rotation
		placa.Transparency = 1
		placa.Anchored, placa.CanCollide, placa.CanQuery = true, false, false
		local tela = Instance.new("SurfaceGui")
		tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		tela.PixelsPerStud = 80
		tela.LightInfluence = 1
		tela.Parent = placa
		local texto = Instance.new("TextLabel")
		texto.Size = UDim2.fromScale(1, 1)
		texto.BackgroundTransparency = 1
		texto.TextScaled = true
		texto.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		texto.Text = l.texto
		texto.TextColor3 = l.cor
		texto.Parent = tela
		placa.Parent = modelo
	end
	for nome, p in o.pecas do
		Malha.parte(nome, p.vertices, p.faces, tintas[nome], escala, cf).Parent = modelo
	end
	return modelo
end

return Malha
