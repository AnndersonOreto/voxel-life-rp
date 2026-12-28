--!strict
-- Teclas, botões do controle e botões da tela numa ação só (Input Action System), no cliente.
--
--   local context = Keys.context("VoxelInventario")
--   Keys.bind(context, "Largar", { Enum.KeyCode.Q, Enum.KeyCode.DPadDown }, function() ... end)
--   Keys.mount(context)
--
-- Quando o servidor corrige o personagem (Server Authority), o Roblox refaz os últimos passos
-- e repete o Pressed de uma tecla que ninguém soltou: abrir e fechar no mesmo toque. Use
-- Keys.pressed no lugar de action.Pressed.
--
-- O Roblox manda ao servidor toda ação que esteja debaixo do jogador. As daqui são só da tela e
-- o servidor não as conhece: cada toque enchia o log dele de "Unknown action nil". Por isso o
-- Keys.mount põe o contexto fora do jogador. Ação que mexe no jogo de verdade (andar, voar) vai
-- em Shared/Simulation do módulo, e aí é o servidor que cria.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Keys = {}

-- Chama run uma vez por toque, até soltar.
function Keys.pressed(action: any, run: () -> ())
	local down = false
	action.Pressed:Connect(function()
		if not down then
			down = true
			run()
		end
	end)
	action.Released:Connect(function()
		down = false
	end)
end

function Keys.context(name: string, props: { [string]: any }?): InputContext
	local context: any = Instance.new("InputContext")
	context.Name = name
	for key, value in props or {} do
		context[key] = value
	end
	return context
end

-- Liga o contexto, só neste cliente.
function Keys.mount(context: InputContext)
	context.Parent = ReplicatedStorage
end

-- run não é chamado enquanto o jogador digita. up: ao soltar (para o que só vale com a tecla
-- apertada); também é chamado quando a janela do jogo perde o foco, porque aí o soltar não chega.
function Keys.bind(
	context: InputContext,
	name: string,
	keys: { Enum.KeyCode },
	run: () -> (),
	button: GuiButton?,
	up: (() -> ())?
)
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.Name = key.Name
		binding.KeyCode = key
		binding.Parent = action
	end
	if button then
		local binding = Instance.new("InputBinding")
		binding.Name = "Toque"
		binding.UIButton = button
		binding.Parent = action
	end
	Keys.pressed(action, function()
		if UserInputService:GetFocusedTextBox() == nil then
			run()
		end
	end)
	if up then
		action.Released:Connect(up)
		UserInputService.WindowFocusReleased:Connect(up)
	end
	action.Parent = context
end

return Keys
