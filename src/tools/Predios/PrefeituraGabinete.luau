--!strict
-- Topo da Prefeitura (VOX-29), pedido de 22/12: o bloco que liga as torres é só do
-- presidente. Um salão oval no lugar das salas laterais, com três janelas altas atrás da
-- mesa, lareira do lado oposto, dois sofás frente a frente e a sacada para a praça. Atrás,
-- a antessala, por onde chegam as escadas e os elevadores das torres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Praca = require(script.Parent.PrefeituraPraca)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric
local CARPETE = Enum.Material.Carpet
local COURO = Enum.Material.Leather

local BRANCO, INTERNA, MADEIRA, MADEIRA2, OURO = P.BRANCO, P.INTERNA, P.MADEIRA, P.MADEIRA2, P.OURO
local em, lados, placa, piso = P.em, P.lados, P.placa, P.piso

local Gabinete = {}

-- Salão oval: meio e semieixos (por dentro da parede).
local ZO, RX, RZ = 13.6, 16.3, 12.1
local CREME = World.quartzo:Lerp(World.arenito, 0.7):Lerp(World.cinzaClaro, 0.12)
local SOFA = World.arenito:Lerp(World.carvalho, 0.35)

-- Ponto da elipse no ângulo t (graus; 0 = frente, para a praça), `fora` studs para fora.
local function ponto(t: number, fora: number?): Vector3
	local a = math.rad(t)
	local p = Vector3.new(math.sin(a) * RX, 0, -math.cos(a) * RZ)
	local n = Vector3.new(math.sin(a) / RX, 0, -math.cos(a) / RZ).Unit
	return p + n * (fora or 0) + Vector3.new(0, 0, ZO)
end

-- A obra num trecho da parede, de t0 a t1: x corre pela parede, -Z olha para dentro e z = 0 é
-- a face de dentro. Devolve também a meia largura.
local function trecho(o: Kit.Obra, t0: number, t1: number, y: number): (Kit.Obra, number)
	local a, b = ponto(t0), ponto(t1)
	local meio = (a + b) / 2
	local corda = b - a
	local dentro = Vector3.new(corda.Z, 0, -corda.X).Unit
	if dentro:Dot(Vector3.new(0, 0, ZO) - meio) < 0 then
		dentro = -dentro
	end
	local cf = CFrame.lookAt(meio, meio + dentro) + Vector3.new(0, y, 0)
	return o:em(cf), corda.Magnitude / 2
end

-- Porta (centro do vão, em graus) e janelas: { t0, t1, tipo }.
local VAOS = {
	{ -14, 14, "janela" },
	{ 25, 46, "sacada" },
	{ -46, -25, "janela" },
	{ 133, 157, "porta" },
	{ -157, -133, "porta" },
}

