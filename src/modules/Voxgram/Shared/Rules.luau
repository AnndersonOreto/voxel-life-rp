--!strict
-- Regras do Voxgram, sem estado.

local Rules = {}

Rules.CAPTION = 120 -- letras da legenda
Rules.FILTER_SECONDS = 60 -- entre dois textos mandados ao filtro (regra do Roblox)
Rules.MAX_LIKED = 400 -- curtidas lembradas por jogador
Rules.WIDTH, Rules.HEIGHT = 272, 226 -- a foto no celular: a mesma forma do visor da câmera
Rules.PERIODS = { "dia", "tarde", "noite" }

-- A parte da tela que estava no visor. r: largura / altura da tela; y e h: onde começa e quanto
-- ocupa, em partes da altura. No meio da largura.
export type View = { r: number, y: number, h: number }

-- Como fica gravado (nomes curtos: o DataStore tem limite de tamanho).
export type Post = {
	id: number,
	u: number, -- autor
	n: string, -- nome do autor
	t: number, -- quando
	l: number, -- curtidas
	c: string?, -- legenda, já filtrada
	p: string?, -- lugar
	s: string?, -- dia, tarde ou noite (para a cena); sem isto e sem imagem, é só texto
	a: number?, -- imagem
	v: View?,
}

-- Como o cliente recebe.
export type Shown = {
	id: number,
	userId: number,
	name: string,
	at: number,
	likes: number,
	liked: boolean,
	caption: string?,
	place: string?,
	period: string?,
	asset: number?,
	view: View?,
}

-- Uma publicação sem foto nem cena.
function Rules.onlyText(post: any): boolean
	return post.asset == nil and post.period == nil
end

-- A legenda pronta para o filtro ("" sem legenda), ou nil se não serve.
function Rules.caption(value: any): string?
	if type(value) ~= "string" then
		return nil
	end
	local clean = string.gsub(value, "%c", " ")
	clean = string.gsub(clean, "%s+", " ")
	clean = string.match(clean, "^%s*(.-)%s*$") or ""
	local length = utf8.len(clean)
	return if length and length <= Rules.CAPTION then clean else nil
end

function Rules.view(value: any): View?
	if type(value) ~= "table" then
		return nil
	end
	local r, y, h = value.r, value.y, value.h
	for _, number in { r, y, h } :: { any } do
		if type(number) ~= "number" or number ~= number then
			return nil
		end
	end
	if type(r) ~= "number" or type(y) ~= "number" or type(h) ~= "number" then
		return nil
	end
	if r < 0.3 or r > 5 or h < 0.1 or h > 1 or y < 0 or y + h > 1.001 then
		return nil
	end
	local function round(number: number): number
		return math.round(number * 1000) / 1000
	end
	return { r = round(r), y = round(y), h = round(h) }
end

-- Põe a mais nova na frente e tira as que passam do limite.
function Rules.add(list: { Post }, post: Post, max: number)
	table.insert(list, 1, post)
	while #list > max do
		table.remove(list)
	end
end

function Rules.find(list: { Post }, id: number): (Post?, number?)
	for index, post in list do
		if post.id == id then
			return post, index
		end
	end
	return nil, nil
end

-- Soma as curtidas novas. changes: id -> quantas a mais (ou a menos).
function Rules.count(list: { Post }, changes: { [number]: number })
	for _, post in list do
		local change = changes[post.id]
		if change then
			post.l = math.max(0, post.l + change)
		end
	end
end

-- Guarda ou tira a curtida. Devolve quanto a contagem muda (0 se já estava assim).
function Rules.like(liked: { [string]: boolean }, id: number, on: boolean): number
	local key = tostring(id)
	if (liked[key] == true) == on then
		return 0
	end
	liked[key] = if on then true else nil
	local count, oldest = 0, math.huge
	for other in liked do
		count += 1
		oldest = math.min(oldest, tonumber(other) or 0)
	end
	if count > Rules.MAX_LIKED then
		liked[tostring(oldest)] = nil
	end
	return if on then 1 else -1
end

-- "há 12 min": a chave de texto e o número.
function Rules.ago(seconds: number): (string, number)
	if seconds < 60 then
		return "voxgram.ago.now", 0
	elseif seconds < 3600 then
		return "voxgram.ago.minutes", seconds // 60
	elseif seconds < 86400 then
		return "voxgram.ago.hours", seconds // 3600
	end
	return "voxgram.ago.days", seconds // 86400
end

return Rules
