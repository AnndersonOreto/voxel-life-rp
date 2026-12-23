--!strict
-- Salas da Faculdade (VOX-29). Todas têm o mesmo tamanho e a mesma obra: x de -18,6 a 18,6 e
-- z de -14,6 (corredor) a 14,6 (janelas). `f` diz de que lado fica a parede de fora (1: +x,
-- -1: -x). A porta fica no corredor, perto da parede de dentro, em x = -f * 12,5. `h` é a
-- altura do forro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local F = require(script.Parent.FaculdadeMoveis)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Enum.Material.WoodPlanks
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood

local Salas = {}

local MX, MZ = 18.6, 14.6
Salas.MX, Salas.MZ = MX, MZ
Salas.PORTA = { 10.5, 14.5 } -- distância do meio da sala (para o lado de dentro)

local em = P.em

local function chao(o: Kit.Obra, cor: Color3, mat: Enum.Material)
	P.piso(o, -MX, MX, -MZ, MZ, 0, cor, mat)
end

local function luzes(o: Kit.Obra, h: number, brilho: number?)
	for _, x in { -10, 10 } do
		for _, z in { -7, 7 } do
			o:luminaria(x, h, z, 6, 0.8, 21, brilho or 0.2, true)
		end
	end
end

-- A sala vista da parede de dentro (a da lousa): x corre pela parede, -z entra na sala e a
-- porta fica em x = -14,6 * f, z = -6.
local function daLousa(o: Kit.Obra, f: number): Kit.Obra
	return em(o, -f * MX, 0, 0, -f * 90)
end

local function professor(b: Kit.Obra, x: number, z: number, curso: string)
	Moveis.escrivaninha(em(b, x, 0, z, 180), 6.4, F.MADEIRA)
	Moveis.cadeira(em(b, x, 0, z + 2.8, 180):em(CFrame.Angles(0, math.pi, 0)), World.preto)
	b:ponto("professor", x - 5.4, 3, z + 1.4, 0):SetAttribute("curso", curso)
end

local function carteiras(b: Kit.Obra, xs: { number }, zs: { number }, cor: Color3)
	for _, z in zs do
		for _, x in xs do
			F.carteira(em(b, x, 0, z, 180), cor)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Térreo

function Salas.biblioteca(o: Kit.Obra, f: number, h: number)
	chao(o, World.abeto, TABUA)
	-- balcão de empréstimo na entrada
	local b = em(o, -f * 4.6, 0, -9.6, 180)
	b:caixa("Balcao", -3.6, 3.6, 0, 3.4, -0.9, 0.9, F.MADEIRA, LENHO)
	b:caixa("Tampo", -3.9, 3.9, 3.4, 3.7, -1.2, 1.2, World.quartzo, MARMORE)
	b:enfeite("Livros", -2.8, -1.4, 3.7, 4.6, -0.5, 0.5, World.vermelho)
	b:enfeite("Livros", -2.6, -1.5, 4.6, 5, -0.4, 0.4, World.azul)
	b:enfeite("Tela", 1, 3, 4.1, 5.4, 0, 0.2, World.preto)
	o:ponto("biblioteca", -f * 4.6, 3, -5.8, 0)
	-- estantes: fileiras no lado de fora, parede de dentro inteira
	for i = 0, 2 do
		F.estanteDupla(em(o, f * (3.4 + i * 5.2), 0, 6.4, 90), 13, 8.6)
	end
	Moveis.estante(em(o, -f * (MX - 0.9), 0, 4.6, f * -90), 18, 9.6, F.MADEIRA)
	-- mesas de leitura
	for _, z in { 0, 10.4 } do
		F.mesaDeLeitura(em(o, -f * 9.2, 0, z), 7.4)
	end
	o:ponto("estudo", -f * 4, 3, 5.6, 90)
	-- canto de leitura perto das janelas da frente
	Moveis.tapete(em(o, f * 11, 0, -9), 12, 7, F.AZUL)
	M.poltrona(em(o, f * 7.4, 0, -10.6, 180), World.verde:Lerp(World.cinza, 0.4))
	M.poltrona(em(o, f * 14.6, 0, -10.6, 180), World.verde:Lerp(World.cinza, 0.4))
	Moveis.mesaDeCentro(em(o, f * 11, 0, -9.4), 2.6, 2.2)
	F.globo(em(o, f * 17, 0, -12.6), 2.6)
	o:caixa("Pedestal", f * 17 - 0.7, f * 17 + 0.7, 0, 2.6, -13.3, -11.9, F.MADEIRA, LENHO)
	F.relogio(em(o, -f * 4.6, 0, -MZ, 180), 9.8, 2.4)
	luzes(o, h, 0.22)
