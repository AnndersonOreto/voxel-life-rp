--!strict
-- Testes dos lotes das construções (VOX-25, fase 3): lote encostado na via, fileiras,
-- sobreposição, o conferidor e a lista real sobre a ilha planejada.

local Lista = require(script.Parent.Lista)
local Lotes = require(script.Parent)
local Ruas = require(script.Parent.Parent.Ruas)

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

-- Uma rua reta de (0, 0) a (400, 0): 44 studs com as calçadas.
local function redeReta(chao: Ruas.Chao): Ruas.Rede
	return Ruas.montar(chao, {
		NOS = {},
		VIAS = { { nome = "R", tipo = "rua", pontos = { { 0, 0 }, { 400, 0 } } } },
	}, identidade)
end

local function base(id: string): any
	return { id = id, nome = id, tipo = "casa", distrito = "Teste", historia = "VOX-0" }
end

local function com(t: any, extra: any): any
	for k, v in extra do
		t[k] = v
	end
	return t
end

local function porId(lotes: { Lotes.Lote }, id: string): Lotes.Lote
	for _, l in lotes do
		if l.id == id then
			return l
		end
	end
	error("lote não encontrado: " .. id)
end

return function(t)
	local expect = t.expect

	t.test("lote na via: encosta na calçada, do lado do ponto, de frente para a rua", function()
		local chao = chaoPlano()
		local rede = redeReta(chao)
		local lotes, problemas = Lotes.calcular(rede, chao, {
			com(base("norte"), { via = "R", em = { 200, -50 }, frente = 40, fundo = 30 }),
			com(base("sul"), { via = "R", em = { 120, 80 }, frente = 40, fundo = 30 }),
		}, identidade)
		expect.equal(#problemas, 0)
		local distancia = 22 + Lotes.RECUO + 15
		local norte, sul = porId(lotes, "norte"), porId(lotes, "sul")
		expect.truthy(math.abs(norte.cf.Position.X - 200) < 0.5)
		expect.truthy(math.abs(norte.cf.Position.Z + distancia) < 0.5)
		expect.truthy(math.abs(norte.cf.Position.Y - 10) < 0.01)
		expect.truthy(norte.cf.LookVector.Z > 0.99) -- olha para o sul, para a rua
		expect.truthy(math.abs(sul.cf.Position.Z - distancia) < 0.5)
		expect.truthy(sul.cf.LookVector.Z < -0.99)
		expect.equal(norte.largura, 40)
		expect.equal(norte.fundo, 30)
		expect.equal(norte.via, "R")
	end)

	t.test("fileira: n lotes iguais, espaçados, do mesmo lado", function()
		local chao = chaoPlano()
		local rede = redeReta(chao)
		local lotes = Lotes.calcular(rede, chao, {
			com(base("casa-%d"), {
				nome = "Casa %d",
				inicio = 3,
				fileira = { via = "R", de = { 100, 0 }, ate = { 300, 0 }, lado = { 200, 60 }, n = 4 },
				frente = 40,
				fundo = 40,
			}),
		}, identidade)
		expect.equal(#lotes, 4)
		for k, x in { 125, 175, 225, 275 } do
			local l = porId(lotes, `casa-{k + 2}`)
			expect.equal(l.nome, `Casa {k + 2}`)
			expect.truthy(math.abs(l.cf.Position.X - x) < 0.5)
			expect.truthy(l.cf.Position.Z > 0)
		end
	end)

	t.test("via que não existe e id repetido viram problemas da lista", function()
		local chao = chaoPlano()
		local rede = redeReta(chao)
		local _, problemas = Lotes.calcular(rede, chao, {
			com(base("a"), { via = "Rua Fantasma", em = { 0, 0 }, frente = 10, fundo = 10 }),
			com(base("b"), { centro = { 0, 100 }, frente = 10, fundo = 10 }),
			com(base("b"), { centro = { 50, 100 }, frente = 10, fundo = 10 }),
		}, identidade)
		expect.equal(#problemas, 2)
	end)

	t.test("solto: a frente olha para o ângulo pedido", function()
		local chao = chaoPlano()
		local leste = Lotes.solto(0, 0, 90, chao)
		expect.truthy(leste.LookVector.X > 0.99)
		local norte = Lotes.solto(0, 0, 0, chao)
		expect.truthy(norte.LookVector.Z < -0.99)
	end)

	t.test("sobreposição: lotes encostados não contam; girados e cruzados contam", function()
		local function lote(x: number, z: number, angulo: number): Lotes.Lote
			return com(base("x"), {
				area = false,
				agua = false,
				cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(angulo), 0),
				largura = 40,
				fundo = 40,
			})
		end
		expect.falsy(Lotes.sobrepoem(lote(0, 0, 0), lote(40, 0, 0)))
		expect.truthy(Lotes.sobrepoem(lote(0, 0, 0), lote(39, 0, 0)))
		-- girado 45°: a ponta entra no vizinho mesmo com os centros a 45 studs
		expect.truthy(Lotes.sobrepoem(lote(0, 0, 0), lote(45, 0, 45)))
		expect.falsy(Lotes.sobrepoem(lote(0, 0, 0), lote(49, 0, 45)))
	end)

	t.test("conferidor: via, água e lotes encavalados são erros; área pode cobrir a rua", function()
		local chao = chaoPlano(300)
		local rede = redeReta(chao)
		local lotes = Lotes.calcular(rede, chao, {
			com(base("na-rua"), { centro = { 100, 0 }, frente = 20, fundo = 20 }),
			com(base("na-agua"), { centro = { 310, 100 }, frente = 30, fundo = 30 }),
			com(base("pier"), { centro = { 320, -100 }, frente = 10, fundo = 30, agua = true, area = true }),
			com(base("a"), { via = "R", em = { 150, 60 }, frente = 40, fundo = 30 }),
			com(base("b"), { via = "R", em = { 170, 60 }, frente = 40, fundo = 30 }),
			com(base("praca"), { centro = { 60, 0 }, frente = 100, fundo = 100, area = true }),
		}, identidade)
		local rel = Lotes.verificar(lotes, rede, chao)
		local texto = table.concat(rel.erros, "\n")
		expect.truthy(string.find(texto, "na-rua: invade a R", 1, true) ~= nil)
		expect.truthy(string.find(texto, "na-agua: parte do lote fica na água", 1, true) ~= nil)
		expect.truthy(string.find(texto, "a e b se sobrepõem", 1, true) ~= nil)
		expect.falsy(string.find(texto, "pier", 1, true) ~= nil)
		expect.falsy(string.find(texto, "praca", 1, true) ~= nil)
		expect.equal(#rel.erros, 3)
	end)

	t.test("lista real: todas as construções do esboço, sem erro sobre a ilha planejada", function()
		local chao = Ruas.chaoDaIlha()
		local rede = Ruas.montar(chao)
		local lotes, problemas = Lotes.calcular(rede, chao, Lista.LOTES)
		expect.equal(#problemas, 0)
		local conta: { [string]: number } = {}
		for _, l in lotes do
			conta[l.tipo] = (conta[l.tipo] or 0) + 1
		end
		expect.equal(conta.casa, 49) -- 21 mansões, 5 na encosta e 23 no Residencial
		expect.equal(conta.terreno, 15)
		expect.equal(conta.empresa, 10) -- cada uma num canto da cidade
		expect.equal(conta.predio, nil) -- os 2 prédios de apartamentos viraram o Passeio da Avenida
		expect.equal(conta.posto, 3)
		local rel = Lotes.verificar(lotes, rede, chao)
		if #rel.erros > 0 then
			error(table.concat(rel.erros, "\n"))
		end
	end)

	t.test("fachadas: enchem a rua dos dois lados, crescem até o vizinho e respeitam o que existe", function()
		local chao = chaoPlano()
		local rede = redeReta(chao)
		-- um lote da lista no meio do lado de cima (z < 0)
		local existentes = Lotes.calcular(rede, chao, {
			com(base("banco"), { via = "R", em = { 200, -40 }, frente = 60, fundo = 40 }),
		})
		local novas = Lotes.preencher(rede, chao, existentes, {
			{ via = "R", fundo = 50, frentes = { 40 }, distrito = "Teste", historia = "VOX-0", fundoMax = 80 },
		}, 1)
		expect.truthy(#novas >= 12)
		expect.equal(novas[1].id, "fachada-1")
		local todos = table.clone(existentes)
		for _, f in novas do
			expect.equal(f.tipo, "fachada")
			expect.truthy(f.fundo <= 80)
			table.insert(todos, f)
		end
		-- sem erro: nada em cima da rua nem encavalado (nem no banco)
		local rel = Lotes.verificar(todos, rede, chao)
		if #rel.erros > 0 then
			error(table.concat(rel.erros, "\n"))
		end
		-- sem vizinhos atrás, crescem até o máximo; e cobrem a rua quase inteira
		local frente = 0
		for _, f in novas do
			expect.equal(f.fundo, 80)
			frente += f.largura
		end
		expect.truthy(frente >= 2 * 400 - 60 - 2 * 40)
	end)

	t.test("lista real com fachadas: quadras cheias e nenhum erro", function()
		local chao = Ruas.chaoDaIlha()
		local rede = Ruas.montar(chao)
		local lotes = Lotes.completo(rede, chao)
		local fachadas = 0
		for _, l in lotes do
			if l.tipo == "fachada" then
				fachadas += 1
			end
		end
		-- o número cai conforme as quadras ganham prédios com interior (VOX-29 a VOX-31)
		-- e com a via expressa e a praia (VOX-27), que ocuparam o lugar de várias
		expect.truthy(fachadas >= 50)
		local rel = Lotes.verificar(lotes, rede, chao)
		if #rel.erros > 0 then
			error(table.concat(rel.erros, "\n", 1, math.min(#rel.erros, 10)))
		end
	end)
end
