--!strict
-- Agência de Empregos (VOX-29): um grande saguão moderno onde o jogador anda livre e vê todas
-- as profissões, uma ao lado da outra, em ordem de level dentro da seção.
--
--   Quem entra vê, em volta do saguão:
--     esquerda e fundo  honestas (cinza escuro)
--     direita, no fundo governamentais (azul)
--     direita, na frente criminosas (vermelho)
--     meio              vip (dourado), num palco com o avião pendurado em cima
--
--   Cada profissão tem um expositor: a cena com o manequim (AgenciaCenas), o painel com as
--   informações (AgenciaProfissoes) e um totem na frente, no ponto `vagas`. Para incluir uma
--   profissão, basta a lista e a cena: os expositores se ajustam para abrir espaço.
--
-- Lote de 164 x 160; o prédio tem 110 x 68. Coordenadas da obra (Kit): z = -80 é a calçada da
-- Rua Oeste da Praça, x = 82 é o lado da Avenida Central (estacionamento e Empresa 4).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cenas = require(script.Parent.AgenciaCenas)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.AgenciaPatio)
local Profissoes = require(script.Parent.AgenciaProfissoes)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LUZ = Style.Material.light
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks

local em = P.em

local Agencia = {}

Agencia.LARGURA = 164
Agencia.FUNDO = 160
-- o bosque passa do lote (x0, x1, z0, z1)
Agencia.ALEM = { -82, 82, 78, 114 }
Agencia.TAG_PAINEL = "PainelDaProfissao"

local BRANCO = World.quartzo
local MADEIRA = World.carvalho
local ESCURO = World.cinza

local PISO = 2
local TETO = PISO + 20
local TOPO = TETO + 4
Agencia.PISO = PISO

-- expositor: profundidade, altura da cena e altura da testeira com o nome da seção
local FUNDO = 8
local VAO = 13
local TESTEIRA = 16

local ORDEM = Profissoes.ORDEM

-- As paredes com expositores, na ordem em que o jogador dá a volta: meio da borda da frente,
-- giro e comprimento. As seções de um lado enchem as paredes uma atrás da outra. As paredes
-- `extra` (ao lado da entrada) só abrem quando as profissões não couberem mais nas outras.
type Parede = { x: number, z: number, graus: number, comprimento: number, extra: boolean? }
type Lado = { grupos: { string }, paredes: { Parede } }
local LADOS: { Lado } = {
	{
		-- esquerda de quem entra: ao lado da entrada, parede lateral e fundo
		grupos = { "honestas" },
		paredes = {
			{ x = 38, z = -31, graus = 180, comprimento = 16, extra = true },
			{ x = 46, z = -6.5, graus = 90, comprimento = 49 },
			{ x = 2.5, z = 19, graus = 0, comprimento = 85 },
		},
	},
	{
		-- direita, do fundo para a entrada
		grupos = { "governamentais", "criminosas" },
		paredes = {
			{ x = -46, z = -8, graus = -90, comprimento = 46 },
			{ x = -38, z = -31, graus = 180, comprimento = 16, extra = true },
		},
	},
}
-- largura mínima de um expositor (as cenas usam 7,2)
local LARGURA_MINIMA = 8
local PALCO = { x = 0, z = -7 }

---------------------------------------------------------------------------------------------
-- Painel de informações

local function texto(
	pai: Instance,
	nome: string,
	t: string,
	cor: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	esquerda: boolean?
): TextLabel
	local r = Instance.new("TextLabel")
	r.Name = nome
	r.Position = UDim2.fromScale(x, y)
	r.Size = UDim2.fromScale(w, h)
	r.BackgroundTransparency = 1
	r.Text = t
	r.TextColor3 = cor
	r.TextScaled = true
	r.TextWrapped = true
	r.FontFace = Style.FontBold
	r.AutoLocalize = false
	r.TextXAlignment = if esquerda then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	r.Parent = pai
	return r
end

local function bloco(pai: Instance, cor: Color3, x: number, y: number, w: number, h: number): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = cor
	f.BorderSizePixel = 0
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 12)
	canto.Parent = f
	f.Parent = pai
	return f
end

