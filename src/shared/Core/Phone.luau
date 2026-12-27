--!strict
-- O celular (VOX-39), a parte que todo módulo usa: quem tem app, quem acrescenta linhas no app dos
-- outros e as notificações. O aparelho e as telas são do módulo Phone, que lê tudo daqui; sem ele,
-- registrar não dá erro, só não aparece. ctx.phone no cliente:
--
--   ctx.phone.app({ id = "banco", name = "eco.app", icon = "banco", colors = { cima, baixo }, order = 30,
--       draw = function(page) page.title(ctx.text("eco.app")) ... end })
--   ctx.phone.section({ app = "ajustes", group = "som", order = 20, draw = function(page, card) ... end })
--   ctx.phone.refresh("banco")            -- redesenha o app, se ele estiver aberto
--   ctx.phone.notify("texto", "banco", fn)  -- notificação no alto da tela; tocar chama fn e abre o app
--   ctx.phone.badge("mensagens", 3)       -- a bolinha vermelha no ícone (0 tira)
--   ctx.phone.open("mensagens")           -- abre o celular nesse app; ctx.phone.close() guarda
--
-- As peças que o draw recebe (page) estão em src/modules/Phone/Client/Kit.luau.

local Signal = require(script.Parent.Signal)

local Phone = {}

export type App = {
	id: string,
	name: string, -- chave de texto
	icon: string, -- um desenho de Shared.Icons
	colors: { Color3 }, -- em cima e embaixo
	order: number,
	draw: ((page: any) -> ())?, -- sem draw, o app é só o que os outros puseram nele
	module: string?,
}

-- Um pedaço dentro de um app. Quem usa o mesmo group divide o mesmo cartão.
export type Section = {
	app: string,
	group: string,
	order: number,
	draw: (page: any, card: any) -> (),
}

export type Notice = { text: string, app: string?, module: string?, run: (() -> ())? }

-- Começo do nome dos canais de conversa do celular (TextChannel). O Chat não mostra essas mensagens
-- na janela nem em balão.
Phone.CHANNEL = "VoxelCelular_"

Phone.changed = Signal.new() -- (id do app, ou nil para todos)
Phone.noticed = Signal.new() -- (Notice)
Phone.toggled = Signal.new() -- (aberto)
Phone.badged = Signal.new() -- () mudou alguma bolinha
Phone.asked = Signal.new() -- (id do app para abrir, ou nil para guardar o aparelho)
Phone.badges = {} :: { [string]: number }
Phone.isOpen = false
Phone.clock = nil :: (() -> number)? -- a hora do jogo (0 a 24), do módulo Time

local apps: { [string]: App } = {}
local sections: { Section } = {}

-- Os apps, na ordem da tela inicial.
function Phone.apps(): { App }
	local list = {}
	for _, app in apps do
		table.insert(list, app)
	end
	table.sort(list, function(a, b)
		return if a.order == b.order then a.id < b.id else a.order < b.order
	end)
	return list
end

function Phone.find(id: string?): App?
	return if id then apps[id] else nil
end

-- O app de um módulo ("Eco", ou "eco" como nas chaves de texto).
function Phone.ofModule(name: string?): App?
	if name then
		for _, app in Phone.apps() do
			if app.module and string.lower(app.module) == string.lower(name) then
				return app
			end
		end
	end
	return nil
end

-- Os cartões de um app: cada group é uma lista de pedaços, e o de menor order vem primeiro.
function Phone.groups(id: string): { { Section } }
	local mine = {}
	for _, section in sections do
		if section.app == id then
			table.insert(mine, section)
		end
	end
	table.sort(mine, function(a, b)
		return if a.order == b.order then a.group < b.group else a.order < b.order
	end)
	local list, places = {}, {}
	for _, section in mine do
		local place = places[section.group]
		if place == nil then
			place = {}
			places[section.group] = place
			table.insert(list, place)
		end
		table.insert(place, section)
	end
	return list
end

-- O módulo Phone avisa quando o aparelho abre e fecha.
function Phone.setOpen(open: boolean)
	if Phone.isOpen ~= open then
		Phone.isOpen = open
		Phone.toggled:Fire(open)
	end
end

function Phone.forModule(moduleName: string): any
	return {
		app = function(app: App)
			local other = apps[app.id]
			if other then
				error(`{moduleName}: o app "{app.id}" do celular já é do módulo {other.module}`, 2)
			end
			local own = table.clone(app)
			own.module = moduleName
			apps[app.id] = own
			Phone.changed:Fire(nil)
		end,
		section = function(section: Section)
			table.insert(sections, section)
			Phone.changed:Fire(section.app)
		end,
		refresh = function(id: string)
			Phone.changed:Fire(id)
		end,
		notify = function(text: string, app: string?, run: (() -> ())?)
			Phone.noticed:Fire({ text = text, app = app, module = moduleName, run = run })
		end,
		badge = function(id: string, count: number)
			local now = if count > 0 then count else nil
			if Phone.badges[id] ~= now then
				Phone.badges[id] = now
				Phone.badged:Fire()
			end
		end,
		open = function(id: string)
			Phone.asked:Fire(id)
		end,
		close = function()
			Phone.asked:Fire(nil)
		end,
		-- Só o módulo Time.
		clock = function(hour: () -> number)
			Phone.clock = hour
		end,
		isOpen = function(): boolean
			return Phone.isOpen
		end,
		toggled = Phone.toggled,
	}
end

return Phone
