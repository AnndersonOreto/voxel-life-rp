--!strict
-- Testes da conferência dos grupos da simulação (o começo de verdade precisa do Play).

local Simulation = require(script.Parent.Simulation)

return function(t)
	local expect = t.expect

	local function group(actions: { any }?): any
		return { Actions = actions, SimulatePlayer = function() end }
	end

	t.test("aceita grupos com ações únicas", function()
		expect.equal(
			Simulation.validate({
				{
					name = "Veiculos",
					group = group({
						{ Name = "HornAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.H } },
					}),
				},
				{
					name = "Armas",
					group = group({
						{
							Name = "FireAction",
							Type = Enum.InputActionType.Bool,
							Keys = { Enum.KeyCode.MouseLeftButton },
						},
					}),
				},
			}),
			nil
		)
	end)

	t.test("recusa nome repetido, nome dos controles padrão e campo desconhecido", function()
		local horn = { Name = "HornAction", Type = Enum.InputActionType.Bool, Keys = {} }
		expect.contains(
			Simulation.validate({ { name = "A", group = group({ horn }) }, { name = "B", group = group({ horn }) } }) :: string,
			"já é de A"
		)
		expect.contains(
			Simulation.validate({
				{ name = "A", group = group({ { Name = "JumpAction", Type = Enum.InputActionType.Bool, Keys = {} } }) },
			}) :: string,
			"controles padrão"
		)
		expect.contains(
			Simulation.validate({
				{ name = "A", group = group({ { Name = "Horn", Type = Enum.InputActionType.Bool, Keys = {} } }) },
			}) :: string,
			"terminar em Action"
		)
		expect.contains(
			Simulation.validate({ { name = "A", group = { Heartbeat = print } :: any } }) :: string,
			"não existe"
		)
	end)

	t.test("sem grupos não começa nada", function()
		expect.deepEqual({ Simulation.start({}) }, { false, "nenhum módulo tem Simulation" })
	end)
end
