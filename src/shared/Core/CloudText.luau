--!strict
-- Textos da tabela de localização do Roblox (Creator Hub → Localization), por cima dos
-- textos do código. Funciona no servidor e no cliente.
--
-- O tradutor de cada idioma é buscado sem travar o início: até ele chegar (ou se a busca
-- falhar), vale o texto do código. reload() busca de novo (/lang reload).

local LocalizationService = game:GetService("LocalizationService")

local Text = require(script.Parent.Text)
local Types = require(script.Parent.Types)

local CloudText = {}

export type Options = {
	-- Troca o LocalizationService (testes).
	service: any?,
}

function CloudText.new(options: Options?): Types.TextSource
	local service = (options and options.service) or LocalizationService
	local translators: { [string]: any } = {}

	local function load(): (boolean, string?)
		local failures = {}
		for language, localeId in Text.ROBLOX_LOCALE do
			local ok, translator = pcall(function()
				return service:GetTranslatorForLocaleAsync(localeId)
			end)
			if ok and translator then
				translators[language] = translator
			else
				table.insert(failures, `{language}: {tostring(translator)}`)
			end
		end
		if #failures > 0 then
			table.sort(failures)
			return false, "tabela de localização indisponível (" .. table.concat(failures, "; ") .. ")"
		end
		return true, nil
	end

	task.spawn(load)

	return {
		format = function(language: string, key: string, args: { [string]: string }): string?
			local translator = translators[language]
			if translator == nil then
				return nil
			end
			local ok, text = pcall(translator.FormatByKey, translator, key, args)
			return if ok then text else nil
		end,
		reload = load,
	}
end

return CloudText
