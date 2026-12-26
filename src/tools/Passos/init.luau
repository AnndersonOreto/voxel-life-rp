--!strict
-- Som de passos (VOX-124): acha os pisos sem tipo e monta a pista de teste.
--
--   local Passos = require(game.ServerStorage.Ferramentas.Passos)
--   print(Passos.verificar())  -- pisos lisos que usam o som neutro, com um exemplo de cada
--   Passos.pista()             -- a pista, com as opções de cada piso lado a lado
--   Passos.tirarPista()
--
-- Para mudar um piso à mão: atributo "Passo" (texto) na peça ou no modelo, com um dos tipos de
-- ReplicatedStorage.Modules.Steps.Floors.KINDS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floors = require(ReplicatedStorage.Modules.Steps.Floors)

local Passos = {}

local DE, ATE = Vector3.new(-1500, 260, -1500), Vector3.new(1500, -10, 1300)
local VAO = 4.7 -- studs livres em cima para caber uma pessoa
local ANDARES = 14

-- Varre o mapa de cima a baixo, andar por andar, e conta os pisos que ninguém disse quais são.
function Passos.verificar(passo: number?): string
	local lado = passo or 7
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local achados: { [string]: { vezes: number, onde: string } } = {}
	local total, inicio = 0, os.clock()
	for x = DE.X, ATE.X, lado do
		for z = DE.Z, ATE.Z, lado do
			local y = DE.Y
			for _ = 1, ANDARES do
				local hit = workspace:Raycast(Vector3.new(x, y, z), Vector3.yAxis * (ATE.Y - y), params)
				if hit == nil then
					break
				end
				local livre = workspace:Raycast(hit.Position + Vector3.yAxis * 0.3, Vector3.yAxis * VAO, params) == nil
				if hit.Normal.Y > 0.7 and livre then
					total += 1
					if Floors.find(hit.Instance, hit.Material) == nil then
						local chave = `{hit.Instance.Name} ({hit.Material.Name})`
						local achado = achados[chave] or { vezes = 0, onde = hit.Instance:GetFullName() }
						achado.vezes += 1
						achados[chave] = achado
					end
				end
				y = hit.Position.Y - 0.6
				if y < ATE.Y then
					break
				end
			end
			if os.clock() - inicio > 0.05 then
				task.wait()
				inicio = os.clock()
			end
		end
	end
	local linhas: { { vezes: number, texto: string } } = {}
	local semTipo = 0
	for chave, achado in achados do
		semTipo += achado.vezes
		table.insert(linhas, { vezes = achado.vezes, texto = `{achado.vezes}x {chave}: {achado.onde}` })
	end
	table.sort(linhas, function(a, b)
		return a.vezes > b.vezes
	end)
	local texto = { `{semTipo} de {total} pontos sem tipo ({#linhas} nomes)` }
	for _, linha in linhas do
		table.insert(texto, linha.texto)
	end
	return table.concat(texto, "\n")
end

local PISTA = "PistaDePassos"
local PLACA = 18 -- lado de cada pedaço de piso
local CORREDOR = 4

type Fila = { nome: string, tipo: string, material: Enum.Material, cor: Color3, opcoes: number }
local FILAS: { Fila } = {
	{ nome = "Grama", tipo = "grama", material = Enum.Material.Grass, cor = Color3.fromRGB(96, 140, 62), opcoes = 3 },
	{ nome = "Terra", tipo = "terra", material = Enum.Material.Ground, cor = Color3.fromRGB(121, 85, 58), opcoes = 3 },
	{ nome = "Areia", tipo = "areia", material = Enum.Material.Sand, cor = Color3.fromRGB(219, 207, 163), opcoes = 3 },
	{
		nome = "Asfalto",
		tipo = "asfalto",
		material = Enum.Material.Asphalt,
		cor = Color3.fromRGB(70, 70, 74),
		opcoes = 2,
	},
	{
		nome = "Calçada",
		tipo = "calcada",
		material = Enum.Material.Concrete,
		cor = Color3.fromRGB(165, 165, 165),
		opcoes = 3,
	},
	{
		nome = "Madeira",
		tipo = "madeira",
		material = Enum.Material.WoodPlanks,
		cor = Color3.fromRGB(150, 106, 66),
		opcoes = 3,
	},
	{
		nome = "Metal",
		tipo = "metal",
		material = Enum.Material.DiamondPlate,
		cor = Color3.fromRGB(130, 134, 140),
		opcoes = 3,
	},
	{
		nome = "Piso interno",
		tipo = "interno",
		material = Enum.Material.SmoothPlastic,
		cor = Color3.fromRGB(226, 224, 218),
		opcoes = 3,
	},
	{ nome = "Pedra", tipo = "pedra", material = Enum.Material.Rock, cor = Color3.fromRGB(118, 118, 118), opcoes = 2 },
	{
		nome = "Água rasa",
		tipo = "agua",
		material = Enum.Material.Glass,
		cor = Color3.fromRGB(72, 148, 190),
		opcoes = 3,
	},
	{
		nome = "Tapete",
		tipo = "tapete",
		material = Enum.Material.Fabric,
		cor = Color3.fromRGB(140, 52, 48),
		opcoes = 1,
	},
}

