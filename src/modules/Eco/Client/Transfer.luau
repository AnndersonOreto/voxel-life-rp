--!strict
-- A transferência pelo app Banco do celular: para quem, quanto e o resultado. O servidor confere
-- tudo, com as mesmas regras do /pay (também chega a quem está fora do jogo).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Transfer = {}

local C = Style.Phone
local NEAREST = 6 -- jogadores na lista, dos mais perto aos mais longe
local SHORT = 500 -- aparelho mais baixo que isto (celular deitado): teclas menores
local VANISH_ATTRIBUTE = "VoxelVanish"

type Person = { userId: number, name: string, note: string }

function Transfer.new(ctx: Types.Context, state: () -> Rules.Money?): any
	local me = Players.LocalPlayer
	local step: string? = nil -- "quem", "quanto" ou "pronto"; nil: a página do banco
	local query = ""
	local person: Person? = nil
	local amount = 0
	local busy = false
	local problem, result = "", ""

	local function reset()
		step, query, person, amount, busy, problem, result = nil, "", nil, 0, false, "", ""
	end
	local function money(value: number): string
		return Text.money(ctx.language(), value)
	end
	local function go(page: any, to: string?)
		step, problem = to, ""
		page.refresh()
	end

	local function describe(player: Player): Person
		local nick = player:GetAttribute("ChatNick")
		return {
			userId = player.UserId,
			name = if type(nick) == "string" then nick else player.DisplayName,
			note = `@{player.Name}`,
		}
	end

	-- Quem está na cidade, os mais perto primeiro. text: só quem combina com o que foi digitado.
	local function people(text: string): { Person }
		local lower = string.lower(text)
		local list = {}
		for _, player in Players:GetPlayers() do
			if player == me or player:GetAttribute(VANISH_ATTRIBUTE) then
				continue
			end
			local one = describe(player)
			local all = string.lower(`{one.name} {player.DisplayName} {player.Name}`)
			if lower == "" or string.find(all, lower, 1, true) then
				table.insert(list, {
					person = one,
					far = me:DistanceFromCharacter(
						if player.Character then player.Character:GetPivot().Position else Vector3.one * 1e6
					),
				})
			end
		end
		table.sort(list, function(a, b)
			return if a.far == b.far then a.person.name < b.person.name else a.far < b.far
		end)
		local found = {}
		for index = 1, math.min(#list, NEAREST) do
			found[index] = list[index].person
		end
		return found
	end

	local function drawWho(page: any)
		page.back(ctx.text("eco.app"), C.bank[2], function()
			reset()
			page.refresh()
		end)
		page.title(ctx.text("eco.app.transfer"))
		local search = page.card()
		local list: Frame? = nil
		local fill: () -> ()
		local function choose(one: Person)
			person, amount = one, 0
			go(page, "quanto")
		end
		-- O nome inteiro de alguém que não está aqui: o servidor procura.
		local function find(name: string)
			if busy then
				return
			end
			busy, problem = true, ""
			fill()
			task.spawn(function()
				local ok, reply = pcall(function()
					return ctx.net:invoke("Find", name)
				end)
				busy = false
				if step ~= "quem" then
					return
				elseif query ~= name then
					if list and list.Parent then
						fill()
					end
					return
				end
				if ok and type(reply) == "table" and reply.userId then
					choose({ userId = reply.userId, name = reply.name, note = `@{reply.name}` })
				else
					problem = if ok and type(reply) == "table" then reply.message else ctx.text("eco.err.read")
					fill()
				end
			end)
		end
		page.field(search, {
			hint = ctx.text("eco.app.transfer.hint"),
			value = query,
			changed = function(text: string)
				query = string.match(text, "^%s*(.-)%s*$") or ""
				problem = ""
				fill()
			end,
		})
		fill = function()
			if list then
				list:Destroy()
			end
			local card = page.card()
			list = card
			local found = people(query)
			for _, one in found do
				page.person(card, one, function()
					choose(one)
				end)
			end
			if query ~= "" then
				local name = query
				local label = if busy then "eco.app.near.none" else "eco.app.transfer.find"
				page.link(card, ctx.text(label, { name = name }), C.bank[2], function()
					find(name)
				end)
			elseif #found == 0 then
				page.row(card, ctx.text("eco.app.transfer.nobody"), "")
			end
			if problem ~= "" then
				page.note(card, problem, { color = C.bad })
			end
		end
		fill()
	end

	local function drawAmount(page: any, to: Person)
		local short = page.height < SHORT
		page.back(ctx.text("eco.app.transfer"), C.bank[2], function()
			if not busy then
				go(page, "quem")
			end
		end)
		page.person(page.card(), to)

		local card = page.card()
		local slot = page.slot(card, if short then 38 else 58)
		local field: TextBox = Instance.new("TextBox")
		field.AutoLocalize = false
		field.BackgroundTransparency = 1
		field.ClearTextOnFocus = false
		field.FontFace = Style.FontBlack
		field.Interactable = UserInputService.KeyboardEnabled -- no toque, só o teclado do app
		field.Name = "Valor"
		field.PlaceholderColor3 = C.muted
		field.PlaceholderText = money(0)
		field.Size = UDim2.fromScale(1, 1)
		field.TextColor3 = C.ink
		field.TextSize = if short then 28 else 34
		field.Parent = slot
		local note = page.note(card, "", { size = 11.5, center = true })

		local setButton: (string, boolean) -> ()
		-- Vazio quando é zero: assim o "0" da dica nunca entra no número digitado.
		local function written(): string
			return if amount == 0 then "" else money(amount)
		end
		local function show()
			local have = (state() or { bank = 0 }).bank
			local shown = written()
			if field.Text ~= shown then
				field.Text = shown
				field.CursorPosition = #shown + 1
			end
			field.TextColor3 = if amount > have then C.bad else C.ink
			if problem ~= "" then
				note(problem, C.bad)
			else
				local limit = money(ctx.config.transferLimit)
				note(ctx.text("eco.app.transfer.have", { amount = money(have), limit = limit }), C.muted)
			end
			if busy then
				setButton(ctx.text("eco.app.transfer.sending"), false)
			else
				setButton(ctx.text("eco.app.transfer.send", { amount = money(amount) }), amount > 0 and amount <= have)
			end
		end
		local function put(value: number)
			if not busy then
				amount, problem = value, ""
			end
			show()
		end
		local function send()
			if busy or amount <= 0 or amount > (state() or { bank = 0 }).bank then
				return
			end
			busy, problem = true, ""
			show()
			task.spawn(function()
				local ok, reply = pcall(function()
					return ctx.net:invoke("Pay", to.userId, amount)
				end)
				if step ~= "quanto" or person ~= to then
					busy = false
					return
				end
				busy = false
				local done = ok and type(reply) == "table" and reply.ok
				ctx.hud.sound(if done then "concluido" else "erro")
				if done then
					result = reply.message
					go(page, "pronto")
				else
					problem = if ok and type(reply) == "table" then reply.message else ctx.text("eco.err.transfer")
					ctx.phone.refresh("banco")
				end
			end)
		end
		local function keys()
			page.keypad(if short then 32 else 40, function(key: string)
				local digits = if amount == 0 then "" else string.format("%.0f", amount)
				put(Rules.typed(if key == "" then string.sub(digits, 1, -2) else digits .. key))
			end, short)
		end
		-- Deitado, o botão vem antes das teclas, para ficar sempre à vista.
		if short then
			setButton = page.button("", C.bank, send)
			keys()
		else
			keys()
			setButton = page.button("", C.bank, send)
		end
		field:GetPropertyChangedSignal("Text"):Connect(function()
			local typed = Rules.typed(field.Text)
			if typed ~= amount or field.Text ~= written() then
				put(typed)
			end
		end)
		field.Focused:Connect(function()
			task.defer(function()
				field.CursorPosition = #field.Text + 1
			end)
		end)
		field.FocusLost:Connect(function(enter: boolean)
			if enter then
				send()
			end
		end)
		show()
	end

	local function drawDone(page: any)
		local top = page.block(12)
		local function space(order: number, height: number)
			local empty = Instance.new("Frame")
			empty.BackgroundTransparency = 1
			empty.LayoutOrder = order
			empty.Size = UDim2.fromOffset(1, height)
			empty.Parent = top
		end
		space(1, if page.height < SHORT then 20 else 70)
		local circle = Instance.new("Frame")
		circle.BackgroundColor3 = C.switch
		circle.BorderSizePixel = 0
		circle.LayoutOrder = 2
		circle.Size = UDim2.fromOffset(84, 84)
		circle.Parent = top
		Style.corner(circle, UDim.new(1, 0))
		local holder = Instance.new("Frame")
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Size = UDim2.fromOffset(46, 46)
		holder.Parent = circle
		Icons.draw(holder, "certo", C.card)
		page.text(top, ctx.text("eco.app.transfer.done"), 22, {
			FontFace = Style.FontBlack,
			LayoutOrder = 3,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		page.note(top, result, { size = 14, center = true, order = 4, wide = true })
		space(5, 8)
		local function finish()
			reset()
			page.refresh()
		end
		page.up = finish
		page.button(ctx.text("eco.app.transfer.ok"), C.bank, finish)
	end

	return {
		reset = reset,
		-- Enquanto o jogador escolhe ou digita, o dinheiro mudar não redesenha a tela.
		typing = function(): boolean
			return step == "quem" or step == "quanto"
		end,
		open = function(page: any)
			go(page, "quem")
		end,
		-- Desenha a etapa atual. false: nenhuma, é a página do banco.
		draw = function(page: any): boolean
			if step == "quem" then
				drawWho(page)
			elseif step == "quanto" and person then
				drawAmount(page, person)
			elseif step == "pronto" then
				drawDone(page)
			else
				return false
			end
			return true
		end,
	}
end

return Transfer