-- Placa vazia com a faixa do título, virada para -Z, e o fundo onde vão as informações.
local function placaDoPainel(
	o: Kit.Obra,
	titulo: string,
	g: Profissoes.Grupo,
	y: number,
	z: number,
	largura: number,
	altura: number
): (Part, Frame)
	local m = largura / 2
	o:enfeite("Moldura", -m - 0.15, m + 0.15, y - altura / 2 - 0.15, y + altura / 2 + 0.15, z, z + 0.2, ESCURO)
	local placa = o:enfeite("Painel", -m, m, y - altura / 2, y + altura / 2, z - 0.2, z, World.branco)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80
	gui.LightInfluence = 0.25
	gui.MaxDistance = 160
	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = World.quartzo
	fundo.BorderSizePixel = 0
	fundo.Parent = gui

	local topo = Instance.new("Frame")
	topo.Size = UDim2.fromScale(1, 0.23)
	topo.BackgroundColor3 = g.cor
	topo.BorderSizePixel = 0
	topo.Parent = fundo
	texto(topo, "Nome", titulo, g.letra, 0.04, 0.12, 0.92, 0.76)
	gui.Parent = placa
	return placa, fundo
end

-- Texto corrido, com um tamanho máximo para as descrições ficarem parecidas entre os painéis.
local function descricao(fundo: Frame, t: string, y: number, h: number)
	local r = texto(fundo, "Descricao", t, World.preto, 0.05, y, 0.9, h)
	local limite = Instance.new("UITextSizeConstraint")
	limite.MaxTextSize = 44
	limite.Parent = r
end

-- Nome, level, salário e descrição. Estudo e VIP só aparecem em quem precisa.
local function painel(o: Kit.Obra, p: Profissoes.Profissao, y: number, z: number, largura: number, altura: number)
	local g = Profissoes.GRUPOS[p.grupo]
	local placa, fundo = placaDoPainel(o, p.nome, g, y, z, largura, altura)
	placa:SetAttribute("profissao", p.id)
	CollectionService:AddTag(placa, Agencia.TAG_PAINEL)

	local preto, cinza = World.preto, World.cinza
	local level = bloco(fundo, g.cor, 0.03, 0.26, 0.27, 0.28)
	texto(level, "Rotulo", "LEVEL", g.letra, 0.08, 0.06, 0.84, 0.26)
	texto(level, "Level", tostring(p.level), g.letra, 0.08, 0.32, 0.84, 0.62)
	local salario = bloco(fundo, World.cinzaClaro:Lerp(World.branco, 0.6), 0.33, 0.26, 0.64, 0.28)
	texto(salario, "Rotulo", "SALÁRIO POR HORA", cinza, 0.05, 0.07, 0.9, 0.22)
	texto(salario, "Salario", p.salario, preto, 0.05, 0.28, 0.9, if p.extra then 0.42 else 0.6)
	if p.extra then
		texto(salario, "Extra", p.extra, cinza, 0.05, 0.71, 0.9, 0.22)
	end

	local tags: { { nome: string, texto: string, cor: Color3 } } = {}
	if p.estudo then
		table.insert(tags, { nome = "Estudo", texto = "Requer estudo", cor = World.laranja })
	end
	if p.vip then
		table.insert(tags, { nome = "Vip", texto = "Exclusivo VIP", cor = World.amarelo })
	end
	local largo = 0.455
	for i, tag in tags do
		-- uma tag fica no meio; duas, lado a lado
		local x = if #tags == 1 then 0.5 - largo / 2 else 0.03 + (i - 1) * 0.485
		local b = bloco(fundo, tag.cor, x, 0.575, largo, 0.13)
		texto(b, tag.nome, tag.texto, preto, 0.05, 0.12, 0.9, 0.76)
	end
	if #tags > 0 then
		descricao(fundo, p.descricao, 0.73, 0.25)
	else
		descricao(fundo, p.descricao, 0.58, 0.38)
	end
end

---------------------------------------------------------------------------------------------
-- Expositores

-- Totem com a tela, onde o jogador vai pegar a profissão (VOX-47).
local function totem(o: Kit.Obra, cor: Color3)
	o:caixa("Totem", -0.55, 0.55, 0, 0.2, -0.45, 0.45, ESCURO)
	o:caixa("Totem", -0.22, 0.22, 0.2, 2.8, -0.16, 0.16, World.branco)
	local t = o:em(CFrame.new(0, 3.1, -0.05) * CFrame.Angles(math.rad(-35), 0, 0))
	t:enfeite("Totem", -0.75, 0.75, -0.5, 0.5, -0.12, 0.12, ESCURO)
	t:enfeite("Tela", -0.65, 0.65, -0.4, 0.4, -0.17, -0.1, cor, LUZ)