local function peca(
	pai: Instance,
	nome: string,
	tamanho: Vector3,
	onde: CFrame,
	material: Enum.Material,
	cor: Color3
): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = tamanho
	p.CFrame = onde
	p.Material = material
	p.Color = cor
	p.Parent = pai
	return p
end

local function escrever(p: Part, face: Enum.NormalId, texto: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.4
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = texto
	label.Parent = gui
end

function Passos.tirarPista()
	local velha = workspace:FindFirstChild(PISTA)
	if velha then
		velha:Destroy()
	end
end

-- No mar, a leste da ilha: não toca em nada do mapa. `centro` é o meio da ponta de entrada.
function Passos.pista(centro: Vector3?): Model
	Passos.tirarPista()
	local meio = centro or Vector3.new(1900, 20, -120)
	local modelo = Instance.new("Model")
	modelo.Name = PISTA
	local passo = PLACA + CORREDOR
	local largura, fundo = passo * 3 + CORREDOR, passo * #FILAS + 24
	local escuro, concreto = Color3.fromRGB(38, 40, 44), Color3.fromRGB(196, 196, 192)
	peca(
		modelo,
		"Base",
		Vector3.new(largura, 4, fundo),
		CFrame.new(meio + Vector3.new(0, -2, fundo / 2 - 20)),
		Enum.Material.Concrete,
		concreto
	)
	for _, lado in { -1, 1 } do
		peca(
			modelo,
			"Mureta",
			Vector3.new(1, 12, fundo),
			CFrame.new(meio + Vector3.new(lado * (largura / 2 + 0.5), 0, fundo / 2 - 20)),
			Enum.Material.Concrete,
			concreto
		)
	end
	for _, z in { -20, fundo - 20 } do
		peca(
			modelo,
			"Mureta",
			Vector3.new(largura + 2, 12, 1),
			CFrame.new(meio + Vector3.new(0, 0, z)),
			Enum.Material.Concrete,
			concreto
		)
	end
	for i, fila in FILAS do
		local z = (i - 0.5) * passo
		for opcao = 1, fila.opcoes do
			local x = (2 - opcao) * passo -- quem entra olha para +Z: a opção 1 fica à esquerda
			local p = peca(
				modelo,
				"Piso",
				Vector3.new(PLACA, 0.4, PLACA),
				CFrame.new(meio + Vector3.new(x, 0.1, z)),
				fila.material,
				fila.cor
			)
			p:SetAttribute(Floors.ATTRIBUTE, if opcao == 1 then fila.tipo else fila.tipo .. opcao)
			local placa = peca(
				modelo,
				"Placa",
				Vector3.new(9, 2.4, 0.4),
				CFrame.new(meio + Vector3.new(x, 1.2, z + PLACA / 2 + CORREDOR / 2)),
				Enum.Material.SmoothPlastic,
				escuro
			)
			placa.CanCollide = false
			escrever(placa, Enum.NormalId.Front, if fila.opcoes == 1 then fila.nome else `{fila.nome} {opcao}`)
		end
	end
	modelo.Parent = workspace
	return modelo
end

return Passos