local function paredeOval(o: Kit.Obra, y: number, teto: number)
	local h = teto - y
	local function pano(t0: number, t1: number)
		local n = math.max(1, math.ceil((t1 - t0) / 9))
		for i = 1, n do
			local q, m = trecho(o, t0 + (i - 1) * (t1 - t0) / n, t0 + i * (t1 - t0) / n, y)
			m += 0.05
			q:caixa("Parede", -m - 0.04, m + 0.04, 0, h, 0, 0.6, CREME)
			-- meia-parede branca com moldura, friso dourado e sanca
			q:enfeite("Lambri", -m, m, 0, 3.6, -0.14, 0, BRANCO)
			q:enfeite("Moldura", -m + 0.4, m - 0.4, 0.8, 3, -0.22, -0.1, INTERNA)
			q:enfeite("Rodape", -m, m, 0, 0.6, -0.26, 0, BRANCO)
			q:enfeite("Friso", -m, m, 3.6, 3.85, -0.26, 0, OURO)
		end
	end
	-- voltas entre os vãos
	pano(14, 25)
	pano(46, 133)
	pano(157, 203)
	pano(-133, -46)
	pano(-25, -14)
	-- sanca com luz escondida, em volta de tudo
	for i = 0, 39 do
		local q, m = trecho(o, i * 9, (i + 1) * 9, y)
		m += 0.06
		q:enfeite("Sanca", -m, m, h - 1.2, h, -0.7, 0, BRANCO)
		q:enfeite("Sanca", -m, m, h - 1.5, h - 1.2, -0.45, 0, OURO)
		q:enfeite("FitaDeLuz", -m, m, h - 0.4, h - 0.2, -1, -0.7, World.betula, Mat.light)
	end
	for _, v in VAOS do
		local q, m = trecho(o, v[1] :: number, v[2] :: number, y)
		local tipo = v[3]
		if tipo == "porta" then
			q:parede("x", 0.3, -m - 0.2, m + 0.2, 0, h, 0.6, CREME, { { -3.05, 3.05, 0, 9 } })
			-- duas folhas, abertas até encostar na parede de fora, para o corredor ficar livre
			for _, s in { -1, 1 } do
				local a, b = lados(s, 2.95, 3.55)
				q:enfeite("Batente", a, b, 0, 9.5, -0.35, 0.95, OURO)
				q:porta(s * 2.95, 0.95, 0.05, 2.9, 8.85, -s, 168, MADEIRA)
			end
			q:enfeite("Batente", -2.95, 2.95, 8.9, 9.5, -0.35, 0.95, OURO)
			q:frontao(-3.8, 3.8, 9.6, 11.2, -0.3, 0, BRANCO)
		else
			-- janela até o alto, com cortina pesada e bandô
			q:caixa("Parede", -m - 0.2, m + 0.2, 10.6, h, 0, 0.6, CREME)
			if tipo == "janela" then
				q:caixa("Parede", -m, m, 0, 1.2, 0, 0.6, BRANCO)
				P.azulado(q, -m, m, 1.2, 10.6, 0.2, 0.4)
				local n = math.floor(m)
				for i = 0, n do
					local x = -m + 2 * m * i / n
					q:enfeite("Caixilho", x - 0.1, x + 0.1, 1.2, 10.6, 0.1, 0.5, BRANCO)
				end
				for _, k in { 4.4, 7.6 } do
					q:enfeite("Caixilho", -m, m, k, k + 0.18, 0.1, 0.5, BRANCO)
				end
			end
			q:enfeite("Bando", -m - 1, m + 1, 9.6, 11, -0.9, 0, OURO, TECIDO)
			for _, s in { -1, 1 } do
				local a, b = lados(s, m - 0.3, m + 1)
				q:enfeite("Cortina", a, b, 0, 10, -0.7, -0.1, OURO, TECIDO)
				q:enfeite("Cortina", a - 0.08, b + 0.08, 4, 4.4, -0.8, 0, World.vermelho, TECIDO)
			end
		end
	end
end

-- Mesa de presidente: dois corpos com painéis entalhados, tampo de couro e brasão.
local function mesaDoPresidente(o: Kit.Obra)
	o:caixa("Mesa", -5.2, 5.2, 2.9, 3.3, -2.3, 2.3, MADEIRA, LENHO)
	o:enfeite("Friso", -5.25, 5.25, 2.72, 2.9, -2.35, 2.35, OURO)
	o:enfeite("Couro", -3.4, 3.4, 3.3, 3.34, -1.6, 1.6, World.verde, COURO)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 2.6, 4.9)
		o:caixa("Mesa", a, b, 0.3, 2.8, -2, 2, MADEIRA, LENHO)
		o:enfeite("Mesa", a - 0.1, b + 0.1, 0, 0.4, -2.1, 2.1, MADEIRA2, LENHO)
		o:enfeite("Entalhe", a + 0.3, b - 0.3, 0.8, 2.4, -2.12, -2, MADEIRA2, LENHO)
		o:enfeite("Entalhe", a + 0.7, b - 0.7, 1.2, 2, -2.2, -2.1, OURO)
		for k = 0, 2 do
			o:enfeite("Gaveta", a + 0.2, b - 0.2, 0.5 + k * 0.75, 1.15 + k * 0.75, 2, 2.1, MADEIRA2, LENHO)
			local x = (a + b) / 2
			o:enfeite("Puxador", x - 0.25, x + 0.25, 0.78 + k * 0.75, 0.88 + k * 0.75, 2.1, 2.2, OURO)
		end
	end
	o:caixa("Mesa", -2.6, 2.6, 0.5, 2.8, -1.9, -1.6, MADEIRA, LENHO)
	o:disco("Brasao", 0, 1.7, -1.95, 1.9, 0.15, OURO)
	o:disco("Brasao", 0, 1.7, -2.05, 1.3, 0.15, World.azul)
	-- em cima: abajur, telefone vermelho, papéis, caneta e porta-retrato
	o:enfeite("Abajur", -4.5, -4.3, 3.3, 4.7, -0.9, -0.7, OURO)
	o:enfeite("Abajur", -5, -3.8, 4.5, 5.3, -1.4, -0.2, World.verde)
	o:enfeite("Telefone", 3.7, 4.7, 3.3, 3.75, 0.1, 1, World.vermelho)
	o:enfeite("Telefone", 3.6, 4.8, 3.75, 4, 0.35, 0.7, World.vermelho)
	o:enfeite("Papel", -0.9, 0.7, 3.34, 3.4, -0.4, 1.1, World.branco)
	o:enfeite("Caneta", 1, 1.12, 3.34, 3.44, -0.1, 1, World.preto)
	o:enfeite("Tinteiro", -0.7, 0.7, 3.34, 3.6, -1.5, -1.1, OURO)
	o:enfeite("Retrato", 2.2, 3.2, 3.3, 4.4, -1.3, -1.15, OURO)