end

function Salas.secretaria(o: Kit.Obra, f: number, h: number)
	chao(o, World.quartzo, MARMORE)
	-- balcão com 3 guichês; atendentes do lado das janelas
	local b = em(o, f * 2, 0, 2.4)
	H.balcao(b, 26, 3, F.AZUL)
	for i, t in { "Matrícula", "Mensalidade", "Diploma" } do
		local x = -13 + (i - 0.5) * 26 / 3
		b:letreiro(t, x, 8.6, 0, 6.4, 1.5, F.AZUL, World.quartzo)
		b:enfeite("Tirante", x - 2.4, x - 2.28, 9.3, h, -0.26, -0.14, F.METAL)
		b:enfeite("Tirante", x + 2.28, x + 2.4, 9.3, h, -0.26, -0.14, F.METAL)
		b:ponto(({ "matricula", "mensalidade", "diploma" })[i], x, 3, -3.4, 180)
		Moveis.cadeira(em(b, x, 0, 3.2), World.preto)
	end
	for _, x in { -4.34, 4.34 } do
		b:vidro(x - 0.05, x + 0.05, 3.5, 6.4, -1, 1)
	end
	Moveis.arquivo(em(o, -f * 17.2, 0, 9.6, -f * 90), 3)
	Moveis.escrivaninha(em(o, 0, 0, 10.6, 180), 7, F.MADEIRA)
	-- espera e senha
	H.longarina(em(o, f * 4, 0, -12.6, 180), 4, F.AZUL)
	H.longarina(em(o, f * 14.6, 0, -12.6, 180), 2, F.AZUL)
	Moveis.planta(em(o, f * 17, 0, -8), 7)
	local s = em(o, -f * 17.4, 0, -6, -f * 90)
	s:caixa("Senha", -0.8, 0.8, 0, 4.6, -0.5, 0.6, F.AZUL)
	s:enfeite("Senha", -0.55, 0.55, 3.2, 4.2, -0.56, -0.5, World.azulClaro, Mat.light)
	F.cartaz(em(o, -f * MX, 0, 1.4, -f * 90), 6.4, "Cursos", F.AZUL)
	luzes(o, h)
end

function Salas.cantina(o: Kit.Obra, f: number, h: number)
	chao(o, World.cinzaClaro, MARMORE)
	-- balcão na parede de dentro, longe da porta
	local b = em(o, -f * 13.6, 0, 3.6, -f * 90)
	b:caixa("Balcao", -8.6, 8.6, 0, 3.2, -1.1, 1.1, F.MADEIRA, LENHO)
	b:caixa("Tampo", -8.8, 8.8, 3.2, 3.5, -1.4, 1.3, World.quartzo, MARMORE)
	b:vidro(-7.6, -1.4, 3.5, 5.3, -0.9, 0.7)
	for i = 0, 5 do
		local cor = ({ World.laranja, World.amarelo, World.marrom })[i % 3 + 1]
		b:enfeite("Salgado", -7.2 + i, -6.5 + i, 3.5, 4, -0.5, 0.3, cor)
	end
	b:enfeite("Caixa", 3, 4.8, 3.5, 4.6, -0.4, 0.6, World.preto)
	b:ponto("cantina", 1, 3, -3.4, 180)
	local c = em(o, -f * (MX - 0.6), 0, 3.6, -f * 90)
	c:caixa("Bancada", -8.4, 8.4, 0, 3, -1, 0.5, World.pedra)
	c:caixa("Cafeteira", -6.4, -4, 3, 5, -0.8, 0.3, World.vermelho)
	c:caixa("Forno", -2, 1.4, 3, 5, -0.8, 0.3, World.cinza)
	c:enfeite("Forno", -1.7, 0.6, 3.3, 4.7, -0.86, -0.8, World.preto)
	c:caixa("Suqueira", 3, 5, 3, 5.6, -0.7, 0.2, World.laranja)
	c:letreiro("CANTINA", 0, 10.6, 0.5, 13, 1.7, F.AZUL, World.quartzo)
	for i, t in { "Pão de queijo  $ 10", "Café  $ 8", "Suco  $ 12" } do
		c:letreiro(t, -10.2 + i * 5.1, 8.2, 0.5, 4.8, 1.4, World.preto, World.branco)
	end
	-- mesas e máquinas; a saída para o pátio fica no meio da parede das janelas
	for _, p in { { -3.6, -6.6 }, { 4.6, -8.4 }, { 12.8, -7 }, { 7.6, 2 }, { 14, 4 }, { 12.6, 11 } } do
		H.mesaRedonda(em(o, f * p[1], 0, p[2], p[1] * 13), F.AZUL)
	end
	H.maquina(em(o, f * 17, 0, -1.6, f * 90), World.vermelho)
	Moveis.planta(em(o, f * 17.2, 0, -13), 6.4)
	luzes(o, h, 0.22)
