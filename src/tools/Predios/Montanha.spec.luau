--!strict
-- Testes da montanha (VOX-26): as cavernas das Minas ficam fechadas dentro do morro e ligadas
-- entre si, os minérios estão na parede, os prédios têm passagem, a floresta não invade a
-- estrada e as escadarias são subíveis.

local Workspace = game:GetService("Workspace")

local Andar = require(script.Parent.Andar)
local BaseJump = require(script.Parent.BaseJump)
local Floresta = require(script.Parent.Floresta)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local Madeireira = require(script.Parent.Madeireira)
local Mapa = require(script.Parent.MontanhaMapa)
local Minas = require(script.Parent.Minas)
local Mineradora = require(script.Parent.Mineradora)
local Predios = require(script.Parent)
local Serra = require(script.Parent.Serra)
local T = require(script.Parent.MinasTraco)

local NO_ALTO = 3000

local function lote(id: string, largura: number, fundo: number): Lotes.Lote
	return {
		id = id,
		nome = id,
		tipo = "trabalho",
		distrito = "Teste",
		historia = "VOX-26",
		area = false,
		agua = false,
		cf = CFrame.new(0, NO_ALTO, 0),
		largura = largura,
		fundo = fundo,
	} :: any
end

return function(t)
	local expect = t.expect

	t.test("minas: três profundidades, com rocha entre elas", function()
		expect.equal(#T.NIVEIS, 3)
		for _, s in T.SALAS do
			expect.equal(s.c.Y, T.NIVEIS[s.nivel])
			-- do teto da sala até o nível de cima (ou o de baixo até ela), rocha
			for _, outra in T.SALAS do
				if outra.nivel == s.nivel - 1 then
					local topo = s.c.Y + s.alto
					expect.truthy(outra.c.Y - topo >= 5)
				end
			end
		end
	end)

	t.test("minas: dá para seguir o trilho do pátio até o fundo", function()
		for i = 1, #Minas.TRILHO - 1 do
			local a, b = Minas.TRILHO[i], Minas.TRILHO[i + 1]
			if b.Z < 34 then
				continue
			end
			for k = 0, 8 do
				local p = a:Lerp(b, k / 8)
				if p.Z > 34 then
					local rocha = T.rocha(p + Vector3.new(0, 5, 0))
					if rocha > 0 then
						error(`rocha no caminho do trilho, em {p}`)
					end
				end
			end
		end
	end)

	t.test("minas: nenhuma caverna abre um buraco para fora do morro", function()
		local q = Mapa.PATIOS[1]
		local base = CFrame.lookAt(Vector3.new(q[1], 132, q[2]), Vector3.new(q[1] + q[3], 132, q[2] + q[4]))
			* CFrame.new(0, 0, -Minas.FUNDO / 2)
		-- de T.FACE para dentro, `cavar` refaz a rocha em volta; antes disso só o túnel da entrada
		-- pode passar onde o relevo é baixo
		expect.truthy(T.CASCA >= 8)
		for x = -90, 140, 3 do
			for z = 0, T.FACE - 1, 3 do
				if math.abs(x) <= 10 then
					continue
				end
				-- o ponto vazio mais alto da caverna nesta coluna
				for y = 40, 0, -1 do
					if T.rocha(Vector3.new(x, y, z)) <= 0 then
						local w = base * Vector3.new(x, y, z)
						if Mapa.solo(w.X, w.Z) < w.Y + 4 then
							error(`pouca rocha sobre a caverna em {w}`)
						end
						break
					end
				end
			end
		end
	end)

	t.test("minas: os minérios estão na parede, cada nível com os seus", function()
		local conta = { 0, 0, 0 }
		local tipos: { [string]: boolean } = {}
		for _, m in T.minerios() do
			conta[m.nivel] += 1
			tipos[`{m.nivel}{m.tipo}`] = true
			expect.truthy(T.rocha(m.p - m.olha * 5) > 0)
			expect.truthy(T.rocha(m.p + m.olha * 4) <= 0)
		end
		for i = 1, 3 do
			expect.truthy(conta[i] >= 20)
		end
		expect.truthy(tipos["1pedra"] and tipos["1carvao"] and tipos["2ferro"] and tipos["3ouro"])
		expect.falsy(tipos["1ouro"] or tipos["1ferro"] or tipos["2ouro"])
	end)

	t.test("montanha: dá para andar pela Mineradora, pela Madeireira e pelo base jump", function()
		for _, q in
			{
				{ "mineradora", 116, 68, Mineradora, Vector3.new(0, 0.1, 8), -34, { -62, 60, 0, 66 } },
				{ "madeireira", 116, 62, Madeireira, Vector3.new(0, 0.1, 3), -31, { -60, 58, 0, 60 } },
				{ "base-jump", 44, 40, BaseJump, Vector3.new(31, 0.1, 17), 0, { -26, 36, -26, 28 } },
			} :: { { any } }
		do
			local id = q[1]
			local alvo = lote(id, q[2], q[3])
			local modelo = Instance.new("Model")
			modelo.Parent = Workspace
			q[4].construir(modelo, alvo.cf)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = Vector3.new(160, 1, 140)
			p.CFrame = alvo.cf * CFrame.new(0, -0.5, 0)
			p.Parent = modelo
			local perdidos = Andar.perdidos(alvo.cf * CFrame.new(0, 0, q[6]), q[5], q[4].alvos(), q[7])
			modelo:Destroy()
			if #perdidos > 0 then
				error(`{id}: não dá para chegar em {table.concat(perdidos, ", ")}`)
			end
		end
	end)

	t.test("floresta: pinheiros de corte fora da estrada e em chão andável", function()
		local lista = Floresta.arvores()
		expect.truthy(#lista >= 60 and #lista <= Floresta.CORTE)
		local via = Mapa.via(Mapa.MINAS)
		for _, a in lista do
			expect.falsy(Mapa.pertoDaVia(via, a.p.X, a.p.Z, via.total / 2 + 4))
			expect.truthy(Mapa.daTrilha(a.p.X, a.p.Z) >= 8)
			expect.truthy(Mapa.desnivel(a.p.X, a.p.Z, 6) <= 7)
		end
	end)

	t.test("trilhas: escadas em esquadro, com inclinação de escada e pé no chão", function()
		for _, nos in Mapa.ESCADAS do
			for i = 1, #nos - 1 do
				local d = nos[i + 1] - nos[i]
				expect.truthy(math.abs(d.X) < 0.01 or math.abs(d.Z) < 0.01)
				local corrida = Vector3.new(d.X, 0, d.Z).Magnitude - 5
				if math.abs(d.Y) > 0.1 then
					expect.truthy(math.abs(d.Y) <= corrida * 0.8)
				end
			end
		end
	end)

	t.test("defensas: longe do asfalto dos outros e fora dos pátios", function()
		for _, trecho in Serra.defensas() do
			expect.truthy(#trecho >= 3)
			for _, p in trecho do
				expect.falsy(Mapa.noPatio(p.X, p.Z, 2))
			end
		end
	end)

	t.test("montanha: os pontos de função dos prédios", function()
		local alvo = lote("mineradora", 116, 68)
		local modelo = Predios.montar(alvo, { alvo }, NO_ALTO) :: Model
		local conta: { [string]: number } = {}
		for _, d in modelo:GetDescendants() do
			if d:HasTag(Kit.TAG_PONTO) then
				local tipo = d:GetAttribute("tipo") :: string
				conta[tipo] = (conta[tipo] or 0) + 1
			end
		end
		modelo:Destroy()
		expect.equal(conta.forno, 6)
		expect.equal(conta.venda_minerio, 2)
	end)
end
