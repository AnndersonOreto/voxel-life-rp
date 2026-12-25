--!strict
-- Testes da praia (VOX-27): cada lugar de lazer cabe no lote e dá para andar por ele inteiro, e
-- a areia tem o que o dono pediu sem invadir ruas nem lotes.

local Workspace = game:GetService("Workspace")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local Andar = require(script.Parent.Andar)
local Balada = require(script.Parent.Balada)
local BarDaPraia = require(script.Parent.BarDaPraia)
local LojaDePesca = require(script.Parent.LojaDePesca)
local Lotes = require(script.Parent.Parent.Lotes)
local Marina = require(script.Parent.Marina)
local Orla = require(script.Parent.Parent.Ruas.Orla)
local PalcoDaPraia = require(script.Parent.PalcoDaPraia)
local Pier = require(script.Parent.Pier)
local Predios = require(script.Parent)
local RestauranteDaPraia = require(script.Parent.RestauranteDaPraia)
local Ruas = require(script.Parent.Parent.Ruas)

local NO_ALTO = 3000 -- longe do mapa, para o teste não esbarrar em nada

local function lote(id: string, largura: number, fundo: number, y: number): Lotes.Lote
	return {
		id = id,
		nome = id,
		tipo = "servico",
		distrito = "Teste",
		historia = "VOX-27",
		area = false,
		agua = false,
		cf = CFrame.new(0, y, 0),
		largura = largura,
		fundo = fundo,
	} :: any
end

local LUGARES: { { any } } = {
	-- id, módulo, começo do passeio, areia em volta (nil = sem chão)
	{ "artigos-de-pesca", LojaDePesca, Vector3.new(0, 0.1, 0), 0 },
	{ "restaurante", RestauranteDaPraia, Vector3.new(0, 0.1, -3), -1.2 },
	{ "bar", BarDaPraia, Vector3.new(0, 0.1, -3), -1.2 },
	{ "club", Balada, Vector3.new(-12, 0.1, -3), -1.2 },
	{ "palco", PalcoDaPraia, Vector3.new(0, 0.1, -3), -1.2 },
	{ "pier", Pier, Vector3.new(0, 0.1, -10), nil },
	{ "marina", Marina, Vector3.new(0, 10.2, -5), nil },
}