end

function Salas.informatica(o: Kit.Obra, f: number, h: number)
	chao(o, World.cinzaClaro, MARMORE)
	local b = daLousa(o, f)
	F.lousa(b, 14, "Informática")
	Moveis.escrivaninha(em(b, f * 8, 0, -5, 180), 6, F.MADEIRA)
	for i = 0, 3 do
		F.computadores(em(b, f * 3.2, 0, -11.6 - i * 6.6, 180), 5)
	end
	b:ponto("informatica", -f * 12.4, 3, -18, 0)
	for i, cor in { World.azul, World.verde } do
		F.cartaz(em(o, f * (-2 + i * 7), 0, -MZ, 180), 6.4, ({ "Senhas", "Redes" })[i], cor)
	end
	luzes(o, h)
end

---------------------------------------------------------------------------------------------
-- 2º andar: os quatro cursos

function Salas.medicina(o: Kit.Obra, f: number, h: number)
	chao(o, World.cinzaClaro, MARMORE)
	local b = daLousa(o, f)
	F.lousa(b, 14, "Medicina")
	professor(b, f * 6, -5, "medicina")
	carteiras(b, { -8.6, -3.6, 1.4 }, { -13.6, -19.4, -25.2 }, World.verde)
	b:ponto("aula", -f * 12.6, 3, -16, 180):SetAttribute("curso", "medicina")
	F.esqueleto(em(b, f * 12.6, 0, -4))
	-- prática: duas macas com monitor, do lado das janelas
	for _, z in { -14.6, -25 } do
		H.maca(em(b, 10.8, 0, z, 90), "maca_de_pratica")
		H.monitor(em(b, 13.2, 0, z - 4.4, 90))
	end
	H.bancada(em(o, f * 15.6, 0, 0, f * 90), 12)
	H.microscopio(em(o, f * 15.6, 0, -3.4, f * 90), 3.3)
	H.frascos(em(o, f * 15.6, 0, 2.6, f * 90), 3.3, 4)
	F.cartaz(em(o, f * 2, 0, -MZ, 180), 6.4, "Coração", World.vermelho)
	F.cartaz(em(o, f * 8, 0, -MZ, 180), 6.4, "Ossos", World.verde)
	luzes(o, h)
end

