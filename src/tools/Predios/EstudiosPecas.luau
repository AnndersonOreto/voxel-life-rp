--!strict
-- Peças dos Estúdios Voxel e do Teatro (VOX-29): palmeiras, caixa-d'água, treliças com
-- refletores, câmeras, grua, arquibancadas, camarins, painéis de TV e trailers.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TECIDO = Enum.Material.Fabric

local E = {}

E.GRAFITE = World.preto:Lerp(World.cinza, 0.6)
E.ESCURO = World.preto:Lerp(World.cinza, 0.35)
E.CREME = World.arenito:Lerp(World.quartzo, 0.55)
E.ACO = World.cinzaClaro:Lerp(World.quartzo, 0.25)
-- lugares para sentar: o módulo de sentar (VOX-117) usa esta etiqueta
E.TAG_ASSENTO = "Assento"

local GRAFITE, ACO = E.GRAFITE, E.ACO
local em = P.em

---------------------------------------------------------------------------------------------
-- Do lado de fora

-- Palmeira alta, como as das avenidas de Hollywood.
function E.palmeira(o: Kit.Obra, altura: number)
	for i = 0, 2 do
		o:coluna("Tronco", 0, 0, -1.5 + (altura + 1.5) * i / 3, altura * (i + 1) / 3, 1.5 - i * 0.25, World.abeto)
	end
	local verde = World.folha:Lerp(World.verde, 0.3)
	for i = 0, 7 do
		local f = o:em(CFrame.new(0, altura, 0) * CFrame.Angles(0, i * math.pi / 4, 0))
		local sobe = if i % 2 == 0 then 1.4 else 0.4
		f:barra("Folha", Vector3.new(0, 0, 0), Vector3.new(0, sobe, -4.2), 1.5, 0.25, verde)
		f:barra("Folha", Vector3.new(0, sobe, -4.1), Vector3.new(0, sobe - 2.6, -7), 1.1, 0.2, World.folha)
	end
	o:enfeite("Coco", -0.9, 0.9, altura - 1, altura, -0.9, 0.9, World.marrom)
end

-- Caixa-d'água dos estúdios, com o nome nos quatro lados.
function E.caixaDagua(o: Kit.Obra, texto: string)
	local y = 26
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			o:caixa("Sapata", x * 6.4 - 1, x * 6.4 + 1, -1, 0.6, z * 6.4 - 1, z * 6.4 + 1, World.cinzaClaro)
			o:barra("Perna", Vector3.new(x * 6.4, 0, z * 6.4), Vector3.new(x * 4.6, y, z * 4.6), 0.8, 0.8, GRAFITE)
			local corpo = o:caixa("Perna", x * 6 - 0.4, x * 6 + 0.4, 0, 8, z * 6 - 0.4, z * 6 + 0.4, GRAFITE)
			corpo.Transparency = 1
		end
	end
	for i = 0, 3 do
		local f = o:em(CFrame.Angles(0, i * math.pi / 2, 0))
		for k = 0, 2 do
			local y0, y1 = 1 + k * 8.3, 1 + (k + 1) * 8.3
			local a, b = 6.4 - 1.8 * y0 / y, 6.4 - 1.8 * y1 / y
			f:barra("Tirante", Vector3.new(-a, y0, -a), Vector3.new(b, y1, -b), 0.25, 0.25, ACO)
			f:barra("Tirante", Vector3.new(a, y0, -a), Vector3.new(-b, y1, -b), 0.25, 0.25, ACO)
			f:barra("Travessa", Vector3.new(-b, y1, -b), Vector3.new(b, y1, -b), 0.4, 0.4, GRAFITE)
		end
	end
	o:coluna("Cano", 0, 0, -0.5, y, 1.4, ACO)
	o:coluna("Passarela", 0, 0, y, y + 0.5, 17.4, GRAFITE)
	P.aro(em(o, 0, 0, 0), 8.5, y + 3, 0.25, 16, ACO)
	o:coluna("Tanque", 0, 0, y + 0.5, y + 12, 14, World.quartzo)
	o:coluna("Faixa", 0, 0, y + 1.6, y + 2.4, 14.2, World.vermelho, false)
	o:coluna("Faixa", 0, 0, y + 10.6, y + 11.4, 14.2, World.vermelho, false)
	P.casca(em(o, 0, y + 12, 0), { { 7.6, 0 }, { 4, 3 }, { 0, 5 } }, 12, 0.3, World.vermelho)
	for i = 0, 3 do
		local f = o:em(CFrame.Angles(0, i * math.pi / 2, 0))
		f:letreiroGrande(texto, 0, y + 6.5, -6.9, 9.6, 3.6, World.quartzo, World.vermelho)
	end
	local g = o:grupo("LuzDaCaixa")
	for i = 0, 3 do
		local f = g:em(CFrame.Angles(0, i * math.pi / 2, 0))
		PatioPecas.luz(f:enfeite("Lampada", -0.7, 0.7, y + 0.5, y + 1, -8.6, -8, World.betula), 14, 0.8)
	end
	PatioPecas.noite(g)
