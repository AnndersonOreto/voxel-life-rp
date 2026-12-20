--!strict
-- Grupo da simulação (Server Authority) do módulo Staff: fly, speed e freeze.
--
-- O servidor liga cada um marcando um atributo no HumanoidRootPart do jogador (os comandos
-- /fly, /speed e /freeze), e este grupo aplica a cada passo, no servidor e na previsão do
-- cliente. Assim o movimento fica liso para quem voa e continua protegido pelo servidor.
--
--   StaffFly     true = voando: o corpo fica preso (Anchored) e anda pela direção do
--                controle; E (ou R1) sobe, Q (ou L1) desce. Atravessa paredes.
--   StaffSpeed   velocidade de caminhada (0 ou nada = a normal). No fly, vale se for maior.
--   StaffFrozen  true = congelado: preso no lugar, mesmo voando.
--
-- Estado do grupo (também em atributos, porque a previsão volta atrás):
--   StaffHeld      o grupo prendeu o corpo (para soltar só o que ele mesmo prendeu)
--   StaffSpeedSet  o grupo mudou a velocidade (para voltar à normal uma vez)

local Rules = require(script.Parent.Rules)

local Simulation = {}

Simulation.Actions = {
	{
		Name = "StaffFlyUpAction",
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.E, Enum.KeyCode.ButtonR1 },
	},
	{
		Name = "StaffFlyDownAction",
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 },
	},
}

local function pressed(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

function Simulation.SimulatePlayer(_player: Player, humanoid: Humanoid, root: BasePart, context: Instance, dt: number)
	local frozen = root:GetAttribute("StaffFrozen") == true
	local flying = root:GetAttribute("StaffFly") == true
	local speedValue = root:GetAttribute("StaffSpeed")
	local speed = if type(speedValue) == "number" and speedValue > 0 then speedValue else 0

	-- Preso: congelado ou voando.
	local held = root:GetAttribute("StaffHeld") == true
	if frozen or flying then
		if not root.Anchored then
			root.Anchored = true
		end
		held = true
	elseif held then
		root.Anchored = false
		held = false
	end
	root:SetAttribute("StaffHeld", held)

	if flying and not frozen then
		local move = humanoid.MoveDirection
		local flySpeed = math.max(Rules.FLY_SPEED, speed)
		local target = Rules.flyStep(
			root.Position,
			move,
			pressed(context, "StaffFlyUpAction"),
			pressed(context, "StaffFlyDownAction"),
			flySpeed,
			dt
		)
		local flat = Vector3.new(move.X, 0, move.Z)
		if flat.Magnitude > 0.01 then
			root.CFrame = CFrame.lookAlong(target, flat)
		else
			root.CFrame = CFrame.new(target) * root.CFrame.Rotation
		end
	end

	-- Velocidade de caminhada.
	local speedSet = root:GetAttribute("StaffSpeedSet") == true
	if speed > 0 then
		humanoid.WalkSpeed = speed
		speedSet = true
	elseif speedSet then
		humanoid.WalkSpeed = Rules.WALK_SPEED
		speedSet = false
	end
	root:SetAttribute("StaffSpeedSet", speedSet)
end

return Simulation