end

local function poltrona(o: Kit.Obra)
	o:caixa("Poltrona", -1.4, 1.4, 1.1, 2, -1.3, 1.1, World.marrom:Lerp(World.preto, 0.35), COURO)
	o:caixa("Poltrona", -1.4, 1.4, 2, 6.8, 0.7, 1.2, World.marrom:Lerp(World.preto, 0.35), COURO)
	for _, x in { -1.5, 1.5 } do
		o:caixa("Poltrona", x - 0.2, x + 0.2, 2, 3, -1.1, 0.8, World.marrom:Lerp(World.preto, 0.35), COURO)
	end
	o:enfeite("Friso", -1.45, 1.45, 6.7, 6.95, 0.65, 1.25, OURO)
	o:enfeite("Pe", -0.3, 0.3, 0.2, 1.1, -0.3, 0.3, World.preto)
	o:enfeite("Pe", -1.1, 1.1, 0, 0.2, -1.1, 1.1, World.preto)
end

local function lareira(o: Kit.Obra)
	-- a frente (-Z) olha para dentro da sala
	for _, s in { -1, 1 } do
		local a, b = lados(s, 2.2, 3.4)
		o:caixa("Lareira", a, b, 0, 4.6, -1.1, 0.4, World.branco, MARMORE)
		o:enfeite("Lareira", a - 0.12, b + 0.12, 0, 0.6, -1.25, 0, BRANCO)
		o:enfeite("Castical", s * 2.8 - 0.12, s * 2.8 + 0.12, 5.2, 6.6, -0.8, -0.55, OURO)
		o:enfeite("Castical", s * 2.8 - 0.14, s * 2.8 + 0.14, 6.6, 7, -0.82, -0.53, World.betula, Mat.light)
	end
	o:caixa("Lareira", -3.4, 3.4, 3.6, 4.7, -1.1, 0.4, World.branco, MARMORE)
	o:caixa("Lareira", -3.9, 3.9, 4.7, 5.2, -1.5, 0.4, BRANCO)
	o:enfeite("Fundo", -2.2, 2.2, 0, 3.6, -0.36, -0.2, World.preto)
	o:enfeite("Base", -3.6, 3.6, 0, 0.16, -2.6, -1, World.preto, MARMORE)
	for i, x in { -0.9, 0, 0.9 } do
		o:enfeite("Lenha", x - 0.5, x + 0.5, 0.2, 0.7, -0.8, -0.3, MADEIRA, LENHO)
		local fogo = o:enfeite("Fogo", x - 0.3, x + 0.3, 0.7, 1.5 + i % 2 * 0.5, -0.65, -0.35, World.laranja, Mat.light)
		if i == 2 then
			local luz = Instance.new("PointLight")
			luz.Range = 12
			luz.Brightness = 0.9
			luz.Color = Color3.fromRGB(255, 160, 80)
			luz.Parent = fogo
		end
	end
	-- retrato da fundadora
	o:enfeite("Moldura", -2.1, 2.1, 5.9, 11, -0.4, -0.1, OURO)
	o:enfeite("Tela", -1.8, 1.8, 6.2, 10.7, -0.5, -0.3, World.verde:Lerp(World.preto, 0.5))
	o:enfeite("Tela", -1.2, 1.2, 6.2, 8, -0.55, -0.4, World.azul)
	o:enfeite("Tela", -0.55, 0.55, 8.1, 9.5, -0.55, -0.4, World.carvalho)
	o:enfeite("Tela", -0.7, 0.7, 9.1, 9.8, -0.6, -0.4, World.marrom)
end