end

-- Trailer de camarim, com estrela na porta; a porta fica em -Z.
function E.trailer(o: Kit.Obra, cor: Color3)
	o:caixa("Trailer", -9, 9, 1.6, 9.6, -3.6, 3.6, World.quartzo)
	o:enfeite("Faixa", -9.05, 9.05, 3, 4, -3.66, 3.66, cor)
	o:caixa("Teto", -9.2, 9.2, 9.6, 10, -3.8, 3.8, ACO)
	for _, x in { -4.6, -2 } do
		em(o, x, 1.3, 0, 0):disco("Roda", 0, 0, -3.3, 2.6, 0.9, World.preto)
		em(o, x, 1.3, 0, 0):disco("Roda", 0, 0, 3.3, 2.6, 0.9, World.preto)
	end
	o:enfeite("Porta", 3, 6.4, 1.8, 8.6, -3.75, -3.6, cor)
	o:enfeite("Placa", 3.9, 5.5, 5.6, 7.2, -3.85, -3.75, World.latao)
	for _, x in { -6.6, -1.6 } do
		P.azulado(em(o, x, 0, 0), -1.7, 1.7, 5, 7.8, -3.72, -3.6)
	end
	o:caixa("Degrau", 3, 6.4, 0, 0.8, -5.6, -3.7, ACO)
	o:enfeite("Toldo", -8.6, 2, 9, 9.2, -7.4, -3.7, cor)
	for _, x in { -8.2, 1.6 } do
		o:enfeite("Haste", x - 0.1, x + 0.1, 0, 9, -7.3, -7.1, ACO)
	end
	o:barra("Engate", Vector3.new(9, 1.8, 0), Vector3.new(12, 1.2, 0), 0.5, 0.4, GRAFITE)
end

-- Carrinho elétrico de set; frente em -Z.
function E.carrinho(o: Kit.Obra, cor: Color3)
	o:caixa("Carrinho", -2, 2, 0.8, 1.6, -4, 3.6, cor)
	o:caixa("Carrinho", -2, 2, 1.6, 3.2, -4, -2.8, cor)
	o:caixa("Banco", -1.9, 1.9, 1.6, 2.6, -0.6, 1.2, World.quartzo)
	o:caixa("Banco", -1.9, 1.9, 2.6, 4.6, 1.2, 1.7, World.quartzo)
	for _, x in { -1.8, 1.8 } do
		for _, z in { -2.9, 1.8 } do
			o:enfeite("Haste", x - 0.1, x + 0.1, 1.6, 7, z - 0.1, z + 0.1, GRAFITE)
		end
		for _, z in { -2.8, 2.4 } do
			o:em(CFrame.new(x, 0.9, z) * CFrame.Angles(0, math.pi / 2, 0)):disco("Roda", 0, 0, 0, 1.8, 0.7, World.preto)
		end
	end
	o:caixa("Teto", -2.2, 2.2, 7, 7.3, -3.4, 2.6, World.quartzo)
	o:enfeite("Volante", -1.4, -0.3, 3.2, 3.4, -2.8, -2, World.preto)
end

---------------------------------------------------------------------------------------------
-- Gravação

