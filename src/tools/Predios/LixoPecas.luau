--!strict
-- Lixo jogado (VOX-29): sacos, pneus, papelão, latas, garrafas, papel, colchão, televisão,
-- carrinho de mercado, tambor, palete e entulho. Sem nenhum texto. y = 0 é o chão; as peças
-- afundam um pouco nele, porque o terreno não é liso.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local L = {}

local BORRACHA = World.preto:Lerp(World.cinza, 0.4)
local PAPELAO = World.carvalho:Lerp(World.terracota, 0.25)
local FERRUGEM = World.terracota:Lerp(World.laranja, 0.25):Lerp(World.marrom, 0.3)
local ARAME = World.cinzaClaro:Lerp(World.branco, 0.2)
local ENCARDIDO = World.branco:Lerp(World.betula, 0.35)

function L.saco(o: Kit.Obra, s: Random)
	local g = o:grupo("SacoDeLixo")
	local cor = if s:NextNumber() < 0.75 then BORRACHA else World.azul:Lerp(World.preto, 0.35)
	local r = s:NextNumber(0.85, 1.2)
	for i = 0, 1 do
		local c = g:em(CFrame.Angles(0.14 * i, i * 0.8, 0.1))
		c:caixa("Saco", -r, r, -0.4, r * 1.25, -r * 0.9, r * 0.9, cor)
	end
	g:enfeite("No", -0.25, 0.25, r * 1.2, r * 1.65, -0.2, 0.2, cor)
end

-- Pneu deitado, ou de pé e meio enterrado.
function L.pneu(o: Kit.Obra, emPe: boolean?)
	local g = o:grupo("Pneu")
	if emPe then
		g:disco("Pneu", 0, 0.7, 0, 2.8, 0.95, BORRACHA)
		g:disco("Aro", 0, 0.7, 0, 1.5, 1, World.marrom, false)
	else
		g:coluna("Pneu", 0, 0, -0.2, 0.75, 2.8, BORRACHA)
		g:coluna("Aro", 0, 0, 0, 0.79, 1.5, World.marrom, false)
	end
end

function L.papelao(o: Kit.Obra, s: Random)
	local g = o:grupo("CaixaDePapelao")
	local a, b, c = s:NextNumber(0.8, 1.3), s:NextNumber(0.9, 1.6), s:NextNumber(0.7, 1.1)
	g:caixa("Caixa", -a, a, -0.2, b, -c, c, PAPELAO)
	g:enfeite("Dentro", -a + 0.12, a - 0.12, b, b + 0.03, -c + 0.12, c - 0.12, PAPELAO:Lerp(World.preto, 0.5))
	for _, l in { -1, 1 } do
		local aba = g:em(CFrame.new(l * a, b, 0) * CFrame.Angles(0, 0, l * -s:NextNumber(0.2, 0.9)))
		aba:enfeite("Aba", math.min(0, l * a * 0.8), math.max(0, l * a * 0.8), -0.03, 0.05, -c, c, PAPELAO)
	end
end

local LATAS = { World.vermelho, World.azulClaro, World.lima, World.laranja, ARAME }

