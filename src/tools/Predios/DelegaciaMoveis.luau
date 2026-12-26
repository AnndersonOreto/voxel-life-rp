--!strict
-- Peças da Delegacia (VOX-29): grades, celas, armas na parede, murais, viatura etc. Como em
-- Moveis.luau: a obra já vem no lugar da peça, com a origem no piso e a frente em -Z. A
-- cela é o contrário: a grade fica em z = 0 e a cela se abre para +Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local ACO = World.cinza:Lerp(World.cinzaClaro, 0.25)
local METAL = World.cinzaClaro:Lerp(World.branco, 0.4)

local D = {}

-- Azul-escuro da Polícia (placas, faixas e uniformes).
D.AZUL = World.azul:Lerp(World.preto, 0.45)
D.AZUL_CLARO = D.AZUL:Lerp(World.branco, 0.6)

local em = P.em
local AZUL = D.AZUL

function D.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, AZUL, World.branco)
end

-- Vão de porta: de a até b, com 8,4 de altura.
function D.vao(a: number, b: number, y: number): Kit.Vao
	return { a, b, y, y + 8.4 }
end

function D.porta(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, World.cinza, AZUL, false, inverte)
end

function D.piso(
	o: Kit.Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	cor: Color3,
	mat: Enum.Material?
)
	local p = o:enfeite("Piso", x0, x1, y, y + 0.06, z0, z1, cor, mat)
	if mat then
		p.Transparency = 0.25
	end
end

---------------------------------------------------------------------------------------------
-- Grades e celas

local function bloqueio(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number)
	local p = o:caixa("Bloqueio", x0, x1, y0, y1, -0.2, 0.2, ACO)
	p.Transparency = 1
	p.CastShadow = false
end

local function barras(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number)
	local n = math.max(1, math.floor((x1 - x0) / 0.95))
	for i = 0, n do
		local x = x0 + (x1 - x0) * i / n
		o:enfeite("Barra", x - 0.1, x + 0.1, y0, y1, -0.1, 0.1, ACO)
	end
	for _, y in { y0, y1 - 0.25 } do
		o:enfeite("Travessa", x0, x1, y, y + 0.25, -0.17, 0.17, ACO)
	end
	if y1 - y0 > 5 then
		o:enfeite("Travessa", x0, x1, y0 + 3.6, y0 + 3.85, -0.17, 0.17, ACO)
	end
end

-- Grade de barras de a0 até a1. `porta`: { de, até } da porta, que fica aberta para +pos.
function D.grade(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	porta: { number }?
)
	local meio = (a0 + a1) / 2
	local f = o:naParede(eixo, pos, meio)
	local m = (a1 - a0) / 2
	if not porta then
		barras(f, -m, m, y0, y1)
		bloqueio(f, -m, m, y0, y1)
		return
	end
	-- no eixo z, o x da parede corre ao contrário
	local p0, p1 = porta[1] - meio, porta[2] - meio
	if eixo == "z" then
		p0, p1 = -p1, -p0
	end
	local topo = y0 + 8
	for _, r in Kit.recortar(-m, m, y0, y1, { { p0, p1, y0, topo } }) do
		barras(f, r[1], r[2], r[3], r[4])
		bloqueio(f, r[1], r[2], r[3], r[4])
	end
	-- folha de barras, com os mesmos atributos de Kit.porta
	local modelo = Instance.new("Model")
	modelo.Name = "Porta"
	local fechada = f.cf * CFrame.new(p0 + 0.1, y0 + 0.05, 0)
	local folha = Kit.nova(modelo, fechada * CFrame.Angles(0, -math.rad(88), 0))
	local largura = p1 - p0 - 0.2
	barras(folha, 0, largura, 0, 7.8)
	bloqueio(folha, 0, largura, 0, 7.8)
	folha:enfeite("Fechadura", largura - 0.7, largura, 3.3, 4.3, -0.3, 0.3, World.latao)
	o:marcarPorta(modelo, fechada, 1, 88, "grade")
	modelo.Parent = o.pai
end

