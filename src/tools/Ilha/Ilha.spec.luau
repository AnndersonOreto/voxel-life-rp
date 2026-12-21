--!strict
-- Testes do gerador da ilha (VOX-22): polígonos, distâncias, terraços e a grade da Planta.

local Altura = require(script.Parent.Altura)
local Planta = require(script.Parent.Planta)

return function(t)
	local expect = t.expect

	t.test("dentro do polígono", function()
		local quadrado = { { 0, 0 }, { 10, 0 }, { 10, 10 }, { 0, 10 } }
		expect.truthy(Altura.dentro(quadrado, 5, 5))
		expect.falsy(Altura.dentro(quadrado, 15, 5))
		expect.falsy(Altura.dentro(quadrado, -1, -1))
	end)

	t.test("distância até a água", function()
		-- 5 x 1 células de 8 studs; só a primeira é água.
		local d = Altura.distancia(5, 1, 8, function(idx)
			return idx == 1
		end)
		expect.deepEqual(d, { 0, 8, 16, 24, 32 })
	end)

	t.test("terraços: degraus planos e um barranco no fim de cada um", function()
		expect.equal(Altura.terraco(0, 30), 0)
		expect.equal(Altura.terraco(10, 30), 0) -- começo do degrau: plano
		expect.equal(Altura.terraco(30, 30), 30)
		expect.equal(Altura.terraco(45, 30), 30)
		local meio = Altura.terraco(25, 30) -- no barranco: entre um degrau e outro
		expect.truthy(meio > 0 and meio < 30)
	end)

	t.test("a montanha é mais alta na crista e some longe dela", function()
		local crista = { { 0, 0, 100 }, { 100, 0, 200 } }
		expect.equal(Altura.montanha(crista, 50, 1, 0, 0), 100)
		expect.equal(Altura.montanha(crista, 50, 1, 100, 0), 200)
		expect.equal(Altura.montanha(crista, 50, 1, 50, 25), 75) -- metade do raio: metade de 150
		expect.equal(Altura.montanha(crista, 50, 1, 50, 60), 0)
	end)

	t.test("a planta vira uma ilha com cidade plana, montanha alta e mar em volta", function()
		local g = Altura.grade(Planta, 16)
		local function em(px: number, py: number): number
			local x, z = Altura.mundo(Planta, px, py)
			return Altura.em(g, x, z)
		end
		-- Praça central (1): planície.
		expect.near(em(725, 455), Planta.ALTURA.planicie, 0.5)
		-- Topo (18): alto, em terraços.
		expect.truthy(em(830, 215) > 150)
		-- Pista do aeroporto (22): plana.
		expect.near(em(110, 300), Planta.ALTURA.planicie, 0.5)
		-- Mar longe da costa e a baía do sul: água.
		expect.truthy(em(700, 0) < 0)
		expect.truthy(em(750, 850) < 0)
		-- Ilhota da praia (Bar e Club): terra.
		expect.truthy(em(720, 960) > 0)
		-- Praia do sul: areia.
		local x, z = Altura.mundo(Planta, 780, 1080)
		expect.equal(Altura.materialEm(g, x, z), "areia")
		-- Tamanho documentado: ~3.160 x 2.700 studs de ilha.
		local x0 = Altura.mundo(Planta, 66, 0)
		local x1 = Altura.mundo(Planta, 1330, 0)
		expect.near(x1 - x0, 3160, 10)
	end)
end
