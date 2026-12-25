--!strict
-- Testes da zona industrial e rural (VOX-32): dá para andar por cada lugar inteiro, os
-- caminhões têm passagem e a fazenda tem os canteiros prontos para plantar.

local Workspace = game:GetService("Workspace")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local Andar = require(script.Parent.Andar)
local BaseDeCombustivel = require(script.Parent.BaseDeCombustivel)
local CaminhoesPecas = require(script.Parent.CaminhoesPecas)
local CarroForte = require(script.Parent.CarroForte)
local CentroDeCargas = require(script.Parent.CentroDeCargas)
local FazendaPecas = require(script.Parent.FazendaPecas)
local Fazendas = require(script.Parent.Fazendas)
local Lista = require(script.Parent.Parent.Lotes.Lista)
local Lotes = require(script.Parent.Parent.Lotes)
local Predios = require(script.Parent)
local Ruas = require(script.Parent.Parent.Ruas)
local VerdeIndustrial = require(script.Parent.VerdeIndustrial)

local NO_ALTO = 3000 -- longe do mapa, para o teste não esbarrar em nada

local function lote(id: string, modulo: any): Lotes.Lote
	return {
		id = id,
		nome = id,
		tipo = "trabalho",
		distrito = "Teste",
		historia = "VOX-32",
		area = false,
		agua = false,
		cf = CFrame.new(0, NO_ALTO, 0),
		largura = modulo.LARGURA,
		fundo = modulo.FUNDO,
	} :: any
end

local LUGARES: { { any } } = {
	-- id, módulo, começo do passeio, altura do chão em volta
	{ "deposito", CentroDeCargas, Vector3.new(-11, 0.1, -2), 0 },
	{ "carro-forte", CarroForte, Vector3.new(-8, 0.1, -2), 0 },
	{ "base-de-combustivel", BaseDeCombustivel, Vector3.new(-22, 0.1, -2), 0 },
	{ "fazendas", Fazendas, Vector3.new(0, 0.1, -2), 0 },
}

local function montar(id: string, modulo: any): (Model, CFrame)
	local alvo = lote(id, modulo)
	local modelo = Predios.montar(alvo, { alvo }, NO_ALTO) :: Model
	return modelo, alvo.cf * CFrame.new(0, 0, -modulo.FUNDO / 2)
end

local function pontos(modelo: Model, tipo: string): { BasePart }
	local lista = {}
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("tipo") == tipo then
			table.insert(lista, p)
		end
	end
	return lista
end

-- O que barra um veículo desse tamanho parado ali (nil = livre).
local function bloqueio(modelo: Model, cf: CFrame, tamanho: Vector3): string?
	local filtro = OverlapParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { modelo }
	filtro.RespectCanCollide = true
	local toque = Workspace:GetPartBoundsInBox(cf, tamanho, filtro)[1]
	return if toque then toque.Name else nil
end

