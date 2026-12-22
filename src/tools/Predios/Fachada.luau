--!strict
-- Prédio de fachada (VOX-29): cidade americana, 2 a 6 andares, loja no térreo com vitrine,
-- toldo e letreiro, janelas recuadas, cornija, escada de incêndio e caixa d'água no teto.
-- Sem interior e com poucas peças: as janelas são uma chapa de vidro só, atrás de uma grade
-- de pilares e faixas (o recuo é de verdade).
--
-- Tudo vem do `semente` do lote: o mesmo lote sai sempre igual.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Fachada = {}

Fachada.TERREO = 14
Fachada.ANDAR = 11
Fachada.RECUO = 1 -- quanto a janela fica para dentro da parede

export type Opcoes = {
	largura: number,
	fundo: number,
	semente: number,
	andares: number?, -- contando o térreo
	-- lados sem vizinho encostado: ganham janelas
	esquerda: boolean?,
	direita: boolean?,
	fundos: boolean?,
}

type Cores = { parede: Color3, detalhe: Color3, base: Color3 }

local PALETAS: { Cores } = {
	{ parede = World.tijolo, detalhe = World.quartzo, base = World.cinza },
	{ parede = World.terracota, detalhe = World.arenito, base = World.marrom },
	{ parede = World.arenito, detalhe = World.quartzo, base = World.abeto },
	{ parede = World.cinzaClaro, detalhe = World.branco, base = World.cinza },
	{ parede = World.quartzo, detalhe = World.cinzaClaro, base = World.pedra },
	{ parede = World.pedra, detalhe = World.quartzo, base = World.cinza },
	{ parede = World.tijolo, detalhe = World.arenito, base = World.abeto },
	{ parede = World.betula, detalhe = World.branco, base = World.marrom },
}

local TOLDOS = { World.vermelho, World.verde, World.azul, World.ciano, World.laranja, World.marrom }

local LOJAS = {
	"Padaria Pão Quente",
	"Barbearia Navalha",
	"Livraria Página 1",
	"Café da Esquina",
	"Farmácia Vida",
	"Pizzaria Forno a Lenha",
	"Relojoaria Ponteiro",
	"Floricultura Jardim",
	"Discos e Vinil",
	"Lavanderia Bolha",
	"Eletrônica Faísca",
	"Papelaria Caderno",
	"Ótica Boa Vista",
	"Pet Shop Patinhas",
	"Sorveteria Gelato",
	"Sapataria Passo Certo",
	"Lanchonete Chapa",
	"Ferragens Martelo",
}

-- Andares de cima de uma face: origem no meio da base da parede, com a rua em -Z.
local function grade(f: Kit.Obra, w: number, y0: number, andares: number, cores: Cores, rng: Random, rica: boolean)
	if andares < 1 then
		return
	end
	local r = Fachada.RECUO
	local h = Fachada.ANDAR
	local y1 = y0 + andares * h
	local meia = w / 2
	local colunas = math.max(1, math.floor((w - 2) / 11))
	local vao = w / colunas
	local janela = math.min(6.5, vao - 3)
	f:enfeite("Janelas", -meia + 0.5, meia - 0.5, y0, y1, r - 0.1, r + 0.15, World.vidroEscuro, Mat.glass)
	-- pilares entre as janelas
	for i = 0, colunas do
		local x = -meia + i * vao
		local a = math.max(-meia, x - (vao - janela) / 2)
		local b = math.min(meia, x + (vao - janela) / 2)
		f:caixa("Pilar", a, b, y0, y1, 0, r + 0.2, cores.parede)
	end
	-- faixas entre os andares (peitoril em cima de verga), um pouco atrás dos pilares
	for i = 0, andares do
		local a = if i == 0 then y0 else y0 + i * h - 2
		local b = if i == andares then y1 else y0 + i * h + 2.8
		f:caixa("Faixa", -meia + 0.2, meia - 0.2, a, b, 0.12, r + 0.2, cores.parede)
	end
	-- caixilhos: uma barra em pé por coluna e uma deitada por andar
	for i = 1, colunas do
		local x = -meia + (i - 0.5) * vao
		f:enfeite("Caixilho", x - 0.15, x + 0.15, y0, y1, r - 0.35, r, cores.detalhe)
	end
	for i = 0, andares - 1 do
		local y = y0 + i * h + 2.8 + (h - 4.8) * 0.55
		f:enfeite("Caixilho", -meia + 0.5, meia - 0.5, y - 0.15, y + 0.15, r - 0.35, r, cores.detalhe)
	end
	for i = 0, andares - 1 do
		local base = y0 + i * h + 2.8
		local topo = y0 + (i + 1) * h - 2
		for k = 1, colunas do
			local x = -meia + (k - 0.5) * vao
			if rica then
				f:enfeite(
					"Peitoril",
					x - janela / 2 - 0.5,
					x + janela / 2 + 0.5,
					base - 0.5,
					base,
					-0.4,
					0.5,
					cores.detalhe
				)
				f:enfeite(
					"Verga",
					x - janela / 2 - 0.4,
					x + janela / 2 + 0.4,
					topo,
					topo + 0.9,
					-0.2,
					0.5,
					cores.detalhe
				)
			end
			-- cortina clara que acende à noite
			if rng:NextNumber() < 0.28 then
				local c =
					f:enfeite("Cortina", x - janela / 2, x + janela / 2, base, topo, r - 0.2, r - 0.12, World.betula)
				c:SetAttribute("Lampada", true)
			end
		end
	end
