--!strict
-- Testes do gerador de ruas e trilhos (VOX-25): contas da geometria, cruzamentos, pontes,
-- passagens de nível e o traçado real sobre a ilha planejada.

local Direcao = require(script.Parent.Direcao)
local Geometria = require(script.Parent.Geometria)
local Ruas = require(script.Parent)
local Tracado = require(script.Parent.Tracado)

local function chaoPlano(aguaDepoisDeX: number?): Ruas.Chao
	return {
		altura = function(x: number, _z: number): number
			if aguaDepoisDeX and x > aguaDepoisDeX then
				return -20
			end
			return 10
		end,
		agua = function(x: number, _z: number): number?
			if aguaDepoisDeX and x > aguaDepoisDeX then
				return 0
			end
			return nil
		end,
		material = function(_x: number, _z: number): string
			return "grama"
		end,
	}
end

local function identidade(px: number, py: number): (number, number)
	return px, py
end

local function viaPorNome(rede: Ruas.Rede, nome: string): Ruas.Via
	for _, v in rede.vias do
		if v.nome == nome then
			return v
		end
	end
	error("via não encontrada: " .. nome)
end

return function(t)
	local expect = t.expect

	t.test("curva suave passa por todos os pontos", function()
		local pts = { { 0, 0 }, { 100, 0 }, { 100, 100 }, { 200, 100 } }
		local linha, idx = Geometria.curva(pts, 5)
		for i, p in pts do
			local q = linha[idx[i]]
			expect.truthy(math.abs(q[1] - p[1]) < 1e-6 and math.abs(q[2] - p[2]) < 1e-6)
		end
		expect.truthy(#linha > 40)
	end)

	t.test("amostras a cada passo, terminando no fim", function()
		local am, sv = Geometria.amostrar({ { 0, 0 }, { 10, 0 }, { 10, 10 } }, 4)
		expect.equal(sv[3], 20)
		expect.equal(am[1].s, 0)
		expect.equal(am[#am].s, 20)
		expect.equal(am[#am].x, 10)
		expect.equal(am[#am].z, 10)
		expect.equal(#am, 6) -- 0, 4, 8, 12, 16, 20
	end)

	t.test("rampa máxima, sem mexer nos pontos fixos", function()
		local am = Geometria.amostrar({ { 0, 0 }, { 40, 0 } }, 4)
		local ys = { 0, 0, 0, 0, 0, 20, 0, 0, 0, 0, 0 }
		local saida = Geometria.limitarRampa(ys, am, 0.5, { [6] = true })
		expect.equal(saida[6], 20)
		for i = 2, #saida do
			expect.truthy(math.abs(saida[i] - saida[i - 1]) <= 2 + 1e-9)
		end
	end)

	t.test("simplificar: reta vira 2 vértices, um L vira 3", function()
		local xs, ys, zs = {}, {}, {}
		for i = 1, 11 do
			xs[i], ys[i], zs[i] = (i - 1) * 4, 10, 0
		end
		expect.deepEqual(Geometria.simplificar(xs, ys, zs, 0.25), { 1, 11 })
		for i = 7, 11 do
			xs[i], zs[i] = 20, (i - 6) * 4
		end
		expect.deepEqual(Geometria.simplificar(xs, ys, zs, 0.25), { 1, 6, 11 })
	end)

	t.test("recortar tira os cruzamentos", function()
		expect.deepEqual(Geometria.recortar(0, 100, { { 10, 20 }, { 90, 120 } }), { { 0, 10 }, { 20, 90 } })
		expect.deepEqual(Geometria.recortar(0, 100, { { -5, 5 } }, 3), { { 5, 100 } })
	end)

	t.test("giro: ângulo e lado da curva", function()
		local g, lado = Geometria.giro(0, 0, 10, 0, 10, -10) -- vira para a normal esquerda (0, -1)
		expect.truthy(math.abs(g - math.pi / 2) < 1e-6)
		expect.equal(lado, 1)
		local _, outro = Geometria.giro(0, 0, 10, 0, 10, 10)
		expect.equal(outro, -1)
	end)

	t.test("cruzamento em X: mesma altura e recorte dos dois lados", function()
		local tracado = {
			NOS = { x = { 0, 0 } },
			VIAS = {
				{ nome = "A", tipo = "rua", pontos = { { -200, 0 }, "x", { 200, 0 } } },
				{ nome = "B", tipo = "avenida", pontos = { { 0, -200 }, "x", { 0, 200 } } },
			},
		}
		local rede = Ruas.montar(chaoPlano(), tracado, identidade)
		local a, b = viaPorNome(rede, "A"), viaPorNome(rede, "B")
		expect.equal(#a.cortes, 1)
		expect.equal(#b.cortes, 1)
		expect.equal(a.cortes[1].lado, 0)
		local _, totalB = Ruas.larguras(Tracado.TIPOS.avenida)
		expect.truthy(math.abs(a.cortes[1].d - (totalB / 2 + 2)) < 0.5)
		expect.truthy(math.abs(a.cortes[1].s - 200) < 1e-6)
		-- calçadas da rua A param no cruzamento
		local livres = Ruas.livres(a, 1)
		expect.equal(#livres, 2)
		expect.truthy(livres[1][2] < 200 - totalB / 2)
	end)

	t.test("cruzamento em T: só o lado da rua que chega é recortado", function()
		local tracado = {
			NOS = { x = { 0, 0 } },
			VIAS = {
				{ nome = "A", tipo = "rua", pontos = { { -200, 0 }, "x", { 200, 0 } } },
				{ nome = "B", tipo = "rua", pontos = { "x", { 0, -200 } } }, -- sai para -Z
			},
		}
		local rede = Ruas.montar(chaoPlano(), tracado, identidade)
		local a = viaPorNome(rede, "A")
		-- A vai para +X; a normal esquerda é (0, -1): B está à esquerda
		expect.equal(a.cortes[1].lado, 1)
		expect.equal(#Ruas.livres(a, -1), 1)
		expect.equal(#Ruas.livres(a, 1), 2)
	end)

	t.test("ponte sobre a água fica acima do nível do mar", function()
		local tracado = {
			NOS = {},
			VIAS = { { nome = "P", tipo = "rua", pontos = { { 0, 0 }, { 600, 0 } } } },
		}
		local rede = Ruas.montar(chaoPlano(300), tracado, identidade)
		local p = viaPorNome(rede, "P")
		local fim = #p.am
		expect.truthy(p.ponte[fim])
		expect.falsy(p.ponte[1])
		expect.truthy(math.abs(p.ys[fim] - Ruas.PONTE_ACIMA) < 0.5)
		expect.truthy(math.abs(p.ys[1] - 10) < 0.5)
		for i = 2, fim do
			expect.truthy(math.abs(p.ys[i] - p.ys[i - 1]) <= Ruas.PASSO * Tracado.TIPOS.rua.rampa + 1e-6)
		end
	end)

	t.test("trilho cruza a rua na altura dela e a calçada para ali", function()
		local tracado = {
			NOS = {},
			VIAS = { { nome = "R", tipo = "rua", pontos = { { -400, 0 }, { 400, 0 } } } },
			TREM = {
				bitola = 5,
				lastro = 12,
				rampa = 0.035,
				pontos = { { 0, -300 }, { 300, 0 }, { 0, 300 }, { -300, 0 } },
				estacoes = { { nome = "Teste", trilho = { 0, -300 }, lado = { 0, -330 } } },
			},
		}
		local rede = Ruas.montar(chaoPlano(), tracado, identidade)
		local trem = rede.trem :: Ruas.Trem
		local r = viaPorNome(rede, "R")
		expect.equal(trem.cruzamentos, 2)
		expect.equal(#r.cortes, 2)
		local algum = false
		for i, c in trem.cruza do
			if c then
				algum = true
				expect.truthy(math.abs(trem.ys[i] - 10) < 0.01)
			end
		end
		expect.truthy(algum)
		-- plataforma do lado de fora do anel
		local e = trem.estacoes[1]
		local a = trem.am[e.i]
		local dx, dz = trem.am[e.i + 1].x - a.x, trem.am[e.i + 1].z - a.z
		local nx, nz = Geometria.normal(dx, dz)
		expect.truthy(math.abs(nx) < 0.2)
		expect.truthy((a.z + nz * e.lado * 10) < a.z)
	end)

	t.test("traçado real: nós e tipos existem", function()
		for _, via in Tracado.VIAS do
			expect.truthy(Tracado.TIPOS[via.tipo] ~= nil)
			for _, p in via.pontos do
				if type(p) == "string" then
					expect.truthy((Tracado.NOS :: any)[p] ~= nil)
				end
			end
		end
	end)

	t.test("traçado real: rampas, cruzamentos nivelados e curvas largas para caminhão", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local alturas: { [string]: number } = {}
		for _, via in rede.vias do
			for i = 2, #via.am do
				local passo = via.am[i].s - via.am[i - 1].s
				expect.truthy(math.abs(via.ys[i] - via.ys[i - 1]) <= passo * via.t.rampa + 1e-6)
			end
			for _, no in via.nos do
				local y = via.ys[no.i]
				if alturas[no.nome] then
					expect.truthy(math.abs(alturas[no.nome] - y) < 1e-6)
				end
				alturas[no.nome] = y
			end
		end
		-- raio mínimo nas vias com curva: um caminhão (~30 studs) precisa de ~25 no meio da faixa
		for _, def in Tracado.VIAS do
			if def.curva then
				local via = viaPorNome(rede, def.nome)
				local am = via.am
				for i = 4, #am - 3 do
					local r = Geometria.raio(am[i - 3].x, am[i - 3].z, am[i].x, am[i].z, am[i + 3].x, am[i + 3].z)
					if r < 25 then
						error(string.format("%s: curva de raio %.1f perto de s = %.0f", def.nome, r, am[i].s))
					end
				end
			end
		end
		local trem = rede.trem :: Ruas.Trem
		expect.equal(#trem.estacoes, #Tracado.TREM.estacoes)
		for i = 2, #trem.am do
			if not trem.tunel[i] then
				local passo = trem.am[i].s - trem.am[i - 1].s
				expect.truthy(math.abs(trem.ys[i] - trem.ys[i - 1]) <= passo * Tracado.TREM.rampa + 1e-6)
			end
		end
	end)

	t.test("faixas do teste de direção: centro de cada faixa, nos dois sentidos", function()
		local function via(tipo: string)
			return { t = Tracado.TIPOS[tipo] }
		end
		local av = Direcao.faixas(via("avenida"))
		table.sort(av)
		expect.equal(#av, 4)
		expect.equal(av[1], -21)
		expect.equal(av[2], -7)
		expect.equal(av[3], 7)
		expect.equal(av[4], 21)
		expect.equal(#Direcao.faixas(via("rua")), 2)
		expect.equal(#Direcao.faixas(via("calcadao")), 0)
	end)
end
