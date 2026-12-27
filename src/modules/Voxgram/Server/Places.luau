--!strict
-- O nome do lugar onde o jogador está, pelos lotes do mapa (workspace.Predios.<bairro>.<lote>, com
-- o atributo Nome).

local Places = {}

local AROUND = 40 -- studs fora do lote em que ainda se está "nele"
-- Lotes que não são um lugar para o jogador: paisagem, terrenos vazios e estacionamentos.
local PLAIN = {
	"^cenario",
	"^verde",
	"^terreno",
	"^area%-verde",
	"^passeio",
	"^natureza",
	"^caixa%-",
	"^quadra%-",
	"estacionamento",
}

type Place = { name: string, frame: CFrame, half: Vector3 }

local places: { Place }? = nil

local function load(): { Place }
	local list: { Place } = {}
	local root = workspace:FindFirstChild("Predios")
	for _, district in if root then root:GetChildren() else {} do
		for _, lot in district:GetChildren() do
			local name = lot:GetAttribute("Nome")
			local plain = false
			for _, pattern in PLAIN do
				plain = plain or string.find(lot.Name, pattern) ~= nil
			end
			if type(name) == "string" and not plain and lot:IsA("Model") then
				local frame, size = lot:GetBoundingBox()
				-- A caixa vem girada como a peça principal do lote: acha qual eixo dela está em pé e
				-- deixa ele sendo o Y.
				if math.abs(frame.XVector.Y) > 0.7 then
					frame, size = frame * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(size.Y, size.X, size.Z)
				elseif math.abs(frame.ZVector.Y) > 0.7 then
					frame, size = frame * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(size.X, size.Z, size.Y)
				end
				-- "Lavanderia (Empresa 3)" fica só "Lavanderia".
				table.insert(list, { name = string.gsub(name, "%s*%b()", ""), frame = frame, half = size / 2 })
			end
		end
	end
	return list
end

-- O menor lote em volta do ponto; senão, o mais perto até AROUND studs; senão, nil.
function Places.at(position: Vector3): string?
	local list = places or load()
	places = list
	local best: string?, score = nil, math.huge
	for _, place in list do
		local from = place.frame:PointToObjectSpace(position)
		local out = Vector2.new(
			math.max(0, math.abs(from.X) - place.half.X),
			math.max(0, math.abs(from.Z) - place.half.Z)
		).Magnitude
		if out <= AROUND then
			-- Dentro vale mais que fora, e o lote pequeno mais que o grande.
			local value = out * 1e6 + place.half.X * place.half.Z
			if value < score then
				best, score = place.name, value
			end
		end
	end
	return best
end

return Places