-- Câmera de estúdio num pedestal com rodas; filma para -Z.
function E.camera(o: Kit.Obra)
	o:coluna("Pedestal", 0, 0, 0, 0.5, 2.6, GRAFITE)
	o:coluna("Pedestal", 0, 0, 0.5, 3.8, 0.7, ACO)
	o:enfeite("Camera", -0.7, 0.7, 3.8, 5.3, -1.4, 1.3, World.preto)
	o:enfeite("Lente", -0.45, 0.45, 4.1, 5, -2.4, -1.4, World.cinza)
	o:enfeite("Lente", -0.35, 0.35, 4.2, 4.9, -2.45, -2.4, World.azulClaro, Mat.glass)
	o:enfeite("Visor", -0.6, 0.6, 5.4, 6.3, 0.3, 0.6, World.preto)
	o:enfeite("Tela", -0.5, 0.5, 5.5, 6.2, 0.6, 0.65, World.azulClaro, LUZ)
	o:enfeite("Rec", -0.15, 0.15, 5.3, 5.6, -0.9, -0.6, World.vermelho, LUZ)
	o:enfeite("Punho", -0.9, 0.9, 4, 4.2, 1.8, 2, ACO)
	o:enfeite("Punho", -0.1, 0.1, 4, 4.3, 1.3, 1.8, ACO)
end

-- Grua: base com contrapeso e braço comprido com a câmera na ponta (-Z).
function E.grua(o: Kit.Obra, comprimento: number, alto: number)
	o:caixa("Base", -1.6, 1.6, 0, 1, -1.6, 1.6, GRAFITE)
	o:coluna("Base", 0, 0, 1, 4.6, 0.9, ACO)
	local a, b = Vector3.new(0, 3.4, 4.4), Vector3.new(0, alto, -comprimento)
	o:barra("Braco", a, b, 0.5, 0.6, World.vermelho)
	o:barra("Cabo", a + Vector3.new(0, 1.4, -4), b, 0.12, 0.12, ACO)
	o:caixa("Contrapeso", -1, 1, 2.4, 4.4, 4, 5.4, GRAFITE)
	local c = em(o, 0, alto - 1.8, -comprimento)
	c:enfeite("Camera", -0.7, 0.7, 0, 1.4, -1.2, 1, World.preto)
	c:enfeite("Lente", -0.4, 0.4, 0.3, 1.1, -2, -1.2, World.cinza)
end

-- Refletor de tripé, virado para -Z e um pouco para baixo.
function E.refletor(o: Kit.Obra)
	o:enfeite("Tripe", -0.12, 0.12, 0, 7, -0.12, 0.12, GRAFITE)
	o:enfeite("Tripe", -1.2, 1.2, 0, 0.2, -0.12, 0.12, GRAFITE)
	o:enfeite("Tripe", -0.12, 0.12, 0, 0.2, -1.2, 1.2, GRAFITE)
	local c = o:em(CFrame.new(0, 7.4, 0) * CFrame.Angles(-math.rad(18), 0, 0))
	c:enfeite("Refletor", -1.3, 1.3, -1.1, 1.1, -0.4, 0.8, GRAFITE)
	c:enfeite("Refletor", -1.1, 1.1, -0.9, 0.9, -0.5, -0.4, World.betula, LUZ)
	for _, s in { -1, 1 } do
		c:enfeite("Aba", s * 1.5 - 0.1, s * 1.5 + 0.1, -1, 1, -1.2, 0, GRAFITE)
	end
end

function E.cadeiraDeDiretor(o: Kit.Obra, texto: string)
	for _, x in { -1, 1 } do
		o:barra("Pe", Vector3.new(x, 0, -0.9), Vector3.new(x, 2, 0.8), 0.18, 0.18, World.abeto)
		o:barra("Pe", Vector3.new(x, 0, 0.9), Vector3.new(x, 2, -0.8), 0.18, 0.18, World.abeto)
		o:enfeite("Braco", x - 0.15, x + 0.15, 3, 3.2, -1, 1, World.abeto)
		o:enfeite("Braco", x - 0.12, x + 0.12, 2, 5, 0.75, 0.95, World.abeto)
	end
	o:caixa("Assento", -1, 1, 1.9, 2.1, -0.9, 0.9, World.preto, TECIDO)
	em(o, 0, 0, 0.95, 180):letreiro(texto, 0, 4.4, 0, 2, 0.9, World.preto, World.quartzo)
end

