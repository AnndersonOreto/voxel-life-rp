--!strict
-- Testes do gerador de ruas e trilhos (VOX-25): contas da geometria, cruzamentos, pontes,
-- passagens de nível e o traçado real sobre a ilha planejada.

local Alcas = require(script.Parent.Alcas)
local Altura = require(script.Parent.Parent.Ilha.Altura)
local Cruzamentos = require(script.Parent.Cruzamentos)
local Direcao = require(script.Parent.Direcao)
local Geometria = require(script.Parent.Geometria)
local Orla = require(script.Parent.Orla)
local Planta = require(script.Parent.Parent.Ilha.Planta)
local Ruas = require(script.Parent)
local Tracado = require(script.Parent.Tracado)
local Viaduto = require(script.Parent.Viaduto)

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

	t.test("cruzamento em X: cada braço recua até as calçadas se cruzarem", function()
		local tracado = {
			NOS = { x = { 0, 0 } },
			VIAS = {
				{ nome = "A", tipo = "rua", pontos = { { -200, 0 }, "x", { 200, 0 } } },
				{ nome = "B", tipo = "avenida", pontos = { { 0, -200 }, "x", { 0, 200 } } },
			},
		}
		local rede = Ruas.montar(chaoPlano(), tracado, identidade)
		local a, b = viaPorNome(rede, "A"), viaPorNome(rede, "B")
		expect.equal(#rede.cruzamentos, 1)
		local _, totalA = Ruas.larguras(Tracado.TIPOS.rua)
		local _, totalB = Ruas.larguras(Tracado.TIPOS.avenida)
		-- a rua A para onde começa a calçada da avenida B (e vice-versa), nos dois braços
		local livresA = Ruas.livres(a, { "no" })
		expect.equal(#livresA, 2)
		expect.truthy(math.abs(livresA[1][2] - (200 - totalB / 2)) < 0.5)
		expect.truthy(math.abs(livresA[2][1] - (200 + totalB / 2)) < 0.5)
		-- a avenida B para onde começa a calçada da rua, ou antes, se o meio-fio arredondado
		-- precisar de mais espaço
		local asfaltoA = Ruas.larguras(Tracado.TIPOS.rua)
		local recuoB = math.max(totalA / 2, asfaltoA / 2 + Cruzamentos.RAIO)
		local livresB = Ruas.livres(b, { "no" })
		expect.truthy(math.abs(livresB[1][2] - (200 - recuoB)) < 0.5)
		-- miolo de asfalto e quatro cantos de calçada; faixa de pedestre nos quatro braços
		local geo = rede.cruzamentos[1].geo
		expect.truthy(#geo.asfalto >= 8)
		expect.truthy(#geo.calcadas >= 4 * 4)
		expect.equal(#geo.pedestres, 4)
	end)

	t.test("cruzamento em T: a rua que atravessa tem calçada contínua do lado sem braço", function()
		local tracado = {
			NOS = { x = { 0, 0 } },
			VIAS = {
				{ nome = "A", tipo = "rua", pontos = { { -200, 0 }, "x", { 200, 0 } } },
				{ nome = "B", tipo = "rua", pontos = { "x", { 0, -200 } } }, -- sai para -Z
			},
		}
		local rede = Ruas.montar(chaoPlano(), tracado, identidade)
		local geo = rede.cruzamentos[1].geo
		expect.equal(#geo.bracos, 3)
		-- dois cantos com curva e o lado reto (dois triângulos) fechando a calçada
		local retos = 0
		for _, tri in geo.calcadas do
			if tri[1].Z > 0 and tri[2].Z > 0 and tri[3].Z > 0 then
				retos += 1
			end
		end
		expect.equal(retos, 2)
		expect.equal(#geo.pedestres, 3)
	end)

	t.test("rua de praia: ciclovia até o fim, vagas fora das entradas e calçada direta no lado do mar", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local pier = viaPorNome(rede, "Rua do Píer")
		expect.truthy(pier.t.orla)
		-- a ciclovia não entra na pista nem sai da calçada, e acaba no eixo do píer
		local pontos = Orla.ciclovia(pier)
		local fim = Orla.ponto(pier, pier.comprimento, 0)
		for i, p in pontos do
			local s = Alcas.projetar(pier.am, p.X, p.Z)
			local d = Geometria.dist(p.X, p.Z, fim.X, fim.Z)
			if d > Orla.balao(pier) - 4 then -- ainda na reta
				local q = Orla.ponto(pier, s, 0)
				local lateral = Geometria.dist(p.X, p.Z, q.X, q.Z)
				expect.truthy(lateral - Orla.LARGURA / 2 > pier.asfalto / 2)
				expect.truthy(lateral + Orla.LARGURA / 2 < pier.total / 2)
			else
				expect.truthy(d + Orla.LARGURA / 2 < Orla.balao(pier))
				expect.truthy(d - Orla.LARGURA / 2 > pier.asfalto / 2)
			end
			if i > 1 then
				expect.truthy(Geometria.dist(p.X, p.Z, pontos[i - 1].X, pontos[i - 1].Z) < 6)
			end
		end
		expect.near(pontos[#pontos].Z, fim.Z, 1.5)
		-- vagas: compridas o bastante, longe dos cruzamentos e das entradas dos prédios
		local n = 0
		for _, v in Orla.recuos(pier).vagas do
			n += v[3]
			expect.truthy((v[2] - v[1]) / v[3] >= Orla.VAGA - 0.01)
			for _, c in pier.cortes do
				expect.truthy(v[2] < c.de or v[1] > c.ate)
			end
			for _, e in Tracado.ENTRADAS do
				local x, z = Altura.mundo(Planta, e[1], e[2])
				local s, d = Alcas.projetar(pier.am, x, z)
				if d < pier.total / 2 + 6 and Orla.ponto(pier, s, 0).Z > z then
					expect.truthy(s < v[1] or s > v[2])
				end
			end
		end
		expect.truthy(n >= 6)
	end)

	t.test("morros da praia: altos no meio e longe de todas as ruas", function()
		local chao = Ruas.chaoDaIlha()
		local rede = Ruas.montar(chao)
		for _, linha in Planta.MORROS do
			for _, m in linha do
				local x, z = Altura.mundo(Planta, m[1], m[2])
				if m[3] >= 13 then
					expect.truthy(Altura.morros(Planta, x, z) > 6)
				end
			end
		end
		for _, via in rede.vias do
			for _, a in via.am do
				if a.x < -500 and a.z > 480 then
					expect.equal(Altura.morros(Planta, a.x, a.z), 0)
				end
			end
		end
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
		-- um corte em cada calçada, em cada passagem
		expect.equal(#r.cortes, 4)
		for _, c in r.cortes do
			expect.equal(c.tipo, "trem")
			expect.truthy(c.lado == 1 or c.lado == -1)
		end
		-- a laje cobre a via inteira (calçadas incluídas)
		expect.equal(#trem.passagens, 2)
		for _, pn in trem.passagens do
			expect.truthy(pn.meia >= r.total / 2)
		end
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

	t.test("trilho em diagonal: o corte de cada calçada fica onde o trilho passa", function()
		-- anel quase circular (centro em z = 150, raio 300): cruza a rua z = 0 a 60 graus
		local pontos = {}
		for k = 0, 15 do
			local a = k / 16 * 2 * math.pi
			table.insert(pontos, { math.cos(a) * 300, 150 + math.sin(a) * 300 })
		end
		local tracado = {
			NOS = {},
			VIAS = { { nome = "R", tipo = "rua", pontos = { { -500, 0 }, { 500, 0 } } } },
			TREM = {
				bitola = 5,
				lastro = 12,
				rampa = 0.035,
				pontos = pontos,
				estacoes = { { nome = "Teste", trilho = { 0, 450 }, lado = { 0, 480 } } },
			},
		}
		local rede = Ruas.montar(chaoPlano(), tracado, identidade)
		local trem = rede.trem :: Ruas.Trem
		local r = viaPorNome(rede, "R")
		expect.equal(#r.cortes, 4)
		local function distAoTrilho(x: number, z: number): number
			local melhor = math.huge
			for i = 1, #trem.am - 1 do
				local a, b = trem.am[i], trem.am[i + 1]
				melhor = math.min(melhor, (Geometria.distSegmento(x, z, a.x, a.z, b.x, b.z)))
			end
			return melhor
		end
		for _, c in r.cortes do
			local sc = (c.de + c.ate) / 2
			local p, dx, dz = Ruas.pontoEm(r.am, r.ys, sc)
			local nx, nz = Geometria.normal(dx, dz)
			local o = (c.lado :: number) * (r.asfalto / 2 + r.t.calcada / 2)
			expect.truthy(distAoTrilho(p.X + nx * o, p.Z + nz * o) < 1.5)
		end
		-- com o trilho em diagonal, as duas calçadas de cada passagem são cortadas em lugares diferentes
		local centros = {}
		for _, c in r.cortes do
			table.insert(centros, (c.de + c.ate) / 2)
		end
		table.sort(centros)
		expect.truthy(centros[2] - centros[1] > 10)
		for _, pn in trem.passagens do
			expect.truthy(math.abs(pn.seno - math.sin(math.rad(60))) < 0.05)
		end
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
		-- trilho: nenhuma curva mais fechada que o raio mínimo (medido em 48 studs)
		local at = trem.am
		for i = 7, #at - 6 do
			local r = Geometria.raio(at[i - 6].x, at[i - 6].z, at[i].x, at[i].z, at[i + 6].x, at[i + 6].z)
			if r < Ruas.RAIO_MINIMO_TREM then
				error(string.format("trilho: curva de raio %.0f em (%.0f, %.0f)", r, at[i].x, at[i].z))
			end
		end
		-- passagens de nível quase em ângulo reto (no máximo 15 graus de diferença)
		for _, pn in trem.passagens do
			if pn.seno < math.cos(math.rad(15)) then
				error(string.format("passagem na %s a %.0f graus", pn.via.nome, math.deg(math.asin(pn.seno))))
			end
		end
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
		expect.deepEqual(Direcao.faixas(via("alca")), { 0 })
	end)

	t.test("viaduto: caminhão passa por baixo, e o perfil sobe e desce sem degrau", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local praia = viaPorNome(rede, "Avenida da Praia")
		local v = praia.viaduto :: Alcas.Viaduto
		expect.equal(Alcas.elevacao(v, v.sobe - 1), 0)
		expect.near(Alcas.elevacao(v, (v.topo + v.desce) / 2), v.altura, 1e-6)
		expect.equal(Alcas.elevacao(v, v.base + 1), 0)
		local cruzam = 0
		for _, via in rede.vias do
			if via == praia then
				continue
			end
			local passou = false
			for i, a in via.am do
				local s, d = Alcas.projetar(praia.am, a.x, a.z)
				if d < praia.asfalto / 2 + 3 and Alcas.elevacao(v, s) > 5 then
					local livre = Ruas.pontoEm(praia.am, praia.ys, s).Y + Viaduto.EMBAIXO - via.ys[i]
					expect.truthy(livre > 14)
					passou = true
				end
			end
			cruzam += if passou then 1 else 0
		end
		expect.equal(cruzam, 2) -- a Rua do Sul e a Alça Industrial–Centro
	end)

	t.test("alças: saem da beira da via, na mesma altura, e se separam da pista elevada", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local n = 0
		for _, via in rede.vias do
			if via.tipo ~= "alca" then
				continue
			end
			n += 1
			expect.truthy(via.solto ~= nil)
			for ponta, lig in { via.inicio or false, via.fim or false } :: { any } do
				if lig then
					local a = via.am[if ponta == 1 then 1 else #via.am]
					local y = via.ys[if ponta == 1 then 1 else #via.ys]
					local s, d = Alcas.projetar(lig.mae.am, a.x, a.z)
					expect.near(d, lig.mae.asfalto / 2 - via.asfalto / 2, 0.6)
					expect.near(Ruas.pontoEm(lig.mae.am, lig.mae.ys, s).Y, y, 0.05)
				end
			end
		end
		expect.equal(n, 4)
	end)
end
