--!strict
-- Regras do Staff: nomes de locais, -g do /announce, entrega entre servidores, fly e /seen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(t)
	local expect = t.expect
	local Rules = require(ReplicatedStorage.Modules.Staff.Rules)

	t.describe("Staff.Rules", function()
		t.test("nome de local: minúsculo, sem espaços, até 24", function()
			expect.equal(Rules.placeName("Praca"), "praca")
			expect.equal(Rules.placeName("hospital-central_2"), "hospital-central_2")
			expect.equal(Rules.placeName("com espaco"), nil)
			expect.equal(Rules.placeName(string.rep("a", 25)), nil)
		end)

		t.test("-g no começo do /announce vale para todas as cidades", function()
			expect.deepEqual({ Rules.announceScope("-g Reinício em 5 min") }, { "Reinício em 5 min", true })
			expect.deepEqual({ Rules.announceScope("Evento na praça") }, { "Evento na praça", false })
			expect.deepEqual({ Rules.announceScope("um -g no meio") }, { "um -g no meio", false })
		end)

		t.test("mensagem entre servidores: * para todos, senão só o lugar certo", function()
			expect.equal(Rules.delivers("*", "geral-1"), true)
			expect.equal(Rules.delivers("geral-1", "geral-1"), true)
			expect.equal(Rules.delivers("geral-1", "lobby"), false)
		end)

		t.test("fly: anda na direção do controle, sobe e desce, sem passar da velocidade", function()
			local start = Vector3.new(0, 10, 0)
			expect.equal(Rules.flyStep(start, Vector3.new(1, 0, 0), false, false, 60, 0.5), Vector3.new(30, 10, 0))
			expect.equal(Rules.flyStep(start, Vector3.zero, true, false, 60, 0.5), Vector3.new(0, 40, 0))
			local diagonal = Rules.flyStep(start, Vector3.new(1, 0, 0), true, false, 60, 1) - start
			expect.near(diagonal.Magnitude, 60, 0.001)
		end)

		t.test("local guardado volta ao mesmo lugar e giro", function()
			local packed = Rules.packPlace(Vector3.new(10.04, 5, -3.26), 90, "Chumiga", 100)
			expect.equal(packed.x, 10)
			expect.equal(packed.z, -3.3)
			local cframe = Rules.unpackPlace(packed)
			expect.near((cframe.Position - Vector3.new(10, 5, -3.3)).Magnitude, 0, 0.001)
			expect.near(cframe.LookVector.X, -1, 0.001)
		end)

		t.test("/seen: aqui, online em outro lugar ou offline", function()
			expect.deepEqual({ Rules.seenState(true, true, 0, 100) }, { "here", 0 })
			expect.deepEqual({ Rules.seenState(false, true, 40, 100) }, { "online", 60 })
			expect.deepEqual({ Rules.seenState(false, false, 40, 100) }, { "offline", 60 })
		end)
	end)
end
