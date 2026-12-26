--!strict
-- Testes do VOX-119: o porto se percorre a pé e de caminhão, a água da montanha só desce, e os
-- cenários (no lugar das fachadas e ao lado da Favela) são só paisagem, sem texto nem ponto.

local Workspace = game:GetService("Workspace")

local Andar = require(script.Parent.Andar)
local C = require(script.Parent.CenariosPecas)
local Cenarios = require(script.Parent.Cenarios)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local Pontos = require(script.Parent.Pontos)
local Porto = require(script.Parent.Porto)
local Predios = require(script.Parent)
local Serra = require(script.Parent.Parent.Ilha.Serra)
local Solo = require(script.Parent.SoloSolto)
local T = require(script.Parent.TerrenoDaFavela)

local NO_ALTO = 3000 -- longe do mapa, para o teste não esbarrar em nada

return function(t)
	local expect = t.expect

	t.test("porto: tudo se alcança a pé e o caminhão entra, atravessa e sai", function()
		local lote = {
			id = "porto",
			nome = "porto",
			tipo = "trabalho",
			distrito = "Teste",
			historia = "VOX-119",
			area = true,
			agua = true,
			cf = CFrame.new(0, NO_ALTO, 0),
			largura = Porto.LARGURA,
			fundo = Porto.FUNDO,
		} :: Lotes.Lote
		local modelo = Predios.montar(lote, { lote }, NO_ALTO) :: Model
		local base = lote.cf * CFrame.new(0, 0, -Porto.FUNDO / 2)
		modelo.Parent = Workspace
		local perdidos = Andar.perdidos(base, Vector3.new(-56, 0.1, 20), Porto.alvos(), { -212, 204, 2, 256 })
		local filtro = OverlapParams.new()
		filtro.FilterType = Enum.RaycastFilterType.Include
		filtro.FilterDescendantsInstances = { modelo }
		filtro.RespectCanCollide = true
		local presos = {}
		local emZ, emX = Vector3.new(8.6, 12.4, 27), Vector3.new(27, 12.4, 8.6)
		local meio = (Porto.PISTA[1] + Porto.PISTA[2]) / 2
		for _, q in
			{
				{ Porto.ENTRA, 45, emZ },
				{ Porto.SAI, 45, emZ },
				{ -130, meio, emX },
				{ 0, meio, emX },
				{ 60, meio, emX },
			} :: { any }
		do
			local bate = Workspace:GetPartBoundsInBox(base * CFrame.new(q[1], 7.4, q[2]), q[3], filtro)[1]
			if bate then
				table.insert(presos, `{q[1]},{q[2]}: {bate.Name}`)
			end
		end
		local faltam = Pontos.conferir(modelo, "porto", {})
		modelo:Destroy()
		expect.deepEqual(perdidos, {})
		expect.deepEqual(presos, {})
		expect.deepEqual(faltam, {})
	end)

	t.test("montanha: cada lago cai num lago mais baixo e a trilha nunca é íngreme demais", function()
		for i = 2, 3 do
			local alto, baixo = Serra.LAGOS[i], Serra.LAGOS[i - 1]
			expect.truthy(alto.nivel > baixo.nivel + 20)
			expect.truthy(alto.saida ~= nil and Serra.margem(alto, alto.saida :: number, alto.z) < 0)
			-- a queda, reta para o sul, acaba dentro do lago de baixo
			expect.truthy(baixo.z > alto.z and Serra.margem(baixo, alto.saida :: number, baixo.z) < -4)
		end
		for i = 1, #Serra.TRILHA - 1 do
			local a, b = Serra.TRILHA[i], Serra.TRILHA[i + 1]
			local longe = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
			expect.truthy(math.abs(a[3] - b[3]) / longe < 0.6)
			expect.truthy(Serra.daAgua(a[1], a[2]) > 0)
		end
	end)

	t.test("lado da favela: mais terra perto do morro, mais verde perto do mar", function()
		local perto, longe, n = 0, 0, 0
		for k = 0, 60 do
			perto += T.degradado(1160, -640 + k * 5)
			longe += T.degradado(1540, -640 + k * 5)
			n += 1
		end
		expect.truthy(perto / n > longe / n + 0.25)
		local vistos: { [Enum.Material]: number } = {}
		for x = 1000, 1540, 9 do
			for z = -900, -240, 9 do
				local _, material = T.solo(x, z)
				local m = material or Enum.Material.Air
				vistos[m] = (vistos[m] or 0) + 1
			end
		end
		for _, m in { Enum.Material.Grass, Enum.Material.Ground, Enum.Material.Mud, Enum.Material.Basalt } do
			expect.truthy((vistos[m] or 0) > 60)
		end
	end)

	t.test("lado da favela: campinho plano, poça funda e trilhas sem degrau", function()
		local c = T.CAMPO
		expect.equal(T.solo(c.x, c.z), 0)
		expect.truthy(T.solo(T.POCA.x, T.POCA.z) < -3)
		for _, trilha in T.TRILHAS do
			for i = 1, #trilha - 1 do
				local a, b = trilha[i], trilha[i + 1]
				local antes: number? = nil
				local n = math.ceil(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) / 4)
				for k = 0, n do
					local x, z = a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n
					local h = T.solo(x, z)
					local vala = T.daPoca(x, z) < 2.6 -- a tábua passa por cima
					if antes and not vala then
						expect.truthy(math.abs(h - antes) < 1.6)
					end
					antes = h
				end
			end
		end
	end)

	t.test("cenários: cenas dentro do trecho, sem encavalar, com o chão plano embaixo", function()
		local trechos = 0
		for id, trecho in Cenarios.TRECHOS do
			trechos += 1
			expect.truthy(Predios.PLANTAS[id] ~= nil)
			for i, q in trecho.cenas do
				expect.truthy(Cenarios.PECAS[q.peca] ~= nil)
				local dentro = false
				for _, a in trecho.areas do
					dentro = dentro or (q.x > a[1] and q.x < a[2] and q.z > a[3] and q.z < a[4])
				end
				expect.truthy(dentro)
				local h, material = Cenarios.solo(trecho, q.x, q.z)
				expect.equal(h, 0)
				expect.equal(material, Enum.Material.Ground)
				for k = i + 1, #trecho.cenas do
					local o = trecho.cenas[k]
					local d = math.sqrt((q.x - o.x) ^ 2 + (q.z - o.z) ^ 2)
					expect.truthy(d > q.raio + o.raio)
				end
			end
		end
		expect.equal(trechos, 7)
	end)

	t.test("cenários: nada tem texto, luz nem ponto, e tudo fica preso", function()
		local peca = C :: any
		for _, nome in
			{
				"casaFundacao",
				"casaDeTijolo",
				"sobrado",
				"comodo",
				"casaQueimada",
				"fabrica",
				"ruinaDePedra",
				"fundacaoVelha",
				"poco",
				"pneus",
				"onibus",
				"vagao",
				"barracoCaido",
			}
		do
			local modelo = Instance.new("Model")
			peca[nome](Kit.nova(modelo, CFrame.new(0, NO_ALTO, 0)), Random.new(7))
			local pecas, ruins = 0, 0
			for _, d in modelo:GetDescendants() do
				if d:IsA("BasePart") then
					pecas += 1
					ruins += if d.Anchored then 0 else 1
				elseif d:IsA("SurfaceGui") or d:IsA("Light") then
					ruins += 1
				end
			end
			local pontos = Pontos.doModelo(modelo)
			modelo:Destroy()
			expect.equal(ruins, 0)
			expect.equal(next(pontos), nil)
			expect.truthy(pecas > 5 and pecas < 1000)
		end
	end)

	t.test("parede em ruína: respeita o vão e a altura de cada pedaço", function()
		local modelo = Instance.new("Model")
		C.paredao(Kit.nova(modelo, CFrame.identity), "x", 0, -10, 10, function(x)
			return if x < 0 then 10 else 4
		end, { { -6, -3, 3, 8 } }, Color3.new(1, 0, 0), 1, 1.5)
		for _, p in modelo:GetDescendants() do
			if p:IsA("BasePart") then
				local x0, x1 = p.Position.X - p.Size.X / 2, p.Position.X + p.Size.X / 2
				local y = p.Position.Y
				expect.truthy(y < 10 and (x1 < 1.6 or y < 4.6))
				expect.truthy(not (y > 3.05 and y < 7.95 and x0 < -3.1 and x1 > -5.9))
			end
		end
		modelo:Destroy()
	end)

	t.test("solo solto: não planta em cima do que já foi posto", function()
		local ocupados: Solo.Ocupados = { { 0, 0, 5 } }
		expect.equal(Solo.vago(ocupados, 6, 0, 2), false)
		expect.equal(Solo.vago(ocupados, 8, 0, 2), true)
	end)
end
