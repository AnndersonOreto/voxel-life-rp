--!strict
-- As etiquetas de um jogador (cargo, profissão, tag especial e VIP), com texto e cor. O chat e
-- o módulo Tags leem daqui: a ordem e as cores são as mesmas nos dois.
--
-- Uma etiqueta nova (ex.: Presidente) entra em MARKS com um nome, e o nome entra no tagOrder do
-- Config do Chat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Style = require(ReplicatedStorage.Shared.Style)

local Marks = {}

-- key: chave de texto. text: texto pronto, já filtrado.
export type Mark = { kind: string, key: string?, text: string?, color: Color3 }

function Marks.job(id: string): Mark
	return { kind = "job", key = `core.job.{id}`, color = Jobs.Colors[id] or Style.Colors.primary }
end

local RANK_COLORS = {
	ajudante = Style.Colors.ok,
	moderador = Style.Colors.level,
	coordenador = Style.Colors.warn,
	administrador = Style.Colors.staff,
	dono = Style.Colors.xp,
} :: { [string]: Color3 }

-- Do maior cargo ao menor.
local RANK_ORDER = { "dono", "administrador", "coordenador", "moderador", "ajudante" }

local MARKS = {
	staff = function(player: any): Mark?
		local rank = player:GetAttribute("ChatStaff")
		if type(rank) ~= "string" then
			return nil
		end
		return { kind = "staff", key = `chat.tag.{rank}`, color = RANK_COLORS[rank] or Style.Colors.staff }
	end,
	job = function(player: any): Mark?
		local job = player:GetAttribute("ChatJob")
		if type(job) ~= "string" then
			return nil
		end
		return Marks.job(job)
	end,
	tag = function(player: any): Mark?
		local text = player:GetAttribute("ChatTag")
		return if type(text) == "string" then { kind = "tag", text = text, color = Style.Colors.tag } else nil
	end,
	vip = function(player: any): Mark?
		return if player:GetAttribute("ChatVip")
			then { kind = "vip", key = "chat.tag.vip", color = Style.Colors.vip }
			else nil
	end,
} :: { [string]: (player: any) -> Mark? }

-- order: nomes separados por vírgula. Quem fica de fora não aparece.
function Marks.of(player: any, order: string): { Mark }
	local list = {}
	for kind in string.gmatch(order, "%a+") do
		local make = MARKS[kind]
		local mark = make and make(player)
		if mark then
			table.insert(list, mark)
		end
	end
	return list
end

-- Uma etiqueta só, para a lista de jogadores: o cargo ou, em quem não é staff, o VIP.
function Marks.main(player: any): Mark?
	return MARKS.staff(player) or MARKS.vip(player)
end

-- A posição do cargo da staff (1 = o maior), ou nil em quem não é staff.
function Marks.rank(player: any): number?
	local rank = player:GetAttribute("ChatStaff")
	if type(rank) ~= "string" then
		return nil
	end
	return table.find(RANK_ORDER, rank) or #RANK_ORDER + 1
end

return Marks
