--!strict
-- O Tesouro da cidade (VOX-46): junta os impostos, aparece no painel da Prefeitura e no /treasury,
-- e nada o usa sozinho. Só o dono tira (para o banco de um jogador) ou põe.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)

local Treasury = {}

-- Do ponto na frente do quadro até a tela: o quadro da Prefeitura fica a 3,7 studs.
Treasury.SCREEN = CFrame.new(0, 1.95, -3.62)
Treasury.SCREEN_SIZE = Vector3.new(6.8, 3.7, 0.08)

export type Api = {
	now: () -> number,
	accountAsync: (target: any) -> (any, boolean?),
	cityAsync: (ctx: any, call: any) -> any,
}

function Treasury.new(ctx: any, api: Api)
	local self = {}
	local screens: { [string]: BasePart } = {} -- pelo id do ponto

	local function money(player: any, amount: number): string
		return Text.money(ctx.language(player), amount)
	end

	local function show()
		local city = ctx.data.city()
		for _, screen in screens do
			screen:SetAttribute(Rules.TREASURY_VALUE, if city then city.treasury else nil)
		end
	end

	-- Quanto há. nil: os dados da cidade ainda não carregaram.
	function self.get(): number?
		local city = ctx.data.city()
		return if city then city.treasury else nil
	end

	-- Põe (ou tira, com valor negativo). false: não tem o bastante, passou do teto ou sem dados.
	function self.change(amount: number): boolean
		local city = ctx.data.city()
		local after = if city then city.treasury + amount else -1
		if after < 0 or after > Rules.MAX then
			return false
		end
		city.treasury = after
		show()
		return true
	end

	local function describe(player: any): string
		local have = self.get()
		if have == nil then
			return ctx.text("eco.err.treasuryLoading", nil, player)
		end
		return ctx.text("eco.treasury", { amount = money(player, have) }, player)
	end

	ctx.commands.on("treasury", function(call)
		local other = api.cityAsync(ctx, call)
		if other == false then
			return
		end
		local ok, city = pcall(ctx.data.peekCityAsync, other)
		if not ok then
			ctx.log:warn("não deu para ler o Tesouro: %s", tostring(city))
			call.fail("eco.err.read")
		elseif city == nil and other == nil then
			call.fail("eco.err.treasuryLoading")
		else
			call.reply("eco.treasury", { amount = money(call.player, if city then city.treasury else 0) })
		end
	end)

	ctx.commands.on("treasury deposit", function(call)
		local amount = call.args.amount
		if self.get() == nil then
			call.fail("eco.err.treasuryLoading")
		elseif not self.change(amount) then
			call.fail("eco.err.ceiling", { amount = money(call.player, Rules.MAX) })
		else
			call.ok("eco.treasury.deposited", {
				amount = money(call.player, amount),
				left = money(call.player, self.get() :: number),
			})
		end
	end)

	ctx.commands.on("treasury withdraw", function(call)
		local amount, target = call.args.amount, call.args.target
		local account, online = api.accountAsync(target)
		if not account then
			call.fail(if account == nil then "eco.err.stranger" else "eco.err.lookup", { name = target.name })
			return
		end
		local reason = call.args.reason
		local operation: Rules.Operation = {
			account = Rules.BANK,
			n = amount,
			at = api.now(),
			key = "eco.entry.treasury",
			args = if reason then { reason = reason } else nil,
		}
		if Rules.apply(account, operation) then
			call.fail("eco.err.ceiling", { amount = money(call.player, Rules.MAX) })
			return
		end
		-- Sai do Tesouro primeiro (a leitura da conta demorou: confere o saldo agora) e volta se
		-- não chegar.
		if not self.change(-amount) then
			local have = self.get()
			if have == nil then
				call.fail("eco.err.treasuryLoading")
			else
				call.fail("eco.err.treasury", { amount = money(call.player, have) })
			end
			return
		end
		local ok, problem = ctx.data.sendAsync("player", target.userId, operation, {
			notice = { key = "eco.notice.treasury", args = { amount = { money = amount } } },
		})
		if not ok then
			self.change(amount)
			ctx.log:warn("o Tesouro não conseguiu pagar %s: %s", target.name, tostring(problem))
			call.fail("eco.err.staff")
			return
		end
		call.ok("eco.treasury.withdrawn", {
			amount = money(call.player, amount),
			name = target.name,
			left = money(call.player, self.get() or 0),
		})
		if not online then
			call.reply("eco.staff.later", { name = target.name })
		end
	end)

	-- O painel do saguão e o tesoureiro da sala do Tesouro.
	function self.start()
		local function hang(point: any)
			if point.kind ~= "painel_tesouro" then
				return
			end
			local screen = Instance.new("Part")
			screen.Name = "TelaDoTesouro"
			screen.Anchored = true
			screen.CanCollide, screen.CanQuery, screen.CanTouch = false, false, false
			screen.CastShadow = false
			screen.Transparency = 1
			screen.Size = Treasury.SCREEN_SIZE
			screen.CFrame = point.part.CFrame * Treasury.SCREEN
			screen.Parent = workspace
			CollectionService:AddTag(screen, Rules.TREASURY_TAG)
			screens[point.id] = screen
		end
		for _, point in ctx.markers.get("painel_tesouro") do
			hang(point)
		end
		-- A staff mudou, criou ou apagou o ponto dentro do jogo: a tela vai junto.
		ctx.markers.onAdded(function(point: any)
			hang(point)
			show()
		end)
		ctx.markers.onRemoved(function(point: any)
			if screens[point.id] then
				screens[point.id]:Destroy()
				screens[point.id] = nil
			end
		end)
		ctx.markers.onChanged(function(point: any)
			if screens[point.id] then
				screens[point.id].CFrame = point.part.CFrame * Treasury.SCREEN
			end
		end)
		ctx.data.onCityReady(show)
		ctx.interact.on("painel_tesouro", {
			style = "botao",
			action = "eco.point.treasury",
			icon = "🏛️",
			offset = CFrame.new(0, 0, -2.6),
			use = describe,
		})
		ctx.interact.on("tesouro", {
			style = "npc",
			title = "eco.point.treasurer",
			icon = "🏛️",
			look = { camisa = "branco", colete = "verde", gravata = "latao" },
			-- Atrás da mesa, ao lado da cadeira, de frente para quem entra.
			offset = CFrame.new(-2.7, 0, -8.6) * CFrame.Angles(0, math.pi, 0),
			reach = 13,
			use = describe,
		})
	end

	return self
end

return Treasury
