--!strict
-- Runtime do Outfit no servidor: o corpo padrão de quem nasce e o uniforme de quem trabalha.
-- Só o servidor veste; o jogador apenas usa o vestiário, e a regra do uniforme decide.
--
-- Para os outros módulos (as profissões):
--   Outfit.define("medico", { title = "...", shirt = "ciano", ... })  -- veja Shared/Uniforms
--   Outfit.rule("medico", function(player) return ... end)            -- quem pode vestir
--   Outfit.wear(player, "medico") · Outfit.remove(player)             -- entrou e saiu do serviço
--   Outfit.current(player)                                            -- nome do uniforme ou nil
--   Outfit.Changed(player, nome ou nil)                               -- evento
--
-- O uniforme continua depois de morrer e renascer, até alguém chamar remove. Não é salvo:
-- quem troca de cidade chega com a própria roupa e o módulo da profissão veste de novo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pieces = require(script.Pieces)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Uniforms = require(ReplicatedStorage.Modules.Outfit.Uniforms)

local Outfit = {}

type Rule = (player: any) -> boolean

-- Evento público: Changed(player, uniforme ou nil).
Outfit.Changed = Signal.new()

-- O que mexe no Roblox de verdade (os testes trocam).
Outfit.services = {
	applyRules = function(humanoid: any, rules: any)
		humanoid:ApplyAvatarRulesAsync(rules)
	end,
	applyDescription = function(humanoid: any, description: HumanoidDescription)
		humanoid:ApplyDescriptionAsync(description)
	end,
	appliedDescription = function(humanoid: any): HumanoidDescription
		return humanoid:GetAppliedDescription()
	end,
}

-- Com uniforme ficam só o cabelo e o que vai no rosto; o resto da roupa sai.
local KEPT = {
	[Enum.AccessoryType.Hair] = true,
	[Enum.AccessoryType.Face] = true,
	[Enum.AccessoryType.Eyebrow] = true,
	[Enum.AccessoryType.Eyelash] = true,
}

-- Cabeças invisíveis da loja do Roblox. De uniforme (sem a máscara ou o chapéu que ia no
-- lugar) a pessoa ficaria sem cabeça, então entra a cabeça padrão.
local HEADLESS = { [134082579] = true, [15093053680] = true }

type State = {
	character: Model?, -- o personagem em que o corpo padrão já entrou
	base: HumanoidDescription?, -- a aparência dele com a própria roupa
	shown: string?, -- uniforme que está no corpo agora
	working: boolean?,
	again: boolean?,
}

local context: Types.Context
local uniforms: { [string]: Uniforms.Uniform } = {}
local rules: { [string]: Rule } = {}
local worn: { [any]: string } = {} -- o que cada um deve estar vestindo
local states: { [any]: State } = {}

-- As regras do Roblox para o corpo: R15, um tamanho e um formato só. O -1 mantém o que é do
-- jogador (rosto, cabelo, roupa) e o 0 troca pela peça padrão.
function Outfit.bodyRules(config: any): any
	local one, zero = NumberRange.new(1), NumberRange.new(0)
	local bulky = if config.bulkyAccessories then -1 else 0
	return {
		AvatarRules = {
			AvatarBodyRules = if config.standardBody
				then {
					AvatarType = Enum.GameAvatarType.R15,
					BuildMode = Enum.AvatarSettingsBuildMode.CustomBuild,
					CustomBuildHeight = one,
					CustomBuildWidth = one,
					CustomBuildHead = one,
					CustomBuildBodyType = zero,
					CustomBuildProportions = zero,
					TorsoOverride = 0,
					LeftArmOverride = 0,
					RightArmOverride = 0,
					LeftLegOverride = 0,
					RightLegOverride = 0,
				}
				else nil,
			AvatarAccessoryRules = {
				BackAccessoryOverride = bulky,
				FrontAccessoryOverride = bulky,
				ShoulderAccessoryOverride = bulky,
				WaistAccessoryOverride = bulky,
				EnableSound = false,
				EnableSpawnEffects = false,
				EnableVFX = false,
			},
		},
	}
end

-- A aparência do jogador com as cores do uniforme no lugar da roupa dele.
function Outfit.describe(base: HumanoidDescription, uniform: Uniforms.Uniform): HumanoidDescription
	local world = Style.World :: { [string]: Color3 }
	local description = base:Clone()
	local kept = {}
	for _, accessory in description:GetAccessories(true) do
		if KEPT[accessory.AccessoryType] then
			table.insert(kept, accessory)
		end
	end
	description:SetAccessories(kept, true)
	description.Shirt, description.Pants, description.GraphicTShirt = 0, 0, 0
	if HEADLESS[description.Head] then
		description.Head = 0
	end
	description.TorsoColor = world[uniform.shirt]
	local arm = if uniform.shortSleeves then base.HeadColor else world[uniform.coat or uniform.shirt]
	description.LeftArmColor, description.RightArmColor = arm, arm
	description.LeftLegColor, description.RightLegColor = world[uniform.pants], world[uniform.pants]
	return description
end

local function stateOf(player: any): State
	local state = states[player]
	if state == nil then
		state = {}
		states[player] = state
	end
	return state
end

