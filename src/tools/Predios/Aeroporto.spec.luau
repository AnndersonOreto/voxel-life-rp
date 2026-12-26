--!strict
-- Testes do aeroporto e das estações Montanha e Oeste (VOX-33): dá para andar por tudo, a pista
-- fica livre, as luzes de aproximação correm para o lado certo e as estações ficam no trilho.

local Workspace = game:GetService("Workspace")

local AeroportoEstacionamento = require(script.Parent.AeroportoEstacionamento)
local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local Andar = require(script.Parent.Andar)
local EstacaoMontanha = require(script.Parent.EstacaoMontanha)
local EstacaoOeste = require(script.Parent.EstacaoOeste)
local Hangar = require(script.Parent.Hangar)
local HeliportoCivil = require(script.Parent.HeliportoCivil)
local Lista = require(script.Parent.Parent.Lotes.Lista)
local Pista = require(script.Parent.Pista)
local PistaLuzes = require(script.Parent.PistaLuzes)
local Ruas = require(script.Parent.Parent.Ruas)
local Terminal = require(script.Parent.Terminal)
local TorreDeControle = require(script.Parent.TorreDeControle)
local TrilhaDaIlha = require(script.Parent.TrilhaDaIlha)
local TrilhaOeste = require(script.Parent.TrilhaOeste)

local NO_ALTO = 3000 -- longe do mapa, para o teste não esbarrar em nada

-- O que está no caminho de uma caixa (nil = livre).
local function bloqueio(modelo: Model, cf: CFrame, tamanho: Vector3): string?
	local filtro = OverlapParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { modelo }
	filtro.RespectCanCollide = true
	local toque = Workspace:GetPartBoundsInBox(cf, tamanho, filtro)[1]
	return if toque then toque.Name else nil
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

local function montar(modulo: any): (Model, CFrame)
	local cf = CFrame.new(0, NO_ALTO, 0)
	local modelo = Instance.new("Model")
	modulo.construir(modelo, cf)
	return modelo, cf
end

local function perdidos(modulo: any, frente: boolean, solo: number): { string }
	local modelo, cf = montar(modulo)
	local base = if frente then cf * CFrame.new(0, 0, -modulo.FUNDO / 2) else cf
	modelo.Parent = Workspace
	local chao = Instance.new("Part")
	chao.Anchored = true
	chao.Size = Vector3.new(modulo.LARGURA + 40, 1, modulo.FUNDO + 80)
	chao.CFrame = cf * CFrame.new(0, solo - 0.5, 0)
	chao.Parent = Workspace
	local lista = Andar.perdidos(base, modulo.INICIO, modulo.alvos(), modulo.LIMITES)
	modelo:Destroy()
	chao:Destroy()
	return lista
end