end

local function vaga(o: Kit.Obra, p: Profissoes.Profissao, x: number, y: number, z: number, graus: number)
	o:ponto("vagas", x, y, z, graus):SetAttribute("profissao", p.id)
end

-- Origem no piso do saguão, no meio da borda da frente; o fundo fica em +Z.
local function expositor(o: Kit.Obra, p: Profissoes.Profissao, largura: number)
	local g = Profissoes.GRUPOS[p.grupo]
	local m = largura / 2
	o:caixa("Tablado", -m, m, 0, 0.5, 1.2, FUNDO, World.branco)
	o:enfeite("Filete", -m, m, 0.12, 0.34, 1.12, 1.2, g.luz or g.cor, LUZ)
	o:caixa("Fundo", -m, m, 0.5, VAO, FUNDO - 0.2, FUNDO, g.cor)
	for _, s in { -1, 1 } do
		o:caixa("Divisoria", s * m - 0.2, s * m + 0.2, 0, VAO, 3.6, FUNDO, g.cor:Lerp(World.branco, 0.12))
		o:caixa("Mureta", s * m - 0.2, s * m + 0.2, 0, 1.6, 0, 3.6, g.cor:Lerp(World.branco, 0.12))
	end
	-- forro com a luz da cena
	o:enfeite("Forro", -m, m, VAO - 0.2, VAO, 0, FUNDO, World.branco)
	o:luminaria(0, VAO - 0.2, 2, largura - 1.6, 0.5, 13, 0.32, true)
	local cena = Cenas.LISTA[p.id]
	if cena then
		cena(em(o:grupo("Cena"), 0, 0.5, 1.4))
	end
	painel(o, p, 9.7, 7, math.min(largura - 0.9, 8), 5.8)
	totem(em(o, -m + 1.3, 0, -0.2), g.luz or g.cor)
	vaga(o, p, 0, 3, -3, 180)
end

-- Quantos expositores cabem numa parede.
function Agencia.lugares(comprimento: number): number
	return math.floor(comprimento / LARGURA_MINIMA + 0.001)
end

-- Reparte `n` profissões pelas paredes na proporção do comprimento, sem passar do que cabe.
function Agencia.repartir(n: number, comprimentos: { number }): { number }
	local total, cabem = 0, 0
	for _, c in comprimentos do
		total += c
		cabem += Agencia.lugares(c)
	end
	if n > cabem then
		error(`Agência: {n - cabem} profissões sem lugar; é hora da ala nova (ver src/tools/README.md)`)
	end
	local saida, resto = {}, n
	for _, c in comprimentos do
		local k = math.min(math.floor(n * c / total), Agencia.lugares(c))
		table.insert(saida, k)
		resto -= k
	end
	for i = #saida, 1, -1 do
		local k = math.min(resto, Agencia.lugares(comprimentos[i]) - saida[i])
		saida[i] += k
		resto -= k
	end
	return saida
end

-- As paredes usadas para `n` profissões: as extras só entram quando faltar lugar.
local function paredesPara(lado: Lado, n: number): ({ Parede }, boolean)
	local usadas: { Parede } = {}
	local cabem = 0
	for _, p in lado.paredes do
		if not p.extra then
			table.insert(usadas, p)
			cabem += Agencia.lugares(p.comprimento)
		end
	end
	if n <= cabem then
		return usadas, false
	end
	return lado.paredes, true
end