local function salaoOval(o: Kit.Obra, y: number, teto: number)
	paredeOval(o:grupo("ParedeOval"), y, teto)
	local meio = em(o, 0, y, ZO)
	-- tapete oval com o brasão da cidade
	P.elipse(meio, 13.2, 9.2, 0.12, 28, OURO, CARPETE)
	P.elipse(meio, 12.7, 8.7, 0.17, 28, World.azul, CARPETE)
	P.elipse(meio, 11.4, 7.4, 0.22, 28, World.azul:Lerp(World.preto, 0.3), CARPETE)
	local brasao = em(o, 0, y, ZO)
	for i, d in { { 5.2, OURO }, { 4.7, World.quartzo }, { 3.4, World.verde } } :: { any } do
		brasao:coluna("Brasao", 0, 0, 0.1, 0.24 + i * 0.03, d[1], d[2], false)
	end
	for i = 0, 3 do
		brasao
			:em(CFrame.Angles(0, i * math.pi / 4, 0))
			:enfeite("Brasao", -0.18, 0.18, 0.3, 0.37 + i * 0.004, -1.6, 1.6, World.amarelo)
	end

	-- mesa de costas para as janelas, com as bandeiras
	mesaDoPresidente(em(o, 0, y, 7.6, 180))
	poltrona(em(o, 0, y, 4.1, 180))
	o:ponto("gabinete_presidencial", 0, y + 3, 4, 180)
	o:ponto("sancao", 0, y + 3, 11.4, 0)
	for _, s in { -1, 1 } do
		Praca.bandeira(em(o, s * 5.4, y, 3.3, if s > 0 then 180 else 0), 10, 1.1)
		-- dois sofás frente a frente
		Moveis.sofa(em(o, s * 5.6, y, 16.4, s * 90), 7, SOFA)
		o:enfeite("Almofada", s * 6 - 0.35, s * 6 + 0.35, y + 2, y + 3.1, 13.7, 14.8, World.vermelho, TECIDO)
		o:enfeite("Almofada", s * 6 - 0.35, s * 6 + 0.35, y + 2, y + 3.1, 18, 19.1, OURO, TECIDO)
		-- poltronas perto da lareira
		Moveis.cadeira(em(o, s * 2.9, y, 21.4, s * 40), World.vermelho)
		-- estantes embutidas, bustos e quadros
		Moveis.estante(em(o, s * 15, y, 13.6, s * 90), 7.4, 9.4, MADEIRA)
		for _, t in { 60, 122 } do
			local q = trecho(o, s * t - 5, s * t + 5, y)
			Moveis.quadro(q:em(CFrame.new(0, 0, -0.1)), 7, 3, 3.6, t + s)
			q:enfeite("LuzDoQuadro", -1, 1, 9.3, 9.5, -0.7, -0.3, OURO)
			q:caixa("Aparador", -1.8, 1.8, 2.6, 2.9, -1.4, -0.3, MADEIRA, LENHO)
			for _, x in { -1.5, 1.5 } do
				q:enfeite("Pe", x - 0.12, x + 0.12, 0, 2.6, -1.3, -0.5, MADEIRA, LENHO)
			end
			q:enfeite("Busto", -0.45, 0.45, 2.9, 3.5, -1.1, -0.6, World.preto)
			q:enfeite("Busto", -0.35, 0.35, 3.5, 4.5, -1.1, -0.5, OURO)
		end
	end
	Moveis.mesaDeCentro(em(o, 0, y, 16.4), 3.4, 5)
	-- lareira do lado oposto da mesa
	local fundo = trecho(o, 175, 185, y)
	lareira(fundo)

	-- teto: medalhão e lustre
	local alto = teto - y
	meio:coluna("Medalhao", 0, 0, alto - 0.25, alto, 8.4, BRANCO, false)
	P.anel(meio, 4.2, alto - 0.4, 0.4, 0.4, 24, OURO)
	P.anel(meio, 9, alto - 0.3, 0.3, 0.3, 32, OURO)
	Moveis.lustre(meio:em(CFrame.new(0, 0, 3)), alto - 1.6, alto, 4.6, 26)
	for _, s in { -1, 1 } do
		meio:luminaria(s * 11, alto, 0, 1.4, 1.4, 22, 0.2)
	end
	o:luminaria(0, teto, 5.4, 1.4, 1.4, 18, 0.2)
end

