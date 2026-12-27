--!strict
-- Os dois apps do próprio celular: Perfil e Ajustes. As linhas de nível, VIP, profissão, cargo e som
-- de passos são de cada módulo, que as acrescenta com ctx.phone.section.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Apps = {}

local C = Style.Phone
local AVATAR = 92

type Settings = { sound: number, notify: boolean, notifySound: boolean }

-- change(nome, valor, gravar): muda uma configuração na hora; gravar manda ao servidor.
function Apps.register(ctx: Types.Context, settings: () -> Settings, change: (string, any, boolean) -> ())
	local me = Players.LocalPlayer

	ctx.phone.app({
		id = "perfil",
		name = "phone.app.profile",
		icon = "perfil",
		colors = C.profile,
		order = 10,
		draw = function(page: any)
			page.hero(150, C.profile)
			local top = page.block()
			Kit.box({ LayoutOrder = 1, Size = UDim2.fromOffset(1, 46) }, top)
			local photo = Kit.make("ImageLabel", {
				BackgroundColor3 = C.track,
				Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, me.UserId)}&w=150&h=150`,
				LayoutOrder = 2,
				Size = UDim2.fromOffset(AVATAR, AVATAR),
			}, top)
			Style.corner(photo, UDim.new(1, 0))
			Kit.make("UIStroke", {
				BorderStrokePosition = Enum.BorderStrokePosition.Inner,
				Color = C.card,
				Thickness = 4,
			}, photo)
			Kit.box({ LayoutOrder = 3, Size = UDim2.fromOffset(1, 5) }, top)
			local name = me:GetAttribute("ChatNick")
			Kit.text(top, if type(name) == "string" then name else me.DisplayName, 23, {
				FontFace = Style.FontBlack,
				LayoutOrder = 4,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			page.fill("topo", top)
		end,
	})

	-- Casamento muda esta linha quando existir.
	ctx.phone.section({
		app = "perfil",
		group = "dados",
		order = 40,
		draw = function(page: any, card: any)
			page.row(card, ctx.text("phone.profile.marital"), ctx.text("phone.profile.single"))
		end,
	})

	ctx.phone.app({
		id = "ajustes",
		name = "phone.app.settings",
		icon = "ajustes",
		colors = C.settings,
		order = 40,
		draw = function(page: any)
			page.title(ctx.text("phone.app.settings"))
		end,
	})
	ctx.phone.section({
		app = "ajustes",
		group = "som",
		order = 10,
		draw = function(page: any, card: any)
			page.slider(card, {
				name = ctx.text("phone.settings.sound"),
				value = settings().sound,
				changed = function(value: number)
					change("sound", value, false)
				end,
				done = function(value: number)
					change("sound", value, true)
				end,
			})
		end,
	})
	ctx.phone.section({
		app = "ajustes",
		group = "idioma",
		order = 30,
		draw = function(page: any, card: any)
			page.choice(card, {
				name = ctx.text("phone.settings.language"),
				list = { { "pt-br", "Português" }, { "en", "English" } },
				value = ctx.language(),
				pick = function(language: string)
					ctx.setLanguage(language)
				end,
			})
		end,
	})
	ctx.phone.section({
		app = "ajustes",
		group = "avisos",
		order = 40,
		draw = function(page: any, card: any)
			page.switch(card, {
				name = ctx.text("phone.settings.notify"),
				value = settings().notify,
				changed = function(on: boolean)
					change("notify", on, true)
				end,
			})
			page.switch(card, {
				name = ctx.text("phone.settings.notifySound"),
				value = settings().notifySound,
				changed = function(on: boolean)
					change("notifySound", on, true)
				end,
			})
		end,
	})
end

return Apps