-- Treliça de teto ao longo de x, com refletores pendurados virados para o palco.
function E.trelica(o: Kit.Obra, x0: number, x1: number, y: number, spots: number, cor: Color3?)
	for _, d in { { 0, -0.6 }, { 0, 0.6 }, { 1.2, 0 } } do
		o:enfeite("Trelica", x0, x1, y + d[1], y + d[1] + 0.2, d[2] - 0.1, d[2] + 0.1, ACO)
	end
	local n = math.max(1, math.floor((x1 - x0) / 5))
	local w = (x1 - x0) / n
	for i = 0, n - 1 do
		local x = x0 + i * w
		o:barra("Trelica", Vector3.new(x, y, -0.6), Vector3.new(x + w / 2, y + 1.2, 0), 0.12, 0.12, ACO)
		o:barra("Trelica", Vector3.new(x + w / 2, y + 1.2, 0), Vector3.new(x + w, y, 0.6), 0.12, 0.12, ACO)
	end
	for i = 0, spots - 1 do
		local x = x0 + (i + 0.5) * (x1 - x0) / spots
		local s = o:em(CFrame.new(x, y - 1.1, 0) * CFrame.Angles(math.rad(20), 0, 0))
		s:enfeite("Spot", -0.6, 0.6, -0.7, 0.9, -0.6, 0.6, World.preto)
		local lente = if cor and i % 2 == 1 then cor else World.betula
		s:enfeite("Spot", -0.45, 0.45, -0.8, -0.7, -0.45, 0.45, lente, LUZ)
	end
end

-- Poltrona ou cadeira de plateia: quem senta olha para -Z.
function E.assento(o: Kit.Obra, cor: Color3, estofada: boolean?)
	local m = if estofada then 1.15 else 1.05
	local a = o:caixa("Assento", -m, m, 0.5, 1.6, -1, 0.8, cor, TECIDO)
	CollectionService:AddTag(a, E.TAG_ASSENTO)
	o:caixa("Encosto", -m, m, 1.6, if estofada then 4.4 else 3.6, 0.5, 0.95, cor, TECIDO)
	if estofada then
		o:enfeite("Braco", m, m + 0.3, 0, 2.4, -0.9, 0.9, World.marrom, Enum.Material.Wood)
	end
end

E.PASSO_FILA = 3.6 -- fundo de cada fila

-- Arquibancada: a plateia olha para -Z e as filas sobem 1 stud por vez para +Z. Meio em x = 0,
-- com um corredor no meio, de largura `corredor` (0 = sem).
function E.arquibancada(o: Kit.Obra, largura: number, filas: number, cor: Color3, corredor: number, estrutura: Color3?)
	local m = largura / 2
	local fundo = filas * E.PASSO_FILA
	for i = 1, filas do
		local z0 = (i - 1) * E.PASSO_FILA
		o:caixa("Degrau", -m, m, 0, i, z0, fundo, estrutura or E.ESCURO)
		o:enfeite("LuzDoDegrau", -m, m, i - 0.3, i - 0.18, z0 - 0.05, z0, World.betula, LUZ)
		local lugar = 2.6
		if corredor > 0 then
			local n = math.floor((m - corredor / 2) / lugar)
			for _, s in { -1, 1 } do
				for k = 0, n - 1 do
					E.assento(em(o, s * (corredor / 2 + (k + 0.5) * lugar), i, z0 + 2.4), cor)
				end
			end
		else
			local n = math.floor((largura - 3) / lugar)
			for k = 0, n - 1 do
				E.assento(em(o, (k - (n - 1) / 2) * lugar, i, z0 + 2.4), cor)
			end
		end
	end
	-- guarda-corpo atrás e nos lados
	o:enfeite("Corrimao", -m, m, filas + 3, filas + 3.3, fundo - 0.3, fundo, ACO)
	for _, s in { -1, 1 } do
		local x = s * (m - 0.15)
		o:barra("Corrimao", Vector3.new(x, 4, 0.2), Vector3.new(x, filas + 3.1, fundo - 0.2), 0.25, 0.25, ACO)
		for i = 0, filas, 2 do
			local z = math.clamp(i * E.PASSO_FILA, 0.2, fundo - 0.2)
			o:enfeite("Balaustre", x - 0.1, x + 0.1, 0, 4 + i * (filas - 1) / filas, z - 0.1, z + 0.1, ACO)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Bastidores