end

local function terreoLoja(f: Kit.Obra, w: number, cores: Cores, rng: Random)
	local h = Fachada.TERREO
	local meia = w / 2
	local r = 1.6
	local cor = TOLDOS[rng:NextInteger(1, #TOLDOS)]
	local xp = if w > 34 then rng:NextInteger(-1, 1) * (w / 4) else 0
	-- quadro: pilares nas pontas, rodapé, viga do letreiro
	f:caixa("Pilar", -meia, -meia + 2, 0, h, 0, r + 0.2, cores.base)
	f:caixa("Pilar", meia - 2, meia, 0, h, 0, r + 0.2, cores.base)
	f:caixa("Viga", -meia + 2, meia - 2, h - 4, h, 0.1, r + 0.2, cores.base)
	f:caixa("Rodape", -meia + 2, xp - 3.2, 0, 1.8, 0.3, r + 0.2, cores.base)
	f:caixa("Rodape", xp + 3.2, meia - 2, 0, 1.8, 0.3, r + 0.2, cores.base)
	-- vitrine e divisões
	f:caixa("Vitrine", -meia + 2, meia - 2, 0, h - 4, r - 0.1, r + 0.1, World.vidroEscuro, Mat.glass)
	for _, lado in { -1, 1 } do
		local de, ate = xp + lado * 3.2, lado * (meia - 2)
		local n = math.floor(math.abs(ate - de) / 7)
		for i = 1, n do
			local x = de + (ate - de) * i / (n + 1)
			f:enfeite("Caixilho", x - 0.2, x + 0.2, 1.8, h - 4, r - 0.5, r, cores.detalhe)
		end
		-- batente da porta
		f:enfeite("Batente", xp + lado * 2.9 - 0.3, xp + lado * 2.9 + 0.3, 0, h - 4, r - 0.8, r, cores.detalhe)
	end
	-- porta dupla, trancada
	f:caixa("Porta", xp - 2.6, xp + 2.6, 0, 8, r - 0.5, r, cor)
	f:enfeite("VidroDaPorta", xp - 2, xp - 0.4, 2, 7.2, r - 0.6, r - 0.4, World.vidroEscuro, Mat.glass)
	f:enfeite("VidroDaPorta", xp + 0.4, xp + 2, 2, 7.2, r - 0.6, r - 0.4, World.vidroEscuro, Mat.glass)
	f:enfeite("Soleira", xp - 3.2, xp + 3.2, 0, 0.25, -0.6, r, cores.detalhe)
	f:toldo(-meia + 1.6, meia - 1.6, h - 3.7, 4.5, cor, World.quartzo)
	f:letreiro(LOJAS[rng:NextInteger(1, #LOJAS)], 0, h - 1.9, 0.1, math.min(w - 6, 26), 2.8, cor, World.branco)
end

-- Lado que dá para uma rua ou um vão: embasamento e janelas no térreo.
local function terreoLateral(f: Kit.Obra, w: number, cores: Cores)
	f:enfeite("Embasamento", -w / 2, w / 2, 0, 2.6, -0.3, 0.3, cores.base)
	local n = math.max(1, math.floor(w / 13))
	for i = 1, n do
		local x = -w / 2 + (i - 0.5) * w / n
		f:enfeite("Moldura", x - 3.3, x + 3.3, 3.6, 10.8, -0.2, 0.2, cores.detalhe)
		f:enfeite("Janela", x - 2.8, x + 2.8, 4.1, 10.3, -0.25, 0, World.vidroEscuro, Mat.glass)
		f:enfeite("Caixilho", x - 0.15, x + 0.15, 4.1, 10.3, -0.35, 0, cores.detalhe)
	end
end

local function terreoPortaria(f: Kit.Obra, w: number, cores: Cores, rng: Random)
	local h = Fachada.TERREO
	local meia = w / 2
	local r = Fachada.RECUO
	f:caixa("Parede", -meia, meia, 0, h, 0.12, r + 0.2, cores.parede)
	f:caixa("Embasamento", -meia, meia, 0, 3, -0.3, 0.3, cores.base)
	-- portal com degrau, marquise e número
	f:caixa("Degrau", -5, 5, 0, 0.8, -3, 0.2, cores.detalhe)
	f:caixa("Portal", -4.4, -3, 0.8, 11, -0.8, 0.3, cores.detalhe)
	f:caixa("Portal", 3, 4.4, 0.8, 11, -0.8, 0.3, cores.detalhe)
	f:caixa("Marquise", -5.4, 5.4, 11, 12, -3, 0.3, cores.detalhe)
	f:caixa("Porta", -3, 3, 0.8, 9, -0.1, 0.2, World.abeto)
	f:enfeite("VidroDaPorta", -2.4, -0.3, 3, 8.2, -0.25, 0, World.vidroEscuro, Mat.glass)
	f:enfeite("VidroDaPorta", 0.3, 2.4, 3, 8.2, -0.25, 0, World.vidroEscuro, Mat.glass)
	f:letreiro(tostring(rng:NextInteger(10, 990)), 0, 10, 0.15, 3.4, 1.6, World.cinza, World.quartzo)
	-- janelas do térreo
	local n = math.floor((meia - 6) / 9)
	for _, lado in { -1, 1 } do
		for i = 1, n do
			local x = lado * (5.4 + (meia - 5.4) * (i - 0.5) / n)
			f:enfeite("Janela", x - 2.6, x + 2.6, 4.6, 10.6, 0, 0.3, World.vidroEscuro, Mat.glass)
			f:enfeite("Peitoril", x - 3.1, x + 3.1, 4.1, 4.6, -0.5, 0.3, cores.detalhe)
			f:enfeite("Verga", x - 3.1, x + 3.1, 10.6, 11.5, -0.3, 0.3, cores.detalhe)
			f:enfeite("Caixilho", x - 0.15, x + 0.15, 4.6, 10.6, -0.12, 0.1, cores.detalhe)
			f:enfeite("Caixilho", x - 2.6, x + 2.6, 7.7, 8, -0.12, 0.1, cores.detalhe)
		end
	end
end

local function cornija(f: Kit.Obra, w: number, topo: number, cores: Cores, dentes: boolean)
	local meia = w / 2
	f:enfeite("Cornija", -meia, meia, topo - 1.4, topo - 0.4, -0.7, 0.3, cores.detalhe)
	f:enfeite("Cornija", -meia, meia, topo - 0.4, topo + 0.6, -1.4, 0.3, cores.detalhe)
	if dentes then
		local n = math.floor(w / 4)
		for i = 1, n do
			local x = -meia + (i - 0.5) * w / n
			f:enfeite("Dente", x - 0.5, x + 0.5, topo - 2.6, topo - 1.4, -0.5, 0.3, cores.detalhe)
		end
	end
end

local function escadaDeIncendio(f: Kit.Obra, x: number, andares: number)
	local ferro = World.preto
	local l = 11
	for i = 1, andares do
		local y = Fachada.TERREO + (i - 1) * Fachada.ANDAR + 2.2
		f:enfeite("Escada", x - l / 2, x + l / 2, y - 0.25, y, -4, 0, ferro)
		f:enfeite("Guarda", x - l / 2, x + l / 2, y + 3, y + 3.25, -4, -3.75, ferro)
		f:enfeite("Guarda", x - l / 2, x + l / 2, y + 1.5, y + 1.65, -3.95, -3.8, ferro)
		for _, lado in { -1, 1 } do
			f:enfeite("Guarda", x + lado * l / 2 - 0.12, x + lado * l / 2 + 0.12, y, y + 3.25, -4, -3.75, ferro)
			f:enfeite("Guarda", x + lado * l / 2 - 0.12, x + lado * l / 2 + 0.12, y + 3, y + 3.25, -4, 0, ferro)
		end
		if i < andares then
			local s = if i % 2 == 0 then 1 else -1
			for _, z in { -3.4, -1.8 } do
				f:barra(
					"Escada",
					Vector3.new(x - s * 4.6, y, z),
					Vector3.new(x + s * 4.6, y + Fachada.ANDAR, z),
					0.2,
					0.5,
					ferro
				)
			end
			for k = 1, 7 do
				local t = k / 8
				local xd, yd = x - s * 4.6 + s * 9.2 * t, y + Fachada.ANDAR * t
				f:enfeite("Degrau", xd - 0.5, xd + 0.5, yd - 0.08, yd + 0.08, -3.4, -1.8, ferro)
			end
		end
	end
end

local function teto(o: Kit.Obra, w: number, d: number, topo: number, cores: Cores, rng: Random)
	local mw, md = w / 2, d / 2
	-- platibanda
	o:caixa("Platibanda", -mw, mw, topo, topo + 2.6, -md, -md + 1, cores.parede)
	o:caixa("Platibanda", -mw, mw, topo, topo + 2.6, md - 1, md, cores.parede)
	o:caixa("Platibanda", -mw, -mw + 1, topo, topo + 2.6, -md + 1, md - 1, cores.parede)
	o:caixa("Platibanda", mw - 1, mw, topo, topo + 2.6, -md + 1, md - 1, cores.parede)
	o:enfeite("Laje", -mw + 1, mw - 1, topo, topo + 0.2, -md + 1, md - 1, World.cinza)
	-- casa da escada
	local cx = rng:NextNumber(-mw + 7, mw - 7)
	local cz = rng:NextNumber(0, math.max(md - 8, 0.1))
	o:caixa("CasaDaEscada", cx - 4, cx + 4, topo, topo + 8.5, cz - 4, cz + 4, cores.parede)
	o:enfeite("Laje", cx - 4.4, cx + 4.4, topo + 8.5, topo + 9.1, cz - 4.4, cz + 4.4, cores.detalhe)
	o:enfeite("Porta", cx - 1.6, cx + 1.6, topo + 0.2, topo + 7, cz - 4.15, cz - 4, World.cinza)
	-- ar-condicionado
	for _ = 1, rng:NextInteger(1, 3) do
		local x = rng:NextNumber(-mw + 4, mw - 4)
		local z = rng:NextNumber(-md + 5, math.max(cz - 8, -md + 5.1))
		o:enfeite("ArCondicionado", x - 2, x + 2, topo + 0.2, topo + 3, z - 1.5, z + 1.5, World.branco)
		o:coluna("Ventilador", x, z, topo + 3, topo + 3.2, 2.2, World.cinza, false)
	end
	-- caixa d'água de madeira
	if w > 26 and rng:NextNumber() < 0.55 then
		local x = if cx > 0 then -mw + 7 else mw - 7
		local z = -md + math.min(14, d / 3)
		local y = topo + 7
		for _, a in { -2.6, 2.6 } do
			for _, b in { -2.6, 2.6 } do
				o:enfeite("Pe", x + a - 0.25, x + a + 0.25, topo, y, z + b - 0.25, z + b + 0.25, World.cinza)
			end
		end
		o:enfeite("Base", x - 3.4, x + 3.4, y - 0.4, y, z - 3.4, z + 3.4, World.cinza)
		o:coluna("CaixaDAgua", x, z, y, y + 7.5, 7.4, World.abeto, false)
		o:coluna("Aro", x, z, y + 1.8, y + 2.1, 7.6, World.cinza, false)
		o:coluna("Aro", x, z, y + 5.2, y + 5.5, 7.6, World.cinza, false)
		o:coluna("Tampa", x, z, y + 7.5, y + 8.2, 8, World.cinza, false)
		o:coluna("Tampa", x, z, y + 8.2, y + 9, 5, World.cinza, false)
	end
end

-- Usados também pelos prédios com interior.
Fachada.cornija = cornija
Fachada.teto = teto

function Fachada.construir(modelo: Model, cf: CFrame, op: Opcoes)
	local rng = Random.new(op.semente)
	local w, d = op.largura, op.fundo
	local o = Kit.nova(modelo, cf)
	local cores = PALETAS[rng:NextInteger(1, #PALETAS)]
	-- prédio estreito não fica alto demais
	local maximo = if w < 30 then 4 elseif w < 40 then 5 else 6
	local andares = op.andares or rng:NextInteger(2, maximo)
	local topo = Fachada.TERREO + (andares - 1) * Fachada.ANDAR
	local r = Fachada.RECUO + 0.2
	local ladoE, ladoD = op.esquerda == true, op.direita == true
	-- miolo maciço: as faces com janelas ficam na frente dele
	o:caixa(
		"Miolo",
		-w / 2 + (if ladoE then r else 0),
		w / 2 - (if ladoD then r else 0),
		-6,
		topo,
		-d / 2 + 1.8,
		d / 2 - r,
		cores.parede
	)
	local frente = o:em(CFrame.new(0, 0, -d / 2))
	local fundos = o:em(CFrame.new(0, 0, d / 2) * CFrame.Angles(0, math.pi, 0))
	local loja = rng:NextNumber() < 0.75
	if loja then
		terreoLoja(frente, w, cores, rng)
	else
		terreoPortaria(frente, w, cores, rng)
	end
	grade(frente, w, Fachada.TERREO, andares - 1, cores, rng, true)
	fundos:caixa("Parede", -w / 2, w / 2, -2, Fachada.TERREO, 0, r, cores.parede)
	fundos:enfeite("PortaDeServico", -2, 2, 0, 8, -0.15, 0.05, World.cinza)
	grade(fundos, w, Fachada.TERREO, andares - 1, cores, rng, false)
	for _, lado in { -1, 1 } do
		if (lado == -1 and ladoE) or (lado == 1 and ladoD) then
			local face = o:em(CFrame.new(lado * w / 2, 0, 0) * CFrame.Angles(0, -lado * math.pi / 2, 0))
			face:caixa("Parede", -d / 2 + 0.05, d / 2 - 0.05, -2, Fachada.TERREO, 0.05, r, cores.parede)
			terreoLateral(face, d - 0.1, cores)
			grade(face, d - 0.1, Fachada.TERREO, andares - 1, cores, rng, false)
			face:enfeite("Friso", -d / 2, d / 2, Fachada.TERREO - 0.5, Fachada.TERREO + 0.5, -0.3, 0.3, cores.detalhe)
			cornija(face, d, topo + 1.6, cores, false)
		end
	end
	frente:enfeite("Friso", -w / 2, w / 2, Fachada.TERREO - 0.3, Fachada.TERREO + 0.5, -0.4, 0.3, cores.detalhe)
	cornija(frente, w, topo + 1.6, cores, rng:NextNumber() < 0.6)
	teto(o, w, d, topo, cores, rng)
	if andares >= 4 and w >= 34 and rng:NextNumber() < 0.6 then
		escadaDeIncendio(frente, 0, andares - 1)
	end
	modelo:SetAttribute("Andares", andares)
	CollectionService:AddTag(modelo, Kit.TAG_LUZ)
end

return Fachada
