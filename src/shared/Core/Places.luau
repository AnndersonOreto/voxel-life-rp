--!strict
-- O lugar dos pontos das mecânicas mudado dentro do jogo (VOX-127): o que servidor e cliente têm
-- em comum. Regras puras, sem serviços.
--
-- Um lugar é { x, y, z, yaw } (yaw em graus). O que a staff mudou fica num documento só, no
-- DataStore "Pontos" (chave "lugares"):
--   points[id] = { at = lugar?, base = lugar?, made = { module, kind }?, gone = true? }
--     at    onde o ponto está agora
--     base  onde ele estava no mapa quando mudou: se o mapa mudou depois disso, vale o mapa
--     made  o ponto nasceu no jogo (não existe no mapa)
--     gone  o ponto do mapa foi apagado
--   history = as últimas mudanças, a mais nova por último, com o antes e o depois de cada ponto.

local Types = require(script.Parent.Types)

local Places = {}

Places.NAME = "PointEditor" -- pasta dos remotes
Places.HISTORY = 40 -- mudanças que dá para desfazer
Places.MAX_CHANGES = 60 -- pontos por vez
Places.MAX_MADE = 300 -- pontos criados no jogo
Places.REACH = 3000 -- do centro do mapa, para cada lado
Places.LOW, Places.HIGH = -60, 1200

Places.REMOTES = {
	-- Tudo o que a pessoa pode editar: { points, kinds, last } (nil: não pode editar nada).
	List = { kind = "function", args = {}, rateLimit = { limit = 6, per = 5 } },
	-- Salva: lista de { id, at } | { id, gone = true } | { module, kind, at }. Devolve { problem? } e a
	-- lista nova.
	Save = { kind = "function", args = { "table" }, rateLimit = { limit = 4, per = 5 } },
	-- Desfaz a mudança salva de número n (só a última).
	Undo = { kind = "function", args = { "integer" }, rateLimit = { limit = 4, per = 5 } },
	-- Saiu do modo de edição.
	Leave = { kind = "event", from = "client", args = {} },
	-- Abre o modo de edição (/pontos edit).
	Open = { kind = "event", from = "server" },
	-- Outra pessoa mudou os pontos.
	Changed = { kind = "event", from = "server" },
} :: { [string]: Types.RemoteSpec }

export type Place = { x: number, y: number, z: number, yaw: number }
export type Snap = {
	at: Place?,
	base: Place?,
	made: { module: string, kind: string }?,
	gone: boolean?,
}
export type Change = { id: string, module: string, kind: string, before: Snap?, after: Snap? }
export type Entry = { n: number, time: number, by: number, byName: string, changes: { Change } }
export type Doc = { points: { [string]: Snap }, history: { Entry }, seq: number }

local function round(value: number, step: number): number
	return math.round(value / step) * step
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < 1e6
end

function Places.toCFrame(place: Place): CFrame
	return CFrame.new(place.x, place.y, place.z) * CFrame.Angles(0, math.rad(place.yaw), 0)
end

function Places.fromCFrame(frame: CFrame): Place
	local look = frame.LookVector
	return {
		x = round(frame.X, 0.01),
		y = round(frame.Y, 0.01),
		z = round(frame.Z, 0.01),
		yaw = round(math.deg(math.atan2(-look.X, -look.Z)), 0.1),
	}
end

-- Confere e copia um lugar vindo do cliente ou do banco. nil se não serve.
function Places.clean(place: any): Place?
	if type(place) ~= "table" then
		return nil
	end
	local x, y, z, yaw = place.x, place.y, place.z, place.yaw
	if not (finite(x) and finite(y) and finite(z) and finite(yaw)) then
		return nil
	end
	if math.max(math.abs(x), math.abs(z)) > Places.REACH or y < Places.LOW or y > Places.HIGH then
		return nil
	end
	return { x = round(x, 0.01), y = round(y, 0.01), z = round(z, 0.01), yaw = round((yaw + 180) % 360 - 180, 0.1) }
end

-- O mesmo lugar (com a folga do arredondamento)?
function Places.same(a: Place?, b: Place?): boolean
	if a == nil or b == nil then
		return a == b
	end
	local turn = math.abs((a.yaw - b.yaw + 180) % 360 - 180)
	return math.abs(a.x - b.x) < 0.05 and math.abs(a.y - b.y) < 0.05 and math.abs(a.z - b.z) < 0.05 and turn < 0.3
end

function Places.distance(a: Place, b: Place): number
	return Vector3.new(a.x - b.x, a.y - b.y, a.z - b.z).Magnitude
end

-- O documento do banco, sem o que estiver estragado.
function Places.read(value: any): Doc
	local doc: Doc = { points = {}, history = {}, seq = 0 }
	if type(value) ~= "table" then
		return doc
	end
	for id, snap in if type(value.points) == "table" then value.points else {} do
		if type(id) == "string" and type(snap) == "table" then
			local made = snap.made
			local kept: Snap = {
				at = Places.clean(snap.at),
				base = Places.clean(snap.base),
				made = if type(made) == "table"
						and type(made.module) == "string"
						and type(made.kind) == "string"
					then { module = made.module, kind = made.kind }
					else nil,
				gone = if snap.gone == true then true else nil,
			}
			if kept.at or kept.gone then
				doc.points[id] = kept
			end
		end
	end
	doc.history = if type(value.history) == "table" then value.history else {}
	doc.seq = if type(value.seq) == "number" then value.seq else 0
	return doc
end

-- Aplica mudanças ({ id, module, kind, after }) e guarda o antes de cada uma, para desfazer.
function Places.write(doc: Doc, changes: { any }, who: { id: number, name: string }, time: number): Entry
	doc.seq += 1
	local entry: Entry = { n = doc.seq, time = time, by = who.id, byName = who.name, changes = {} }
	for _, change in changes do
		table.insert(entry.changes, {
			id = change.id,
			module = change.module,
			kind = change.kind,
			before = doc.points[change.id],
			after = change.after,
		})
		doc.points[change.id] = change.after
	end
	table.insert(doc.history, entry)
	while #doc.history > Places.HISTORY do
		table.remove(doc.history, 1)
	end
	return entry
end

-- Desfaz a última mudança, se ela ainda for a de número n. Devolve a mudança desfeita ou nil.
function Places.undo(doc: Doc, n: number): Entry?
	local last = doc.history[#doc.history]
	if last == nil or last.n ~= n then
		return nil
	end
	for index = #last.changes, 1, -1 do
		local change = last.changes[index]
		doc.points[change.id] = change.before
	end
	table.remove(doc.history)
	return last
end

function Places.madeCount(doc: Doc): number
	local count = 0
	for _, snap in doc.points do
		if snap.made then
			count += 1
		end
	end
	return count
end

return Places
