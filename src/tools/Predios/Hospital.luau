--!strict
-- Hospital (VOX-29): prédio branco e verde de 3 andares, com heliponto no teto.
--
--   Térreo   recepção no meio; emergência (macas, reanimação, raio-X e tomografia) a oeste,
--            ao lado do pátio das ambulâncias; farmácia e lanchonete a leste.
--   2º andar quartos de internação na frente; centro cirúrgico e UTI atrás.
--   3º andar consultórios e diretoria na frente; laboratório, sala dos médicos e
--            fisioterapia atrás.
--   Teto     heliponto, com escada e dois elevadores.
--
-- Lote de 194 x 135, com o meio em (0, 0). z negativo = Avenida Central; x negativo = Rua
-- Leste. O lado de fora (embarque, ambulâncias, jardim e estacionamento) fica em
-- HospitalPatio, os aparelhos em HospitalMoveis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.HospitalPatio)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks

local Hospital = {}

Hospital.LARGURA = 194
Hospital.FUNDO = 135

local VERDE = H.VERDE
local BRANCO = World.quartzo
local PAREDE = World.quartzo
local CLARO = VERDE:Lerp(World.branco, 0.72) -- parede dos quartos
local MADEIRA = World.betula
local em, placa = P.em, H.placa

local PISO = 1
local A2 = 15
local A3 = 29
local COB = 43
local LAJE = 1 -- espessura da laje
local TOPO = COB + 2.6 -- platibanda

Hospital.NIVEIS = { terreo = PISO, a2 = A2, a3 = A3, cobertura = COB }

-- Paredes de fora: x = ±55.5, z = -21.5 (frente) e 29.5 (fundos).
local X, ZF, ZT = 55.5, -21.5, 29.5
local NORTE, SUL = 5, 14.8 -- paredes do corredor do 2º e do 3º andar
local ESCADA = { 10, 26, 14.5, 29 } -- furo da escada nas lajes
local ELEVADORES = { -4.8, 4.8 } -- x de cada um; a porta fica em z = 14.5
local HELI = { x = -33, z = 3, m = 17 } -- heliponto: meio e meia largura

-- Letreiro grande: com menos pontos por stud, a letra passa do limite de 100 px do texto.
local function grande(p: Part)
	for _, g in p:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.PixelsPerStud = 14
		end
	end
end

local function porta(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, MADEIRA, VERDE, false, inverte)
end

local function vao(a: number, b: number, y: number): Kit.Vao
	return { a, b, y, y + 8.4 }
end

-- Rodapé e faixa de proteção na parede (a batida das macas), do lado `lado`.
local function faixa(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	lado: number,
	a0: number,
	a1: number,
	y: number,
	vaos: { Kit.Vao }?
)
	for _, r in Kit.recortar(a0, a1, y + 2.8, y + 3.4, vaos or {}) do
		local f = o:naParede(eixo, pos, (r[1] + r[2]) / 2)
		local m = (r[2] - r[1]) / 2
		local z0, z1 = P.lados(lado, 0, 0.15)
		f:enfeite("Protecao", -m, m, r[3], r[4], z0, z1, VERDE)
	end
end

---------------------------------------------------------------------------------------------
-- Casca

