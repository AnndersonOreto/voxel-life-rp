--!strict
-- Textos dos módulos a partir do Locale do manifesto. {nome} é trocado pelo valor.
-- A localização completa (idioma do jogador, tabela do Roblox) vem no VOX-7.

local Types = require(script.Parent.Types)

local DEFAULT_LANGUAGE = "pt-br"

local Text = {}

Text.DEFAULT_LANGUAGE = DEFAULT_LANGUAGE

-- Troca {nome} pelos valores. Um {nome} sem valor fica como está.
function Text.fill(template: string, args: { [string]: any }?): string
	if args == nil then
		return template
	end
	local filled = string.gsub(template, "{(%w+)}", function(name: string): string
		local value = args[name]
		return if value ~= nil then tostring(value) else `\{{name}\}`
	end)
	return filled
end

-- Texto de uma chave no idioma pedido (padrão: pt-br). Sem texto, devolve a própria chave.
function Text.get(manifest: Types.Manifest, key: string, args: { [string]: any }?, language: string?): string
	local locale = manifest.Locale and manifest.Locale[language or DEFAULT_LANGUAGE]
	local template = (locale and locale[key]) or key
	return Text.fill(template, args)
end

-- Função pronta para o ctx.text de um módulo.
function Text.forManifest(manifest: Types.Manifest): (key: string, args: { [string]: any }?) -> string
	return function(key: string, args: { [string]: any }?): string
		return Text.get(manifest, key, args)
	end
end

return Text
