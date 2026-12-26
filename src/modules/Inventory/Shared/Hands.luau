--!strict
-- Como o braço leva um item à boca. Tudo é medido a partir da cabeça (que olha para -Z).
-- O servidor muda a pega do item (grip) e cada cliente move a mão (Client/Using).

local Hands = {}

local MOUTH = Vector3.new(0, -0.3, -0.62)

export type Way = {
	sound: number, -- da biblioteca Pro Sound Effects do Roblox
	volume: number,
	hand: CFrame, -- a mão parada, embaixo do item
	-- O item parado (a origem dele é a base). height: altura do item.
	item: (height: number) -> CFrame,
	-- O movimento, aplicado por cima da mão. elapsed: segundos desde que começou.
	move: (elapsed: number) -> CFrame,
}

-- A mão em position, com o punho do lado de wrist.
local function handAt(position: Vector3, wrist: Vector3): CFrame
	local up = wrist.Unit
	return CFrame.fromMatrix(position, (Vector3.xAxis - up * up.X).Unit, up)
end

-- Deitado, com a tampa na boca.
local LYING = CFrame.new(MOUTH) * CFrame.Angles(math.rad(90), 0, 0)
local BITE_SECONDS = 0.5

Hands.ways = {
	comer = {
		sound = 9113138343,
		volume = 0.5,
		hand = handAt(Vector3.new(0.28, -0.83, -1.12), Vector3.new(0.5, -0.8, -0.3)),
		item = function(height)
			return CFrame.new(0, -0.42, -0.98) * CFrame.Angles(math.rad(12), 0, 0) * CFrame.new(0, -height / 2, 0)
		end,
		-- Sobe até a boca, morde e desce.
		move = function(elapsed)
			local bite = math.sin(elapsed / BITE_SECONDS % 1 * math.pi)
			return CFrame.new(0, bite * 0.24, bite * 0.22)
		end,
	},
	beber = {
		sound = 9114172109,
		volume = 0.6,
		hand = handAt(MOUTH + Vector3.new(0.15, -0.28, -0.5), Vector3.new(0.45, -0.85, -0.1)),
		item = function(height)
			return LYING * CFrame.new(0, -height, 0)
		end,
		-- Vira aos poucos em volta da boca.
		move = function(elapsed)
			local tip = math.clamp(elapsed / 0.7, 0, 1)
			return CFrame.new(MOUTH)
				* CFrame.Angles(math.rad(tip * tip * (3 - 2 * tip) * 38), 0, 0)
				* CFrame.new(-MOUTH)
		end,
	},
} :: { [string]: Way }

-- A pega (Tool.Grip) que deixa o item na boca com a mão no lugar. attachment: o
-- RightGripAttachment da mão.
function Hands.grip(way: Way, height: number, attachment: CFrame): CFrame
	return way.item(height):Inverse() * way.hand * attachment
end

return Hands
