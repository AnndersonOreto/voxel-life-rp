--!strict
-- Floresta dos Lenhadores (VOX-26): pinheiros altos dos dois lados da estrada que vai à
-- Madeireira. Cada pinheiro de corte tem um ponto `arvore`; em volta, tocos, troncos caídos,
-- samambaias e pedras. Sem texto. Tudo em coordenadas do mundo.

local G = require(script.Parent.MontanhaPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.MontanhaMapa)
local MataPecas = require(script.Parent.MataPecas)

local F = {}

F.AREA = { -190, 446, -1292, -1160 } -- x0, x1, z0, z1
F.CORTE = 80 -- pinheiros de corte, no máximo
F.PASSO = 15

export type Arvore = { p: Vector3, altura: number }

-- Onde ficam os pinheiros de corte: em chão quase plano, onde o lenhador chega andando.
function F.arvores(): { Arvore }
	local s = Random.new(2617)
	local a = F.AREA
	local candidatas: { Arvore } = {}
	for x = a[1], a[2], F.PASSO do
		for z = a[3], a[4], F.PASSO do
			local px, pz = x + s:NextNumber(-4.5, 4.5), z + s:NextNumber(-4.5, 4.5)
			local altura = s:NextNumber(32, 47)
			if not Mapa.livre(px, pz, 5) or Mapa.desnivel(px, pz, 6) > 7 then
				continue
			end
			table.insert(candidatas, { p = Vector3.new(px, Mapa.solo(px, pz), pz), altura = altura })
		end
	end
	-- se sobrar, tira de forma espalhada
	local lista: { Arvore } = {}
	local n = math.min(#candidatas, F.CORTE)
	for i = 1, n do
		table.insert(lista, candidatas[math.floor((i - 0.5) * #candidatas / n) + 1])
	end
	return lista
end

function F.construir(modelo: Model, _cf: CFrame)
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(2618)
	local corte = o:grupo("PinheirosDeCorte")
	local arvores = F.arvores()
	for _, a in arvores do
		local g = corte:grupo("Pinheiro"):em(CFrame.new(a.p) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
		G.pinheiro(g, a.altura, s)
		-- o ponto fica do lado de onde o chão é mais alto, para não ficar no ar
		local melhor, alto = Vector3.new(3.4, 0, 0), -math.huge
		for _, d in { Vector3.new(3.4, 0, 0), Vector3.new(-3.4, 0, 0), Vector3.new(0, 0, 3.4), Vector3.new(0, 0, -3.4) } do
			local h = Mapa.solo(a.p.X + d.X, a.p.Z + d.Z)
			if h > alto + 0.2 then
				melhor, alto = d, h
			end
		end
		local p = o:ponto("arvore", a.p.X + melhor.X, alto + 3, a.p.Z + melhor.Z, 0)
		p:SetAttribute("altura", math.round(a.altura))
	end
	-- o que cresce em volta
	local verde = o:grupo("Verde")
	local baixas = { "capim", "arbusto", "capim", "capim", "pedra", "arbusto" }
	local a = F.AREA
	for x = a[1], a[2], 10 do
		for z = a[3] - 44, a[4], 10 do
			local px, pz = x + s:NextNumber(-4, 4), z + s:NextNumber(-4, 4)
			local sorte = s:NextNumber()
			if sorte > 0.62 or not Mapa.livre(px, pz, 2) then
				continue
			end
			local y = Mapa.solo(px, pz)
			local perto = false
			for _, t in arvores do
				perto = perto or (t.p.X - px) ^ 2 + (t.p.Z - pz) ^ 2 < 25
			end
			if perto then
				continue
			end
			local g = verde:em(CFrame.new(px, y - 0.2, pz) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
			local plano = Mapa.desnivel(px, pz, 5) < 5
			if z < a[3] - 4 then
				-- mais embaixo, na beira do mar: pinheiros menores, sem corte
				if sorte < 0.2 and plano and Mapa.livre(px, pz, 5) then
					G.pinheiro(g, s:NextNumber(20, 30), s)
				end
			elseif sorte < 0.06 and plano then
				MataPecas.toco(g, s:NextNumber(1.8, 2.8), s)
			elseif sorte < 0.085 and plano and Mapa.livre(px, pz, 8) then
				MataPecas.tombada(g, s:NextNumber(12, 17), s)
			elseif sorte < 0.1 and plano and Mapa.livre(px, pz, 6) then
				G.tora(g:em(CFrame.new(0, 0.2, 0)), s:NextNumber(8, 11), 1.8)
			elseif plano then
				J.PLANTAS[baixas[s:NextInteger(1, #baixas)]](g, s)
			end
		end
	end
end

function F.planta(): { [string]: any }
	return { construir = F.construir, semChao = true, natural = true }
end

return F