return function(t)
	local expect = t.expect

	t.test("praia: dá para andar por todos os lugares de lazer, sem pular", function()
		for _, q in LUGARES do
			local id, modulo, inicio, areia = q[1], q[2], q[3], q[4]
			local w, d = modulo.LARGURA, modulo.FUNDO
			local alvo = lote(id, w, d, NO_ALTO)
			local modelo = Predios.montar(alvo, { alvo }, NO_ALTO) :: Model
			modelo.Parent = Workspace
			local chao: Part? = nil
			if areia then
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = Vector3.new(w + 20, 1, d + 40)
				p.CFrame = alvo.cf * CFrame.new(0, areia - 0.5, 0)
				p.Parent = Workspace
				chao = p
			end
			local base = alvo.cf * CFrame.new(0, 0, -d / 2)
			local m = w / 2
			local perdidos = Andar.perdidos(base, inicio, modulo.alvos(), { -m, m, -14, d })
			modelo:Destroy()
			if chao then
				chao:Destroy()
			end
			if #perdidos > 0 then
				error(`{id}: não dá para chegar em {table.concat(perdidos, ", ")}`)
			end
		end
	end)

	t.test("balada: da pista não se vê a rua nem o mar (só as luzes de dentro iluminam)", function()
		local alvo = lote("club", Balada.LARGURA, Balada.FUNDO, NO_ALTO)
		local modelo = Predios.montar(alvo, { alvo }, NO_ALTO) :: Model
		modelo.Parent = Workspace
		local base = alvo.cf * CFrame.new(0, 0, -Balada.FUNDO / 2)
		local escapou: string? = nil
		for _, de in
			{ Vector3.new(-12, 5, 40), Vector3.new(16, 5, 34), Vector3.new(-40, 5, 52), Vector3.new(24, 12, 56) }
		do
			for i = 0, 179 do
				local a = math.rad(i * 2)
				local origem = base * de
				local dir = base:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a))) * 400
				local vistos: { Instance } = {}
				local filtro = RaycastParams.new()
				filtro.FilterType = Enum.RaycastFilterType.Exclude
				local parou = false
				for _ = 1, 40 do
					filtro.FilterDescendantsInstances = vistos
					local r = Workspace:Raycast(origem, dir, filtro)
					if not r then
						break
					end
					local peca = r.Instance :: BasePart
					if peca:IsA("BasePart") and peca.Transparency < 0.1 then
						local p = base:PointToObjectSpace(r.Position)
						parou = p.X > -81 and p.X < 45 and p.Z > 7 and p.Z < 69
						break
					end
					table.insert(vistos, peca)
				end
				if not parou then
					escapou = `de {de}, a {i * 2} graus`
				end
			end
		end
		modelo:Destroy()
		if escapou then
			error("dá para ver o lado de fora " .. escapou)
		end
	end)

	t.test("praia: os prédios não passam dos lados nem dos fundos do lote", function()
		for _, q in LUGARES do
			local id, modulo = q[1], q[2]
			if id == "pier" then
				continue -- a escada e os barcos ficam no mar, fora dele
			end
			local alvo = lote(id, modulo.LARGURA, modulo.FUNDO, 10)
			local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
			for _, p in modelo:GetDescendants() do
				if p:IsA("BasePart") and p.CanCollide then
					local v = alvo.cf:PointToObjectSpace(p.Position)
					if math.abs(v.X) > modulo.LARGURA / 2 or v.Z > modulo.FUNDO / 2 + 2.5 then
						error(`{id}: {p.Name} fora do lote em {v}`)
					end
				end
			end
			modelo:Destroy()
		end
	end)

	t.test("praia: areia viva, com as ruas e os lotes livres", function()
		local alvo = lote("praia", 780, 640, 12)
		local modelo = Predios.montar(alvo, { alvo }, 12) :: Model
		local n: { [string]: number } = {}
		local pecas = 0
		for _, x in modelo:GetDescendants() do
			n[x.Name] = (n[x.Name] or 0) + 1
			pecas += if x:IsA("BasePart") then 1 else 0
			expect.truthy(not x:IsA("SurfaceGui")) -- nada escrito na areia
		end
		expect.equal(n.Guarita, 3)
		expect.equal(n.QuadraDeVolei, nil) -- o dono tirou as quadras
		expect.equal(n.CampoDeAreia, nil)
		expect.equal(n.Quiosque, 2)
		expect.equal(n.Fogueira, 1)
		expect.truthy((n.Coqueiro or 0) >= 60)
		expect.truthy((n.GuardaSol or 0) >= 35)
		expect.truthy((n.Rochedo or 0) >= 10)
		expect.truthy(pecas < 8500) -- com a mata dos morros e os coqueiros da rua

		local rede = Ruas.montar(Ruas.chaoDaIlha())
		local vias = {}
		for _, v in rede.vias do
			for _, a in v.am do
				if a.x < -500 and a.z > 480 then
					table.insert(vias, v)
					break
				end
			end
		end
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Calcadao" then
				-- os canteiros da Rua do Píer ficam nas ilhas e na calçada, fora da pista e da ciclovia
				local daRua = p:FindFirstAncestor("Rua") ~= nil
				for _, v in vias do
					local s, d = Alcas.projetar(v.am, p.Position.X, p.Position.Z)
					local livre = v.total / 2
					if daRua and v.t.orla then
						local mar = p.Position.Z > Orla.ponto(v, s, 0).Z
						livre = v.asfalto / 2 + if mar then Orla.BANDA else 0
					end
					if d < livre then
						error(`{p.Name} em cima da {v.nome}, em {p.Position}`)
					end
				end
			end
		end
		modelo:Destroy()
	end)
end