local function faixaDeVidro(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	P.azulado(f, -m, m, v[3], v[4], -0.12, 0.12)
	local n = math.max(1, math.floor(m * 2 / 4.5))
	for i = 0, n do
		local x = -m + i * m * 2 / n
		f:enfeite("Montante", x - 0.14, x + 0.14, v[3], v[4], -0.4, 0.4, BRANCO)
	end
end

local function paredeDeFora(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	janelas: { Kit.Vao },
	passagens: { Kit.Vao }?
)
	local vaos = table.clone(janelas)
	for _, p in passagens or {} do
		table.insert(vaos, p)
	end
	o:parede(eixo, pos, a0, a1, y0, y1, 1, BRANCO, vaos)
	for _, j in janelas do
		faixaDeVidro(o, eixo, pos, j)
	end
end

local function casca(o: Kit.Obra)
	o:caixa("Base", -X - 0.5, X + 0.5, -2, PISO, ZF - 0.5, ZT + 0.5, World.cinzaClaro)
	local furo: { Kit.Vao } = { { ESCADA[1], ESCADA[2], ESCADA[3], ESCADA[4] } }
	for _, y in { A2, A3, COB } do
		o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, y - LAJE, y, World.branco, furo)
	end

	-- térreo: a frente do meio e da farmácia é de vidro
	local h = A2 - LAJE
	local entrada = { -5, 5, PISO, PISO + 9 }
	local altas = { { -53, -37, PISO + 6.5, PISO + 11 }, { -22, 22, PISO, h }, { 24, 53, PISO + 1.5, PISO + 11 } }
	o:parede("x", ZF, -X - 0.5, X + 0.5, PISO, A2, 1, BRANCO, altas)
	faixaDeVidro(o, "x", ZF, altas[1])
	faixaDeVidro(o, "x", ZF, altas[3])
	for _, r in Kit.recortar(-22, 22, PISO, h, { entrada }) do
		P.azulado(o, r[1], r[2], r[3], r[4], ZF - 0.12, ZF + 0.12)
	end
	for _, x in { -22, -16.3, -10.6, -5, 5, 10.6, 16.3, 22 } do
		o:enfeite("Montante", x - 0.2, x + 0.2, PISO, h, ZF - 0.45, ZF + 0.45, BRANCO)
	end
	o:enfeite("Montante", -22, 22, entrada[4], entrada[4] + 0.5, ZF - 0.4, ZF + 0.4, BRANCO)
	o:portaNoVao("x", ZF, entrada, World.cinza, VERDE, true)
	local jardim = { 17, 23, PISO, PISO + 8.6 }
	local socorro = { -4.5, 4.5, PISO, PISO + 9 }
	paredeDeFora(o, "z", -X, ZF + 0.5, ZT - 0.5, PISO, A2, {
		{ -19, -8, PISO + 6.5, PISO + 11 },
	}, { socorro })
	paredeDeFora(o, "z", X, ZF + 0.5, ZT - 0.5, PISO, A2, {
		{ -19, -1, PISO + 9.6, PISO + 12 },
		{ 5, 15, PISO + 1.5, PISO + 11 },
	}, { jardim })
	local fundos = { -4, 4, PISO, PISO + 8.6 }
	paredeDeFora(o, "x", ZT, -X - 0.5, X + 0.5, PISO, A2, {
		{ 29, 53, PISO + 4, PISO + 11 },
		{ -33, -25, PISO + 6.5, PISO + 11 },
	}, { fundos })
	o:portaNoVao("z", -X, socorro, World.cinza, VERDE, true)
	o:portaNoVao("z", X, jardim, World.cinza, VERDE, true, true)
	o:portaNoVao("x", ZT, fundos, World.cinza, VERDE, true, true)

	-- andares de cima: faixas de vidro, uma por sala
	for _, y in { A2, A3 } do
		local y0, y1 = y + 2.6, y + 10.6
		paredeDeFora(o, "x", ZF, -X - 0.5, X + 0.5, y, y + 14, {
			{ -54, -34, y0, y1 },
			{ -21, -12, y0, y1 },
			{ -10, 10, y0, y1 },
			{ 12, 32, y0, y1 },
			{ 34, 54, y0, y1 },
		})
		paredeDeFora(o, "x", ZT, -X - 0.5, X + 0.5, y, y + 14, {
			{ -53, -34, y0 + 1.5, y1 },
			{ -30, -12, y0 + 1.5, y1 },
			{ 12, 24, y0 + 1.5, y1 },
			{ 29, 53, y0 + 1.5, y1 },
		})
		for _, s in { -1, 1 } do
			paredeDeFora(o, "z", s * X, ZF + 0.5, ZT - 0.5, y, y + 14, {
				{ -19, 2, y0, y1 },
				{ 7, 13, y0, y1 },
				{ 17, 27, y0, y1 },
			})
		end
		-- marquises finas entre os andares e lâminas na frente das janelas
		o:enfeite("Marquise", -X - 1.8, X + 1.8, y - 1.1, y + 0.3, ZF - 2.2, ZF - 0.5, World.branco)
		o:enfeite("Marquise", -X - 1.8, X + 1.8, y - 1.1, y + 0.3, ZT + 0.5, ZT + 1.6, World.branco)
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, X + 0.5, X + 1.8)
			o:enfeite("Marquise", a, b, y - 1.1, y + 0.3, ZF - 0.5, ZT + 0.5, World.branco)
			for i = 0, 10 do
				local x = s * (13 + i * 4.1)
				if x > 0 or x < -34 then
					o:enfeite("Lamina", x - 0.2, x + 0.2, y + 0.3, y + 12.9, ZF - 2, ZF - 0.9, MADEIRA)
				end
			end
		end
	end

	-- platibanda
	o:parede("x", ZF, -X - 0.5, X + 0.5, COB, TOPO, 1, BRANCO)
	o:parede("x", ZT, -X - 0.5, X + 0.5, COB, TOPO, 1, BRANCO)
	for _, s in { -1, 1 } do
		o:parede("z", s * X, ZF + 0.5, ZT - 0.5, COB, TOPO, 1, BRANCO)
		o:enfeite("Friso", s * X - 0.8, s * X + 0.8, TOPO, TOPO + 0.4, ZF + 0.8, ZT - 0.8, VERDE)
	end
	for _, z in { ZF, ZT } do
		o:enfeite("Friso", -X - 0.8, X + 0.8, TOPO, TOPO + 0.4, z - 0.8, z + 0.8, VERDE)
	end
	o:enfeite("Marquise", -X - 1.8, X + 1.8, COB - 1.1, COB + 0.3, ZF - 2.2, ZF - 0.5, World.branco)

	-- torre da cruz: o que se vê de longe
	local t = o:grupo("TorreDaCruz")
	t:caixa("Torre", -33, -22.4, -1, COB + 14, ZF - 5, ZF - 0.5, BRANCO)
	t:caixa("Torre", -33, -22.4, COB, COB + 14, ZF - 0.5, ZF + 1.5, BRANCO)
	t:enfeite("Friso", -33.3, -22.1, COB + 14, COB + 14.5, ZF - 5.3, ZF + 1.8, VERDE)
	for _, x in { -33, -22.4 } do
		t:enfeite("Friso", x - 0.25, x + 0.25, 0, COB + 14, ZF - 5.25, ZF - 4.8, VERDE)
	end
	H.cruz(t, -27.7, COB + 7, ZF - 5, 8, VERDE, LUZ)
	H.cruz(em(t, -27.7, 0, ZF + 1.5, 180), 0, COB + 8, 0, 7, VERDE, LUZ)
	for i, letra in { "H", "O", "S", "P", "I", "T", "A", "L" } do
		grande(t:letreiro(letra, -27.7, COB - 1.4 - i * 4, ZF - 5, 5, 3.8, BRANCO, VERDE))
	end
	-- nome em cima da entrada e nos fundos
	grande(o:letreiro("HOSPITAL", 33, TOPO + 3.4, ZF, 34, 5.8, VERDE, World.branco))
	for _, x in { 20, 46 } do
		o:enfeite("Suporte", x - 0.2, x + 0.2, TOPO, TOPO + 6, ZF, ZF + 0.5, World.cinza)
	end
	local costas = em(o, 0, 0, ZT + 0.5, 180)
	costas:enfeite("Painel", -9, 9, A2 + 0.3, COB + 2, -0.5, 0, VERDE)
	H.cruz(costas, 0, A3 + 1, -0.5, 11, World.branco)
end

---------------------------------------------------------------------------------------------
-- Escada e elevadores

local function escada(o: Kit.Obra, y0: number, y1: number, cheia: boolean)
	local ym = (y0 + y1) / 2
	local base = if cheia then y0 else nil
	o:lance(10, 17.5, 14.5, 24.5, y0, ym, base, BRANCO)
	o:lance(18.5, 26, 24.5, 14.5, ym, y1, base, BRANCO)
	o:caixa("Patamar", 10, 26, if cheia then y0 else ym - 0.8, ym, 24.5, 29, BRANCO)
	o:caixa("Divisa", 17.5, 18.5, y0, y1 + 3.4, 15.4, 24.5, PAREDE)
	o:enfeite("Corrimao", 17.3, 18.7, y1 + 3.4, y1 + 3.7, 15.3, 24.6, VERDE)
	o:luminaria(18, y1 - 1 + (y1 - y0) / 2 - 1.2, 28.2, 6, 1, 18, 0.35, true)
