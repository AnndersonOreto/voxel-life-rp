--!strict
-- O verde da zona industrial (VOX-32): as sobras entre as construções, a linha do trem e o mar
-- viram terreno com árvores em manchas, mato e o que uma zona industrial larga por aí:
-- paletes, pneus, tambores, entulho e contêineres velhos. Sem construção e sem texto.
--
-- Tudo em coordenadas do mundo: as ruas vêm de Ruas e os lotes ficam livres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local Arremate = require(script.Parent.ArremateIndustrial)
local C = require(script.Parent.PracaPecas)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local Lotes = require(script.Parent.Parent.Lotes)
local MataPecas = require(script.Parent.MataPecas)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Verde = {}

Verde.ID = "verde-industrial"

-- x0, x1, z0, z1, passo da grade e quanto lixo (0 = só natureza)
Verde.REGIOES = {
	{ -1318, -765, -8, 62, 9, 0.2 }, -- entre a Avenida Industrial, a Rua dos Tanques e o trilho
	{ -923, -790, 224, 300, 9, 0.24 }, -- atrás da Empresa e do posto
	{ -1520, -1462, -20, 136, 10, 0.12 }, -- o fim da rua, na beira do mar
	{ -1240, -1178, 342, 440, 9, 0.12 }, -- entre as fazendas e o carro-forte
	{ -1455, -1206, 60, 78, 6, 0 }, -- os dois lados da Rua dos Tanques
	{ -1450, -1206, 122, 140, 6, 0 },
	{ -1132, -968, 270, 307, 8, 0.05 }, -- atrás do Centro de cargas, na Rua Industrial Sul
	{ -1290, -930, -230, -22, 19, 0 }, -- o campo dentro da volta do trem
}

local COPAS = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde }
local FERRUGEM = World.terracota:Lerp(World.marrom, 0.3)

-- Contêineres largados: x, z, giro e cor.
local CONTEINERES = {
	{ -1205, 40, 82, FERRUGEM },
	{ -1194, 50, 96, World.azul:Lerp(World.cinza, 0.4) },
	{ -868, 262, 20, World.verde:Lerp(World.cinza, 0.45) },
	{ -905, 285, 88, FERRUGEM },
} :: { { any } }

function Verde.planta(): any
	return {
		construir = Verde.construir,
		semChao = true,
		natural = true,
		altura = 12,
		esculpir = function(_cf: CFrame, terreno: Terrain)
			Arremate.tirarGrama(terreno)
		end,
	}
end

function Verde.construir(modelo: Model, _cf: CFrame)
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local lotes = {}
	for _, l in Lotes.ler() do
		if l.id ~= Verde.ID then
			table.insert(lotes, l)
		end
	end

	local function livre(x: number, z: number, r: number): boolean
		if chao.altura(x, z) < 9 then
			return false -- areia e mar
		end
		for _, v in rede.vias do
			local fim = v.am[#v.am]
			if v.retorno and Geometria.dist(fim.x, fim.z, x, z) < v.total / 2 + 13.5 + r then
				return false -- o balão, com a calçada em volta
			end
			local s, d = Alcas.projetar(v.am, x, z)
			local alto = v.viaduto and s > v.viaduto.de and s < v.viaduto.ate
			if d < (if alto then v.asfalto / 2 + 4 else v.total / 2 + 1.5) + r then
				return false
			end
		end
		if Arremate.ocupa(x, z, r) then
			return false
		end
		local trem = rede.trem
		if trem then
			local _, d = Alcas.projetar(trem.am, x, z)
			if d < 18 + r then
				return false
			end
			for _, e in trem.estacoes do
				local p = trem.am[e.i]
				if Geometria.dist(p.x, p.z, x, z) < 70 + r then
					return false
				end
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
	local s = Random.new(3232)
	local postas: { { number } } = {}
	local function longe(x: number, z: number, r: number): boolean
		for _, p in postas do
			if Geometria.dist(p[1], p[2], x, z) < p[3] + r then
				return false
			end
		end
		return true
	end
	local function em(g: Kit.Obra, x: number, z: number, graus: number): Kit.Obra
		return g:em(CFrame.new(x, chao.altura(x, z) - 0.15, z) * CFrame.Angles(0, math.rad(graus), 0))
	end

	Arremate.construir(o, chao)
	local sucata = o:grupo("Sucata")
	for i, c in CONTEINERES do
		if livre(c[1], c[2], 10) then
			I.conteiner(em(sucata, c[1], c[2], c[3]), c[4], i % 2 == 1)
			table.insert(postas, { c[1], c[2], 11 })
		end
	end
	for i, r in Verde.REGIOES do
		local g = o:grupo("Trecho" .. i)
		local passo, lixo = r[5], r[6]
		for x = r[1] + passo / 2, r[2], passo do
			for z = r[3] + passo / 2, r[4], passo do
				local px = x + s:NextNumber(-0.4, 0.4) * passo
				local pz = z + s:NextNumber(-0.4, 0.4) * passo
				local giro = s:NextNumber(0, 360)
				local copa = s:NextNumber(7, 11)
				local mancha = math.noise(px / 40, pz / 40, 8.1)
				local sorte = s:NextNumber()
				if mancha > 0 and livre(px, pz, copa / 2) and longe(px, pz, copa / 2 + 1) then
					local a = em(g, px, pz, giro)
					if sorte < 0.3 then
						local alto = s:NextNumber(14, 21)
						C.pinheiro(a, alto, alto * 0.24, s:NextInteger(1, 3))
					else
						C.frondosa(a, s:NextNumber(11, 17), copa, COPAS[s:NextInteger(1, #COPAS)])
					end
					table.insert(postas, { px, pz, copa / 2 })
				elseif livre(px, pz, 2.6) and longe(px, pz, 2.8) then
					local a = em(g, px, pz, giro)
					if sorte < lixo then
						local k = s:NextInteger(1, 6)
						if k == 1 then
							L.palete(a)
						elseif k == 2 then
							L.pneu(a, s:NextNumber() < 0.3)
						elseif k == 3 then
							L.tambor(a, false)
						elseif k == 4 then
							L.entulho(a, s:NextNumber(1.8, 2.6), s)
						elseif k == 5 then
							L.papelao(a, s)
						else
							L.miudo(a, s)
						end
					elseif sorte < 0.42 then
						MataPecas.arbusto(a, s:NextNumber(1.3, 2.4), s)
					elseif sorte < 0.52 then
						C.pedra(a, s:NextInteger(1, 3))
					elseif sorte < 0.62 then
						MataPecas.flores(a, s)
					elseif sorte < 0.86 then
						MataPecas.capim(a, s:NextNumber(1.6, 2.8), s)
					else
						continue
					end
					table.insert(postas, { px, pz, 2.6 })
				end
			end
		end
	end
end

return Verde