-- Sala do curso de Direito: um tribunal de treino.
function Salas.direito(o: Kit.Obra, f: number, h: number)
	chao(o, World.abeto, TABUA)
	local b = daLousa(o, f)
	-- tablado do juiz, afastado da porta
	b:caixa("Tablado", f * 1.6 - 8, f * 1.6 + 8, 0, 1.2, -5.6, 0, F.MADEIRA, TABUA)
	b:caixa("Bancada", f * 1.6 - 5, f * 1.6 + 5, 1.2, 5, -5.2, -4, World.marrom, LENHO)
	b:enfeite("Tampo", f * 1.6 - 5.4, f * 1.6 + 5.4, 5, 5.3, -5.6, -3.6, World.latao)
	b:letreiro("TRIBUNAL DE TREINO", f * 1.6, 3.2, -5.2, 8, 1.2, World.marrom, World.latao)
	b:caixa("Cadeira", f * 1.6 - 1.3, f * 1.6 + 1.3, 2.6, 3, -2.8, -0.8, World.preto)
	b:caixa("Cadeira", f * 1.6 - 1.3, f * 1.6 + 1.3, 3, 7, -1.1, -0.8, World.preto)
	b:enfeite("Lambri", -14.4, 14.4, 0, 9, -0.15, 0, World.marrom, LENHO)
	b:letreiro("Direito", f * 1.6, 10, -0.15, 8, 1.6, F.AZUL, World.quartzo)
	F.bandeira(em(b, f * 11.6, 0, -2), World.verde, World.amarelo)
	F.bandeira(em(b, f * 11.6, 0, -4.4), F.AZUL, World.latao)
	b:ponto("professor", f * 1.6 + f * 6.6, 4.2, -3, 0):SetAttribute("curso", "direito")
	-- testemunha, defesa e acusação
	b:caixa("Testemunha", f * 11.4 - 1.8, f * 11.4 + 1.8, 0, 3, -9.4, -9, World.marrom, LENHO)
	Moveis.cadeira(em(b, f * 11.4, 0, -7.4), World.vermelho)
	for i, x in { -6.4, 6.4 } do
		local m = em(b, x, 0, -15, 180)
		m:caixa("Mesa", -4, 4, 2.6, 3, -1.3, 1.3, World.marrom, LENHO)
		m:caixa("Mesa", -4, 4, 0.4, 2.6, -1.2, -1, World.marrom, LENHO)
		for _, c in { -1.9, 1.9 } do
			Moveis.cadeira(em(m, c, 0, 2.4), World.preto)
			m:enfeite("Papel", c - 0.6, c + 0.6, 3, 3.06, -0.4, 0.6, World.branco)
		end
		m:letreiro(if i == 1 then "Defesa" else "Acusação", 0, 1.6, -1.2, 5, 1, World.marrom, World.latao)
	end
	-- grade e bancos dos alunos
	for _, r in { { -14, -2.6 }, { 2.6, 14 } } do
		b:caixa("Grade", r[1], r[2], 2.6, 2.9, -20.2, -19.8, World.marrom, LENHO)
		for i = 0, 6 do
			local x = r[1] + 0.2 + i * (r[2] - r[1] - 0.4) / 6
			b:enfeite("Grade", x - 0.15, x + 0.15, 0, 2.6, -20.15, -19.85, World.marrom, LENHO)
		end
		for i = 0, 2 do
			local z = -23.4 - i * 4.4
			b:caixa("Banco", r[1] + 1, r[2], 1.4, 1.8, z - 0.9, z + 0.9, F.MADEIRA, LENHO)
			b:caixa("Banco", r[1] + 1, r[2], 0, 4, z - 1.2, z - 0.9, F.MADEIRA, LENHO)
		end
	end
	b:ponto("aula", 0, 3, -27, 180):SetAttribute("curso", "direito")
	luzes(o, h, 0.22)
end

function Salas.pedagogia(o: Kit.Obra, f: number, h: number)
	chao(o, World.carvalho, TABUA)
	local b = daLousa(o, f)
	F.lousa(b, 15, "Pedagogia")
	professor(b, f * 7, -5, "pedagogia")
	carteiras(b, { -9.4, -4.7, 0, 4.7, 9.4 }, { -13.4, -18.9, -24.4 }, World.azul)
	b:ponto("aula", 0, 3, -29.4, 180):SetAttribute("curso", "pedagogia")
	F.globo(em(b, f * 8.8, 0, -4.6), 3.1)
	Moveis.estante(em(o, f * 4, 0, -MZ + 0.9, 180), 9, 7.6, F.MADEIRA)
	for i, cor in { World.vermelho, World.amarelo, World.verde, World.azul } do
		o:caixa("Caixote", f * (9.2 + i * 1.7) - 0.75, f * (9.2 + i * 1.7) + 0.75, 0, 1.5, -14.2, -12.7, cor)
	end
	F.cartaz(em(o, f * 12.6, 0, -MZ, 180), 6.8, "Alfabeto", World.laranja)
	Moveis.planta(em(b, -f * 1, 0, -34.6), 6)
	luzes(o, h)
end

