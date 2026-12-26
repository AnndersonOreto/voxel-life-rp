--!strict
-- Teclas, botões do controle e botões da tela numa ação só (Input Action System), no cliente.
--
--   local context = Keys.context("VoxelInventario")
--   Keys.bind(context, "Largar", { Enum.KeyCode.Q, Enum.KeyCode.DPadDown }, function() ... end)
--   context.Parent = player.PlayerScripts
--
-- Quando o servidor corrige o personagem (Server Authority), o Roblox refaz os últimos passos
-- e repete o Pressed de uma tecla que ninguém soltou: abrir e fechar no mesmo toque. Use
-- Keys.pressed no lugar de action.Pressed.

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

-- run não é chamado enquanto o jogador digita.
function Keys.bind(context: InputContext, name: string, keys: { Enum.KeyCode }, run: () -> (), button: GuiButton?)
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
	action.Parent = context
end

return Keys