end

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	for i, y in { PISO, A2, A3 } do
		escada(g:grupo("Escada"), y, y + 14, i == 1)
		-- paredes em volta da escada e entre os elevadores
		local teto = y + 14 - LAJE
		g:parede("z", 9.7, ESCADA[3], ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", 26.3, ESCADA[3], ZT - 0.5, y, teto, 0.6, PAREDE)
		g:caixa("Parede", -1, 1, y, teto, 14.5, 15.1, PAREDE)
		g:caixa("Parede", 8.6, 9.4, y, teto, 14.5, 15.1, PAREDE)
		g:caixa("Verga", 9.4, 26.6, y + 9.4, teto, 14.5, 15.1, PAREDE)
		placa(g, "Escada", 18, y + 10.6, 14.4, 0, 6)
	end
	local andares = {
		{ nome = "Térreo", sigla = "T", y = PISO, teto = A2 - LAJE },
		{ nome = "Internação", sigla = "2", y = A2, teto = A3 - LAJE },
		{ nome = "Consultórios", sigla = "3", y = A3, teto = COB - LAJE },
		{ nome = "Heliponto", sigla = "H", y = COB, teto = COB + 11 },
	}
	for i, x in ELEVADORES do
		Elevador.construir(em(g, x, 0, 18), `Hospital {i}`, andares, PAREDE)
	end
end

---------------------------------------------------------------------------------------------
-- Térreo

local function recepcao(o: Kit.Obra)
	local y = PISO
	P.piso(o, -21.7, 21.7, -21, 14.5, y, World.branco, MARMORE)
	o:enfeite("Tapete", -4.6, 4.6, y, y + 0.1, -20.6, -16, World.cinza, Enum.Material.Fabric)
	-- linhas no chão: siga a cor até o setor
	o:enfeite("Guia", -21.7, -9.4, y, y + 0.1, 9.6, 10.2, World.vermelho)
	o:enfeite("Guia", 9.4, 21.7, y, y + 0.1, 8.4, 9, World.azulClaro)

	-- balcão, de frente para a porta
	local b = em(o, 0, y, 3)
	H.balcao(b, 15, 3, VERDE)
	b:caixa("Balcao", -7.5, -6.3, 0, 3.2, 0.8, 3.6, World.branco)
	b:caixa("Balcao", 6.3, 7.5, 0, 3.2, 0.8, 3.6, World.branco)
	for _, x in { -4.6, 0, 4.6 } do
		Moveis.cadeira(em(b, x, 0, 2.6), World.cinza)
	end
	b:ponto("recepcao", 0, 3, -3.6, 180)
	-- painel suspenso sobre o balcão
	b:caixa("Painel", -7.5, 7.5, 9.2, 11.4, 0, 0.4, VERDE)
	b:letreiro("RECEPÇÃO", 0, 10.3, 0, 12, 1.8, VERDE, World.branco)
	for _, x in { -7, 7 } do
		b:enfeite("Tirante", x - 0.1, x + 0.1, 11.4, 13, 0.1, 0.3, World.cinza)
	end

	-- espera
	for _, z in { -15.4, -10.4, -5.4 } do
		H.longarina(em(o, -13.6, y, z, 180), 4)
	end
	Moveis.planta(em(o, -20.2, y, -19.4), 7)
	Moveis.planta(em(o, 20.2, y, -19.4), 7)
	Moveis.tv(em(o, -21.7, y, -10.4, -90), 8, 6)
	Moveis.caixaEletronico(em(o, -20.3, y, 0, -90))
	-- totem de senha
	local s = em(o, -7.2, y, -14.6, -90)
	s:caixa("Totem", -0.8, 0.8, 0, 4.4, -0.4, 0.4, World.branco)
	s:enfeite("Tela", -0.6, 0.6, 2.8, 4.1, -0.45, -0.4, VERDE, LUZ)
	s:ponto("senha", 0, 3, -3, 180)

	-- planos de saúde
	local p = em(o, 16.4, y, -10.6, 90)
	H.balcao(p, 9, 2, World.azulClaro)
	Moveis.cadeira(em(p, -2.2, 0, 2.7), World.cinza)
	Moveis.cadeira(em(p, 2.2, 0, 2.7), World.cinza)
	p:ponto("plano_de_saude", 0, 3, -3.6, 180)
	em(o, 21.7, y + 9.4, -10.6, 90):letreiro("PLANOS DE SAÚDE", 0, 0, 0, 12, 1.7, World.azulClaro, World.branco)

	placa(o, "Emergência", -21.7, y + 10.4, 10, -90, 9)
	placa(o, "Lanchonete", 21.7, y + 10.4, 8.6, 90, 9)
	placa(o, "Farmácia", 21.7, y + 10.4, -3.3, 90, 7)
	placa(o, "Banheiros e saída", -12, y + 10.4, 14.4, 0, 9)
	for _, x in { -14, 0, 14 } do
		for _, z in { -15, -4, 8 } do
			o:luminaria(x, y + 13, z, 7, 0.9, 26, 0.24, true)
		end
	end
end

local function banheiro(o: Kit.Obra, nome: string, z0: number, z1: number)
	-- entre x = -21.7 e -15.6; a porta fica em x = -15.3
	local y = PISO
	P.piso(o, -21.7, -15.6, z0, z1, y, World.cinzaClaro, MARMORE)
	local meio = (z0 + z1) / 2
	-- vaso com divisória
	o:caixa("Vaso", -21.2, -19.2, y, y + 1.5, z1 - 2, z1 - 0.6, World.branco)
	o:caixa("Vaso", -21.6, -21, y + 1.5, y + 3, z1 - 2.1, z1 - 0.5, World.branco)
	o:caixa("Divisoria", -21.6, -18.4, y + 0.6, y + 6.4, z1 - 3, z1 - 2.8, H.LENCOL)
	H.pia(em(o, -20.6, y, z0 + 2, 90))
	em(o, -15, y + 9.4, meio, -90):letreiro(nome, 0, 0, 0, 5, 1.2, VERDE, World.branco)
	o:luminaria(-18.4, y + 13, meio, 2.4, 0.8, 14, 0.3, true)
end

local function fundos(o: Kit.Obra)
	local y = PISO
	-- corredor até a saída do estacionamento
	P.piso(o, -15, 9.4, 21.6, 29, y, World.branco, MARMORE)
	P.piso(o, -15, -8.7, 14.5, 21.6, y, World.branco, MARMORE)
	local portas = { vao(16, 19.4, y), vao(23.4, 26.8, y) }
	o:parede("z", -15.3, 14.5, 29, y, A2 - LAJE, 0.6, PAREDE, portas)
	o:caixa("Parede", -21.7, -15.6, y, A2 - LAJE, 14.5, 15.1, PAREDE)
	o:caixa("Parede", -21.7, -15.6, y, A2 - LAJE, 21.8, 22.2, PAREDE)
	porta(o, "z", -15.3, portas[1], true)
	porta(o, "z", -15.3, portas[2], true)
	banheiro(o, "Feminino", 15.1, 21.8)
	banheiro(o, "Masculino", 22.2, 29)
	H.maquina(em(o, -6.6, y, 23, 180), World.vermelho)
	H.maquina(em(o, 1.8, y, 23, 180), World.azul)
	H.longarina(em(o, 7, y, 27.6), 1)
	Moveis.planta(em(o, -12.6, y, 27), 6)
	placa(o, "Estacionamento", 0, y + 9.8, ZT - 0.5, 0, 9)
	o:luminaria(-12, y + 13, 18, 3, 0.8, 18, 0.3, true)
	o:luminaria(0, y + 13, 25.4, 10, 0.8, 22, 0.3, true)
end

local function emergencia(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	local xl = -22 -- parede com a recepção
	P.piso(o, -55, -22.3, -21, 16.7, y, World.branco, MARMORE)
	local entrada = { 6.4, 13.4, y, y + 9 }
	o:parede("z", xl, -21, 29, y, teto, 0.6, PAREDE, { entrada })
	o:portaNoVao("z", xl, entrada, MADEIRA, World.vermelho, true, true)
	faixa(o, "z", -22.3, -1, -21, 17, y, { entrada })
	-- caminho vermelho da ambulância até a recepção
	o:enfeite("Guia", -55, -22.3, y, y + 0.1, 9.6, 10.2, World.vermelho)

	-- quatro boxes com cortina na parede da frente
	for i = 0, 3 do
		local x = -50.6 + i * 7.6
		H.maca(em(o, x + 0.3, y, -16.4, 180))
		H.monitor(em(o, x - 2.6, y, -19.4, 180))
		H.soro(em(o, x + 2.8, y, -18.8))
		em(o, x, 0, -21, 180):letreiro(`{i + 1}`, 0, y + 12.1, 0, 1.6, 1.6, VERDE, World.branco)
		if i > 0 then
			H.cortina(em(o, x - 3.8, y, -16, 90), 9, 8)
		end
		-- cortina da frente recolhida
		H.cortina(em(o, x - 2.9, y, -11.4), 1.8, 8)
	end
	-- posto de enfermagem no meio
	local p = em(o, -38, y, -1.4)
	H.balcao(p, 11, 2, VERDE)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 4.6, 5.5)
		p:caixa("Balcao", a, b, 0, 3.2, 0.8, 4.4, World.branco)
	end
	Moveis.cadeira(em(p, -2.4, 0, 2.6), World.cinza)
	Moveis.cadeira(em(p, 2.4, 0, 2.6), World.cinza)
	p:ponto("triagem", 0, 3, -3.4, 180)
	H.maca(em(o, -29, y, 2.6))
	H.armario(em(o, -37, y, 15.8), 5, 7)

	-- reanimação (sala vermelha) e exames, atrás
	local exame, rean = vao(-47.6, -41.4, y), vao(-31.4, -25.4, y)
	o:parede("x", 17, -55, -22.3, y, teto, 0.6, PAREDE, { exame, rean })
	porta(o, "x", 17, exame)
	porta(o, "x", 17, rean)
	faixa(o, "x", 16.7, -1, -55, -22.3, y, { exame, rean })
	o:parede("z", -34.6, 17.3, 29, y, teto, 0.6, PAREDE)
	placa(o, "Raio-X e tomografia", -44.5, y + 10.2, 16.6, 0, 11)
	em(o, -28.4, y + 10.2, 16.6):letreiro("Reanimação", 0, 0, 0, 7.4, 1.5, World.vermelho, World.branco)
	P.piso(o, -34.3, -22.3, 17.3, 29, y, World.branco, MARMORE)
	o:enfeite("Piso", -34, -22.6, y + 0.06, y + 0.1, 17.6, 18, World.vermelho)
	for _, x in { -32.4, -24.4 } do
		H.maca(em(o, x, y, 24.4), "reanimacao")
	end
	H.monitor(em(o, -29.8, y, 26.8))
	H.anestesia(em(o, -27.4, y, 27))
	o:luminaria(-28.4, teto, 23, 7, 1.6, 20, 0.4, true)

	P.piso(o, -55, -34.9, 17.3, 29, y, World.branco, MARMORE)
	H.tomografo(em(o, -49.6, y, 24.6))
	H.raioX(em(o, -37.6, y, 28))
	-- cabine de comando
	o:caixa("Cabine", -44.6, -40, y, y + 3.2, 26.4, 26.8, World.branco)
	o:vidro(-44.6, -40, y + 3.2, y + 8, 26.5, 26.7)
	o:enfeite("Painel", -44, -40.8, y + 3, y + 3.3, 26.8, 27.8, World.cinza)
	for _, x in { -39, -36.4 } do
		local chapa = o:enfeite("Radiografia", x - 1, x + 1, y + 5, y + 8, 17.3, 17.42, World.azulClaro, LUZ)
		chapa.Color = World.ciano
		for i = 0, 3 do
			o:enfeite("Radiografia", x - 0.6, x + 0.6, y + 5.7 + i * 0.5, y + 5.9 + i * 0.5, 17.42, 17.46, World.branco)
		end
		o:enfeite("Radiografia", x - 0.1, x + 0.1, y + 5.3, y + 7.7, 17.42, 17.47, World.branco)
	end
	o:luminaria(-46, teto, 23, 9, 1.2, 22, 0.3, true)
	for _, x in { -48, -38, -28 } do
		for _, z in { -14, -3, 10 } do
			o:luminaria(x, teto, z, 5, 0.9, 22, 0.26, true)
		end
	end
end

local function farmacia(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	local entrada = { -7, 0.4, y, y + 9 }
	local lanche = { 4, 13.4, y, y + 9.6 }
	o:parede("z", 22, -21, 14.5, y, teto, 0.6, PAREDE, { entrada, lanche })
	o:parede("x", 2.3, 22.3, 55, y, teto, 0.6, PAREDE)
	P.piso(o, 22.3, 55, -21, 2, y, World.branco, MARMORE)
	o:enfeite("Batente", 21.5, 22.5, entrada[4], entrada[4] + 0.5, entrada[1], entrada[2], VERDE)
	-- balcão do farmacêutico, com as prateleiras de remédios atrás dele
	local b = em(o, 43, y, -11, 90)
	H.balcao(b, 14, 2, VERDE)
	b:ponto("farmacia", 0, 3, -3.6, 180)
	for _, z in { -17.4, -10.4, -3.4 } do
		H.armario(em(o, 54, y, z, 90), 6.6, 8.6)
	end
	b:caixa("Painel", -5.4, 5.4, 9.4, 11.4, 0, 0.4, VERDE)
	b:letreiro("FARMÁCIA", 0, 10.4, 0, 9, 1.7, VERDE, World.branco)
	for _, x in { -5, 5 } do
		b:enfeite("Tirante", x - 0.1, x + 0.1, 11.4, 13, 0.1, 0.3, World.cinza)
	end
	-- gôndolas
	for _, z in { -15, -9 } do
		H.armario(em(o, 32, y, z + 0.8, 180), 9, 4.6)
		H.armario(em(o, 32, y, z - 0.8), 9, 4.6)
	end
	for _, x in { 27.6, 34.4 } do
		H.armario(em(o, x, y, 1.1), 6.4, 8)
	end
	for _, x in { 31, 47 } do
		for _, z in { -14.5, -4 } do
			o:luminaria(x, teto, z, 7, 0.9, 24, 0.26, true)
		end
	end
end

local function lanchonete(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	local piso = o:enfeite("Piso", 22.3, 55, y, y + 0.06, 2.6, 14.5, MADEIRA, TABUA)
	piso.Transparency = 0
	o:enfeite("Piso", 26.6, 55, y, y + 0.06, 14.5, 29, MADEIRA, TABUA)
	-- balcão com vitrine de salgados
	local b = em(o, 41, y, 8.4, 180)
	b:caixa("Balcao", -7, 7, 0, 3.2, -1, 1, World.abeto)
	b:caixa("Tampo", -7.2, 7.2, 3.2, 3.5, -1.3, 1.1, World.quartzo)
	b:vidro(-6.6, 0, 3.5, 5.4, -0.9, 0.7)
	for i = 0, 4 do
		local cor = { World.laranja, World.amarelo, World.marrom }
		b:enfeite("Salgado", -6.2 + i * 1.25, -5.4 + i * 1.25, 3.5, 4.1, -0.5, 0.3, cor[i % 3 + 1])
	end
	b:caixa("CaixaRegistradora", 3, 4.8, 3.5, 4.8, -0.4, 0.7, World.cinza)
	b:ponto("lanchonete", 0, 3, -3.6, 180)
	-- fundo do balcão: cafeteira, geladeira e o cardápio
	local f = em(o, 41, y, 3.6, 180)
	f:caixa("Bancada", -7, 3, 0, 3.2, -0.6, 1, World.quartzo)
	f:caixa("Cafeteira", -5.6, -2.8, 3.2, 5.4, -0.3, 0.9, World.cinzaClaro)
	f:enfeite("Cafeteira", -5.2, -3.2, 3.6, 4.4, -0.4, -0.3, World.preto)
	f:caixa("Geladeira", 4, 7, 0, 7.4, -0.8, 1, World.vermelho)
	f:enfeite("Geladeira", 4.3, 6.7, 1, 6.8, -0.86, -0.8, World.vidro, Mat.glass)
	em(o, 41, y, 2.6, 180):letreiro("Café · Sucos · Salgados", 0, 9.4, 0, 14, 1.8, World.abeto, World.branco)
	for _, p in { { 33, 20 }, { 42, 17.8 }, { 43.4, 25.6 } } do
		H.mesaRedonda(em(o, p[1], y, p[2]))
	end
	Moveis.planta(em(o, 53, y, 27), 7)
	Moveis.planta(em(o, 53, y, 11), 7)
	placa(o, "Jardim", 54.9, y + 10, 20, 90, 6)
	for _, p in { { 32, 9 }, { 46, 9 }, { 34, 21 }, { 47, 21 } } do
		o:luminaria(p[1], teto, p[2], 1.6, 1.6, 24, 0.34)
	end
end

---------------------------------------------------------------------------------------------
-- Andares de cima: corredor no meio, quatro salas na frente e três atrás

export type Porta = { a: number, b: number, nome: string, larga: number? }

local function andar(o: Kit.Obra, y: number, frente: { Porta }, tras: { Porta }, divisas: { number })
	local teto = y + 14 - LAJE
	P.piso(o, -55, 55, NORTE + 0.3, 14.5, y, World.branco, MARMORE)
	P.piso(o, -10.7, 10.7, -21, NORTE + 0.3, y, World.branco, MARMORE)
	-- frente
	local vaos: { Kit.Vao } = { { -10.7, 10.7, y, teto } }
	for _, p in frente do
		table.insert(vaos, vao(p.a, p.b, y))
	end
	o:parede("x", NORTE, -55, 55, y, teto, 0.6, CLARO, vaos, PAREDE)
	faixa(o, "x", NORTE + 0.3, 1, -55, 55, y, vaos)
	for _, x in { -33, -11, 11, 33 } do
		o:parede("z", x, -21, NORTE - 0.3, y, teto, 0.6, CLARO)
	end
	for _, p in frente do
		porta(o, "x", NORTE, vao(p.a, p.b, y), true)
		placa(o, p.nome, (p.a + p.b) / 2, y + 10, NORTE + 0.4, 180, p.larga or 8)
	end
	-- fundos: de cada lado dos elevadores e da escada
	local furos: { Kit.Vao } = {}
	for _, p in tras do
		table.insert(furos, vao(p.a, p.b, y))
	end
	for _, r in { { -55, -8.6 }, { 26, 55 } } do
		o:parede("x", SUL, r[1], r[2], y, teto, 0.6, PAREDE, furos, CLARO)
		faixa(o, "x", SUL - 0.3, -1, r[1], r[2], y, furos)
	end
	for _, p in tras do
		porta(o, "x", SUL, vao(p.a, p.b, y))
		placa(o, p.nome, (p.a + p.b) / 2, y + 10, SUL - 0.4, 0, p.larga or 8)
	end
	for _, x in divisas do
		o:parede("z", x, SUL + 0.3, 29, y, teto, 0.6, CLARO)
	end
	-- estar no meio, com vista para a avenida
	Moveis.tapete(em(o, 0, y, -12), 14, 11, H.LENCOL)
	Moveis.sofa(em(o, -7.6, y, -12, -90), 8, VERDE)
	Moveis.sofa(em(o, 7.6, y, -12, 90), 8, VERDE)
	Moveis.mesaDeCentro(em(o, 0, y, -12), 5, 3)
	Moveis.planta(em(o, -8.8, y, -19), 7)
	Moveis.planta(em(o, 8.8, y, -19), 7)
	o:luminaria(0, teto, -12, 9, 0.9, 26, 0.16, true)
	for _, x in { -45, -27, -9, 9, 27, 45 } do
		o:luminaria(x, teto, 10, 8, 0.8, 22, 0.1, true)
	end
end

local function luzDaSala(o: Kit.Obra, x: number, y: number, z: number)
	o:luminaria(x, y + 13, z, 8, 1, 26, 0.18, true)
end

local function internacao(o: Kit.Obra)
	local y = A2
	andar(o, y, {
		{ a = -47, b = -41, nome = "Quarto 201" },
		{ a = -25, b = -19, nome = "Quarto 202" },
		{ a = 19, b = 25, nome = "Quarto 203" },
		{ a = 41, b = 47, nome = "Quarto 204" },
	}, {
		{ a = -47, b = -40.5, nome = "Centro cirúrgico 1", larga = 10 },
		{ a = -24, b = -17.5, nome = "Centro cirúrgico 2", larga = 10 },
		{ a = 37, b = 43.5, nome = "UTI", larga = 5 },
	}, { -32, -9 })
	-- quartos: três leitos cada, com cortina entre eles
	for _, x in { -44, -22, 22, 44 } do
		local q = em(o:grupo("Quarto"), x, y, -8)
		local piso = q:enfeite("Piso", -10.7, 10.7, 0, 0.06, -13, 12.7, World.betula, TABUA)
		piso.Transparency = 0.25
		-- cabeceiras na divisa oeste e na leste
		for _, z in { -7.6, 0.6 } do
			H.leito(em(q, -6.2, 0, z, -90))
		end
		H.leito(em(q, 6.2, 0, -7.6, 90))
		H.cortina(em(q, -6.4, 0, -3), 8.6, 8)
		H.soro(em(q, -9.6, 0, -10.6))
		H.soro(em(q, 9.6, 0, -4.9))
		H.monitor(em(q, 9, 0, -2.8, 60))
		-- poltrona do acompanhante, pia e TV
		Moveis.sofa(em(q, 8.6, 0, 1.2, 90), 5, H.VERDE)
		H.pia(em(q, 7, 0, 11.6))
		if x > -44 then -- no 201 essa parede é de janela
			Moveis.quadro(em(q, -10.7, 0, 8.6, -90), 6.6, 3.4, 2.6, math.floor(x))
		end
		luzDaSala(q, 0, 0, -6)
		luzDaSala(q, 0, 0, 6)
	end
	-- centro cirúrgico
	for i, x in { -43.7, -20.5 } do
		local s = em(o:grupo("Cirurgia"), x, y, 22)
		s:enfeite("Piso", -11.4, 11.3, 0, 0.07, -6.9, 7, H.LENCOL)
		H.mesaCirurgica(em(s, 0, 0, 0.6, 90))
		H.foco(em(s, 0, 0, 0.6), 13)
		H.anestesia(em(s, 6.6, 0, 1.4, 90))
		H.instrumentos(em(s, -1.6, 0, 4.4))
		H.instrumentos(em(s, -6.4, 0, 0.6, 90))
		H.monitor(em(s, 5.4, 0, -2.6, 60))
		H.armario(em(s, if i == 1 then -7.4 else 7, 0, 6), 6, 7)
		H.pia(em(s, if i == 1 then 9.6 else -9.8, 0, -4.8, if i == 1 then 90 else -90))
		luzDaSala(s, -6, 0, 0)
		luzDaSala(s, 6, 0, 0)
	end
	-- UTI
	local u = o:grupo("UTI")
	u:enfeite("Piso", 26.6, 55, y, y + 0.07, SUL + 0.3, 29, H.LENCOL)
	for i, x in { 30.4, 38.4, 46.4 } do
		H.leito(em(u, x, y, 24.4), "uti")
		H.monitor(em(u, x + 3.1, y, 23))
		H.soro(em(u, x - 2.7, y, 26.6))
		if i > 1 then
			H.cortina(em(u, x - 3.5, y, 24.4, 90), 8.4, 8)
		end
	end
	Moveis.escrivaninha(em(u, 51.6, y, 18.6, 90), 5.4, World.branco)
	for _, x in { 33, 48 } do
		luzDaSala(u, x, y, 21)
	end
end

local function consultorios(o: Kit.Obra)
	local y = A3
	andar(o, y, {
		{ a = -47, b = -42.6, nome = "Consultório 1" },
		{ a = -25, b = -20.6, nome = "Consultório 2" },
		{ a = 20.6, b = 25, nome = "Doutor" },
		{ a = 42.6, b = 47, nome = "Diretoria" },
	}, {
		{ a = -46, b = -41.6, nome = "Laboratório" },
		{ a = -23, b = -18.6, nome = "Sala dos médicos", larga = 10 },
		{ a = 38, b = 43.5, nome = "Fisioterapia" },
	}, { -32, -9 })
	for i, x in { -44, -22, 22 } do
		local q = em(o:grupo("Consultorio"), x, y, -8)
		local piso = q:enfeite("Piso", -10.7, 10.7, 0, 0.06, -13, 12.7, World.betula, TABUA)
		piso.Transparency = 0.25
		-- mesa do médico de frente para as cadeiras do paciente
		local mesa = em(q, 4.4, 0, -5.6, 90)
		Moveis.escrivaninha(mesa, 7, World.betula)
		Moveis.cadeira(em(mesa, 0, 0, 3), World.cinza)
		Moveis.cadeira(em(mesa, -1.8, 0, -3.6, 180), VERDE)
		Moveis.cadeira(em(mesa, 1.8, 0, -3.6, 180), VERDE)
		mesa:ponto(if i == 3 then "plano_max" else "consulta", 0, 3, -7, 180)
		H.macaDeExame(em(q, -8.4, 0, -5))
		H.cortina(em(q, -5.8, 0, -7.6, 90), 6, 8)
		H.balanca(em(q, -9.6, 0, 1.4, -90))
		H.armario(em(q, 7.4, 0, 12), 5.4, 7)
		H.pia(em(q, -7, 0, 11.6))
		H.cartaz(em(q, 10.7, 0, 3.4, 90), 6.2)
		Moveis.planta(em(q, 9, 0, -11.4), 6)
		luzDaSala(q, 0, 0, -6)
		luzDaSala(q, 0, 0, 6)
	end
	-- diretoria
	local d = em(o:grupo("Diretoria"), 44, y, -8)
	d:enfeite("Piso", -10.7, 10.7, 0, 0.06, -13, 12.7, World.abeto, TABUA)
	Moveis.tapete(em(d, 0, 0, -4), 15, 12, VERDE)
	local mesa = em(d, 3.6, 0, -4.4, 90)
	Moveis.escrivaninha(mesa, 8, World.marrom)
	Moveis.cadeira(em(mesa, 0, 0, 3), World.preto)
	Moveis.cadeira(em(mesa, -2, 0, -3.6, 180), World.cinza)
	Moveis.cadeira(em(mesa, 2, 0, -3.6, 180), World.cinza)
	mesa:ponto("diretoria", 0, 3, -7, 180)
	Moveis.estante(em(d, -9.8, 0, -4, -90), 9, 8, World.marrom)
	Moveis.sofa(em(d, 8.8, 0, 7, 90), 7, World.cinza)
	Moveis.quadro(em(d, -10.7, 0, 5, -90), 7.4, 5, 3, 1)
	Moveis.arquivo(em(d, -8, 0, 11.2), 2)
	Moveis.planta(em(d, -9, 0, -11.4), 7)
	luzDaSala(d, 0, 0, -5)
	luzDaSala(d, 0, 0, 7)

	-- laboratório
	local l = o:grupo("Laboratorio")
	l:enfeite("Piso", -55, -32.3, y, y + 0.07, SUL + 0.3, 29, World.branco)
	H.bancada(em(l, -43.6, y, 27.8), 22)
	for i, x in { -52, -47, -39, -35 } do
		if i % 2 == 1 then
			H.microscopio(em(l, x, y, 27.6), 3.3)
		else
			H.frascos(em(l, x, y, 27.6), 3.3, 5)
		end
	end
	H.bancada(em(l, -43.6, y, 21.6), 10)
	H.frascos(em(l, -46, y, 21.6), 3.3, 4)
	H.microscopio(em(l, -41, y, 21.6), 3.3)
	H.armario(em(l, -54, y, 20.4, -90), 8, 8)
	l:ponto("laboratorio", -43.6, y + 3, 24.4)
	luzDaSala(l, -49, y, 22)
	luzDaSala(l, -38, y, 22)

	-- sala dos médicos: é aqui que se entra em serviço
	local m = o:grupo("SalaDosMedicos")
	local piso = m:enfeite("Piso", -31.7, -9.3, y, y + 0.06, SUL + 0.3, 29, World.betula, TABUA)
	piso.Transparency = 0.25
	H.vestiario(em(m, -24.6, y, 27.8), 6)
	m:ponto("uniforme_medico", -24.6, y + 3, 24)
	for _, x in { -16.6, -13.4 } do
		H.jaleco(em(m, x, y, 29))
	end
	Moveis.sofa(em(m, -11.2, y, 21, 90), 7, VERDE)
	Moveis.mesaDeCentro(em(m, -15.8, y, 21, 90), 4, 2.4)
	Moveis.tv(em(m, -31.7, y, 22, -90), 8, 4.6)
	H.maquina(em(m, -30.3, y, 17.2, -90), World.vermelho)
	luzDaSala(m, -26, y, 21)
	luzDaSala(m, -15, y, 21)

	-- fisioterapia
	local f = o:grupo("Fisioterapia")
	f:enfeite("Piso", 26.6, 55, y, y + 0.07, SUL + 0.3, 29, World.azulClaro:Lerp(World.branco, 0.6))
	H.barras(em(f, 34, y, 25.4), 11)
	for _, x in { 45, 49.4 } do
		H.esteira(em(f, x, y, 25))
	end
	for i, p in { { 53, 19 }, { 53, 22.4 }, { 28.8, 17.6 } } do
		H.bola(em(f, p[1], y, p[2]), 2.6, ({ World.vermelho, World.amarelo, World.lima })[i])
	end
	luzDaSala(f, 34, y, 21)
	luzDaSala(f, 48, y, 21)
end

---------------------------------------------------------------------------------------------
-- Teto

local function heliponto(o: Kit.Obra)
	local c = em(o, HELI.x, COB, HELI.z)
	local M, y = HELI.m, 1
	c:caixa("Heliponto", -M, M, 0, y, -M, M, World.cinza)
	local function pinta(x0: number, x1: number, z0: number, z1: number, cor: Color3, k: number?)
		local h = y + (k or 1) * 0.04
		c:enfeite("Pintura", x0, x1, y, h, z0, z1, cor)
	end
	-- borda, cruz branca e H verde (o sinal de heliponto de hospital)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, M - 1.6, M - 0.8)
		pinta(a, b, -M + 0.8, M - 0.8, World.amarelo)
		pinta(-M + 1.6, M - 1.6, a, b, World.amarelo)
		a, b = P.lados(s, 4, 12)
		pinta(a, b, -4, 4, World.branco)
		pinta(-4, 4, a, b, World.branco)
		a, b = P.lados(s, 1.4, 2.6)
		pinta(a, b, -3.2, 3.2, VERDE, 2)
	end
	pinta(-4, 4, -4, 4, World.branco)
	pinta(-1.4, 1.4, -0.6, 0.6, VERDE, 2)
	local peso = c:enfeite("Peso", 10, 14.4, y, y + 0.05, 12, 14.6, World.cinza)
	peso.Size = Vector3.new(peso.Size.Z, peso.Size.Y, peso.Size.X)
	peso.CFrame *= CFrame.Angles(0, -math.pi / 2, 0)
	Pecas.escrever(peso, "5 t", World.branco, { Enum.NormalId.Top })
	c:ponto("heliponto", 0, y + 1, 0)
	-- rampa de maca, virada para os elevadores
	Pecas.cunha(
		c.pai,
		"Rampa",
		Vector3.new(8, 1, 5),
		c.cf * CFrame.new(M + 2.5, 0.5, 6) * CFrame.Angles(0, -math.pi / 2, 0),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
	local g = c:grupo("LuzDoHeliponto")
	for lado = 0, 3 do
		local f = g:em(CFrame.Angles(0, lado * math.pi / 2, 0))
		for i, x in { -M + 0.5, -5.5, 5.5 } do
			local l = f:enfeite("Lampada", x - 0.3, x + 0.3, y, y + 0.55, -M + 0.1, -M + 0.7, World.lima)
			if i == 1 then
				PatioPecas.luz(l, 18, 0.7)
			else
				l:SetAttribute("Lampada", true)
			end
		end
	end
	PatioPecas.noite(g)
end

local function cobertura(o: Kit.Obra)
	o:enfeite("Manta", -55, 55, COB, COB + 0.05, ZF + 0.5, 14.5, World.cinzaClaro)
	o:enfeite("Manta", -55, -9.3, COB, COB + 0.05, 14.5, 29, World.cinzaClaro)
	o:enfeite("Manta", 26.7, 55, COB, COB + 0.05, 14.5, 29, World.cinzaClaro)
	heliponto(o:grupo("Heliponto"))
	-- casa da escada e dos elevadores
	local y, teto = COB, COB + 11
	local saida = { 18.6, 25.4, y, y + 8.6 }
	o:parede("x", SUL, 9.4, 26.6, y, teto, 0.6, BRANCO, { saida })
	o:portaNoVao("x", SUL, saida, World.cinza, VERDE, true, true)
	o:parede("x", ZT, -9.3, 26.6, TOPO, teto, 1, BRANCO)
	o:parede("z", -9, 14.5, 29, y, teto, 0.6, BRANCO)
	o:parede("z", 26.3, 15.1, 29, y, teto, 0.6, BRANCO)
	o:parede("z", 9.7, 15.1, 29, y, teto, 0.6, PAREDE)
	o:caixa("Parede", -1, 1, y, teto, 14.5, 15.1, BRANCO)
	o:caixa("Parede", 8.6, 9.4, y, teto, 14.5, 15.1, BRANCO)
	o:caixa("Telhado", -9.8, 27.2, teto, teto + 1, 9.6, 30.4, World.branco)
	o:enfeite("Friso", -10, 27.4, teto + 1, teto + 1.4, 9.4, 30.6, VERDE)
	o:luminaria(0, teto, 12, 8, 0.8, 20, 0.3, true)
	o:luminaria(18, teto, 22, 6, 0.8, 18, 0.3, true)
	-- máquinas de ar e placas solares
	for _, x in { 34, 45 } do
		o:caixa("ArCondicionado", x - 4, x + 4, COB, COB + 4, 17, 24, World.cinzaClaro)
		for _, d in { -2, 2 } do
			o:coluna("Ventilador", x + d, 20.5, COB + 4, COB + 4.2, 3.2, World.cinza, false)
		end
	end
	for i = 0, 2 do
		for k = 0, 2 do
			local f = o:em(CFrame.new(22 + i * 11, COB + 1.9, -14 + k * 8) * CFrame.Angles(math.rad(-20), 0, 0))
			f:caixa("PlacaSolar", -4.6, 4.6, -0.15, 0.15, -2.6, 2.6, World.azul)
			f:enfeite("PlacaSolar", -4.7, 4.7, 0.15, 0.19, -0.06, 0.06, World.branco)
			for _, x in { -1.5, 1.5 } do
				f:enfeite("PlacaSolar", x - 0.06, x + 0.06, 0.15, 0.19, -2.6, 2.6, World.branco)
			end
			for _, x in { -4, 4 } do
				o:enfeite(
					"Suporte",
					22 + i * 11 + x - 0.15,
					22 + i * 11 + x + 0.15,
					COB,
					COB + 1.8,
					-14.2 + k * 8,
					-13.8 + k * 8,
					World.cinza
				)
			end
		end
	end
end

function Hospital.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Fachada"))
	nucleo(o)
	local t = o:grupo("Terreo")
	recepcao(t:grupo("Recepcao"))
	fundos(t:grupo("Fundos"))
	emergencia(t:grupo("Emergencia"))
	farmacia(t:grupo("Farmacia"))
	lanchonete(t:grupo("Lanchonete"))
	internacao(o:grupo("Internacao"))
	consultorios(o:grupo("Consultorios"))
	cobertura(o:grupo("Cobertura"))
	Patio.construir(o:grupo("Patio"))
end

return Hospital