-- Ciência Política: mesa em U, com o púlpito e a urna de treino.
function Salas.politica(o: Kit.Obra, f: number, h: number)
	chao(o, World.carvalho, TABUA)
	local b = daLousa(o, f)
	F.lousa(b, 14, "Ciência Política")
	F.pulpito(em(b, f * 6, 0, -5.4))
	b:ponto("professor", f * 6, 3, -2.9, 0):SetAttribute("curso", "politica")
	F.bandeira(em(b, f * 11, 0, -2), World.verde, World.amarelo)
	F.bandeira(em(b, f * 13, 0, -2), F.AZUL, World.branco)
	Moveis.tapete(em(b, 0, 0, -19), 10, 12, World.vermelho)
	for _, s in { -1, 1 } do
		b:caixa("Mesa", s * 7.4 - 1.2, s * 7.4 + 1.2, 2.6, 3, -29.4, -12.4, F.MADEIRA, LENHO)
		b:caixa("Mesa", s * 6.4 - 0.1, s * 6.4 + 0.1, 0.4, 2.6, -28, -12.6, F.MADEIRA, LENHO)
		for i = 0, 3 do
			local z = -14.6 - i * 4
			Moveis.cadeira(em(b, s * 9.8, 0, z, s * 90), F.AZUL)
			b:enfeite("Placa", s * 7 - 0.1, s * 7 + 0.1, 3, 3.5, z - 0.8, z + 0.8, World.quartzo)
		end
	end
	b:caixa("Mesa", -6.2, 6.2, 2.6, 3, -29.4, -27, F.MADEIRA, LENHO)
	b:caixa("Mesa", -6.2, 6.2, 0.4, 2.6, -27.2, -27, F.MADEIRA, LENHO)
	for _, x in { -4, 0, 4 } do
		Moveis.cadeira(em(b, x, 0, -31.8, 180), F.AZUL)
	end
	b:ponto("aula", 0, 3, -19, 180):SetAttribute("curso", "politica")
	-- urna de treino
	local u = em(o, f * 14, 0, -12.6, 180)
	u:caixa("Mesa", -1.8, 1.8, 0, 3, -0.9, 0.9, World.cinzaClaro)
	u:caixa("Urna", -1, 1, 3, 4.4, -0.5, 0.6, World.betula)
	u:enfeite("Urna", -0.8, 0.2, 3.3, 4.2, -0.56, -0.5, World.azulClaro, Mat.light)
	F.cartaz(em(o, f * 3, 0, -MZ, 180), 6.4, "3 poderes", F.AZUL)
	F.cartaz(em(o, f * 8, 0, -MZ, 180), 6.4, "Eleições", World.verde)
	luzes(o, h)
end

---------------------------------------------------------------------------------------------
-- 3º andar

function Salas.laboratorio(o: Kit.Obra, f: number, h: number)
	chao(o, World.cinzaClaro, MARMORE)
	local b = daLousa(o, f)
	F.lousa(b, 14, "Laboratório")
	Moveis.escrivaninha(em(b, f * 7, 0, -5, 180), 6, World.branco)
	for i = 0, 2 do
		local z = -13.6 - i * 7.4
		for _, x in { -6.4, 6.4 } do
			local c = em(b, x, 0, z, 180)
			c:caixa("Bancada", -4.4, 4.4, 0, 3.2, -1.2, 1.2, World.branco)
			c:caixa("Tampo", -4.6, 4.6, 3.2, 3.5, -1.5, 1.5, World.cinza)
			H.microscopio(em(c, -2.8, 0, 0), 3.5)
			H.frascos(em(c, 0.4, 0, -0.4), 3.5, 4)
			c:enfeite("Torneira", 3.2, 3.4, 3.5, 4.7, 0.2, 0.4, F.METAL)
			for _, k in { -2.6, 0, 2.6 } do
				c:coluna("Banqueta", k, 2.6, 0, 2.2, 0.3, F.METAL, false)
				c:coluna("Banqueta", k, 2.6, 2.2, 2.6, 1.6, World.azul)
			end
		end
	end
	b:ponto("laboratorio", 0, 3, -9.6, 0)
	H.armario(em(o, f * 4, 0, -MZ + 0.9, 180), 8, 8)
	H.armario(em(o, f * 13, 0, -MZ + 0.9, 180), 8, 8)
	luzes(o, h)
end

