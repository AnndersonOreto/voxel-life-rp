--!strict
-- Resolve o <jogador> dos comandos: nome ou ID, online ou offline.
--   online neste servidor: nome exato, ou começo do nome/apelido se só um combinar
--   offline: pela conta do Roblox (GetUserIdFromNameAsync / GetNameFromUserIdAsync)

local Players = game:GetService("Players")

local PlayerResolver = {}

export type Target = {
	userId: number,
	name: string,
	-- O Player, se estiver neste servidor.
	player: Player?,
}

export type Options = {
	players: any?,
	-- Trocadas nos testes.
	userIdFromName: ((name: string) -> number?)?,
	nameFromUserId: ((userId: number) -> string?)?,
}

-- Quanto tempo lembrar de uma busca na conta do Roblox (segundos).
PlayerResolver.CACHE_SECONDS = 600

function PlayerResolver.new(options: Options?)
	local opts = options or {}
	local playerService = opts.players or Players
	local userIdFromName = opts.userIdFromName
		or function(name: string): number?
			local ok, result = pcall(Players.GetUserIdFromNameAsync, Players, name)
			return if ok then result else nil
		end
	local nameFromUserId = opts.nameFromUserId
		or function(userId: number): string?
			local ok, result = pcall(Players.GetNameFromUserIdAsync, Players, userId)
			return if ok then result else nil
		end
	local cache: { [string]: { at: number, target: Target? } } = {}

	local self = {}

	local function online(): { any }
		return playerService:GetPlayers()
	end

	-- Devolve (alvo) ou (nil, chave do erro, variáveis).
	function self.resolveAsync(text: string): (Target?, string?, { [string]: any }?)
		local lower = string.lower(text)
		local asId = if string.match(text, "^%d+$") then tonumber(text) else nil
		for _, player in online() do
			if string.lower(player.Name) == lower or (asId and player.UserId == asId) then
				return { userId = player.UserId, name = player.Name, player = player }, nil, nil
			end
		end
		if asId == nil then
			local matches = {}
			for _, player in online() do
				local display = string.lower(player.DisplayName or player.Name)
				if
					string.sub(string.lower(player.Name), 1, #lower) == lower
					or string.sub(display, 1, #lower) == lower
				then
					table.insert(matches, player)
				end
			end
			if #matches == 1 then
				local player = matches[1]
				return { userId = player.UserId, name = player.Name, player = player }, nil, nil
			elseif #matches > 1 then
				local names = {}
				for _, player in matches do
					table.insert(names, player.Name)
				end
				table.sort(names)
				return nil, "core.cmd.err.ambiguous", { value = text, names = table.concat(names, ", ") }
			end
		end
		local cached = cache[lower]
		if cached and os.clock() - cached.at < PlayerResolver.CACHE_SECONDS then
			if cached.target then
				return cached.target, nil, nil
			end
			return nil, "core.cmd.err.player", { value = text }
		end
		local target: Target? = nil
		if asId then
			local name = nameFromUserId(asId)
			if name then
				target = { userId = asId, name = name }
			end
		elseif string.match(text, "^[%w_]+$") then
			local userId = userIdFromName(text)
			if userId then
				target = { userId = userId, name = nameFromUserId(userId) or text }
			end
		end
		cache[lower] = { at = os.clock(), target = target }
		if target == nil then
			return nil, "core.cmd.err.player", { value = text }
		end
		return target, nil, nil
	end

	return self
end

return PlayerResolver
