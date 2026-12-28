--!strict
-- Pontos de interação (VOX-113), o servidor: quem usa o quê. Cada módulo diz o que acontece
-- num tipo de ponto dele (ctx.interact.on) e o núcleo cuida do resto: publica o ponto para o
-- cliente desenhar, confere distância, vida e assento, guarda o menu aberto de cada jogador e
-- só aceita uma opção que o servidor ofereceu.
--
--   ctx.interact.on("venda", {
--       style = "npc", color = "comercio", title = "loja.point.title", icon = "🥤",
--       use = function(player, point) return { title = ..., options = { ... } } end,
--       choose = function(player, point, optionId) return "Comprado!" end,
--   })
--   ctx.interact.close(player) -- fecha o menu aberto por um ponto deste módulo
--   ctx.interact.refresh("venda") -- o que spec.view devolve mudou (ex.: um preço): conta aos jogadores
--   ctx.interact.used:Connect(fn(player)) -- alguém usou um ponto (de qualquer módulo)
--
-- Um campo mudou no ponto (/pontos set)? O cliente redesenha na hora, e quem estava com o
-- menu dele aberto fecha: ninguém compra pelo preço antigo.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Core.Net)
local Rules = require(ReplicatedStorage.Shared.Core.Interaction)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local Interaction = {}

export type Options = {
	guard: any, -- anticheat.forModule("Interaction")
	text: (player: any, key: string) -> string, -- texto do núcleo no idioma do jogador
	log: any,
	net: any?, -- os remotes (os testes trocam)
}

type Entry = {
	module: string,
	marker: any, -- ponto de src/server/Markers
	spec: Rules.Spec,
	point: Rules.Point,
	holder: StringValue,
}

type Session = { entry: Entry, menu: Rules.Menu }

export type Reply = { menu: Rules.Menu?, notice: string?, close: boolean? }

