--!strict
-- O banco do Voxgram: DataStore "Voxgram", o mesmo para todas as cidades.
--
--   seq          contador dos números das publicações
--   feed         as publicações que aparecem no app, da mais nova à mais velha
--   User_<id>    as publicações de um jogador. O UserId vai junto na gravação, para o Roblox achar
--                os dados quando alguém pede para apagar a conta.

local DataStoreService = game:GetService("DataStoreService")

local Rules = require(game:GetService("ReplicatedStorage").Modules.Voxgram.Rules)

local Store = {}

Store.NAME = "Voxgram"

function Store.new(options: { store: any? }?)
	local store = (options and options.store) or DataStoreService:GetDataStore(Store.NAME)
	local self = {}

	-- fn(lista) muda a lista. Devolve a lista gravada, ou nil se o banco falhou.
	local function update(key: string, fn: (list: { Rules.Post }) -> (), userIds: { number }?): { Rules.Post }?
		local ok, value = pcall(store.UpdateAsync, store, key, function(current: any)
			local list = if type(current) == "table" then current else {}
			fn(list)
			return list, userIds
		end)
		return if ok and type(value) == "table" then value else nil
	end

	local function read(key: string): { Rules.Post }?
		local ok, value = pcall(store.GetAsync, store, key)
		if not ok then
			return nil
		end
		return if type(value) == "table" then value else {}
	end

	function self.nextIdAsync(): number?
		local ok, value = pcall(store.IncrementAsync, store, "seq", 1)
		return if ok then value else nil
	end

	function self.feedAsync(): { Rules.Post }?
		return read("feed")
	end

	function self.ofAsync(userId: number): { Rules.Post }?
		return read(`User_{userId}`)
	end

	-- Grava a publicação. Devolve o feed novo e as do autor, ou nil.
	function self.addAsync(post: Rules.Post, feedSize: number, keep: number): ({ Rules.Post }?, { Rules.Post }?)
		local mine = update(`User_{post.u}`, function(list)
			Rules.add(list, post, keep)
		end, { post.u })
		if mine == nil then
			return nil, nil
		end
		local feed = update("feed", function(list)
			Rules.add(list, post, feedSize)
		end)
		if feed == nil then
			self.removeAsync(post.id, post.u)
			return nil, nil
		end
		return feed, mine
	end

	-- Apaga dos dois lugares. true se saiu do feed e do autor.
	function self.removeAsync(id: number, author: number): boolean
		local function remove(list: { Rules.Post })
			local _, index = Rules.find(list, id)
			if index then
				table.remove(list, index)
			end
		end
		local fromFeed = update("feed", remove)
		local fromAuthor = update(`User_{author}`, remove, { author })
		return fromFeed ~= nil and fromAuthor ~= nil
	end

	-- Soma curtidas. authors: id da publicação -> autor. Devolve o feed novo, ou nil.
	function self.likesAsync(changes: { [number]: number }, authors: { [number]: number }): { Rules.Post }?
		local feed = update("feed", function(list)
			Rules.count(list, changes)
		end)
		if feed == nil then
			return nil
		end
		local done: { [number]: boolean } = {}
		for id in changes do
			local author = authors[id]
			if author and not done[author] then
				done[author] = true
				update(`User_{author}`, function(list)
					Rules.count(list, changes)
				end, { author })
			end
		end
		return feed
	end

	return self
end

return Store
