--!strict
-- Regras das mensagens, sem estado.

local Rules = {}

Rules.LENGTH = 200 -- letras de uma mensagem (o limite do Roblox)
Rules.NAME_MIN, Rules.NAME_MAX = 2, 24 -- nome de um grupo
Rules.NAME_SECONDS = 60 -- entre dois nomes mandados ao filtro (regra do Roblox)

export type Talk = {
	id: string,
	direct: boolean,
	name: string, -- só nos grupos
	owner: number,
	members: { number }, -- quem entrou primeiro vem antes
}

-- O nome do grupo pronto, ou nil se não serve.
function Rules.name(text: string): string?
	local clean = string.gsub(text, "%c", " ")
	clean = string.gsub(clean, "%s+", " ")
	clean = string.match(clean, "^%s*(.-)%s*$") or ""
	local length = utf8.len(clean)
	return if length and length >= Rules.NAME_MIN and length <= Rules.NAME_MAX then clean else nil
end

-- Os UserIds que o cliente mandou, sem repetir, sem lixo e sem quem já está. nil se vieram demais.
function Rules.ids(sent: { any }, except: { number }, max: number): { number }?
	local list = {}
	for _, id in sent do
		if type(id) ~= "number" or id % 1 ~= 0 then
			return nil
		end
		if not table.find(list, id) and not table.find(except, id) then
			table.insert(list, id)
			if #list > max then
				return nil
			end
		end
	end
	return list
end

-- Quem escreve e quem lê precisam estar na conversa.
function Rules.reaches(talk: Talk?, sender: number, recipient: number): boolean
	return talk ~= nil and table.find(talk.members, sender) ~= nil and table.find(talk.members, recipient) ~= nil
end

return Rules
