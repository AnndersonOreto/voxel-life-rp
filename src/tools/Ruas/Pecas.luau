--!strict
-- Peças básicas dos geradores de ruas (VOX-25): blocos, tiras ao longo de um perfil,
-- triângulos, cunhas, cilindros e placas com texto. Tudo ancorado e liso.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Geometria = require(script.Parent.Geometria)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local Pecas = {}

local function acabamento(p: BasePart, cor: Color3, material: Enum.Material, colide: boolean)
	p.Anchored = true
	p.Color = cor
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if not colide then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
end

-- Bloco com o centro em cf.
function Pecas.nova(
	pai: Instance,
	nome: string,
	tamanho: Vector3,
	cf: CFrame,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.CFrame = cf
	acabamento(p, cor, material, colide)
	p.Parent = pai
	return p
end

-- Cunha (WedgePart) com o centro em cf: alta atrás (+Z), descendo até a frente (-Z).
function Pecas.cunha(
	pai: Instance,
	nome: string,
	tamanho: Vector3,
	cf: CFrame,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = nome
	w.Size = tamanho
	w.CFrame = cf
	acabamento(w, cor, material, colide)
	w.Parent = pai
	return w
end

-- Cilindro deitado no eixo X de cf (diâmetro e comprimento).
function Pecas.cilindro(
	pai: Instance,
	nome: string,
	diametro: number,
	comprimento: number,
	cf: CFrame,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
): Part
	local p = Pecas.nova(pai, nome, Vector3.new(comprimento, diametro, diametro), cf, cor, material, colide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Viga reta de a até b, com seção largura x altura (a altura fica no "cima" dado).
function Pecas.viga(
	pai: Instance,
	nome: string,
	a: Vector3,
	b: Vector3,
	largura: number,
	altura: number,
	cor: Color3,
	material: Enum.Material,
	colide: boolean,
	cima: Vector3?
): Part?
	local d = b - a
	if d.Magnitude < 0.05 then
		return nil
	end
	local frente = d.Unit
	local up = cima or Vector3.yAxis
	if math.abs(frente:Dot(up)) > 0.99 then
		up = if math.abs(frente.X) < 0.9 then Vector3.xAxis else Vector3.zAxis
	end
	local direita = frente:Cross(up).Unit
	local topo = direita:Cross(frente).Unit
	local cf = CFrame.fromMatrix((a + b) / 2, direita, topo, -frente)
	return Pecas.nova(pai, nome, Vector3.new(largura, altura, d.Magnitude), cf, cor, material, colide)
end

-- Peça comprida de a até b (no perfil), com o topo `topo` acima da linha, deslocada
-- `lateral` para a esquerda e esticada ext0/ext1 nas pontas.
function Pecas.tira(
	pai: Instance,
	nome: string,
	a: Vector3,
	b: Vector3,
	largura: number,
	espessura: number,
	topo: number,
	lateral: number,
	ext0: number,
	ext1: number,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
): Part?
	local d = b - a
	local hz = Vector3.new(d.X, 0, d.Z)
	if hz.Magnitude < 0.05 then
		return nil
	end
	local u = d.Unit
	local h = hz.Unit
	local nrm = Vector3.new(h.Z, 0, -h.X)
	local a2 = a - u * ext0 + nrm * lateral
	local b2 = b + u * ext1 + nrm * lateral
	local len = (b2 - a2).Magnitude
	if len < 0.2 then
		return nil
	end
	local cf = CFrame.lookAt((a2 + b2) / 2, b2) * CFrame.new(0, topo - espessura / 2, 0)
	return Pecas.nova(pai, nome, Vector3.new(largura, espessura, len), cf, cor, material, colide)
end

function Pecas.normalEm(dx: number, dz: number): Vector3
	local nx, nz = Geometria.normal(dx, dz)
	return Vector3.new(nx, 0, nz)
end

-- Triângulo (a, b, c) com o topo no plano dos três pontos e `espessura` para baixo, feito
-- de duas cunhas (WedgePart).
function Pecas.triangulo(
	pai: Instance,
	nome: string,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	espessura: number,
	cor: Color3,
	material: Enum.Material
)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Cross(ac).Magnitude < 0.05 then
		return
	end
	-- o lado mais comprido fica entre b e c
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		a, c = c, a
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local direita = ac:Cross(ab).Unit
	local cima = bc:Cross(direita).Unit
	local tras = bc.Unit
	local altura = math.abs(ab:Dot(cima))
	-- normal do plano para cima; as cunhas descem meia espessura
	local normal = if direita.Y >= 0 then direita else -direita
	local desce = -normal * (espessura / 2)
	local function meia(meio: Vector3, comprimento: number, r: Vector3, t: Vector3)
		if altura < 0.02 or comprimento < 0.02 then
			return
		end
		Pecas.cunha(
			pai,
			nome,
			Vector3.new(espessura, altura, comprimento),
			CFrame.fromMatrix(meio + desce, r, cima, t),
			cor,
			material,
			true
		)
	end
	meia((a + b) / 2, math.abs(ab:Dot(tras)), direita, tras)
	meia((a + c) / 2, math.abs(ac:Dot(tras)), -direita, -tras)
end

-- Texto nas duas faces de uma placa (a placa é a peça; o texto ocupa a face toda).
function Pecas.escrever(placa: BasePart, texto: string, cor: Color3, faces: { Enum.NormalId }?)
	for _, face in faces or { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		local rotulo = Instance.new("TextLabel")
		rotulo.Size = UDim2.fromScale(1, 1)
		rotulo.BackgroundTransparency = 1
		rotulo.Text = texto
		rotulo.TextScaled = true
		rotulo.FontFace = Style.FontBold
		rotulo.TextColor3 = cor
		rotulo.AutoLocalize = false
		local margem = Instance.new("UIPadding")
		margem.PaddingLeft = UDim.new(0.04, 0)
		margem.PaddingRight = UDim.new(0.04, 0)
		margem.PaddingTop = UDim.new(0.12, 0)
		margem.PaddingBottom = UDim.new(0.12, 0)
		margem.Parent = rotulo
		rotulo.Parent = gui
		gui.Parent = placa
	end
end

-- Lâmpada que acende à noite (o módulo Time liga as luzes dos modelos com a etiqueta
-- LuzNoturna e troca o material das peças com Lampada = true para Neon).
function Pecas.lampada(peca: BasePart, alcance: number, brilho: number, cor: Color3?, tipo: string?)
	peca:SetAttribute("Lampada", true)
	local luz: Light
	if tipo == "spot" then
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Angle = 120
		luz = spot
	elseif tipo == "surface" then
		local surface = Instance.new("SurfaceLight")
		surface.Face = Enum.NormalId.Bottom
		surface.Angle = 110
		luz = surface
	else
		luz = Instance.new("PointLight")
	end
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = cor or Color3.fromRGB(255, 220, 170)
	luz.Enabled = false
	luz.Parent = peca
end

return Pecas
