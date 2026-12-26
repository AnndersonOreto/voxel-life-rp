--!strict
-- Os itens largados no chão: quem fica onde, até quando e quem está perto para pegar. Só a
-- conta; criar e apagar o modelo é com quem chama (options.show e options.hide).
--
-- Pega quem passar por cima. Quem largou só pega de volta depois de se afastar, senão o item
-- voltaria na hora. Há um máximo por cidade: passou dele, some o mais antigo.
--
-- O item sai da lista ANTES de ir para o jogador. Assim, um erro no caminho no máximo perde o
-- item; nunca o entrega duas vezes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Inventory.Rules)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)

local Ground = {}

export type Entry = {
	stack: Rules.Stack,
	position: Vector3,
	expires: number,
	ready: number, -- antes disso o item ainda está no ar
	owner: any?, -- quem largou e ainda não se afastou
	model: any?,
}
export type Options = {
	-- Cria (ou atualiza) o modelo. thrower: quem acabou de largar, de onde o item sai.
	show: (entry: Entry, thrower: any?) -> any,
	hide: (model: any) -> (),
}
export type Ground = {
	entries: { Entry },
	drop: (stack: Rules.Stack, position: Vector3, owner: any?, now: number, config: any, max: number) -> (),
	step: (
		now: number,
		people: { { player: any, position: Vector3 } },
		reach: number,
		pick: (player: any, stack: Rules.Stack, position: Vector3) -> number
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
			local ready = if owner then now + Shape.DROP_SECONDS else now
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
						entry.ready = math.max(entry.ready, ready)
						entry.owner = owner or entry.owner
						entry.model = options.show(entry, owner)
						return
					end
				end
			end
			while #entries >= config.groundMax do
				remove(1)
			end
			local entry: Entry = { stack = stack, position = position, expires = expires, ready = ready, owner = owner }
			entry.model = options.show(entry, owner)
			table.insert(entries, entry)
		end,
		step = function(now, people, reach, pick)
			for _, entry in table.clone(entries) do
				-- Pegar um item avisa os outros módulos, que podem largar mais: a lista muda.
				local index = table.find(entries, entry)
				if index == nil then
					continue
				elseif now >= entry.expires then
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
					elseif now < entry.ready then
						continue
					end
					local at = table.find(entries, entry) :: number
					table.remove(entries, at)
					local ok, left = pcall(pick, person.player, Rules.copy(entry.stack), entry.position)
					if not ok or left <= 0 then
						options.hide(entry.model)
						if not ok then
							error(left, 0)
						end
						break
					end
					table.insert(entries, math.min(at, #entries + 1), entry)
					if left < entry.stack.n then
						entry.stack.n = left
						entry.model = options.show(entry)
					end
				end
				if not ownerNear and now >= entry.ready then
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
