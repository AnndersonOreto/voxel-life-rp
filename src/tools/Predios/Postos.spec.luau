--!strict
-- Testes do VOX-34: os Postos 2 e 3 e as cabines de caixa eletrônico. Dá para andar por tudo,
-- os caminhões passam e param, e cada lugar tem os pontos que as mecânicas vão usar.

local Workspace = game:GetService("Workspace")

local Andar = require(script.Parent.Andar)
local Cabine = require(script.Parent.CabineDeCaixa)
local Kit = require(script.Parent.Kit)
local Lista = require(script.Parent.Parent.Lotes.Lista)
local Lotes = require(script.Parent.Parent.Lotes)
local Pontos = require(script.Parent.Pontos)
local PostoDaPraia = require(script.Parent.PostoDaPraia)
local PostoIndustrial = require(script.Parent.PostoIndustrial)
local Predios = require(script.Parent)

local NO_ALTO = 3000 -- longe do mapa, para o teste não esbarrar em nada

local function montar(id: string, modulo: any): (Model, CFrame)
	local alvo = {
		id = id,
		nome = id,
		tipo = "posto",
		distrito = "Teste",
		historia = "VOX-34",
		area = false,
		agua = false,
		cf = CFrame.new(0, NO_ALTO, 0),
		largura = modulo.LARGURA,
		fundo = modulo.FUNDO,
	} :: Lotes.Lote
	return Predios.montar(alvo, { alvo }, NO_ALTO) :: Model, alvo.cf
end

local function doTipo(modelo: Model, tipo: string): { BasePart }
	return Pontos.doModelo(modelo)[tipo] or {}
end

-- O que barra um corpo desse tamanho parado ali (nil = livre).
local function bloqueio(modelo: Model, cf: CFrame, tamanho: Vector3): string?
	local filtro = OverlapParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { modelo }
	filtro.RespectCanCollide = true
	for _, toque in Workspace:GetPartBoundsInBox(cf, tamanho, filtro) do
		if not Kit.ehDePorta(toque) then
			return toque.Name
		end
	end
	return nil
end

-- Pontos do modelo (menos as vagas) e lugares extras, aonde se chega a pé.
local function perdidos(modelo: Model, cf: CFrame, inicio: Vector3, extras: { [string]: Vector3 }, limites: { number })
	local alvos = table.clone(extras)
	for tipo, grupo in Pontos.doModelo(modelo) do
		for i, p in grupo do
			local q = cf:PointToObjectSpace(p.Position)
			alvos[`{tipo}-{i}`] = Vector3.new(q.X, 0.1, q.Z)
		end
	end
	modelo.Parent = Workspace
	local lista = Andar.perdidos(cf, inicio, alvos, limites)
	return lista
end

return function(t)
	local expect = t.expect

	t.test("posto 2: 8 bombas de carro, 4 de caminhão e tudo se alcança a pé", function()
		local modelo, cf = montar("posto-2", PostoIndustrial)
		local lista = perdidos(modelo, cf, Vector3.new(-33, 0.1, -50), {
			salao = Vector3.new(-3, 0.1, 44),
			porta_do_patio = Vector3.new(-24, 0.1, 44),
			atras_do_balcao = Vector3.new(17, 0.1, 40),
			banheiro_1 = Vector3.new(22.6, 0.1, 52),
			banheiro_2 = Vector3.new(30, 0.1, 52),
			saida = Vector3.new(33, 0.1, -50),
		}, { -78, 43, -58, 58 })
		local numeros, diesel = {}, 0
		for _, p in doTipo(modelo, "bomba") do
			numeros[p:GetAttribute("numero") :: number] = true
			if p:GetAttribute("combustivel") == "diesel" then
				diesel += 1
			end
		end
		local faltam = Pontos.conferir(modelo, "posto-2", {})
		modelo:Destroy()
		expect.deepEqual(lista, {})
		expect.equal(#numeros, 12)
		expect.equal(diesel, 4)
		expect.deepEqual(faltam, {})
	end)

	t.test("posto 2: o caminhão entra, abastece, estaciona e sai", function()
		local modelo, cf = montar("posto-2", PostoIndustrial)
		modelo.Parent = Workspace
		local presos = {}
		-- caminhão de 8,6 x 13 x 27, deitado em x ou em z
		local emZ, emX = Vector3.new(8.6, 12.4, 27), Vector3.new(27, 12.4, 8.6)
		for _, q in
			{
				{ -27, -36, emZ },
				{ -27, 0, emZ },
				{ -13, 3, emX },
				{ 13, 3, emX },
				{ -13, 16.4, emX },
				{ 13, 16.4, emX },
				{ 33, 8, emZ },
				{ 33, -38, emZ },
			} :: { any }
		do
			local b = bloqueio(modelo, cf * CFrame.new(q[1], 7.2, q[2]), q[3])
			if b then
				table.insert(presos, `{q[1]},{q[2]}: {b}`)
			end
		end
		local vagas = doTipo(modelo, "vaga_de_caminhao")
		for _, p in vagas do
			local q = cf:PointToObjectSpace(p.Position)
			local b = bloqueio(modelo, cf * CFrame.new(q.X, 7.2, q.Z), emX)
			if b then
				table.insert(presos, `vaga: {b}`)
			end
		end
		modelo:Destroy()
		expect.deepEqual(presos, {})
		expect.equal(#vagas, PostoIndustrial.CAMINHOES)
	end)

	t.test("posto 3: pequeno, com 4 bombas, conveniência e as cores da marca", function()
		local modelo, cf = montar("posto-3", PostoDaPraia)
		local lista = perdidos(modelo, cf, Vector3.new(-16, 0.1, -24), {
			loja = Vector3.new(16, 0.1, 10),
			atras_do_caixa = Vector3.new(26.6, 0.1, 12),
			banheiro = Vector3.new(24, 0.1, 22.6),
			deque = Vector3.new(-6, 0.1, 17),
			saida = Vector3.new(22, 0.1, -24),
		}, { -33, 33, -28, 28 })
		local faltam = Pontos.conferir(modelo, "posto-3", {})
		local presos = {}
		for _, q in { { -16, -24 }, { 22, -24 }, { 2, -15 }, { 2, -2.6 }, { -22, 2 } } do
			local b = bloqueio(modelo, cf * CFrame.new(q[1], 4.4, q[2]), Vector3.new(7, 6, 7))
			if b then
				table.insert(presos, `{q[1]},{q[2]}: {b}`)
			end
		end
		modelo:Destroy()
		expect.deepEqual(lista, {})
		expect.deepEqual(faltam, {})
		expect.deepEqual(presos, {})
	end)

	t.test("caixas eletrônicos: praia, Residencial e zona industrial, nenhum na Favela", function()
		for _, id in Cabine.IDS do
			local modelo, cf = montar(id, Cabine)
			local lista = perdidos(modelo, cf, Vector3.new(0, 0.1, -9), {}, { -9, 9, -10, 6 })
			local caixas = #doTipo(modelo, "atm")
			modelo:Destroy()
			expect.deepEqual(lista, {})
			expect.equal(caixas, Cabine.CAIXAS)
			expect.equal(Pontos.EXIGIDOS[id].atm, Cabine.CAIXAS)
		end
		local distritos = {}
		for _, l in Lista.LOTES :: { any } do
			if table.find(Cabine.IDS, l.id) then
				table.insert(distritos, l.distrito)
			end
		end
		table.sort(distritos)
		expect.deepEqual(distritos, { "Costa", "Industrial", "Residencial" })
		expect.equal((Pontos.EXIGIDOS.favela :: any).atm, nil)
	end)
end