function Salas.provas(o: Kit.Obra, f: number, h: number)
	chao(o, World.carvalho, TABUA)
	local b = daLousa(o, f)
	F.lousa(b, 14, "Sala de provas")
	Moveis.escrivaninha(em(b, f * 7, 0, -5, 180), 6, F.MADEIRA)
	Moveis.cadeira(em(b, f * 7, 0, -2.2), World.preto)
	F.relogio(em(b, -f * 9.6, 0, 0), 8.4, 2.8)
	for k, z in { -13, -20.8, -28.6 } do
		for i, x in { -10.4, -5.2, 0, 5.2, 10.4 } do
			local c = em(b, x, 0, z, 180)
			F.carteira(c, World.cinza)
			-- divisórias: ninguém cola
			c:enfeite("Divisoria", -1.6, 1.6, 2.85, 4.5, -1.6, -1.5, F.AZUL)
			c:ponto("prova", 0, 3, 4, 0):SetAttribute("lugar", (k - 1) * 5 + i)
		end
	end
	em(o, f * 6, 0, -MZ, 180):letreiro("SILÊNCIO", 0, 7, 0, 8, 1.8, World.vermelho, World.branco)
	luzes(o, h)
end

function Salas.professores(o: Kit.Obra, f: number, h: number)
	chao(o, World.carvalho, TABUA)
	Moveis.mesaDeReuniao(em(o, f * 6, 0, 3.6), 16, 5, F.MADEIRA, F.AZUL)
	Moveis.tapete(em(o, -f * 11, 0, 6.6), 11, 11, World.verde:Lerp(World.cinza, 0.4))
	Moveis.sofa(em(o, -f * 16.6, 0, 6.6, -f * 90), 9, F.AZUL)
	Moveis.mesaDeCentro(em(o, -f * 12, 0, 6.6, 90), 5, 2.6)
	M.poltrona(em(o, -f * 11, 0, 11.8), World.quartzo)
	H.vestiario(em(o, f * 6, 0, -13.4, 180), 6, F.AZUL, World.cinzaClaro)
	-- copa
	H.bancada(em(o, f * 17.4, 0, -4, f * 90), 9)
	local c = em(o, f * 17.4, 0, -4, f * 90)
	c:caixa("Cafeteira", -3, -1.4, 3.3, 5.2, -0.6, 0.6, World.vermelho)
	c:enfeite("Xicaras", 0.4, 1, 3.3, 3.8, -0.4, 0.2, World.branco)
	c:enfeite("Xicaras", 1.5, 2.1, 3.3, 3.8, -0.4, 0.2, World.branco)
	Moveis.quadro(em(o, -f * MX, 0, -2, -f * 90), 6.6, 6, 3.4, 2)
	Moveis.planta(em(o, f * 17, 0, 12.8), 6.6)
	o:ponto("sala_dos_professores", 0, 3, -5, 180)
	luzes(o, h)
end

function Salas.reitoria(o: Kit.Obra, f: number, h: number)
	chao(o, World.abeto, TABUA)
	Moveis.tapete(em(o, f * 8, 0, 3), 17, 14, F.AZUL)
	Moveis.escrivaninha(em(o, f * 9, 0, 7, 180):em(CFrame.Angles(0, math.pi, 0)), 9, World.marrom)
	Moveis.cadeira(em(o, f * 9, 0, 9.8), World.preto)
	for _, x in { 7, 11 } do
		Moveis.cadeira(em(o, f * x, 0, 2.6, 180), World.vermelho)
	end
	F.bandeira(em(o, f * 15.6, 0, 11.6), World.verde, World.amarelo)
	F.bandeira(em(o, f * 3, 0, 12.4), F.AZUL, World.latao)
	o:ponto("reitoria", f * 9, 3, -1, 180)
	-- parede de diplomas e estantes
	Moveis.estante(em(o, f * 13, 0, -MZ + 0.9, 180), 9, 9, World.marrom)
	for i = 0, 2 do
		F.diploma(em(o, -f * MX, 0, 9.6 - i * 4, -f * 90), 7.4)
	end
	Moveis.sofa(em(o, -f * 16.6, 0, 5.6, -f * 90), 10, World.marrom)
	Moveis.mesaDeCentro(em(o, -f * 12, 0, 5.6, 90), 5, 2.6)
	-- secretária na entrada
	Moveis.escrivaninha(em(o, 0, 0, -9.4), 6.4, World.marrom)
	Moveis.cadeira(em(o, 0, 0, -12.4, 180), World.preto)
	Moveis.quadro(em(o, f * 4.4, 0, -MZ, 180), 6.8, 6, 3.6, 3)
	Moveis.planta(em(o, -f * 17, 0, -1), 6.6)
	luzes(o, h, 0.22)
end

return Salas