-- y: piso; teto: forro. furos: escadas das torres. elevador: { x0, x1, z0, z1 } (lado leste).
function Gabinete.construir(o: Kit.Obra, y: number, teto: number, furos: { Kit.Vao }, elevador: { number })
	-- moldura branca e grossa em volta do bloco
	o:laje("Laje", -31, 31, -5, 46, y - 1.5, y, BRANCO, furos)
	o:caixa("Cobertura", -31, 31, teto, teto + 2.5, -5, 46, BRANCO)
	for _, s in { -1, 1 } do
		P.paredeCom(o, "z", s * 29.5, -5, 46, y, teto, 3, {
			{ 14, 25, y + 2, y + 10.5 },
		}, { { -4.4, 0.4, y + 3.4, y + 12 } })
	end
	P.paredeCom(o, "x", 45.5, -28, 28, y, teto, 1, {
		{ -6, 6, y + 2, y + 10.5 },
	})
	-- frente de vidro azul e sacada para a praça
	local sacada = { 6.4, 12.6, y, y + 8.5 }
	for _, r in Kit.recortar(-28, 28, y, teto, { sacada }) do
		P.azulado(o, r[1], r[2], r[3], r[4], 0.68, 0.92)
	end
	for i = -4, 4 do
		local x = i * 7 - (if i == 1 then 1 else 0)
		o:enfeite("Montante", x - 0.2, x + 0.2, y, teto, 0.4, 1.2, World.cinza)
	end
	o:portaNoVao("x", 0.8, sacada, World.cinza, World.cinza, true, true)
	o:guarda("x", -4.6, -28, 28, y, World.cinza)

	piso(o, -17, 17, 1.2, 26, y, World.carvalho, Enum.Material.WoodPlanks)
	piso(o, -28, -17, 12, 29, y, World.branco, MARMORE)
	piso(o, 17, 28, 12, 29, y, World.branco, MARMORE)
	piso(o, -17, 17, 26, 29, y, World.branco, MARMORE)
	piso(o, -8, 8, 29, 45, y, World.branco, MARMORE)
	salaoOval(o:grupo("GabinetePresidencial"), y, teto)

	-- antessala: secretária no meio, espera dos lados e a chegada de cada torre
	local g = o:grupo("Antessala")
	for _, s in { -1, 1 } do
		-- fecha o canto da frente, ao lado da torre do elevador
		local a, b = lados(s, elevador[2], 28)
		o:caixa("Parede", a, b, y, teto, elevador[4] - 0.6, elevador[4], INTERNA)
		a, b = lados(s, 16.6, elevador[1])
		o:caixa("Parede", a, b, y, teto, elevador[4] - 0.6, elevador[4], INTERNA)
		a, b = lados(s, 12.4, 28)
		o:caixa("Painel", a, b, y, teto, 1.6, 2, BRANCO)
		-- escada da torre: paredes e guarda-corpo do lance que não sobe mais
		P.cx(o, s, "Parede", 8, 9, y, teto, 29, 44.4, INTERNA)
		P.cx(o, s, "Parede", 25, 28, y, teto, 29, 45, INTERNA)
		P.cx(o, s, "Parede", 9, 25, y, teto, 43.5, 44.4, INTERNA)
		a, b = lados(s, 9, 16.5)
		o:guarda("x", 29, a, b, y, OURO)
		P.cx(o, s, "Divisa", 16.5, 17.5, y, y + 3.4, 29, 39, INTERNA)
		Moveis.sofa(em(g, s * 26.2, y, 20.6, s * 90), 7, World.preto)
		Moveis.planta(em(g, s * 26.4, y, 27), 7)
		Moveis.planta(em(g, s * 6.4, y, 43), 6)
		g:luminaria(s * 21.5, teto, 20, 4, 2, 24, 0.4)
		g:luminaria(s * 11, teto, 27, 4, 1.4, 18, 0.35)
		a, b = lados(s, 9, 26)
		g:enfeite("Passadeira", a, b, y + 0.07, y + 0.12, 26.2, 28.6, World.vermelho, CARPETE)
	end
	g:enfeite("Passadeira", -9, 9, y + 0.07, y + 0.12, 27, 30, World.vermelho, CARPETE)
	Moveis.escrivaninha(em(g, 0, y, 35.4), 8, MADEIRA)
	Moveis.cadeira(em(g, 0, y, 38.2), World.preto)
	placa(g, "Presidência", 0, y + 9.6, 26.9, 180, 9)
	g:ponto("secretaria", 0, y + 3, 32, 180)
	Moveis.sofa(em(g, 0, y, 43), 8, MADEIRA)
	g:luminaria(0, teto, 36, 4, 6, 24, 0.4)

	-- luz da moldura e do mastro, à noite
	local noite = o:grupo("LuzDoTopo")
	for _, x in { -20, 0, 20 } do
		local l = noite:enfeite("Lampada", x - 6, x + 6, teto - 0.25, teto, -3, -2, World.betula)
		Praca.luz(l, 26, 0.7)
	end
	Praca.noite(noite)
	Praca.bandeira(em(o, 0, teto + 2.5, 20), 22, 3)
end

return Gabinete
