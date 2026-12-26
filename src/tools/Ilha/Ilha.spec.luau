--!strict
-- Testes do gerador da ilha (VOX-22): polígonos, distâncias, terraços e a grade da Planta.

local Altura = require(script.Parent.Altura)
local Planta = require(script.Parent.Planta)
local Tracado = require(script.Parent.Parent.Ruas.Tracado)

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
		-- sem os pátios e as estradas, que são planos de propósito
		local planta = table.clone(Planta)
		planta.BAIRROS = {}
		local g = Altura.grade(planta, 16, { terracos = false })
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

	t.test("deformação: a costa muda, mas a linha do trem continua em terra", function()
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
		-- O trilho da costa oeste, que passa perto do mar, continua em terra.
		for _, p in Tracado.TREM.pontos do
			if p[1] < 260 then
				local x, z = Altura.mundo(Planta, p[1], p[2])
				expect.truthy(Altura.em(g, x, z) > 5, string.format("trilho em (%d, %d)", p[1], p[2]))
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
		-- A península do noroeste saiu do mapa (24/12): água.
		for _, p in { { 110, 100 }, { 250, 100 }, { 110, 300 }, { 110, 500 } } do
			expect.truthy(em(p[1], p[2]) < 0)
		end
		-- Mar longe da costa e a baía do sul: água.
		expect.truthy(em(700, 0) < 0)
		expect.truthy(em(750, 850) < 0)
		-- Enseada entre o distrito comercial (9) e a Igreja (14): água; Prédios (12) e Igreja: terra.
		expect.truthy(em(899, 705) < 0)
		expect.truthy(em(900, 740) < 0)
		expect.near(em(870, 610), Planta.ALTURA.planicie, 0.5)
		expect.near(em(940, 700), Planta.ALTURA.planicie, 0.5)
		-- Ilha do sul (aeroporto): terra.
		expect.truthy(em(720, 960) > 0)
		-- A pista atravessa a ilha: chão plano por baixo dela inteira, e praia ao sul.
		local fina = Altura.grade(Planta, 8)
		for px = 568, 1048, 32 do
			for _, py in { 1020, 1040, 1052, 1068 } do
				local ax, az = Altura.mundo(Planta, px, py)
				expect.near(Altura.em(fina, ax, az), Planta.ALTURA.planicie, 0.2)
			end
		end
		expect.truthy(em(700, 1150) < 0)
		-- Praias do sudoeste e da ilha do sul: areia.
		for _, p in { { 300, 1080 }, { 760, 1098 } } do
			local x, z = Altura.mundo(Planta, p[1], p[2])
			expect.equal(Altura.materialEm(g, x, z), "areia")
		end
		-- Tamanho documentado: ~3.160 x 2.700 studs de ilha.
		local x0 = Altura.mundo(Planta, 66, 0)
		local x1 = Altura.mundo(Planta, 1330, 0)
		expect.near(x1 - x0, 3160, 10)
	end)
end