function Interaction.new(options: Options)
	local guard, log, text = options.guard, options.log, options.text
	local net = options.net or Net.server(Rules.NAME, Rules.REMOTES, log)
	local entries: { [string]: Entry } = {} -- id do ponto -> entrada
	local sessions: { [any]: Session } = {} -- jogador -> menu aberto
	local busy: { [any]: boolean } = {} -- jogador esperando a resposta de um módulo
	local used = Signal.new() -- (player)
	local self = {}
	local kinds: { [string]: Rules.Spec } = {} -- "módulo.tipo" -> o que o módulo disse

	local function closeSession(player: any, notice: string?)
		local session = sessions[player]
		if session then
			sessions[player] = nil
			net:fire("Closed", player, session.entry.marker.id, notice)
		end
	end

	local function closeAll(entry: Entry, key: string?)
		for player, session in table.clone(sessions) do
			if session.entry == entry then
				closeSession(player, if key then text(player, key) else nil)
			end
		end
	end

	local function publish(entry: Entry)
		entry.point = Rules.describe(entry.marker.id, entry.spec, entry.marker.fields)
		entry.holder.Value = HttpService:JSONEncode(entry.point)
	end

	local function add(module: string, spec: Rules.Spec, marker: any)
		if entries[marker.id] then
			return
		end
		local holder = Instance.new("StringValue")
		holder.Name = Rules.HOLDER
		local entry: Entry = {
			module = module,
			marker = marker,
			spec = spec,
			point = Rules.describe(marker.id, spec, marker.fields),
			holder = holder,
		}
		entries[marker.id] = entry
		publish(entry)
		CollectionService:AddTag(holder, Rules.TAG)
		holder.Parent = marker.part
	end

	local function remove(marker: any)
		local entry = entries[marker.id]
		if entry then
			entries[marker.id] = nil
			closeAll(entry)
			entry.holder:Destroy()
		end
	end

	-- O jogador pode usar este ponto agora? Devolve a chave do motivo se não puder.
	local function refusal(player: any, entry: Entry): string?
		if not entry.point.active then
			return "core.interact.off"
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			if humanoid.Health <= 0 then
				return "core.interact.dead"
			end
			if not Rules.seatAllows(entry.point, humanoid.SeatPart) then
				return "core.interact.driving"
			end
		end
		local position = Rules.place(entry.marker.part.CFrame, entry.point.offset).Position
		if not guard.near(player, position, entry.point.reach + Rules.SLACK) then
			return "core.interact.far"
		end
		return nil
	end

	-- Roda a função do módulo e transforma o que ela devolveu em resposta para o cliente.
	local function run(player: any, entry: Entry, fn: any, optionId: string?): Reply
		busy[player] = true
		local ok, result = pcall(fn, player, entry.marker, optionId)
		if not busy[player] then
			return { close = true } -- saiu do jogo enquanto o módulo respondia
		end
		busy[player] = nil
		if not ok then
			log:error("%s: erro no ponto %s: %s", entry.module, entry.marker.id, tostring(result))
			sessions[player] = nil
			return { notice = text(player, "core.interact.error"), close = true }
		end
		-- O ponto saiu ou desligou, ou o jogador saiu, enquanto o módulo respondia.
		if entries[entry.marker.id] ~= entry or not entry.point.active then
			sessions[player] = nil
			return { close = true, notice = if type(result) == "string" then result else nil }
		end
		if type(result) == "string" then
			return { notice = result, close = sessions[player] == nil }
		elseif result == nil then
			sessions[player] = nil
			return { close = true }
		end
		local menu, problem = Rules.cleanMenu(result)
		if menu == nil then
			log:error("%s: menu errado no ponto %s: %s", entry.module, entry.marker.id, tostring(problem))
			sessions[player] = nil
			return { notice = text(player, "core.interact.error"), close = true }
		end
		sessions[player] = { entry = entry, menu = menu }
		return { menu = menu }
	end

	function self.use(player: any, id: string): Reply?
		local entry = entries[id]
		if entry == nil or busy[player] then
			return nil
		end
		local reason = refusal(player, entry)
		if reason then
			return { notice = text(player, reason), close = true }
		end
		-- "Segure E": entre duas ações passa pelo menos o tempo de segurar (com uma folga
		-- para a rede), em qualquer ponto. Assim não adianta pular a espera no cliente.
		if entry.point.hold > 0 and not guard.cooldown(player, "hold", entry.point.hold * 0.8) then
			return nil
		end
		sessions[player] = nil
		used:Fire(player)
		return run(player, entry, entry.spec.use)
	end

	function self.choose(player: any, id: string, optionId: string): Reply?
		if busy[player] then
			return nil
		end
		local session = sessions[player]
		if session == nil or session.entry.marker.id ~= id then
			return { close = true }
		end
		if session.entry.spec.choose == nil or not Rules.canChoose(session.menu, optionId) then
			return nil
		end
		local reason = refusal(player, session.entry)
		if reason then
			sessions[player] = nil
			return { notice = text(player, reason), close = true }
		end
		used:Fire(player)
		return run(player, session.entry, session.entry.spec.choose, optionId)
	end

	function self.forget(player: any)
		sessions[player] = nil
		busy[player] = nil
	end

	-- Como um tipo de ponto aparece (nil: não é de interação). fields: os campos do ponto.
	function self.lookOf(module: string, kind: string, fields: { [string]: any }?): Rules.Point?
		local spec = kinds[`{module}.{kind}`]
		return if spec then Rules.describe(kind, spec, fields or {}) else nil
	end

	-- O menu que o jogador está vendo (nil: nenhum).
	function self.menuOf(player: any): Rules.Menu?
		return sessions[player] and sessions[player].menu
	end

	-- A parte de um módulo: o que vai em ctx.interact. markers = ctx.markers do módulo.
	function self.forModule(module: string, markers: any)
		local specs: { [string]: Rules.Spec } = {}
		local api = { used = used }

		markers.onAdded(function(marker: any)
			local spec = specs[marker.kind]
			if spec then
				add(module, spec, marker)
			end
		end)
		markers.onRemoved(remove)
		markers.onChanged(function(marker: any)
			local entry = entries[marker.id]
			if entry then
				publish(entry)
				closeAll(entry, "core.interact.changed")
			end
		end)

		-- O que acontece quando alguém usa os pontos do tipo `kind`. Chame no init ou no start.
		function api.on(kind: string, spec: Rules.Spec)
			local problem = Rules.checkSpec(spec)
			if problem then
				error(`ctx.interact.on("{kind}"): {problem}`, 2)
			end
			if specs[kind] then
				error(`ctx.interact.on("{kind}"): já foi chamado`, 2)
			end
			specs[kind] = spec
			kinds[`{module}.{kind}`] = spec
			for _, marker in markers.get(kind) do
				add(module, spec, marker)
			end
		end

		function api.refresh(kind: string)
			for _, marker in markers.get(kind) do
				local entry = entries[marker.id]
				if entry then
					publish(entry)
					closeAll(entry, "core.interact.changed")
				end
			end
		end

		function api.close(player: any)
			local session = sessions[player]
			if session and session.entry.module == module then
				closeSession(player)
			end
		end

		return table.freeze(api)
	end

	net:handle("Use", self.use)
	net:handle("Choose", self.choose)
	net:on("Close", function(player: any, id: string)
		local session = sessions[player]
		if session and session.entry.marker.id == id then
			sessions[player] = nil
		end
	end)
	if options.net == nil then
		Players.PlayerRemoving:Connect(self.forget)
	end

	return self
end

return Interaction
