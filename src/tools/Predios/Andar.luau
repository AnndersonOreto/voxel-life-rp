--!strict
-- Confere se dá para ir a pé de um ponto a outros num prédio já gerado: um corpo do tamanho do
-- jogador explora o chão passo a passo, subindo degraus, sem pular. As portas (etiqueta
-- "Porta") contam como abertas, porque o módulo Doors tira a colisão da folha aberta.
-- Usa o que está no Workspace, então rode depois de gerar (Edit ou Play).
--
--   local perdidos = Andar.perdidos(base, inicio, { cozinha = Vector3.new(...) }, limites)

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Andar = {}

Andar.CORPO = Vector3.new(1.9, 3.4, 1.9)
Andar.DEGRAU = 1.7 -- o mais alto que se sobe andando

-- { x0, x1, z0, z1 } em coordenadas de `base`
export type Limites = { number }

-- Nomes dos `alvos` (pontos no chão, em coordenadas de `base`) aonde não se chega.
function Andar.perdidos(base: CFrame, inicio: Vector3, alvos: { [string]: Vector3 }, limites: Limites): { string }
	local corpo = Instance.new("Part")
	corpo.Name = "_Andar"
	corpo.Anchored = true
	corpo.CanCollide = false
	corpo.CanQuery = false
	corpo.Size = Andar.CORPO
	corpo.Parent = Workspace
	local toque = OverlapParams.new()
	toque.RespectCanCollide = true
	local portas = CollectionService:GetTagged("Porta")
	toque.FilterDescendantsInstances = portas
	local raio = RaycastParams.new()
	raio.RespectCanCollide = true
	raio.IgnoreWater = true
	raio.FilterDescendantsInstances = portas

	local fila: { Vector3 } = {}
	local grade: { [number]: { number } } = {}
	local function chave(x: number, z: number): number
		return x * 4096 + z
	end
	local function por(x: number, y: number, z: number)
		local k = chave(x, z)
		local lista = grade[k] or {}
		grade[k] = lista
		for _, outro in lista do
			if math.abs(outro - y) < 1.3 then
				return
			end
		end
		table.insert(lista, y)
		table.insert(fila, Vector3.new(x, y, z))
	end
	por(math.round(inicio.X), inicio.Y, math.round(inicio.Z))

	local h, pausa = 1, os.clock()
	while h <= #fila do
		local q = fila[h]
		h += 1
		for _, d in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			local x, z = q.X + d.X, q.Z + d.Z
			if x < limites[1] or x > limites[2] or z < limites[3] or z > limites[4] then
				continue
			end
			local bate = Workspace:Raycast(base * Vector3.new(x, q.Y + 2.6, z), Vector3.new(0, -4.6, 0), raio)
			if not bate then
				continue
			end
			local y = base:PointToObjectSpace(bate.Position).Y
			if y - q.Y > Andar.DEGRAU then
				continue
			end
			corpo.CFrame = base * CFrame.new(x, y + 1.5 + Andar.CORPO.Y / 2, z)
			if #Workspace:GetPartsInPart(corpo, toque) == 0 then
				por(x, y, z)
			end
		end
		if os.clock() - pausa > 0.3 then
			task.wait()
			pausa = os.clock()
		end
	end
	corpo:Destroy()

	local perdidos = {}
	for nome, v in alvos do
		local achou = false
		for dx = -2, 2 do
			for dz = -2, 2 do
				for _, y in grade[chave(math.round(v.X) + dx, math.round(v.Z) + dz)] or {} do
					achou = achou or math.abs(y - v.Y) < 1.6
				end
			end
		end
		if not achou then
			table.insert(perdidos, nome)
		end
	end
	table.sort(perdidos)
	return perdidos
end

return Andar