local function secoes(o: Kit.Obra)
	for i, lado in LADOS do
		local fila: { Profissoes.Profissao } = {}
		for _, grupo in lado.grupos do
			local f = Profissoes.doGrupo(grupo)
			table.move(f, 1, #f, #fila + 1, fila)
		end
		local paredes, cheio = paredesPara(lado, #fila)
		local comprimentos: { number } = {}
		for _, p in paredes do
			table.insert(comprimentos, p.comprimento)
		end
		local antes = 0
		for w, quantos in Agencia.repartir(#fila, comprimentos) do
			local t = paredes[w]
			local largura = t.comprimento / math.max(quantos, 1)
			local k = 1
			while k <= quantos do
				-- um trecho por seção em cada parede
				local grupo = fila[antes + k].grupo
				local ate = k
				while ate < quantos and fila[antes + ate + 1].grupo == grupo do
					ate += 1
				end
				local g = Profissoes.GRUPOS[grupo]
				local parede = em(o:grupo(`Secao_{grupo}`), t.x, PISO, t.z, t.graus)
				-- o primeiro fica à esquerda de quem olha (+x)
				local x1 = t.comprimento / 2 - (k - 1) * largura
				local x0 = t.comprimento / 2 - ate * largura
				for n = k, ate do
					local p = fila[antes + n]
					local x = t.comprimento / 2 - (n - 0.5) * largura
					expositor(em(parede:grupo(`Expositor_{p.id}`), x, 0, 0), p, largura)
				end
				parede:caixa("Testeira", x0, x1, VAO, TESTEIRA, -0.2, FUNDO, g.cor)
				parede:enfeite("Filete", x0, x1, VAO + 0.1, VAO + 0.35, -0.3, -0.2, World.branco, LUZ)
				parede:letreiro(g.nome, (x0 + x1) / 2, VAO + 1.65, -0.2, x1 - x0, 2.4, g.cor, g.letra)
				-- faixa da cor da seção no piso, na frente dos expositores
				parede:enfeite("Faixa", x0, x1, 0.06, 0.1, -5, -0.4, g.cor)
				parede:enfeite("Faixa", x0, x1, 0.06, 0.11, -5.6, -5.3, g.cor)
				k = ate + 1
			end
			antes += quantos
		end
		-- canto da entrada: mais expositores ou, enquanto não precisa, um lugar de espera
		local s = if i == 1 then 1 else -1
		if cheio then
			local x0, x1 = P.lados(s, 46, 54)
			local cor = Profissoes.GRUPOS[lado.grupos[#lado.grupos]].cor
			o:caixa("Quina", x0, x1, PISO, PISO + TESTEIRA, -39, -31, cor)
		else
			Moveis.planta(em(o, s * 33, PISO, -36.6), 7)
			Moveis.planta(em(o, s * 51, PISO, -36.4), 7)
			Moveis.sofa(em(o, s * 42, PISO, -36.8, 180), 9, ESCURO)
		end
	end
	-- quina entre a parede lateral e o fundo
	o:caixa("Quina", 45, 54, PISO, PISO + TESTEIRA, 18, 27, Profissoes.GRUPOS.honestas.cor)
end

-- Palco redondo do meio: a profissão VIP nos dois lados de um painel, com o avião em cima.
local function palcoVip(o: Kit.Obra)
	local g = Profissoes.GRUPOS.vip
	local c = em(o, PALCO.x, PISO, PALCO.z)
	c:coluna("Palco", 0, 0, 0, 0.5, 25, g.cor)
	c:coluna("Palco", 0, 0, 0.5, 0.54, 24.2, World.branco, false)
	c:coluna("Palco", 0, 0, 0.5, 1, 18, g.cor)
	c:coluna("Palco", 0, 0, 1, 1.04, 17.2, World.preto, false)
	c:coluna("Palco", 0, 0, 1, 1.06, 13, g.cor, false)
	c:coluna("Palco", 0, 0, 1, 1.08, 12.4, World.preto, false)
	c:caixa("Torre", -4.6, 4.6, 1, TESTEIRA + 1, -0.7, 0.7, g.cor)
	c:enfeite("Torre", -4.75, 4.75, 1, TESTEIRA + 1.2, -0.3, 0.3, World.preto)
	-- um lado para cada profissão; com uma só, ela aparece nos dois
	local lista = Profissoes.doGrupo("vip")
	assert(#lista <= 2, "Agência: o palco VIP só tem dois lados; é hora da ala nova (ver src/tools/README.md)")
	for i, graus in { 0, 180 } do
		local p = lista[i] or lista[1]
		if not p then
			continue
		end
		local lado = em(c, 0, 0, 0, graus)
		painel(lado, p, 10.6, -0.9, 8, 5.8)
		lado:letreiro(g.nome, 0, 15.2, -0.7, 7, 2.2, World.preto, World.amarelo)
		lado:enfeite("Filete", -4.2, 4.2, 13.75, 13.95, -0.8, -0.7, World.amarelo, LUZ)
		vaga(lado, p, 0, 3, -14.6, 180)
		totem(em(lado, -3, 1, -5), g.cor)
		local cena = Cenas.LISTA[p.id]
		if cena and lista[i] then
			cena(em(lado:grupo("Cena"), 1.6, 1.05, -3))
		elseif i == 2 then
			-- atrás do piloto: malas de viagem
			for n, x in { -1.2, 0.8, 2.6 } do
				local alto = 1.6 + n % 2 * 0.7
				local cor = if n == 2 then World.vermelho else World.ciano
				lado:caixa("Mala", x - 0.75, x + 0.75, 1.05, 1.05 + alto, -2.7, -1.8, cor)
				lado:enfeite("Mala", x - 0.4, x + 0.4, 1.05 + alto, 1.4 + alto, -2.4, -2.1, World.cinza)
			end
		end
	end
	for _, s in { -1, 1 } do
		Moveis.planta(em(c, s * 6.4, 1, 0), 6)
	end
	Cenas.aviao(em(o:grupo("Aviao"), 0, PISO + 15.4, -21), TETO - PISO - 15.4)
end

---------------------------------------------------------------------------------------------
-- Saguão

local function recepcao(o: Kit.Obra)
	-- balcão de informações, à direita de quem entra
	local b = em(o, -19, PISO, -29)
	b:caixa("Balcao", -5, 5, 0, 3.2, -0.8, 0.8, World.branco)
	b:caixa("Tampo", -5.2, 5.2, 3.2, 3.5, -1.1, 1.1, MADEIRA)
	b:enfeite("Filete", -5, 5, 0.3, 0.5, -0.9, -0.8, World.branco, LUZ)
	b:letreiro("Informações", 0, 1.9, -0.8, 6, 1.3, World.branco, World.preto)
	for _, x in { -2.4, 2.4 } do
		b:enfeite("Tela", x - 1, x + 1, 3.9, 5.2, 0, 0.2, World.preto)
		b:enfeite("Tela", x - 0.15, x + 0.15, 3.5, 4, 0, 0.2, ESCURO)
		Moveis.cadeira(em(b, x, 0, 3), ESCURO)
	end
	b:ponto("recepcao", 0, 3, -3.4, 180)
end

local function saguao(o: Kit.Obra)
	local y = PISO
	o:enfeite("Piso", -54, 54, y, y + 0.03, -39, 27, World.branco)
	P.piso(o, -54, 54, -39, 27, y, World.branco, MARMORE)
	-- tapete de entrada até o palco
	o:enfeite("Tapete", -5, 5, y, y + 0.12, -38.6, -20, ESCURO, Enum.Material.Fabric)
	for _, x in { -5, 4.7 } do
		o:enfeite("Tapete", x, x + 0.3, y, y + 0.14, -38.6, -20, Profissoes.GRUPOS.vip.cor)
	end
	-- colunas finas
	for _, x in { -30, 30 } do
		for _, z in { -24, 7 } do
			o:coluna("Coluna", x, z, y, TETO, 1.8, BRANCO)
			o:coluna("Coluna", x, z, y, y + 0.5, 2.6, ESCURO, false)
		end
	end
	recepcao(o)
	-- bancos e plantas em volta do palco, sem fechar a passagem
	for _, s in { -1, 1 } do
		Moveis.sofa(em(o, s * 25, y, -8.5, s * 90), 9, ESCURO)
		Moveis.planta(em(o, s * 25, y, -15), 5)
		Moveis.planta(em(o, s * 25, y, -2), 5)
	end
	-- espera ao lado da entrada, de frente para o palco
	Moveis.sofa(em(o, 19, y, -31, 180), 9, ESCURO)
	Moveis.planta(em(o, 12.6, y, -31), 7)
	Moveis.planta(em(o, 25.4, y, -31), 7)
	-- saída dos fundos
	P.placa(o, "Estacionamento ▲", -48, y + 10.6, 26.9, 0, 9)
	Moveis.planta(em(o, -42.4, y, 25), 7)
	-- luz: réguas no teto
	for _, x in { -36, -14, 14, 36 } do
		for _, z in { -31, -7, 12 } do
			if math.abs(x) > 20 or z ~= -7 then
				o:luminaria(x, TETO, z, 14, 0.8, 34, 0.2, true)
			end
		end
	end
	o:luminaria(-48, TETO, 20, 6, 0.8, 26, 0.2, true)
end

---------------------------------------------------------------------------------------------
-- Casca do prédio: caixa branca com réguas de madeira e a frente de vidro

local function reguas(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number)
	-- painel de madeira com frisos em pé, na face -Z da obra
	o:enfeite("Madeira", x0, x1, y0, y1, -0.2, 0, MADEIRA:Lerp(World.abeto, 0.4), TABUA)
	local n = math.floor((x1 - x0) / 1.6)
	for i = 0, n do
		local x = x0 + (x1 - x0) * i / n
		o:enfeite("Regua", x - 0.14, x + 0.14, y0, y1, -0.5, -0.2, MADEIRA)
	end
end

local function casca(o: Kit.Obra)
	o:caixa("Base", -55, 55, -2, PISO, -40, 28, ESCURO)
	local alto = TETO - 1
	local portal = { -30, 30, PISO, alto }
	o:parede("x", -39.5, -55, 55, PISO, TOPO, 1, BRANCO, { portal })
	local saida = { -51, -45, PISO, PISO + 8.6 }
	local atras: { Kit.Vao } = { saida }
	for i = 0, 6 do
		local x = -42 + i * 14
		local v = { x - 5, x + 5, TETO - 3.6, TETO - 0.8 }
		table.insert(atras, v)
		o:vidro(v[1], v[2], v[3], v[4], 27.4, 27.6)
	end
	o:parede("x", 27.5, -55, 55, PISO, TOPO, 1, BRANCO, atras)
	for _, s in { -1, 1 } do
		local lista: { Kit.Vao } = {}
		for i = 0, 3 do
			local z = -29 + i * 15.6
			local v = { z - 6, z + 6, TETO - 3.6, TETO - 0.8 }
			table.insert(lista, v)
			o:vidro(s * 54.5 - 0.1, s * 54.5 + 0.1, v[3], v[4], v[1], v[2])
		end
		o:parede("z", s * 54.5, -39, 27, PISO, TOPO, 1, BRANCO, lista)
		-- lado: painéis de madeira entre pilares brancos
		local lado = em(o, s * 55, 0, -6, -s * 90)
		for i = 0, 3 do
			local x = -25.5 + i * 17
			reguas(lado, x - 7.4, x + 7.4, PISO + 1, PISO + 14)
		end
	end
	local costas = em(o, 0, 0, 28, 180)
	for i = 0, 5 do
		-- na obra virada, x troca de sinal: a porta fica em +48
		local x = -47 + i * 15.6
		reguas(costas, x - 6.8, x + 6.8, PISO + 1, PISO + 14)
	end

	-- frente de vidro com montantes escuros
	local xs = { -30, -24.8, -19.6, -14.4, -9.2, -4, 4, 9.2, 14.4, 19.6, 24.8, 30 }
	local porta = { -4, 4, PISO, PISO + 9 }
	for i = 1, #xs - 1 do
		local base = if xs[i] == -4 then porta[4] + 0.5 else PISO + 0.5
		o:vidro(xs[i], xs[i + 1], base, alto, -39.6, -39.4)
		if xs[i] ~= -4 then
			o:enfeite("Soleira", xs[i], xs[i + 1], PISO, PISO + 0.5, -39.8, -39.2, ESCURO)
		end
	end
	for _, x in xs do
		o:enfeite("Montante", x - 0.18, x + 0.18, PISO, alto, -39.95, -39.05, ESCURO)
	end
	for _, yy in { porta[4], PISO + 15 } do
		o:enfeite("Montante", -30, 30, yy, yy + 0.4, -39.9, -39.1, ESCURO)
	end
	o:portaNoVao("x", -39.5, porta, ESCURO, World.preto, true)

	-- as quatro cores das seções, uma lâmina para cada, dos dois lados da frente
	for _, s in { -1, 1 } do
		for i, grupo in ORDEM do
			local x = s * (29.6 + i * 5)
			local cor = Profissoes.GRUPOS[grupo].cor
			o:caixa("Lamina", x - 1.5, x + 1.5, PISO, TETO - 1 - i * 2, -41, -40, cor)
			o:enfeite("Lamina", x - 1.5, x + 1.5, TETO - 1 - i * 2, TETO - 0.8 - i * 2, -41.1, -39.9, World.branco)
		end
	end

	-- laje com claraboia sobre o palco
	local luz = { -13, 13, -20, 6 }
	o:laje("Telhado", -54, 54, -39, 27, TETO, TETO + 1, World.branco, { luz })
	o:laje("Manta", -54, 54, -39, 27, TETO + 1, TETO + 1.2, World.cinzaClaro, { luz })
	o:vidro(luz[1], luz[2], TETO + 0.6, TETO + 0.9, luz[3], luz[4])
	for i = 0, 4 do
		local x = luz[1] + i * 6.5
		o:enfeite("Caixilho", x - 0.2, x + 0.2, TETO + 0.2, TETO + 1.4, luz[3], luz[4], World.branco)
		local z = luz[3] + i * 6.5
		o:enfeite("Caixilho", luz[1], luz[2], TETO + 0.2, TETO + 1.4, z - 0.2, z + 0.2, World.branco)
	end
	for _, x in { -36, 36 } do
		for _, z in { -14, 10 } do
			o:caixa("ArCondicionado", x - 3.5, x + 3.5, TETO + 1.2, TETO + 3.6, z - 2.4, z + 2.4, World.cinzaClaro)
			o:coluna("Ventilador", x, z, TETO + 3.6, TETO + 3.8, 3.6, ESCURO, false)
		end
	end
	-- pingadeira em volta
	for _, z in { -39.5, 27.5 } do
		o:enfeite("Pingadeira", -55.3, 55.3, TOPO, TOPO + 0.4, z - 0.8, z + 0.8, ESCURO)
	end
	for _, s in { -1, 1 } do
		o:enfeite("Pingadeira", s * 54.5 - 0.8, s * 54.5 + 0.8, TOPO, TOPO + 0.4, -38.7, 26.7, ESCURO)
	end

	-- marquise larga com forro de madeira, em colunas finas, e o letreiro em cima
	o:caixa("Marquise", -34, 34, TETO - 0.6, TETO + 0.9, -51, -40, BRANCO)
	o:enfeite("Forro", -33.4, 33.4, TETO - 0.8, TETO - 0.6, -50.4, -40, MADEIRA, TABUA)
	for _, x in { -32, -18, 18, 32 } do
		o:coluna("Coluna", x, -49.6, 0, TETO - 0.6, 1, BRANCO)
	end
	o:letreiro("AGÊNCIA DE EMPREGOS", 0, TETO + 3.4, -49.4, 46, 4.2, ESCURO, World.branco)
	for i, grupo in ORDEM do
		local x = 23 - i * 11.5
		o:enfeite("Filete", x, x + 11.5, TETO + 0.9, TETO + 1.35, -50, -49.2, Profissoes.GRUPOS[grupo].cor)
	end

	-- escadarias
	o:caixa("Patamar", -17, 17, -1, PISO, -45, -40, World.branco)
	o:lance(-12, 12, -51, -45, 0, PISO, -1, World.branco)
	for _, s in { -1, 1 } do
		o:caixa("Muro", s * 14.5 - 2.5, s * 14.5 + 2.5, -1, PISO + 1, -48.8, -42.4, World.branco)
		Moveis.canteiro(em(o, s * 14.5, PISO + 1, -45.6), 4, 5.6, { World.amarelo, World.branco, World.laranja })
	end
	o:caixa("Patamar", -53, -43, -1, PISO, 28, 31, World.branco)
	o:lance(-53, -43, 35, 31, 0, PISO, -1, World.branco)
	o:portaNoVao("x", 27.5, saida, ESCURO, World.preto, true)
	o:caixa("Marquise", -53.5, -42.5, PISO + 10, PISO + 10.6, 28, 33, BRANCO)
	em(o, -48, PISO + 12, 28.6, 180):letreiro("AGÊNCIA DE EMPREGOS", 0, 0, 0, 12, 1.5, ESCURO, World.branco)
end

function Agencia.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Fachada"))
	local s = o:grupo("Saguao")
	saguao(s)
	secoes(s)
	palcoVip(s:grupo("Secao_vip"))
	Patio.construir(o:grupo("Patio"))
end

return Agencia
