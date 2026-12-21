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

	t.test("rio: distância, nível e largura no ponto mais perto", function()
		local rio = { { 0, 0, 10, 20 }, { 100, 0, 0, 40 } }
		local d, nivel, largura = Altura.rio(rio, 50, 5)
		expect.equal(d, 5)
		expect.equal(nivel, 5)
		expect.equal(largura, 30)
	end)

	t.test("um rio na planta corta a cidade com água no nível dele e deságua no mar", function()
		local planta = table.clone(Planta)
		planta.RIO = {
			{ 872, 240, 150, 20 },
			{ 910, 345, 8, 60 },
			{ 958, 550, 5, 42 },
			{ 1002, 850, 0, 60 },
		}
		local g = Altura.grade(planta, 8)
		local x, z = Altura.mundo(Planta, 958, 550)
		expect.truthy(Altura.em(g, x, z) < 5)
		expect.near(Altura.aguaEm(g, x, z) :: number, 5, 0.5)
		-- Sem rio na planta: ali é chão seco.
		local seco = Altura.grade(Planta, 16)
		expect.equal(Altura.aguaEm(seco, x, z), nil)
		-- Longe do rio, na Praça: sem água.
		local px, pz = Altura.mundo(Planta, 725, 455)
		expect.equal(Altura.aguaEm(g, px, pz), nil)
		-- Mar: nível 0.
		local mx, mz = Altura.mundo(Planta, 700, 0)
		expect.equal(Altura.aguaEm(g, mx, mz), 0)
	end)

	t.test("encosta natural: a montanha não fica em degraus", function()
		local g = Altura.grade(Planta, 16, { terracos = false })
		local x, z = Altura.mundo(Planta, 830, 215)
		expect.truthy(Altura.em(g, x, z) > 200)
		-- Uma subida contínua: alturas diferentes a cada passo, sem patamares iguais.
		local anterior = -math.huge
		for py = 340, 300, -10 do
			local ax, az = Altura.mundo(Planta, 760, py)
			local h = Altura.em(g, ax, az)
			expect.truthy(h > anterior + 1)
			anterior = h
		end
	end)

	t.test("deformação: a costa muda, mas a pista do aeroporto continua em terra", function()
		local lisa = table.clone(Planta)
		lisa.DEFORMACAO = nil
		local g = Altura.grade(Planta, 16)
		local gLisa = Altura.grade(lisa, 16)
		local diferentes = 0
		for idx = 1, #g.terra do
			if g.terra[idx] ~= gLisa.terra[idx] then
				diferentes += 1
			end
		end
		expect.truthy(diferentes > 200, "a costa deformada deve mudar bastante células")
		-- A pista inteira (x 95..130 px, y 70..590 px) continua em terra.
		for py = 70, 590, 20 do
			for _, px in { 95, 130 } do
				local x, z = Altura.mundo(Planta, px, py)
				expect.truthy(Altura.em(g, x, z) > 5, string.format("pista em (%d, %d)", px, py))
			end
		end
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
		-- Enseada entre o distrito comercial (9) e a Igreja (14): água; Prédios (12) e Igreja: terra.
		expect.truthy(em(899, 705) < 0)
		expect.truthy(em(900, 740) < 0)
		expect.near(em(870, 610), Planta.ALTURA.planicie, 0.5)
		expect.near(em(940, 700), Planta.ALTURA.planicie, 0.5)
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

	-- Roda no Play: o que muda aqui não fica salvo no lugar.
	t.test("materiais lisos: liga e desliga", function()
		local Ilha = require(script.Parent)
		local service = game:GetService("MaterialService")
		Ilha.materiaisLisos(true)
		expect.equal(service:GetBaseMaterialOverride(Enum.Material.Rock), "LisoRock")
		expect.truthy(service:FindFirstChild("LisoGrass") ~= nil)
		Ilha.materiaisLisos(false)
		expect.equal(service:GetBaseMaterialOverride(Enum.Material.Rock), "")
		expect.equal(service:FindFirstChild("LisoGrass"), nil)
		Ilha.materiaisLisos(true)
	end)
end
