--!strict
-- Os itens largados no chão: quem fica onde, até quando e quem está perto para pegar. Só a
-- conta; criar e apagar o modelo é com quem chama (options.show e options.hide).
--
-- Pega quem passar por cima. Quem largou só pega de volta depois de se afastar, senão o item
-- voltaria na hora. Há um máximo por cidade: passou dele, some o mais antigo.

local Rules = require(game:GetService("ReplicatedStorage").Modules.Inventory.Rules)

local Ground = {}

export type Entry = {
	stack: Rules.Stack,
	position: Vector3,
	expires: number,
	owner: any?, -- quem largou e ainda não se afastou
	model: any?,
}
export type Options = {
	show: (entry: Entry) -> any, -- cria (ou atualiza) o modelo
	hide: (model: any) -> (),
}
export type Ground = {
	entries: { Entry },
	drop: (stack: Rules.Stack, position: Vector3, owner: any?, now: number, config: any, max: number) -> (),
	step: (
		now: number,
		people: { { player: any, position: Vector3 } },
		reach: number,
		pick: (player: any, stack: Rules.Stack) -> number
	) -> (),
	taken: (position: Vector3) -> boolean, -- já há um item bem ali
	clear: () -> (),
}

local MERGE_STUDS = 3
local OVERLAP_STUDS = 1.4 -- mais perto que isso, um item cobre o outro
local HEIGHT = 5 -- diferença de altura que ainda conta como perto

function Ground.new(options: Options): Ground
	local entries: { Entry } = {}

	local function remove(index: number)
		local entry = table.remove(entries, index)
		if entry then
			options.hide(entry.model)
		end
	end

	local function near(a: Vector3, b: Vector3, reach: number): boolean
		local gap = a - b
		return math.abs(gap.Y) <= HEIGHT and gap.X * gap.X + gap.Z * gap.Z <= reach * reach
	end

	return {
		entries = entries,
		taken = function(position)
			for _, entry in entries do
				if near(entry.position, position, OVERLAP_STUDS) then
					return true
				end
			end
			return false
		end,
		drop = function(stack, position, owner, now, config, max)
			local expires = now + config.groundSeconds
			-- Junta com um igual que já esteja ali, para não encher a cidade de modelos.
			if stack.data == nil then
				for _, entry in entries do
					local other = entry.stack
					if
						other.id == stack.id
						and other.data == nil
						and other.n + stack.n <= max
						and near(entry.position, position, MERGE_STUDS)
					then
						other.n += stack.n
						entry.expires = expires
						entry.owner = owner or entry.owner
						entry.model = options.show(entry)
						return
					end
				end
			end
			while #entries >= config.groundMax do
				remove(1)
			end
			local entry: Entry = { stack = stack, position = position, expires = expires, owner = owner }
			entry.model = options.show(entry)
			table.insert(entries, entry)
		end,
		step = function(now, people, reach, pick)
			for index = #entries, 1, -1 do
				local entry = entries[index]
				if now >= entry.expires then
					remove(index)
					continue
				end
				local ownerNear = false
				for _, person in people do
					if not near(entry.position, person.position, reach) then
						continue
					end
					if person.player == entry.owner then
						ownerNear = true
						continue
					end
					local left = pick(person.player, entry.stack)
					if left <= 0 then
						remove(index)
						break
					elseif left < entry.stack.n then
						entry.stack.n = left
						entry.model = options.show(entry)
					end
				end
				if not ownerNear then
					entry.owner = nil
				end
			end
		end,
		clear = function()
			for index = #entries, 1, -1 do
				remove(index)
			end
		end,
	}
end

return Ground
