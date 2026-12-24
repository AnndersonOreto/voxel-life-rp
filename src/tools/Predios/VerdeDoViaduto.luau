--!strict
-- O verde da via expressa (VOX-31): as sobras entre as alças e dos dois lados do viaduto viram
-- uma faixa de árvores, arbustos e pedras, a divisória natural entre o centro e a zona
-- industrial. Embaixo da pista só tem pedra, mato baixo e um pouco de lixo. Sem texto.
--
-- Tudo em coordenadas do mundo: a pista vem de Ruas e os lotes ficam livres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local C = require(script.Parent.PracaPecas)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local Kit = require(script.Parent.Kit)
local LixoPecas = require(script.Parent.LixoPecas)
local Lotes = require(script.Parent.Parent.Lotes)
local MataPecas = require(script.Parent.MataPecas)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Verde = {}

Verde.VIA = "Avenida da Praia"
Verde.LARGURA = 58 -- quanto a faixa verde vai além da beira do viaduto, de cada lado
Verde.PASSO = 9

local COPAS = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde }

function Verde.planta(): any
	return { construir = Verde.construir, semChao = true, natural = true, altura = 12 }
end

function Verde.construir(modelo: Model, _cf: CFrame)
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local via
	for _, v in rede.vias do
		if v.nome == Verde.VIA then
			via = v
		end
	end
	assert(via and via.viaduto, "[Predios] verde do viaduto: a via expressa não existe")
	local viaduto = via.viaduto
	local meia = via.asfalto / 2
	local lotes = {}
	for _, l in Lotes.ler() do
		if not l.area then
			table.insert(lotes, l)
		end
	end
	local perto = {} -- só as vias que passam por aqui
	for _, v in rede.vias do
		for _, a in v.am do
			local s, d = Alcas.projetar(via.am, a.x, a.z)
			if v == via or (d < Verde.LARGURA + 80 and s > viaduto.de - 60 and s < viaduto.ate + 60) then
				table.insert(perto, v)
				break
			end
		end
	end

	-- (x, z) fica a `r` studs de tudo? embaixo da pista elevada, só com `baixo`.
	local function livre(x: number, z: number, r: number, baixo: boolean): boolean
		for _, v in perto do
			local s, d = Alcas.projetar(v.am, x, z)
			if v == via then
				if s > viaduto.de and s < viaduto.ate then
					local alto = Alcas.elevacao(viaduto, s)
					local muro = alto < 12
					if (muro or not baixo) and d < meia + 4 + r then
						return false
					end
				elseif d < v.total / 2 + 2 + r then
					return false
				end
			elseif d < v.total / 2 + 1.5 + r then
				return false
			end
		end
		local trem = rede.trem
		if trem then
			local _, d = Alcas.projetar(trem.am, x, z)
			if d < 18 + r then
				return false
			end
		end
		for _, l in lotes do
			if Lotes.distancia(l, x, z) < 3 + r then
				return false
			end
		end
		return true
	end

	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(2412)
	local verde, embaixo = o:grupo("Verde"), o:grupo("Embaixo")
	local postas: { { number } } = {}
	local function longe(x: number, z: number, r: number): boolean
		for _, p in postas do
			if Geometria.dist(p[1], p[2], x, z) < p[3] + r then
				return false
			end
		end
		return true
	end
	local ate = meia + Verde.LARGURA
	for q = viaduto.de, viaduto.ate, Verde.PASSO do
		for lateral = -ate, ate, Verde.PASSO do
			local p, dx, dz = Ruas.pontoEm(via.am, via.ys, q)
			local nx, nz = Geometria.normal(dx, dz)
			local x = p.X + nx * lateral + s:NextNumber(-3.6, 3.6)
			local z = p.Z + nz * lateral + s:NextNumber(-3.6, 3.6)
			local giro = CFrame.Angles(0, s:NextNumber(0, 6), 0)
			local onde = CFrame.new(x, chao.altura(x, z) - 0.2, z) * giro
			if math.abs(lateral) < meia + 2 then
				if livre(x, z, 2, true) and longe(x, z, 2.5) then
					local g = embaixo:em(onde)
					local sorte = s:NextNumber()
					if sorte < 0.34 then
						C.pedra(g, s:NextInteger(1, 3))
					elseif sorte < 0.55 then
						MataPecas.pedrinha(g, s:NextNumber(0.5, 1.1), s)
					elseif sorte < 0.68 then
						MataPecas.capim(g, s:NextNumber(1.4, 2.4), s)
					elseif sorte < 0.76 then
						LixoPecas.miudo(g, s)
					else
						continue
					end
					table.insert(postas, { x, z, 2.5 })
				end
				continue
			end
			-- as árvores vêm em manchas, com clareiras
			local mancha = math.noise(x / 46, z / 46, 3.7)
			local copa = s:NextNumber(7, 11)
			if mancha > -0.2 and livre(x, z, copa / 2, false) and longe(x, z, copa / 2 + 1) then
				local g = verde:em(onde)
				if s:NextNumber() < 0.22 then
					local alto = s:NextNumber(14, 21)
					C.pinheiro(g, alto, alto * 0.24, s:NextInteger(1, 3))
				else
					C.frondosa(g, s:NextNumber(11, 17), copa, COPAS[s:NextInteger(1, #COPAS)])
				end
				table.insert(postas, { x, z, copa / 2 })
			elseif s:NextNumber() < 0.6 and livre(x, z, 1.8, false) and longe(x, z, 2.4) then
				local g = verde:em(onde)
				local sorte = s:NextNumber()
				if sorte < 0.45 then
					MataPecas.arbusto(g, s:NextNumber(1.3, 2.4), s)
				elseif sorte < 0.6 then
					C.pedra(g, s:NextInteger(1, 3))
				elseif sorte < 0.75 then
					MataPecas.flores(g, s)
				else
					MataPecas.capim(g, s:NextNumber(1.6, 2.8), s)
				end
				table.insert(postas, { x, z, 2.4 })
			end
		end
	end
end

return Verde
