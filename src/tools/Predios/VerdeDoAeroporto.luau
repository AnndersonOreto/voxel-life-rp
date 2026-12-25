--!strict
-- O verde da ilha do aeroporto (VOX-33): o lado norte da avenida vira mata de praia, com
-- coqueiros perto da areia, árvores em manchas, pedras e mato. Do lado da pista só vegetação
-- baixa, para não atrapalhar os aviões. Sem construção e sem texto.
--
-- Tudo em coordenadas do mundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local B = require(script.Parent.PraiaPecas)
local C = require(script.Parent.PracaPecas)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local MataPecas = require(script.Parent.MataPecas)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Verde = {}

Verde.ID = "verde-do-aeroporto"

-- x0, x1, z0, z1, passo da grade e se tem árvore
Verde.REGIOES = {
	{ -350, 830, 690, 880, 18, true }, -- a mata do lado norte
	{ 640, 900, 900, 1000, 14, true }, -- a ponta leste, fora da cerca
	{ 470, 640, 950, 1008, 15, false }, -- entre a cerca e o heliponto
	{ 480, 860, 1020, 1070, 17, false }, -- do lado da pista: baixo
	{ -330, -50, 1020, 1072, 17, false },
} :: { { any } }

local COPAS = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde }

function Verde.planta(): any
	return { construir = Verde.construir, semChao = true, natural = true, altura = 12 }
end

function Verde.construir(modelo: Model, _cf: CFrame)
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local lotes = {}
	for _, l in Lotes.ler() do
		if l.id ~= Verde.ID and l.cf.Position.Z > 600 then
			table.insert(lotes, l)
		end
	end
	local function livre(x: number, z: number, r: number): boolean
		if chao.altura(x, z) < 7 then
			return false
		end
		for _, v in rede.vias do
			local _, d = Alcas.projetar(v.am, x, z)
			if d < v.total / 2 + 3 + r then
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
	local s = Random.new(2612)
	for i, r in Verde.REGIOES do
		local g = o:grupo("Trecho" .. i)
		local passo, arvores = r[5], r[6]
		for x = r[1] + passo / 2, r[2], passo do
			for z = r[3] + passo / 2, r[4], passo do
				local px = x + s:NextNumber(-0.3, 0.3) * passo
				local pz = z + s:NextNumber(-0.3, 0.3) * passo
				local giro, sorte = s:NextNumber(0, 360), s:NextNumber()
				local mancha = math.noise(px / 60, pz / 60, 3.3)
				local h = chao.altura(px, pz)
				local a = g:em(CFrame.new(px, h - 0.15, pz) * CFrame.Angles(0, math.rad(giro), 0))
				if arvores and h < 11.4 then
					-- areia e beira da praia
					if sorte < 0.4 and livre(px, pz, 3) then
						B.coqueiro(a, s:NextNumber(13, 20), s:NextNumber(1.5, 5))
					elseif sorte < 0.52 and livre(px, pz, 3) then
						B.rochedo(a, s:NextNumber(1.6, 3.4), s)
					end
				elseif arvores and mancha > -0.06 and sorte < 0.8 and livre(px, pz, 5) then
					if sorte < 0.2 then
						B.coqueiro(a, s:NextNumber(14, 21), s:NextNumber(1, 4))
					elseif sorte < 0.5 then
						MataPecas.arvore(a, s:NextNumber(13, 20), s:NextNumber(8, 12), s)
					else
						C.frondosa(a, s:NextNumber(11, 17), s:NextNumber(8, 12), COPAS[s:NextInteger(1, #COPAS)])
					end
				elseif livre(px, pz, 2.6) then
					if sorte < 0.26 then
						MataPecas.arbusto(a, s:NextNumber(1.3, 2.6), s)
					elseif sorte < 0.36 then
						C.pedra(a, s:NextInteger(1, 3))
					elseif sorte < 0.5 then
						MataPecas.flores(a, s)
					elseif sorte < 0.8 then
						MataPecas.capim(a, s:NextNumber(1.6, 2.8), s)
					end
				end
			end
		end
		task.wait()
	end
end

return Verde