-- Uma passada: põe o corpo padrão num personagem novo e deixa a roupa como deve estar.
local function update(player: any, state: State)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character == nil or humanoid == nil then
		return
	end
	if state.character ~= character then
		local ok, problem = pcall(Outfit.services.applyRules, humanoid, Outfit.bodyRules(context.config))
		if not ok then
			context.log:warn("corpo padrão de %s: %s", player.Name, tostring(problem))
		end
		if player.Character ~= character then
			return -- nasceu de novo enquanto esperava; a próxima passada cuida
		end
		local base = Outfit.services.appliedDescription(humanoid)
		-- A profundidade do corpo é a única medida que as regras do Roblox não acertam.
		if context.config.standardBody and base.DepthScale ~= 1 then
			base.DepthScale = 1
			pcall(Outfit.services.applyDescription, humanoid, base)
			if player.Character ~= character then
				return
			end
		end
		state.character = character
		state.base = base
		state.shown = nil
	end
	local base = state.base
	local name = worn[player]
	if base == nil or state.shown == name then
		return
	end
	local uniform = if name then uniforms[name] else nil
	local description = if uniform then Outfit.describe(base, uniform) else base
	local ok, problem = pcall(Outfit.services.applyDescription, humanoid, description)
	if not ok then
		context.log:warn("roupa de %s: %s", player.Name, tostring(problem))
	end
	if player.Character ~= character then
		return
	end
	if uniform then
		Pieces.attach(character, uniform, base.HeadColor)
	else
		Pieces.clear(character)
	end
	state.shown = name
end

-- Deixa o personagem como deve estar. Um de cada vez por jogador: se algo mudou no meio
-- (trocou de roupa, renasceu), passa de novo.
function Outfit.refresh(player: any)
	local state = stateOf(player)
	if state.working then
		state.again = true
		return
	end
	state.working = true
	repeat
		state.again = false
		local ok, problem = pcall(update, player, state)
		if not ok then
			context.log:error("aparência de %s: %s", player.Name, tostring(problem))
		end
	until not state.again
	state.working = false
end

-- Declara um uniforme (o módulo da profissão, no init). Troca um que já existe.
function Outfit.define(name: string, uniform: Uniforms.Uniform)
	local problem = Uniforms.check(uniform)
	if problem then
		error(`uniforme "{name}": {problem}`, 2)
	end
	uniforms[name] = uniform
end

-- Quem pode vestir este uniforme. Sem regra, só a staff com outfit.any.
function Outfit.rule(name: string, rule: Rule)
	rules[name] = rule
end

function Outfit.canWear(player: any, name: string): boolean
	if uniforms[name] == nil then
		return false
	end
	local rule = rules[name]
	return (rule ~= nil and rule(player) == true) or context.perms.has(player, "outfit.any")
end

-- Nomes dos uniformes, em ordem.
function Outfit.names(): { string }
	local list = {}
	for name in uniforms do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

function Outfit.current(player: any): string?
	return worn[player]
end

local function change(player: any, name: string?)
	if worn[player] == name then
		return
	end
	worn[player] = name :: any
	Outfit.Changed:Fire(player, name)
	task.spawn(Outfit.refresh, player)
end

-- Veste o uniforme (não confere a regra: quem chama já decidiu). false: não existe.
function Outfit.wear(player: any, name: string): boolean
	if uniforms[name] == nil then
		return false
	end
	change(player, name)
	return true
end

-- Volta para a roupa do jogador.
function Outfit.remove(player: any)
	change(player, nil)
end

function Outfit.forget(player: any)
	worn[player] = nil
	states[player] = nil
end

-- O vestiário: veste o uniforme do ponto ou, se já está com ele, volta para a própria roupa.
function Outfit.useLocker(player: any, point: any): string
	local name = point.fields.uniforme
	local uniform = uniforms[name]
	if uniform == nil then
		return context.text("outfit.locker.empty", nil, player)
	end
	if worn[player] == name then
		Outfit.remove(player)
		return context.text("outfit.locker.off", nil, player)
	end
	if not Outfit.canWear(player, name) then
		return context.text("outfit.locker.denied", nil, player)
	end
	Outfit.wear(player, name)
	return context.text("outfit.locker.on", { uniform = context.text(uniform.title, nil, player) }, player)
end

function Outfit.init(ctx: Types.Context)
	context = ctx
	for name, uniform in Uniforms.LIST do
		Outfit.define(name, uniform)
	end

	ctx.commands.on("outfit", function(call)
		call.reply("outfit.list", { names = table.concat(Outfit.names(), ", ") })
	end)
	ctx.commands.on("outfit set", function(call)
		local target, name = call.args.target, string.lower(call.args.uniform)
		if target.player == nil then
			call.fail("outfit.err.notHere", { name = target.name })
		elseif not Outfit.wear(target.player, name) then
			call.fail("outfit.err.unknown", { uniform = name, names = table.concat(Outfit.names(), ", ") })
		else
			call.ok("outfit.set", { name = target.name, uniform = call.text(uniforms[name].title) })
		end
	end)
	ctx.commands.on("outfit reset", function(call)
		local target = call.args.target
		if target.player == nil then
			call.fail("outfit.err.notHere", { name = target.name })
		elseif Outfit.current(target.player) == nil then
			call.fail("outfit.err.none", { name = target.name })
		else
			Outfit.remove(target.player)
			call.ok("outfit.reset", { name = target.name })
		end
	end)
end

function Outfit.start(ctx: Types.Context)
	for _, kind in { "vestiario_medico", "vestiario_policial" } do
		ctx.interact.on(kind, {
			style = "botao",
			action = "outfit.locker.action",
			hold = ctx.config.changeSeconds,
			use = Outfit.useLocker,
		})
	end

	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			Outfit.refresh(player)
		end)
		if player.Character then
			task.spawn(Outfit.refresh, player)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(Outfit.forget)
end

return Outfit
