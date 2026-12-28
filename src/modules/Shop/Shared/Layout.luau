--!strict
-- As medidas de uma prateleira e onde cada unidade do produto fica nela. Só conta, sem serviços.
-- A origem é o chão, no meio do móvel, com a frente em -Z (para quem compra).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Modules.Inventory.Items)

local Layout = {}

-- O servidor põe um bloco invisível com esta etiqueta no lugar do móvel; o cliente desenha por cima.
Layout.TAG = "PrateleiraDaLoja"
Layout.PRODUCT = "Produto" -- atributos dele
Layout.PRICE = "Preco"
Layout.OFF = "EmFalta"

Layout.SIZE = Vector3.new(5, 7.2, 1.8)
Layout.DISTANCE = 2.5 -- do ponto (onde o jogador fica) ao meio do móvel
Layout.FLOOR = 0.6 -- onde começa a primeira prateleira
Layout.TOP = 5.7 -- onde começa a placa
Layout.BOARD = 0.12 -- espessura de cada prateleira

local WIDTH = 4.5 -- parte livre, entre as laterais
local GAP = 0.2
local AIR = 0.12 -- entre o produto e a prateleira de cima
local SCALE = 1.2 -- um pouco maior que na mão, para ver de longe
local MAX_ROWS, MAX_COLUMNS = 4, 6
local FRONT = -0.25 -- os produtos ficam um pouco à frente do meio

export type Plan = {
	scale: number,
	boards: { number }, -- a altura de cada prateleira
	spots: { Vector3 }, -- a base de cada unidade
}

-- Largura e altura do desenho de um item, com as peças giradas.
function Layout.extents(item: Items.Item): (number, number)
	local side, top = 0, 0
	for _, piece in item.pieces do
		local turn = piece.turn or { 0, 0, 0 }
		local spin = CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
		local half = Vector3.new(piece.size[1], piece.size[2], piece.size[3]) / 2
		local x, y, z = spin.XVector * half.X, spin.YVector * half.Y, spin.ZVector * half.Z
		side = math.max(side, math.abs(piece.at[1]) + math.abs(x.X) + math.abs(y.X) + math.abs(z.X))
		top = math.max(top, piece.at[2] + math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y))
	end
	return side * 2, top
end

function Layout.plan(item: Items.Item): Plan
	local width, height = Layout.extents(item)
	width, height = width * SCALE, height * SCALE
	local columns = math.clamp((WIDTH + GAP) // (width + GAP), 1, MAX_COLUMNS)
	local tall = Layout.TOP - Layout.FLOOR
	local rows = math.clamp(tall // (height + AIR + Layout.BOARD), 1, MAX_ROWS)
	local plan: Plan = { scale = SCALE, boards = {}, spots = {} }
	for row = 1, rows do
		local y = Layout.FLOOR + (row - 1) * tall / rows
		table.insert(plan.boards, y)
		for column = 1, columns do
			local x = (column - (columns + 1) / 2) * WIDTH / columns
			table.insert(plan.spots, Vector3.new(x, y, FRONT))
		end
	end
	return plan
end

-- O chão do móvel, a partir do ponto (que olha para onde o comprador olha) e da altura do chão.
function Layout.base(point: CFrame, floor: number): CFrame
	local look = point.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude < 0.01 then -Vector3.zAxis else look.Unit
	local position = Vector3.new(point.X, floor, point.Z) + look * Layout.DISTANCE
	return CFrame.lookAt(position, position - look)
end

return Layout