-- Bancada de camarim encostada em +Z: espelho com lâmpadas, maquiagem e banqueta.
function E.camarim(o: Kit.Obra, largura: number, lugares: number)
	local m = largura / 2
	o:caixa("Bancada", -m, m, 2.8, 3.1, -2.2, 0, World.quartzo, Enum.Material.Marble)
	o:caixa("Bancada", -m, m, 0, 2.8, -0.4, 0, World.marrom, Enum.Material.Wood)
	for i = 1, lugares do
		local x = -m + (i - 0.5) * largura / lugares
		local w = math.min(largura / lugares - 0.8, 4.4) / 2
		o:enfeite("Moldura", x - w, x + w, 3.6, 8.2, -0.3, 0, World.latao)
		local e = o:enfeite("Espelho", x - w + 0.5, x + w - 0.5, 4.1, 7.7, -0.36, -0.3, World.vidro, Mat.glass)
		e.Reflectance = 0.4
		for k = 0, 4 do
			for _, s in { -1, 1 } do
				local y = 4 + k * 0.95
				local px = x + s * (w - 0.25)
				local l = o:enfeite("Lampadinha", px - 0.2, px + 0.2, y - 0.2, y + 0.2, -0.65, -0.25, World.betula, LUZ)
				l.Shape = Enum.PartType.Ball
			end
		end
		for k, cor in { World.rosa, World.vermelho, World.arenito } do
			o:enfeite("Maquiagem", x - 1 + k * 0.45, x - 0.7 + k * 0.45, 3.1, 3.5, -1, -0.7, cor)
		end
		o:coluna("Banqueta", x, -3.4, 0, 1.8, 0.4, World.latao, false)
		o:coluna("Banqueta", x, -3.4, 1.8, 2.3, 1.9, World.rosa:Lerp(World.vermelho, 0.4))
		o:ponto("camarim", x, 3, -5.4, 180)
	end
end

-- Parede de monitores (+Z) com a mesa de corte na frente; quem opera olha para +Z.
function E.mesaDeCorte(o: Kit.Obra, largura: number, imagens: { Color3 })
	local m = largura / 2
	local n = math.floor(largura / 3.2)
	local w = largura / n
	o:enfeite("Painel", -m, m, 3.4, 9.4, -0.3, 0, World.preto)
	for i = 0, n - 1 do
		for k = 0, 2 do
			local x, y = -m + i * w, 3.6 + k * 1.95
			local cor = imagens[(i * 2 + k) % #imagens + 1]
			o:enfeite("Monitor", x + 0.15, x + w - 0.15, y, y + 1.75, -0.36, -0.3, cor, LUZ)
			o:enfeite("Monitor", x + 0.15, x + w - 0.15, y, y + 0.6, -0.4, -0.36, cor:Lerp(World.preto, 0.6))
		end
	end
	o:caixa("Mesa", -m, m, 2.5, 2.9, -5.4, -3.2, GRAFITE)
	o:caixa("Mesa", -m, m, 0, 2.5, -3.6, -3.3, GRAFITE)
	for i = 0, math.floor(largura / 0.8) - 1 do
		local x = -m + 0.5 + i * 0.8
		local cor = ({ World.vermelho, World.amarelo, World.lima, World.azulClaro })[i % 4 + 1]
		o:enfeite("Botao", x, x + 0.4, 2.9, 3, -4.1 - i % 3 * 0.4, -3.8 - i % 3 * 0.4, cor, LUZ)
	end
end

-- Caixas de equipamento com rodinhas.
function E.caixas(o: Kit.Obra)
	for i, c in { { 0, 0, 0, 3.4 }, { 3.9, 0, 0.4, 2.4 }, { 0.2, 3.4, 0, 2 } } do
		o:caixa("Case", c[1] - 1.7, c[1] + 1.7, c[2] + 0.3, c[2] + c[4], c[3] - 1.4, c[3] + 1.4, World.preto)
		for _, x in { -1.75, 1.65 } do
			o:enfeite("Quina", c[1] + x, c[1] + x + 0.1, c[2] + 0.3, c[2] + c[4], c[3] - 1.45, c[3] + 1.45, ACO)
		end
		if i < 3 then
			o:enfeite("Rodinha", c[1] - 1.5, c[1] + 1.5, 0, 0.3, c[3] - 1.2, c[3] + 1.2, World.cinza)
		end
	end
end

-- Tela com texto que o módulo dos eventos troca: `tela` diz qual é.
function E.tela(
	o: Kit.Obra,
	tela: string,
	texto: string,
	x: number,
	y: number,
	z: number,
	largura: number,
	altura: number,
	fundo: Color3,
	letra: Color3
): Part
	local p = o:letreiro(texto, x, y, z, largura, altura, fundo, letra)
	p.Name = "Tela"
	p:SetAttribute("tela", tela)
	return p
end

return E
