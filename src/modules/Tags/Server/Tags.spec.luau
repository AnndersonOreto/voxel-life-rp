--!strict
-- Testes das tags: a ordem e as cores das etiquetas, e a tag especial da staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Marks = require(ReplicatedStorage.Modules.Chat.Marks)
	local Jobs = require(ReplicatedStorage.Shared.Jobs)
	local Text = require(ReplicatedStorage.Shared.Core.Text)
	local chatManifest: any = require(ReplicatedStorage.Modules.Chat)
	local manifest = require(ReplicatedStorage.Modules.Tags)

	t.describe("etiquetas", function()
		local function kinds(attributes: { [string]: any }, order: string): string
			local player = {
				GetAttribute = function(_self: any, name: string): any
					return attributes[name]
				end,
			}
			local list = {}
			for _, mark in Marks.of(player, order) do
				table.insert(list, mark.kind)
			end
			return table.concat(list, " ")
		end
		local all = { ChatStaff = "moderador", ChatVip = true, ChatJob = "medico", ChatTag = "Streamer" }

		t.test("na ordem do Config, e quem fica de fora não aparece", function()
			expect.equal(kinds(all, chatManifest.Config.tagOrder), "staff job tag vip")
			expect.equal(kinds(all, "vip, staff"), "vip staff")
			expect.equal(kinds(all, "vip,nada"), "vip")
			expect.equal(kinds({}, chatManifest.Config.tagOrder), "")
		end)

		t.test("cada profissão tem cor própria e nome nos dois idiomas", function()
			local catalog = Text.load(ReplicatedStorage.Shared.Lang)
			local used: { [string]: string } = {}
			for id, color in Jobs.Colors do
				local mark = Marks.job(id)
				expect.equal(mark.color, color)
				expect.equal(used[color:ToHex()], nil)
				used[color:ToHex()] = id
				for _, language in Text.LANGUAGES do
					expect.truthy(catalog[language][mark.key :: string])
				end
			end
			expect.truthy(Jobs.Colors[Jobs.NONE])
		end)
	end)

	t.describe("/tag", function()
		local function setup()
			local Tags = Helpers.requireFresh(script.Parent)
			local shown: { [any]: string? } = {}
			local ctx: any = Helpers.makeContext(manifest, {
				getModule = function(): any
					return {
						setTag = function(player: any, text: string?)
							shown[player] = text
						end,
						filter = function(text: string): string?
							return if string.find(text, "ruim") then "####" else text
						end,
					}
				end,
			})
			local ana = Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
			local bia = Helpers.fakePlayer({ UserId = 2, Name = "Bia" })
			Tags.services = {
				playerOf = function(userId: number): any?
					return if userId == 1 then ana elseif userId == 2 then bia else nil
				end,
			}
			ctx.perms.ranks[1] = { 80 }
			Tags.init(ctx)
			local function run(path: string, userId: number, text: string?): string
				local args = { target = { userId = userId, name = "Bia" }, text = text }
				return ctx.commands.run(ana, path, args)[1].key
			end
			return ctx, bia, shown, run
		end

		t.test("dá, filtra, espera um minuto e tira", function()
			local ctx, bia, shown, run = setup()
			expect.equal(run("tag set", 2, "a"), "tags.err.invalid")
			expect.equal(run("tag set", 2, "<b>oi</b>"), "tags.err.invalid")
			expect.equal(run("tag set", 2, string.rep("a", 17)), "tags.err.invalid")
			expect.equal(run("tag set", 2, "tag ruim"), "tags.err.filtered")
			expect.equal(run("tag set", 2, "Streamer"), "tags.err.wait")
			ctx.guard.now += 61
			expect.equal(run("tag set", 2, " Streamer "), "tags.set")
			expect.equal(shown[bia], "Streamer")
			expect.equal(ctx.data.global(bia).text, "Streamer")
			expect.equal(run("tag reset", 2), "tags.reset")
			expect.equal(shown[bia], nil)
			expect.equal(ctx.data.global(bia).text, "")
		end)

		t.test("não mexe em cargo igual ou maior nem em quem não está aqui", function()
			local ctx, _, shown, run = setup()
			expect.equal(run("tag set", 9, "Streamer"), "tags.err.notHere")
			ctx.perms.ranks[2] = { 80 }
			expect.equal(run("tag set", 2, "Streamer"), "tags.err.rank")
			expect.equal(run("tag reset", 2), "tags.err.rank")
			expect.equal(next(shown), nil)
		end)

		t.test("a tag salva volta ao entrar, se o filtro ainda aceitar", function()
			local ctx, bia, shown = setup()
			ctx.data.global(bia).text = "Streamer"
			ctx.data.ready:Fire(bia)
			task.wait()
			expect.equal(shown[bia], "Streamer")
			shown[bia] = nil
			ctx.data.global(bia).text = "ruim demais"
			ctx.data.ready:Fire(bia)
			task.wait()
			expect.equal(shown[bia], nil)
		end)
	end)
end