return function(t)
	local expect = t.expect

	t.test("aeroporto: dá para andar por todos os lugares, sem pular", function()
		local lugares: { { any } } = {
			{ "terminal", Terminal, true, -0.1 },
			{ "torre", TorreDeControle, true, -0.1 },
			{ "hangar", Hangar, true, -0.6 },
			{ "heliponto", HeliportoCivil, true, -0.1 },
			{ "estacionamento", AeroportoEstacionamento, true, -0.1 },
			{ "estacao-montanha", EstacaoMontanha, false, EstacaoMontanha.CHAO },
			{ "estacao-oeste", EstacaoOeste, false, EstacaoOeste.CHAO },
		}
		for _, l in lugares do
			local faltam = perdidos(l[2], l[3], l[4])
			if #faltam > 0 then
				error(`{l[1]}: não dá para chegar em {table.concat(faltam, ", ")}`)
			end
		end
	end)

	t.test("pista: livre de ponta a ponta, de concreto, com lugar para os aviões", function()
		local modelo, cf = montar(Pista)
		modelo.Parent = Workspace
		local livre = Vector3.new(2 * Pista.MEIA, 24, 2 * Pista.BORDA - 2)
		local barra = bloqueio(modelo, cf * CFrame.new(0, Pista.TOPO + 13, 0), livre)
		local piso = Workspace:Raycast((cf * CFrame.new(103, 40, 11)).Position, Vector3.new(0, -60, 0))
		local vagas: { [string]: string } = {}
		for i, p in pontos(modelo, "spawn_de_aviao") do
			local onde = CFrame.new(p.Position.X, NO_ALTO + Pista.TOPO + 10, p.Position.Z)
			vagas[tostring(i)] = bloqueio(modelo, onde, Vector3.new(36, 16, 36)) or "livre"
		end
		modelo:Destroy()
		expect.equal(barra, nil)
		expect.truthy(piso ~= nil and piso.Material == Enum.Material.Concrete)
		expect.deepEqual(vagas, { ["1"] = "livre", ["2"] = "livre", ["3"] = "livre", ["4"] = "livre" })
		expect.truthy(Pista.MEIA * 2 >= 1100)
		-- a ponta do táxi é redonda: no canto de fora é grama
		local fora = Pista.PONTA + Pista.TAXI_MEIA - 2
		expect.falsy(Pista.piso(fora, Pista.TAXI - Pista.TAXI_MEIA + 2, 0))
		expect.truthy(Pista.piso(Pista.PONTA, Pista.TAXI + Pista.CURVA, 0))
	end)

	t.test("luzes da pista: a sequência corre do mar para a cabeceira, em linha reta", function()
		local modelo = montar(Pista)
		local grupos = 0
		for _, m in modelo:GetDescendants() do
			if m:HasTag(PistaLuzes.TAG_SEQUENCIA) then
				grupos += 1
				local x: { number } = {}
				local reta = true
				for _, f in m:GetChildren() do
					local p = f :: BasePart
					x[f:GetAttribute("Ordem") :: number] = math.abs(p.Position.X)
					reta = reta and math.abs(p.Position.Z) < 0.1
				end
				expect.truthy(reta)
				expect.truthy(#x >= 5)
				for i = 2, #x do
					expect.truthy(x[i] < x[i - 1])
				end
			end
		end
		modelo:Destroy()
		expect.equal(grupos, 2)
	end)

	t.test("rua do aeroporto: simples até a ilha, e lá uma volta de mão única na porta do Terminal", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local vias: { [string]: any } = {}
		for _, v in rede.vias do
			vias[v.nome] = v
		end
		local ida, volta = vias["Embarque do Aeroporto"], vias["Saída do Aeroporto"]
		expect.equal(vias["Rua do Aeroporto"].tipo, "rua")
		expect.truthy(vias["Rua do Aeroporto"].levadica ~= nil)
		expect.truthy(ida.t.mao and volta.t.mao)
		-- a volta fecha: a ida acaba onde a saída começa, e as duas se juntam na rua
		local a, b, c, d = ida.am[1], ida.am[#ida.am], volta.am[1], volta.am[#volta.am]
		expect.near((a.x - d.x) ^ 2 + (a.z - d.z) ^ 2, 0, 0.1)
		expect.near((b.x - c.x) ^ 2 + (b.z - c.z) ^ 2, 0, 0.1)
		-- a porta do Terminal fica à direita de quem passa, encostada na calçada
		local porta = Terminal.CENTRO - Vector3.new(Terminal.FUNDO / 2, 0, 0)
		local _, longe = Alcas.projetar(ida.am, porta.X, porta.Z)
		expect.near(longe, ida.total / 2, 5)
		expect.truthy(porta.X > b.x)
		-- nenhuma rua entra no aeroporto
		for _, v in rede.vias do
			for _, q in v.am do
				expect.falsy(Pista.dentro(q.x, q.z))
			end
		end
	end)

	t.test("trilha da ilha: da ponte de madeira até a rua, por fora da cerca e sem reta comprida", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local chao = Ruas.chaoDaIlha()
		local pts = TrilhaDaIlha.caminho()
		local ponte, saida
		for _, v in rede.vias do
			if v.nome == "Calçadão" then
				ponte = v
			elseif v.nome == "Saída do Aeroporto" then
				saida = v
			end
		end
		local _, noComeco = Alcas.projetar(ponte.am, pts[1].X, pts[1].Z)
		expect.truthy(noComeco < 6)
		local fim = pts[#pts]
		local _, noFim = Alcas.projetar(saida.am, fim.X, fim.Z)
		expect.near(noFim, saida.total / 2, 1.5)
		local rumo, reta = nil :: Vector3?, 0
		for i = 1, #pts - 1 do
			local p, q = pts[i], pts[i + 1]
			expect.falsy(Pista.dentro(p.X, p.Z))
			expect.truthy(chao.altura(p.X, p.Z) > 5)
			local d = (q - p).Unit
			if not rumo or rumo:Dot(d) < math.cos(math.rad(12)) then
				rumo, reta = d, 0
			end
			reta += (q - p).Magnitude
			expect.truthy(reta < 45)
		end
	end)

	t.test("estações Montanha e Oeste: em cima do trilho, planas e com o trem livre", function()
		local trem = Ruas.montar(Ruas.chaoDaIlha()).trem :: any
		local angulos = {}
		for _, l in Lista.LOTES do
			angulos[(l :: any).id] = (l :: any).angulo
		end
		for id, S in { ["estacao-montanha"] = EstacaoMontanha :: any, ["estacao-oeste"] = EstacaoOeste :: any } do
			-- a frente do lote olha para `angulo` (0 = norte, 90 = leste)
			local a = math.rad(angulos[id])
			local frente = Vector3.new(math.sin(a), 0, -math.cos(a))
			local base = CFrame.lookAt(S.CENTRO, S.CENTRO + frente)
			for x = -50, 50, 10 do
				local p = base * Vector3.new(x, 0, 0)
				local _, d = Alcas.projetar(trem.am, p.X, p.Z)
				expect.truthy(d < 1.2)
				local perto, y = math.huge, 0
				for i, q in trem.am do
					local e = (q.x - p.X) ^ 2 + (q.z - p.Z) ^ 2
					if e < perto then
						perto, y = e, trem.ys[i]
					end
				end
				expect.near(y, S.CENTRO.Y - 1.2, 0.05)
			end
			local modelo, cf = montar(S)
			modelo.Parent = Workspace
			local barra: string? = nil
			for x = -54, 54, 6 do
				barra = barra or bloqueio(modelo, cf * CFrame.new(x, 6.9, 0), Vector3.new(6, 13.6, 10.4))
			end
			modelo:Destroy()
			expect.equal(barra, nil)
		end
	end)

	t.test("trilha da Estação Oeste: chega à calçada da Rua das Mansões, com a passarela alta", function()
		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local pts = TrilhaOeste.caminho()
		local fim = pts[#pts]
		for _, via in rede.vias do
			if via.nome == "Rua das Mansões" then
				local _, d = Alcas.projetar(via.am, fim.X, fim.Z)
				expect.near(d, via.total / 2, 4)
			end
		end
		expect.truthy(TrilhaOeste.LIVRE >= 16)
	end)
end