-- Barras do lado de fora de uma janela.
function D.barrasDeJanela(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	barras(f, -(v[2] - v[1]) / 2, (v[2] - v[1]) / 2, v[3], v[4])
end

function D.beliche(o: Kit.Obra, cor: Color3)
	-- 3 de largura (x) por 7 de comprimento (z), travesseiro em +Z
	for _, y in { 1.2, 5 } do
		o:caixa("Beliche", -1.5, 1.5, y, y + 0.3, -3.5, 3.5, ACO)
		o:caixa("Colchao", -1.4, 1.4, y + 0.3, y + 0.8, -3.4, 3.4, World.quartzo)
		o:enfeite("Manta", -1.45, 1.45, y + 0.25, y + 0.86, -3.45, 1, cor)
		o:enfeite("Travesseiro", -1, 1, y + 0.8, y + 1.15, 2, 3.2, World.branco)
	end
	for _, x in { -1.4, 1.4 } do
		for _, z in { -3.4, 3.4 } do
			o:enfeite("Pe", x - 0.12, x + 0.12, 0, 6.6, z - 0.12, z + 0.12, ACO)
		end
	end
	for i = 0, 3 do
		o:enfeite("Degrau", -1.62, -1.5, 1.8 + i, 1.95 + i, -3.3, -2, ACO)
	end
end

-- Cela com beliche, vaso com pia, prateleira e o ponto de quem fica preso.
function D.cela(
	o: Kit.Obra,
	largura: number,
	fundo: number,
	altura: number,
	tipo: string,
	numero: string,
	manta: Color3,
	numeroEmCima: boolean? -- false: o número fica na frente das barras (teto baixo)
)
	local m = largura / 2
	D.grade(o, "x", 0, -m, m, 0, altura, { -m + 0.4, -m + 4.6 })
	D.beliche(em(o, m - 1.8, 0, fundo - 3.9), manta)
	-- vaso de aço com a pia em cima
	o:caixa("Vaso", -m + 0.5, -m + 2.3, 0, 1.5, fundo - 2.3, fundo - 0.7, METAL)
	o:caixa("Vaso", -m + 0.4, -m + 2.4, 0, 3.4, fundo - 0.7, fundo - 0.1, METAL)
	o:enfeite("Prateleira", -m + 0.4, -m + 2.6, 5, 5.2, fundo - 0.9, fundo - 0.1, ACO)
	o:enfeite("Caneca", -m + 0.8, -m + 1.2, 5.2, 5.7, fundo - 0.7, fundo - 0.3, World.azulClaro)
	o:ponto(tipo, m - 5, 3, fundo - 4.8, 0)
	if numeroEmCima == false then
		em(o, 2.4, altura - 1.4, -0.3):letreiro(numero, 0, 0, 0, 2.2, 1.5, AZUL, World.branco)
	else
		em(o, 0, altura + 1.2, -0.3):letreiro(numero, 0, 0, 0, 2.4, 1.6, AZUL, World.branco)
	end
end

-- Solitária: parede cheia, porta de aço, visor estreito e portinhola da comida. Como a cela:
-- a frente fica em z = 0 e ela se abre para +Z. A cama é de concreto.
function D.solitaria(o: Kit.Obra, largura: number, fundo: number, altura: number, tipo: string, numero: string)
	local m = largura / 2
	local escuro = World.cinzaClaro:Lerp(World.cinza, 0.35)
	local v = { -m + 0.7, -m + 4.3, 0, 7.8 }
	local visor = { 0.9, 2.7, 4.6, 5.2 }
	o:parede("x", 0, -m, m, 0, altura, 0.8, escuro, { v, visor })
	o:portaNoVao("x", 0, v, ACO, World.cinza, false)
	o:vidro(visor[1], visor[2], visor[3], visor[4], -0.1, 0.1).Color = World.vidroEscuro
	o:enfeite("Visor", visor[1] - 0.2, visor[2] + 0.2, visor[3] - 0.2, visor[3], -0.6, -0.4, ACO)
	o:enfeite("Visor", visor[1] - 0.2, visor[2] + 0.2, visor[4], visor[4] + 0.2, -0.6, -0.4, ACO)
	-- portinhola da comida, com a bandeja
	o:enfeite("Portinhola", 0.8, 2.8, 2.6, 3.4, -0.5, -0.4, World.cinza)
	o:enfeite("Portinhola", 0.7, 2.9, 2.4, 2.6, -1.2, -0.4, ACO)
	o:enfeite("Bandeja", 1, 2.6, 2.6, 2.7, -1.1, -0.5, World.laranja)
	em(o, 1.8, 6.7, -0.4):letreiro(numero, 0, 0, 0, 2.2, 1.4, World.vermelho, World.branco)
	-- cama de concreto, vaso de aço e uma luz só
	o:caixa("Cama", m - 3.1, m - 0.3, 0, 1.5, fundo - 7, fundo - 0.4, escuro)
	o:caixa("Colchao", m - 3, m - 0.4, 1.5, 1.8, fundo - 6.9, fundo - 0.5, World.cinzaClaro)
	o:enfeite("Travesseiro", m - 2.7, m - 0.7, 1.8, 2.1, fundo - 1.7, fundo - 0.7, World.quartzo)
	o:caixa("Vaso", -m + 0.4, -m + 2, 0, 1.5, fundo - 2.2, fundo - 0.8, METAL)
	o:caixa("Vaso", -m + 0.3, -m + 2.1, 0, 3.2, fundo - 0.8, fundo - 0.3, METAL)
	o:luminaria(0, altura, fundo / 2, 1.2, 1.2, 11, 0.22, false)
	o:ponto(tipo, -m + 2, 3, fundo - 3.8, 0)
end

---------------------------------------------------------------------------------------------
-- Atendimento e salas

-- Estrela de cinco pontas no plano da parede: vai de z = -espessura até 0.
function D.estrela(o: Kit.Obra, raio: number, espessura: number, cor: Color3)
	local b = raio * math.tan(math.rad(18))
	for i = 0, 4 do
		local ponta = o.cf * CFrame.Angles(0, 0, i * math.rad(72))
		for _, s in { -1, 1 } do
			local cf = CFrame.fromMatrix(
				Vector3.new(s * b / 2, raio / 2, -espessura / 2),
				Vector3.new(0, 0, s),
				Vector3.yAxis,
				Vector3.new(-s, 0, 0)
			)
			local tam = Vector3.new(espessura, raio, b)
			Pecas.cunha(o.pai, "Estrela", tam, ponta * cf, cor, Mat.built, false)
		end
	end
end

-- Escudo da Polícia na parede (+Z), com a estrela dourada.
function D.escudo(o: Kit.Obra, y: number, tamanho: number)
	local t = tamanho / 2
	for i, c in { { 1, World.latao, 0.14 }, { 0.86, AZUL, 0.24 } } :: { any } do
		local k = c[1] * t
		o:enfeite("Escudo", -k * 0.85, k * 0.85, y - k * 0.3, y + k, -c[3], 0, c[2])
		local ponta = o:em(CFrame.new(0, y - k * 0.3, 0) * CFrame.Angles(0, 0, math.pi / 4))
		local q = k * 0.85 * math.sqrt(2) / 2
		ponta:enfeite("Escudo", -q, q, -q, q, -c[3] + 0.02 * i, 0, c[2])
	end
	D.estrela(o:em(CFrame.new(0, y + t * 0.2, 0)), t * 0.55, 0.34, World.latao)
end

-- Mural de cortiça com folhas; `rostos`: cartazes de procurado, com o contorno do rosto.
function D.mural(o: Kit.Obra, y: number, largura: number, altura: number, titulo: string, rostos: boolean)
	local w, h = largura / 2, altura / 2
	o:enfeite("Mural", -w, w, y - h, y + h, -0.15, 0, World.abeto)
	o:enfeite("Mural", -w + 0.25, w - 0.25, y - h + 0.25, y + h - 0.25, -0.2, 0, World.arenito)
	o:letreiro(
		titulo,
		0,
		y + h + 0.8,
		0,
		math.min(largura, 9),
		1.4,
		if rostos then World.vermelho else AZUL,
		World.branco
	)
	local n = math.floor((largura - 0.6) / 2)
	for i = 1, n do
		for k = 0, 1 do
			local x = -w + 0.3 + (i - 0.5) * (largura - 0.6) / n
			local b = y - h + 0.5 + k * (altura - 0.6) / 2
			local a = (altura - 0.6) / 2 - 0.5
			local torto = o:em(CFrame.new(x, b + a / 2, -0.2) * CFrame.Angles(0, 0, math.rad((i * 7 + k * 5) % 9 - 4)))
			torto:enfeite("Folha", -0.75, 0.75, -a / 2, a / 2, -0.06, 0, World.quartzo)
			if rostos then
				torto:enfeite("Rosto", -0.35, 0.35, -a * 0.05, a * 0.32, -0.1, 0, World.cinza)
				torto:enfeite("Rosto", -0.55, 0.55, -a * 0.25, -a * 0.05, -0.1, 0, World.cinza)
			else
				local cor = ({ World.azulClaro, World.lima, World.amarelo, World.laranja })[(i + k * 2) % 4 + 1]
				torto:enfeite("Foto", -0.5, 0.5, 0, a * 0.35, -0.1, 0, cor)
				torto:enfeite("Texto", -0.5, 0.5, -a * 0.25, -a * 0.18, -0.1, 0, World.cinza)
			end
			torto:enfeite("Alfinete", -0.1, 0.1, a / 2 - 0.3, a / 2 - 0.1, -0.2, 0, World.vermelho)
		end
	end
end

-- Fio vermelho do quadro de investigação, por cima do mural.
function D.fios(o: Kit.Obra, y: number, pontos: { { number } })
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		o:barra("Fio", Vector3.new(a[1], y + a[2], -0.4), Vector3.new(b[1], y + b[2], -0.4), 0.08, 0.08, World.vermelho)
	end
end

-- Régua de altura na parede, para a foto do fichamento.
function D.regua(o: Kit.Obra)
	o:enfeite("Regua", -3, 3, 0.4, 6.5, -0.1, 0, World.branco)
	for i = 0, 5 do
		o:enfeite("Linha", -3, 3, 1 + i, 1.1 + i, -0.14, 0, World.cinza)
	end
	for i, texto in { "1,40", "1,70", "2,00" } do
		o:letreiro(texto, -2.3, 2.55 + i, 0.28, 1.2, 0.7, World.branco, World.preto)
	end
end

function D.camera(o: Kit.Obra)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		o:barra("Tripe", Vector3.new(math.sin(a) * 1.1, 0, math.cos(a) * 1.1), Vector3.new(0, 4, 0), 0.15, 0.15, ACO)
	end
	o:enfeite("Camera", -0.7, 0.7, 4, 5.1, -0.5, 0.5, World.preto)
	o:disco("Lente", 0, 4.5, -0.6, 0.8, 0.5, World.cinza)
	o:enfeite("Flash", -0.4, 0.4, 5.1, 5.5, -0.45, -0.1, World.branco, LUZ)
end

-- Mesa simples de aço, com `n` cadeiras em cada lado.
function D.mesaDeAco(o: Kit.Obra, comprimento: number, largura: number)
	local m, l = comprimento / 2, largura / 2
	o:caixa("Mesa", -m, m, 2.8, 3.1, -l, l, METAL)
	for _, x in { -m + 0.4, m - 0.4 } do
		for _, z in { -l + 0.4, l - 0.4 } do
			o:enfeite("Pe", x - 0.15, x + 0.15, 0, 2.8, z - 0.15, z + 0.15, ACO)
		end
	end
end

-- Mesa de refeitório com os bancos presos.
function D.refeitorio(o: Kit.Obra, comprimento: number)
	D.mesaDeAco(o, comprimento, 3)
	local m = comprimento / 2
	for _, s in { -1, 1 } do
		o:caixa("Banco", -m, m, 1.5, 1.8, s * 2.7 - 0.6, s * 2.7 + 0.6, METAL)
		for _, x in { -m + 1, m - 1 } do
			o:enfeite("Pe", x - 0.15, x + 0.15, 0, 1.5, s * 2.7 - 0.15, s * 2.7 + 0.15, ACO)
		end
		for i = 1, math.floor(comprimento / 4) do
			local x = -m + (i - 0.5) * 4
			o:enfeite("Bandeja", x - 0.8, x + 0.8, 3.1, 3.2, s * 0.8 - 0.5, s * 0.8 + 0.5, World.laranja)
		end
	end
end

function D.bancoLongo(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	o:caixa("Banco", -m, m, 1.5, 1.85, -0.8, 0.8, World.betula)
	for _, x in { -m + 0.8, m - 0.8 } do
		o:enfeite("Pe", x - 0.2, x + 0.2, 0, 1.5, -0.6, 0.6, ACO)
	end
end

-- Mesa de operador com três telas; quem trabalha fica em +Z.
function D.console(o: Kit.Obra)
	o:caixa("Console", -2.4, 2.4, 2.7, 3, -1.2, 1.3, World.cinza)
	o:caixa("Console", -2.4, 2.4, 0, 2.7, -1.2, -0.9, AZUL)
	for i = -1, 1 do
		local t = o:em(CFrame.new(i * 1.5, 0, -0.5 + math.abs(i) * 0.25) * CFrame.Angles(0, i * 0.35, 0))
		t:enfeite("Tela", -0.75, 0.75, 3.3, 4.5, -0.1, 0.1, World.preto)
		t:enfeite("Tela", -0.65, 0.65, 3.4, 4.4, 0.1, 0.14, World.azulClaro, LUZ)
	end
	o:enfeite("Teclado", -0.8, 0.8, 3, 3.1, 0.3, 0.8, World.preto)
end

-- Painel de telas grandes na parede (+Z): mapa da cidade e câmeras.
function D.telao(o: Kit.Obra, y: number)
	o:enfeite("Telao", -8, 8, y - 2.8, y + 2.8, -0.3, 0, World.preto)
	o:enfeite("Mapa", -3.7, 3.7, y - 2.5, y + 2.5, -0.36, -0.3, World.azulClaro:Lerp(World.azul, 0.5), LUZ)
	o:enfeite("Mapa", -2.8, 2.6, y - 1.8, y + 1.7, -0.4, -0.36, World.lima:Lerp(World.verde, 0.4), LUZ)
	for _, r in { { -2.8, 2.6, -0.2, 0.1 }, { -0.8, -0.5, -1.8, 1.7 }, { 1.2, 1.5, -1.8, 1.7 } } do
		o:enfeite("Mapa", r[1], r[2], y + r[3], y + r[4], -0.44, -0.4, World.quartzo, LUZ)
	end
	for _, r in { { -1.8, 0.9 }, { 0.4, -1 }, { 2, 1 } } do
		o:enfeite(
			"Alerta",
			r[1] - 0.18,
			r[1] + 0.18,
			y + r[2] - 0.18,
			y + r[2] + 0.18,
			-0.5,
			-0.44,
			World.vermelho,
			LUZ
		)
	end
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local a, b = P.lados(s, 4, 7.7)
			local y0 = y - 2.5 + k * 2.6
			o:enfeite("Camera", a, b, y0, y0 + 2.4, -0.36, -0.3, World.cinza:Lerp(World.azulClaro, 0.25), LUZ)
			o:enfeite("Camera", a, b, y0, y0 + 0.9, -0.4, -0.36, World.cinza, LUZ)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Armas, coletes e treino

-- Suporte de parede (+Z) com fuzis em pé e pistolas embaixo.
function D.armeiro(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:caixa("Armeiro", -m, m, 0, 8, -0.3, 0, World.cinza)
	o:caixa("Armeiro", -m, m, 0, 0.4, -1.4, -0.3, World.preto)
	o:enfeite("Suporte", -m, m, 5.4, 5.7, -0.9, -0.3, ACO)
	o:enfeite("Prateleira", -m, m, 2, 2.2, -1.3, -0.3, ACO)
	o:enfeite("LuzDoArmeiro", -m, m, 7.7, 7.9, -0.8, -0.3, World.branco, LUZ)
	local n = math.floor(largura / 1.3)
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		o:enfeite("Fuzil", x - 0.1, x + 0.1, 5.2, 7.2, -0.75, -0.55, World.preto)
		o:enfeite("Fuzil", x - 0.14, x + 0.14, 3.6, 5.3, -0.85, -0.45, World.preto)
		o:enfeite("Fuzil", x - 0.14, x + 0.14, 2.3, 3.7, -0.8, -0.4, World.cinza)
		o:enfeite("Fuzil", x - 0.1, x + 0.1, 4, 4.4, -1.3, -0.85, World.preto)
		if i % 2 == 1 then
			o:enfeite("Pistola", x - 0.12, x + 0.12, 1.2, 1.5, -1.3, -0.4, World.preto)
			o:enfeite("Pistola", x - 0.12, x + 0.12, 0.6, 1.2, -0.75, -0.4, World.cinza)
		end
	end
end

-- Coletes pendurados numa arara.
function D.coletes(o: Kit.Obra, n: number)
	local m = n * 1.1
	o:enfeite("Arara", -m, m, 6.2, 6.4, -0.1, 0.1, ACO)
	for _, x in { -m, m } do
		o:caixa("Arara", x - 0.12, x + 0.12, 0, 6.4, -0.12, 0.12, ACO)
		o:enfeite("Arara", x - 0.12, x + 0.12, 0, 0.2, -1, 1, ACO)
	end
	for i = 1, n do
		local x = -m + (i - 0.5) * 2.2
		o:enfeite("Colete", x - 0.75, x + 0.75, 3.4, 5.6, -0.4, 0.4, AZUL)
		o:enfeite("Colete", x - 0.7, x - 0.35, 5.6, 6.2, -0.3, 0.3, AZUL)
		o:enfeite("Colete", x + 0.35, x + 0.7, 5.6, 6.2, -0.3, 0.3, AZUL)
		o:letreiro("POLÍCIA", x, 4.9, -0.02, 1.4, 0.5, AZUL, World.branco)
	end
end

-- Alvo de papel com a silhueta, pendurado.
function D.alvo(o: Kit.Obra)
	o:enfeite("Trilho", -0.1, 0.1, 7.2, 10, -0.1, 0.1, ACO)
	o:enfeite("Alvo", -1.4, 1.4, 2.4, 7.2, -0.1, 0, World.quartzo)
	o:enfeite("Silhueta", -0.9, 0.9, 2.8, 5.3, -0.14, -0.1, World.preto)
	o:enfeite("Silhueta", -0.45, 0.45, 5.4, 6.5, -0.14, -0.1, World.preto)
	for i, d in { 1.4, 0.9, 0.4 } do
		o:disco("Centro", 0, 4.3, -0.12 - i * 0.03, d, 0.06, if i % 2 == 1 then World.branco else World.vermelho)
	end
end

-- Tabela de basquete na parede (+Z).
function D.cesta(o: Kit.Obra)
	o:enfeite("Tabela", -2.6, 2.6, 7.4, 10.8, -0.9, -0.6, World.branco)
	o:enfeite("Tabela", -0.9, 0.9, 8.1, 9.6, -0.95, -0.9, World.vermelho)
	o:enfeite("Tabela", -0.7, 0.7, 8.3, 9.4, -0.98, -0.95, World.branco)
	o:enfeite("Suporte", -0.3, 0.3, 8.4, 9, -0.6, 0, ACO)
	for i = 0, 7 do
		local a = o:em(CFrame.new(0, 8.1, -2) * CFrame.Angles(0, i * math.pi / 4, 0))
		a:enfeite("Aro", -0.46, 0.46, -0.08, 0.08, -1.08, -0.94, World.laranja)
		a:enfeite("Rede", -0.05, 0.05, -1.1, 0, -0.9, -0.82, World.branco)
	end
end

---------------------------------------------------------------------------------------------
-- Lado de fora

-- Viatura parada (enfeite, sem motor): 15,6 de comprimento, frente em -Z.
function D.viatura(o: Kit.Obra)
	local branco, preto = World.branco, World.preto
	o:caixa("Chassi", -3.2, 3.2, 0.8, 1.5, -7.6, 7.6, preto)
	o:caixa("Capo", -3.4, 3.4, 1.5, 3.7, -7.8, -3, preto)
	o:caixa("Portas", -3.4, 3.4, 1.5, 3.9, -3, 4.4, branco)
	o:caixa("PortaMalas", -3.4, 3.4, 1.5, 3.8, 4.4, 7.8, preto)
	-- cabine: para-brisa e vidro de trás inclinados
	local tam = Vector3.new(6, 2, 2.2)
	Pecas.cunha(o.pai, "ParaBrisa", tam, o.cf * CFrame.new(0, 4.9, -2.1), World.vidroEscuro, Mat.glass, true)
	local tras = o.cf * CFrame.new(0, 4.9, 4.2) * CFrame.Angles(0, math.pi, 0)
	Pecas.cunha(o.pai, "VidroDeTras", tam, tras, World.vidroEscuro, Mat.glass, true)
	o:caixa("Cabine", -3, 3, 3.9, 5.9, -1, 3.1, World.vidroEscuro)
	o:caixa("Teto", -3.05, 3.05, 5.9, 6.2, -1.2, 3.3, branco)
	for _, z in { -1, 0.95, 2.9 } do
		o:enfeite("Coluna", -3.04, 3.04, 3.9, 5.9, z, z + 0.25, branco)
	end
	-- giroflex
	o:enfeite("Giroflex", -2.6, 2.6, 6.2, 6.4, 0.3, 1.5, World.cinza)
	o:enfeite("Giroflex", -2.5, -0.5, 6.4, 6.9, 0.4, 1.4, World.vermelho)
	o:enfeite("Giroflex", 0.5, 2.5, 6.4, 6.9, 0.4, 1.4, World.azul)
	o:enfeite("Giroflex", -0.5, 0.5, 6.4, 6.8, 0.4, 1.4, World.quartzo)
	-- frente e traseira
	o:enfeite("Grade", -1.7, 1.7, 2.2, 3.1, -7.9, -7.8, World.cinza)
	o:enfeite("QuebraMato", -2.2, 2.2, 1.6, 1.9, -8.3, -7.9, World.cinza)
	o:enfeite("QuebraMato", -2.2, 2.2, 3, 3.2, -8.3, -8.1, World.cinza)
	o:enfeite("ParaChoque", -3.5, 3.5, 0.9, 1.6, -8, -7.5, World.cinza)
	o:enfeite("ParaChoque", -3.5, 3.5, 0.9, 1.6, 7.5, 8, World.cinza)
	for _, s in { -1, 1 } do
		o:enfeite("Pilar", s * 2.1 - 0.15, s * 2.1 + 0.15, 1.6, 3.2, -8.3, -8.05, World.cinza)
		o:enfeite("Farol", s * 2.6 - 0.6, s * 2.6 + 0.6, 2.4, 3.1, -7.92, -7.8, World.quartzo)
		o:enfeite("Lanterna", s * 2.6 - 0.7, s * 2.6 + 0.7, 2.5, 3.2, 7.8, 7.92, World.vermelho)
		o:enfeite("Retrovisor", s * 3.5 - 0.35, s * 3.5 + 0.35, 4, 4.6, -2.1, -1.8, preto)
		local lado = o:em(CFrame.new(s * 3.4, 0, 0.7) * CFrame.Angles(0, -s * math.pi / 2, 0))
		lado:enfeite("Faixa", -7, 7, 1.7, 2.1, -0.05, 0, World.azul)
		lado:letreiro("POLÍCIA", 0, 2.95, 0.33, 5, 1.2, branco, AZUL)
		for _, x in { -0.1, 3.5, -3.6 } do
			lado:enfeite("Fresta", x - 0.03, x + 0.03, 1.6, 3.9, -0.03, 0, World.cinza)
		end
		for _, z in { -5, 5 } do
			local roda = o.cf * CFrame.new(s * 3, 1.25, z)
			Pecas.cilindro(o.pai, "Pneu", 2.5, 1, roda, preto, Mat.built, false)
			Pecas.cilindro(o.pai, "Calota", 1.4, 1.1, roda, METAL, Mat.built, false)
		end
	end
	em(o, 0, 0, 7.8, 180):letreiro("190", 0, 2.9, 0.33, 2, 0.9, preto, branco)
end

-- Moto da Polícia, parada no descanso: frente em -Z.
function D.moto(o: Kit.Obra)
	for _, z in { -2.4, 2.4 } do
		Pecas.cilindro(o.pai, "Pneu", 2.4, 0.6, o.cf * CFrame.new(0, 1.2, z), World.preto, Mat.built, false)
		Pecas.cilindro(o.pai, "Calota", 1.3, 0.66, o.cf * CFrame.new(0, 1.2, z), METAL, Mat.built, false)
	end
	o:caixa("Motor", -0.6, 0.6, 1, 2.5, -1.2, 1.3, World.cinza)
	o:caixa("Tanque", -0.7, 0.7, 2.5, 3.4, -1.5, 0.4, World.branco)
	o:caixa("Banco", -0.65, 0.65, 2.5, 3, 0.4, 2.8, World.preto)
	o:enfeite("Baus", -1.5, 1.5, 1.9, 3, 1.7, 3.1, World.branco)
	o:barra("Garfo", Vector3.new(0, 1.2, -2.5), Vector3.new(0, 4, -1.5), 0.6, 0.25, METAL)
	o:enfeite("Guidao", -1.4, 1.4, 4, 4.2, -1.6, -1.4, World.preto)
	o:enfeite("Farol", -0.5, 0.5, 3, 3.9, -2.3, -1.8, World.quartzo)
	o:enfeite("Giroflex", -0.9, -0.5, 3.3, 3.7, -1.9, -1.6, World.vermelho)
	o:enfeite("Giroflex", 0.5, 0.9, 3.3, 3.7, -1.9, -1.6, World.azul)
end

-- Mastro com bandeira (duas cores).
function D.mastro(o: Kit.Obra, altura: number, cor: Color3, meio: Color3)
	o:coluna("Mastro", 0, 0, 0, 0.8, 1.8, World.quartzo)
	o:coluna("Mastro", 0, 0, 0.8, altura, 0.35, METAL)
	for i = 0, 3 do
		local z = if i % 2 == 0 then 0.08 else -0.08
		o:enfeite("Bandeira", 0.2 + i * 1.5, 1.7 + i * 1.5, altura - 4, altura - 0.2, z - 0.07, z + 0.07, cor)
	end
	o:enfeite("Bandeira", 1.8, 4.6, altura - 3, altura - 1.2, -0.2, 0.2, meio)
end

-- Guarita com janela dos dois lados.
function D.guarita(o: Kit.Obra)
	o:caixa("Guarita", -2.4, 2.4, 0, 3.4, -2.6, 2.6, World.quartzo)
	o:enfeite("Faixa", -2.5, 2.5, 2.4, 3.1, -2.7, 2.7, AZUL)
	o:caixa("Vidro", -2.3, 2.3, 3.4, 7.4, -2.5, 2.5, World.vidroEscuro, Mat.glass)
	for _, x in { -2.3, 2.3 } do
		for _, z in { -2.5, 2.5 } do
			o:enfeite("Pilar", x - 0.2, x + 0.2, 3.4, 7.4, z - 0.2, z + 0.2, World.quartzo)
		end
	end
	o:caixa("Telhado", -3.2, 3.2, 7.4, 8, -3.4, 3.4, AZUL)
end

-- Cancela levantada; o braço sai da base para +x e o módulo de portas o abaixa.
function D.cancela(o: Kit.Obra, comprimento: number)
	o:caixa("Cancela", -0.7, 0.7, 0, 3.6, -0.7, 0.7, World.amarelo)
	local modelo = Instance.new("Model")
	modelo.Name = "Cancela"
	local fechada = o.cf * CFrame.new(0, 3.2, 0)
	local b = Kit.nova(modelo, fechada * CFrame.Angles(0, 0, math.rad(78)))
	local n = math.floor(comprimento / 2)
	for i = 0, n - 1 do
		local x = i * comprimento / n
		local cor = if i % 2 == 0 then World.branco else World.vermelho
		b:caixa("Braco", x, x + comprimento / n, -0.25, 0.25, -0.15, 0.15, cor)
	end
	o:marcarPorta(modelo, fechada, 1, 78, "cancela", "z")
	modelo.Parent = o.pai
end

-- Lavatório e vasos: banheiro pequeno, encostado em +Z, com `n` cabines.
function D.cabines(o: Kit.Obra, n: number)
	for i = 0, n do
		local x = -n * 1.7 + i * 3.4
		o:caixa("Divisoria", x - 0.1, x + 0.1, 0.6, 6.4, -1.6, 2, D.AZUL_CLARO)
	end
	for i = 1, n do
		local x = -n * 1.7 + (i - 0.5) * 3.4
		o:caixa("Vaso", x - 0.9, x + 0.9, 0, 1.5, -0.3, 1.3, World.branco)
		o:caixa("Vaso", x - 1, x + 1, 1.5, 3, 1.3, 1.9, World.branco)
	end
end

D.balcao = H.balcao

return D