-- Um objeto pequeno qualquer: lata, garrafa, papel, copo ou sacola.
function L.miudo(o: Kit.Obra, s: Random)
	local k = s:NextInteger(1, 5)
	local g = o:em(CFrame.Angles(s:NextNumber(-0.12, 0.12), s:NextNumber(0, 6), s:NextNumber(-0.12, 0.12)))
	if k == 1 then
		g:disco("Lata", 0, 0.14, 0, 0.34, 0.56, LATAS[s:NextInteger(1, #LATAS)], false)
	elseif k == 2 then
		local cor = if s:NextNumber() < 0.5
			then World.verde:Lerp(World.lima, 0.3)
			else World.marrom:Lerp(World.laranja, 0.3)
		g:disco("Garrafa", 0, 0.15, 0, 0.34, 0.72, cor, false).Transparency = 0.25
		g:disco("Garrafa", 0, 0.15, -0.52, 0.15, 0.36, cor, false).Transparency = 0.25
	elseif k == 3 then
		g:enfeite("Papel", -0.42, 0.42, 0.04, 0.09, -0.3, 0.3, ENCARDIDO)
		g:em(CFrame.new(0.38, 0.07, 0) * CFrame.Angles(0, 0, 0.7))
			:enfeite("Papel", 0, 0.3, 0, 0.05, -0.3, 0.3, ENCARDIDO)
	elseif k == 4 then
		g:disco("Copo", 0, 0.16, 0, 0.38, 0.46, World.quartzo, false)
		g:disco("Copo", 0, 0.16, -0.25, 0.42, 0.06, World.vermelho, false)
	else
		g:enfeite("Sacola", -0.5, 0.5, 0, 0.4, -0.35, 0.35, World.quartzo)
		g:em(CFrame.new(0.3, 0.3, 0) * CFrame.Angles(0.4, 0.5, 0.5))
			:enfeite("Sacola", -0.3, 0.3, 0, 0.5, -0.25, 0.25, World.quartzo)
	end
end

-- Colchão velho, encostado: a base em z = 0, inclinado para +z.
function L.colchao(o: Kit.Obra)
	local g = o:grupo("Colchao"):em(CFrame.Angles(math.rad(58), 0, math.rad(4)))
	g:caixa("Colchao", -2.1, 2.1, -0.4, 0.4, -5.8, 0.6, ENCARDIDO)
	g:enfeite("Debrum", -2.16, 2.16, -0.08, 0.08, -5.86, 0.66, World.azul:Lerp(World.cinzaClaro, 0.5))
	g:enfeite("Mancha", -0.9, 0.7, 0.4, 0.43, -3.6, -2, World.betula:Lerp(World.marrom, 0.25))
	g:enfeite("Mancha", 0.5, 1.5, 0.4, 0.44, -4.9, -4.1, World.betula:Lerp(World.marrom, 0.15))
end

-- Televisão de tubo com a tela quebrada, de frente para -Z.
function L.televisao(o: Kit.Obra)
	local g = o:grupo("Televisao"):em(CFrame.Angles(math.rad(-14), 0, math.rad(9)))
	g:caixa("Televisao", -1.4, 1.4, -0.3, 2.1, -0.7, 0.7, World.cinza)
	g:caixa("Televisao", -1, 1, 0, 1.7, 0.7, 1.6, World.cinza)
	g:enfeite("Tela", -1.15, 0.7, 0.15, 1.8, -0.74, -0.7, World.preto)
	for i, a in { 0.5, -0.4, 1.3 } do
		local r = g:em(CFrame.new(-0.3, 1, -0.76) * CFrame.Angles(0, 0, a))
		r:enfeite("Trinca", -0.03, 0.03, 0, 0.55 + i * 0.06, -0.01, 0.01, ARAME)
	end
	for _, y in { 1.5, 1 } do
		g:enfeite("Botao", 0.9, 1.2, y, y + 0.28, -0.78, -0.7, ARAME)
	end
end

-- Carrinho de mercado virado de lado.
function L.carrinho(o: Kit.Obra)
	local g = o:grupo("CarrinhoDeMercado"):em(CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(97)))
	local function fio(a: Vector3, b: Vector3, e: number, cor: Color3)
		g:barra("Arame", a, b, e, e, cor)
	end
	-- cesto: boca maior que o fundo
	local boca =
		{ Vector3.new(-1.2, 3, -2), Vector3.new(1.2, 3, -2), Vector3.new(1.2, 3, 1.8), Vector3.new(-1.2, 3, 1.8) }
	local fundo = {
		Vector3.new(-0.9, 1.3, -1.6),
		Vector3.new(0.9, 1.3, -1.6),
		Vector3.new(1, 1.3, 1.6),
		Vector3.new(-1, 1.3, 1.6),
	}
	for i = 1, 4 do
		local j = i % 4 + 1
		fio(boca[i], boca[j], 0.14, ARAME)
		fio(fundo[i], fundo[j], 0.12, ARAME)
		fio(boca[i]:Lerp(fundo[i], 0.5), boca[j]:Lerp(fundo[j], 0.5), 0.07, ARAME)
		for k = 0, 4 do
			fio(boca[i]:Lerp(boca[j], k / 5), fundo[i]:Lerp(fundo[j], k / 5), 0.07, ARAME)
		end
	end
	for k = 1, 4 do
		fio(fundo[1]:Lerp(fundo[4], k / 5), fundo[2]:Lerp(fundo[3], k / 5), 0.07, ARAME)
	end
	fio(Vector3.new(-1.2, 3.3, 2.1), Vector3.new(1.2, 3.3, 2.1), 0.24, World.vermelho)
	for _, x in { -0.9, 0.9 } do
		fio(Vector3.new(x, 1.3, 1.6), Vector3.new(x, 0.4, 1.5), 0.14, ARAME)
		fio(Vector3.new(x, 0.4, 1.5), Vector3.new(x, 0.4, -1.5), 0.14, ARAME)
		for _, z in { -1.4, 1.4 } do
			g:em(CFrame.new(x, 0.25, z) * CFrame.Angles(0, math.pi / 2, 0))
				:disco("Roda", 0, 0, 0, 0.5, 0.2, BORRACHA, false)
		end
	end
end

-- Tambor de metal enferrujado. `fogo`: em pé, com lenha queimada dentro.
function L.tambor(o: Kit.Obra, fogo: boolean)
	local g = o:grupo("Tambor")
	if fogo then
		g:coluna("Tambor", 0, 0, -0.3, 2.9, 2, FERRUGEM)
		for _, y in { 0.9, 1.9, 2.8 } do
			g:coluna("Friso", 0, 0, y, y + 0.14, 2.12, FERRUGEM:Lerp(World.preto, 0.25), false)
		end
		g:coluna("Cinza", 0, 0, 2.9, 2.96, 1.8, World.preto, false)
		for i = 0, 2 do
			local a = i * 2.1
			g:barra(
				"Lenha",
				Vector3.new(math.cos(a) * 0.5, 2.4, math.sin(a) * 0.5),
				Vector3.new(-math.cos(a) * 0.5, 3.7, -math.sin(a) * 0.4),
				0.28,
				0.28,
				World.preto:Lerp(World.marrom, 0.35)
			)
		end
	else
		g:disco("Tambor", 0, 0.7, 0, 2, 3, FERRUGEM)
		for _, z in { -0.7, 0.7 } do
			g:disco("Friso", 0, 0.7, z, 2.12, 0.14, FERRUGEM:Lerp(World.preto, 0.25), false)
		end
		g:disco("Tampa", 0, 0.7, -1.52, 1.8, 0.06, World.preto, false)
	end
end

function L.palete(o: Kit.Obra)
	local g = o:grupo("Palete")
	for _, x in { -1.7, 0, 1.7 } do
		g:caixa("Palete", x - 0.2, x + 0.2, 0, 0.4, -1.8, 1.8, World.abeto, Enum.Material.WoodPlanks)
	end
	for i, z in { -1.5, -0.75, 0, 1.5 } do -- falta uma ripa
		g:caixa(
			"Palete",
			-2,
			if i == 3 then 0.9 else 2,
			0.4,
			0.55,
			z - 0.27,
			z + 0.27,
			World.carvalho,
			Enum.Material.WoodPlanks
		)
	end
end

-- Resto de obra: um monte de caliça com blocos, tijolos e um cano.
function L.entulho(o: Kit.Obra, raio: number, s: Random)
	local g = o:grupo("Entulho")
	local CALICA = World.cinzaClaro:Lerp(World.arenito, 0.3)
	for i = 0, 2 do
		local r = raio * (0.95 - i * 0.26)
		local c = g:em(CFrame.Angles(0, i * 0.7, 0))
		c:caixa("Calica", -r, r, -0.8, 0.35 + i * 0.5, -r * 0.75, r * 0.75, CALICA, Enum.Material.Pebble)
	end
	for i = 1, 14 do
		local a, d = i * 2.4, raio * s:NextNumber(0.1, 1.1)
		local alto = 1.35 * math.max(0, 1 - d / raio)
		local tijolo = i % 3 ~= 0
		local x, y, z = 0.5, 0.25, 0.28
		if not tijolo then
			x, y, z = s:NextNumber(0.6, 1.2), 0.25, s:NextNumber(0.5, 0.9)
		end
		local c = g:em(
			CFrame.new(math.cos(a) * d, alto + 0.15, math.sin(a) * d * 0.8)
				* CFrame.Angles(s:NextNumber(-0.6, 0.6), a, s:NextNumber(-0.5, 0.5))
		)
		c:caixa("Pedaco", -x, x, -y, y, -z, z, if tijolo then World.tijolo else World.cinzaClaro)
	end
	g:barra("Cano", Vector3.new(-raio * 0.8, 0.5, 0.6), Vector3.new(raio * 0.9, 1.9, -0.4), 0.3, 0.3, World.branco)
end

-- Manilha de concreto na beira da rua: a boca vira para +Z.
function L.manilha(o: Kit.Obra)
	local g = o:grupo("Manilha")
	local CONCRETO = World.cinzaClaro
	g:caixa("Muro", -3.4, 3.4, -3.6, 0.15, 0, 0.9, CONCRETO, Enum.Material.Concrete)
	g:disco("Manilha", 0, -1.7, 1.2, 2.7, 0.9, CONCRETO)
	g:disco("Boca", 0, -1.7, 1.66, 2, 0.06, World.preto, false)
	g:enfeite("Agua", -0.5, 0.5, -2.6, -2.5, 1.7, 3, World.vidroEscuro)
end

return L
