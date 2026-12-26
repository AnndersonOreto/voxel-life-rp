--!strict
-- O verde da ilha do aeroporto (VOX-33): mata do lado de fora da cerca, com coqueiros perto da
-- areia, árvores em manchas, pedras e mato; a trilha de terra passa no meio dela. Na praia do sul,
-- perto da pista, só coqueiros baixos e pedras. Sem construção e sem texto.
--
-- Tudo em coordenadas do mundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local B = require(script.Parent.PraiaPecas)
local C = require(script.Parent.PracaPecas)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local MataPecas = require(script.Parent.MataPecas)
local Pista = require(script.Parent.Pista)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Trilha = require(script.Parent.TrilhaDaIlha)
local TrilhaPecas = require(script.Parent.TrilhaPecas)

local World = Style.World

local Verde = {}

Verde.ID = "verde-do-aeroporto"

-- x0, x1, z0, z1, passo da grade e se tem árvore
Verde.REGIOES = {
	{ -390, -60, 690, 890, 16, true }, -- dentro e em volta da volta de mão única
	{ -60, 330, 640, 770, 16, true }, -- a mata do norte
	{ 330, 900, 580, 940, 17, true }, -- a ponta nordeste
	{ -340, 860, 1094, 1190, 21, true }, -- a praia do sul
} :: { { any } }

local COPAS = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde }

function Verde.planta(): any
	return {
		construir = Verde.construir,
		semChao = true,
		natural = true,
		altura = 12,
		esculpir = function(_cf: CFrame, terrain: Terrain)
			Trilha.esculpir(terrain)
		end,
	}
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
	local trilha = Trilha.caminho()
	local perto = {} -- só as vias da ilha
	for _, v in rede.vias do
		for _, a in v.am do
			if a.x > -420 and a.x < 940 and a.z > 560 then
				table.insert(perto, v)
				break
			end
		end
	end
	-- longe da água, das ruas, dos lotes e da cerca
	local function vago(x: number, z: number, r: number): boolean
		if chao.altura(x, z) < 7 then
			return false
		end
		for i = 0, 7 do
			local a = i * math.pi / 4
			if Pista.dentro(x + math.cos(a) * (r + 2), z + math.sin(a) * (r + 2)) then
				return false
			end
		end
		for _, v in perto do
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
	-- e também da trilha, que tem o próprio mato
	local function livre(x: number, z: number, r: number): boolean
		return vago(x, z, r) and TrilhaPecas.longe(trilha, x, z) > Trilha.LIVRE + 4 + r
	end
	local o = Kit.nova(modelo, CFrame.identity)
	Trilha.construir(modelo, vago, chao.altura)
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
						B.coqueiro(
							a,
							if pz > 1090 then s:NextNumber(9, 13) else s:NextNumber(13, 20),
							s:NextNumber(1.5, 5)
						)
					elseif sorte < 0.52 and livre(px, pz, 3) then
						B.rochedo(a, s:NextNumber(1.6, 3.4), s)
					end
				elseif arvores and pz < 1090 and mancha > -0.06 and sorte < 0.8 and livre(px, pz, 5) then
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