return function(t)
	local expect = t.expect

	t.test("zona industrial: dá para andar por todos os lugares, sem pular", function()
		for _, q in LUGARES do
			local id, modulo, inicio, solo = q[1], q[2], q[3], q[4]
			local modelo, base = montar(id, modulo)
			modelo.Parent = Workspace
			local w, d = modulo.LARGURA, modulo.FUNDO
			local chao = Instance.new("Part")
			chao.Anchored = true
			chao.Size = Vector3.new(w + 20, 1, d + 40)
			chao.CFrame = base * CFrame.new(0, solo - 0.5, d / 2)
			chao.Parent = Workspace
			local m = w / 2
			local perdidos = Andar.perdidos(base, inicio, modulo.alvos(), { -m, m, -8, d })
			modelo:Destroy()
			chao:Destroy()
			if #perdidos > 0 then
				error(`{id}: não dá para chegar em {table.concat(perdidos, ", ")}`)
			end
		end
	end)

	t.test("zona industrial: as peças cabem no lote de cada lugar", function()
		for _, q in LUGARES do
			local id, modulo = q[1], q[2]
			local modelo, base = montar(id, modulo)
			local m = modulo.LARGURA / 2
			for _, p in modelo:GetDescendants() do
				if p:IsA("BasePart") and p.Name ~= "Entrada" and p.Name ~= "GuiaRebaixada" then
					local v = base:PointToObjectSpace(p.Position)
					if math.abs(v.X) > m + 1.5 or v.Z < -1.5 or v.Z > modulo.FUNDO + 1.5 then
						error(`{id}: {p.Name} fora do lote em {v}`)
					end
				end
			end
			modelo:Destroy()
		end
	end)

	t.test(
		"centro de cargas: o caminhão entra por um portão e sai pelo outro, e as docas têm a altura do baú",
		function()
			local modelo, base = montar("deposito", CentroDeCargas)
			modelo.Parent = Workspace
			local barra: string? = nil
			for x = -72, 72, 12 do
				barra = barra or bloqueio(modelo, base * CFrame.new(x, 6.6, 110), Vector3.new(12, 12, 10))
			end
			local deCaminhao, aPe = #pontos(modelo, "coleta_de_caminhao"), #pontos(modelo, "coleta_a_pe")
			-- pelo menos três docas e três vagas livres para os jogadores
			local docas, vagas = 0, 0
			for _, x in CentroDeCargas.DOCAS do
				docas += if bloqueio(modelo, base * CFrame.new(x, 6.8, 90), Vector3.new(8.4, 12, 24)) then 0 else 1
			end
			for _, x in CentroDeCargas.VAGAS do
				vagas += if bloqueio(modelo, base * CFrame.new(x, 7, 87), Vector3.new(8.4, 12, 24)) then 0 else 1
			end
			modelo:Destroy()
			expect.equal(barra, nil)
			expect.equal(CentroDeCargas.PISO, CaminhoesPecas.PISO_DO_BAU)
			expect.equal(deCaminhao, 5)
			expect.equal(aPe, 3)
			expect.truthy(docas >= 3)
			expect.truthy(vagas >= 3)
		end
	)

	t.test("carro-forte: o carro passa pela eclusa, e o muro é alto e fechado", function()
		local modelo, base = montar("carro-forte", CarroForte)
		modelo.Parent = Workspace
		local e = CarroForte.ECLUSA
		local barra: string? = nil
		for z = 2, 46, 4 do
			local cf = base * CFrame.new((e[1] + e[2]) / 2, 5.6, z)
			barra = barra or bloqueio(modelo, cf, Vector3.new(9, 10, 4))
		end
		local cofres = #pontos(modelo, "cofre_do_carro_forte")
		modelo:Destroy() -- antes de conferir: uma falha não deixa o modelo no caminho dos outros testes
		expect.equal(barra, nil)
		expect.truthy(CarroForte.MURO >= 12)
		expect.equal(cofres, 1)
	end)

	t.test("combustível: o caminhão-tanque passa por baixo da cobertura e dá a volta", function()
		local modelo, base = montar("base-de-combustivel", BaseDeCombustivel)
		modelo.Parent = Workspace
		local p = BaseDeCombustivel.PORTOES[2]
		local pista: string?, volta: string? = nil, nil
		for z = 3, 80, 6 do
			-- a pista 1 está livre (o caminhão parado fica na 2); a cabine tem 9,8 de altura e
			-- passa por baixo da passarela que leva ao topo do tanque
			local ida = base * CFrame.new(BaseDeCombustivel.PISTAS[1], 5.2, z)
			pista = pista or bloqueio(modelo, ida, Vector3.new(9, 9.8, 6))
			volta = volta or bloqueio(modelo, base * CFrame.new((p[1] + p[2]) / 2, 6.4, z), Vector3.new(9, 12, 6))
		end
		local cargas = #pontos(modelo, "carregamento_de_combustivel")
		modelo:Destroy()
		expect.equal(pista, nil)
		expect.equal(volta, nil)
		expect.equal(cargas, 2)
	end)

	t.test("fazendas: canteiros vazios, sem encostar um no outro, e nenhum animal", function()
		local modelo = montar("fazendas", Fazendas)
		local c = FazendaPecas.CANTEIRO
		local lista = pontos(modelo, "canteiro")
		expect.equal(#lista, 30)
		for i, a in lista do
			expect.equal(a:GetAttribute("covas"), c.covas)
			for k = i + 1, #lista do
				local d = a.CFrame:PointToObjectSpace(lista[k].Position)
				expect.truthy(math.abs(d.X) >= c.largura + 2 or math.abs(d.Z) >= c.comprimento + 2)
			end
		end
		expect.equal(#pontos(modelo, "venda_de_sementes"), 1)
		expect.equal(#pontos(modelo, "venda_de_colheita"), 1)
		modelo:Destroy()
	end)

	t.test("zona industrial: sem galpões de fachada, e o depósito e o pátio são um lote só", function()
		for _, r in Lista.PREENCHER do
			expect.falsy((r :: any).distrito == "Industrial")
		end
		local ids = {}
		for _, l in Lista.LOTES do
			ids[(l :: any).id] = true
		end
		expect.truthy(ids.deposito and ids["carro-forte"] and ids["base-de-combustivel"] and ids.fazendas)
		expect.falsy(ids["patio-de-caminhoes"])
	end)

	t.test("verde industrial: nada em cima das ruas nem do trilho, e sem texto", function()
		local modelo = Instance.new("Model")
		VerdeIndustrial.construir(modelo, CFrame.identity)
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local troncos, ruins = 0, 0
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Tronco" then
				troncos += 1
				for _, via in rede.vias do
					local s, d = Alcas.projetar(via.am, p.Position.X, p.Position.Z)
					local v = via.viaduto
					local alto = v ~= nil and s > v.de and s < v.ate
					if d < (if alto then via.asfalto / 2 + 4 else via.total / 2) then
						ruins += 1
					end
				end
				local _, d = Alcas.projetar((rede.trem :: any).am, p.Position.X, p.Position.Z)
				if d < 16 then
					ruins += 1
				end
			end
		end
		expect.truthy(troncos > 60)
		expect.equal(ruins, 0)
		expect.equal(modelo:FindFirstChildWhichIsA("SurfaceGui", true), nil)
		modelo:Destroy()
	end)
end
