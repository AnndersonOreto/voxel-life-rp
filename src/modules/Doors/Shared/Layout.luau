--!strict
-- O que o mapa, o servidor e o cliente têm em comum nas portas (VOX-116). Contas puras.
--
-- No mapa, cada folha é um Model com a etiqueta "Porta", salvo FECHADO, com o pivô na
-- dobradiça (quem monta é o Kit dos prédios, Kit.marcarPorta) e os atributos:
--   Fechada true: já está salva fechada. Tem que ser assim: se o servidor girasse a folha
--           ao ligar, quem entra naquele instante mediria a posição errada (VOX-116)
--   Lado    1: a folha vai da dobradiça para +X; -1: para -X
--   Aberta  quantos graus ela gira para abrir
--   Eixo    "z" na cancela (o braço sobe); sem ele, gira em volta de Y
--   Tipo    "grade", "cofre" ou "cancela"; sem ele, é de vidro ou de madeira
--   Acesso  a regra de quem abre ("policia"...); sem ela, a porta é pública
--   Grupo e Numero  portões que abrem um de cada vez, pela sala de controle
--
-- O servidor junta as folhas que formam uma porta e escreve em cada uma os atributos
-- PortaId, Centro, Automatica, Trancada e EstaAberta; o cliente lê e anima.

local Layout = {}

Layout.TAG = "Porta"

Layout.CLOSED = "Fechada"
Layout.SIDE = "Lado"
Layout.DEGREES = "Aberta"
Layout.AXIS = "Eixo"
Layout.KIND = "Tipo"
Layout.ACCESS = "Acesso"
Layout.GROUP = "Grupo"
Layout.NUMBER = "Numero"

Layout.ID = "PortaId"
Layout.HINGE = "Dobradica"
Layout.CENTER = "Centro"
Layout.AUTO = "Automatica"
Layout.LOCKED = "Trancada"
Layout.OPEN = "EstaAberta"

export type Kind = "madeira" | "vidro" | "grade" | "cofre" | "cancela"

-- Segundos que cada tipo leva para abrir ou fechar.
Layout.SWING = { madeira = 0.45, vidro = 0.5, grade = 0.6, cofre = 2.4, cancela = 1.1 } :: { [string]: number }

-- Áreas de Workspace.Predios em que porta de vidro é de casa: não abre sozinha.
Layout.HOMES = { "Mansões", "Encosta", "Residencial", "Favela" }

-- Regras conhecidas -> o aviso de quem não pode abrir. Outra regra usa doors.only.other.
Layout.NOTICES = {
	policia = "doors.only.policia",
	funcionarios = "doors.only.funcionarios",
	cofre = "doors.only.cofre",
	estudio = "doors.only.estudio",
	reality = "doors.only.reality",
} :: { [string]: string }

-- A porta fechada (alpha 0) ou aberta (alpha 1), a partir da dobradiça.
function Layout.pose(hinge: CFrame, side: number, degrees: number, axis: string?, alpha: number): CFrame
	local angle = math.rad(degrees) * alpha
	if axis == "z" then
		return hinge * CFrame.Angles(0, 0, side * angle)
	end
	return hinge * CFrame.Angles(0, -side * angle, 0)
end

function Layout.ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function Layout.kindOf(model: Instance): Kind
	local kind = model:GetAttribute(Layout.KIND)
	if type(kind) == "string" and Layout.SWING[kind] then
		return kind :: Kind
	end
	return if model:FindFirstChild("Quadro") then "vidro" else "madeira"
end

-- Grade de busca no chão (X, Z), para achar o que está perto sem olhar o mapa inteiro.
export type Grid = { cell: number, cells: { [Vector3]: { [any]: Vector3 } } }

function Layout.grid(cell: number): Grid
	return { cell = cell, cells = {} }
end

local function cellOf(grid: Grid, position: Vector3): Vector3
	-- Vector3 vale como chave de tabela; Vector2 não (cada um é uma chave diferente)
	return Vector3.new(math.floor(position.X / grid.cell), 0, math.floor(position.Z / grid.cell))
end

function Layout.insert(grid: Grid, item: any, position: Vector3)
	local cell = cellOf(grid, position)
	local list = grid.cells[cell]
	if list == nil then
		list = {}
		grid.cells[cell] = list
	end
	list[item] = position
end

function Layout.remove(grid: Grid, item: any, position: Vector3)
	local cell = cellOf(grid, position)
	local list = grid.cells[cell]
	if list then
		list[item] = nil
		if next(list) == nil then
			grid.cells[cell] = nil
		end
	end
end

-- Chama fn(item, posição) para tudo nas 9 células em volta (alcance: uma célula).
function Layout.near(grid: Grid, position: Vector3, fn: (item: any, position: Vector3) -> ())
	local center = cellOf(grid, position)
	for dx = -1, 1 do
		for dz = -1, 1 do
			local list = grid.cells[center + Vector3.new(dx, 0, dz)]
			if list then
				for item, at in list do
					fn(item, at)
				end
			end
		end
	end
end

return Layout
