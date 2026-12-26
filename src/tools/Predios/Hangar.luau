--!strict
-- Hangar dos Pilotos (VOX-33): galpão de chapa com telhado em arco, aberto inteiro para o pátio,
-- com lugar para um jato. Dentro: um monomotor em manutenção, a sala dos pilotos com balcão e
-- armários, bancada e ferramentas.
-- Coordenadas: z = 0 na beira do lote (a Rua do Hangar em -Z), +z para o pátio; y = 0 na calçada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local H = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.LARGURA = 104
S.FUNDO = 72
S.CENTRO = Vector3.new(248, 13.2, 797.5)
S.PORTA = 22 -- altura livre do lado do pátio

local F = -0.5
local X, Z0, Z1, ALTO, SOBE = 50, 11, 69, S.PORTA, 13
local CHAPA = A.BRANCO:Lerp(World.cinzaClaro, 0.3)
local AZUL = A.AZUL
local PISO = World.cinzaClaro:Lerp(World.quartzo, 0.45)
local SALA = { -49, -26, 12, 34 } -- x0, x1, z0, z1

local function arco(x: number): number
	return ALTO + SOBE * (1 - (x / (X + 1)) ^ 2)
end

local function galpao(o: Kit.Obra)
	local g = o:grupo("Galpao")
	g:caixa("Piso", -X, X, -3, F, Z0, 75.4, PISO, Mat.sidewalk)
	for _, x in { -30, -10, 10, 30 } do
		g:enfeite("Junta", x - 0.08, x + 0.08, F, F + 0.02, Z0 + 1, 75, World.cinza)
	end
	for _, x in { -21, 47 } do
		g:enfeite("Linha", x - 0.25, x + 0.25, F, F + 0.03, 36, 74, World.amarelo)
	end
	g:enfeite("Linha", 12.7, 13.3, F, F + 0.03, 22, 75.3, World.amarelo)
	local porta: Kit.Vao = { -23, -16, F, F + 9 }
	local frente: { Kit.Vao } = { porta, { -46, -40, 4, 9 }, { -36, -30, 4, 9 } }
	local altas: { Kit.Vao } = {}
	for i = 0, 5 do
		table.insert(altas, { -45 + i * 16, -35 + i * 16, 14.5, 19.5 })
	end
	for _, v in altas do
		table.insert(frente, v)
	end
	local lado: { Kit.Vao } = { { 38, 50, 13, 19 }, { 54, 66, 13, 19 }, { 20, 32, 13, 19 } }
	g:parede("x", Z0 + 0.5, -X, X, F, ALTO, 1, CHAPA, frente, A.BRANCO)
	g:parede("z", -X + 0.5, Z0 + 1, Z1, F, ALTO, 1, CHAPA, lado, A.BRANCO)
	g:parede("z", X - 0.5, Z0 + 1, Z1, F, ALTO, 1, A.BRANCO, lado, CHAPA)
	I.nervuras(g, "x", Z0 + 0.5, -1, { -X, X, 3.4, ALTO }, frente, 2.5, CHAPA:Lerp(World.cinza, 0.18))
	I.nervuras(g, "z", -X + 0.5, -1, { Z0, Z1, 3.4, ALTO }, lado, 2.9, CHAPA:Lerp(World.cinza, 0.18))
	I.nervuras(g, "z", X - 0.5, 1, { Z0, Z1, 3.4, ALTO }, lado, 2.9, CHAPA:Lerp(World.cinza, 0.18))
	I.faixa(g, "x", Z0 + 0.5, -1, { -X - 0.4, X + 0.4, -1, 3.4 }, frente, AZUL)
	I.faixa(g, "z", -X + 0.5, -1, { Z0, Z1, -1, 3.4 }, lado, AZUL)
	I.faixa(g, "z", X - 0.5, 1, { Z0, Z1, -1, 3.4 }, lado, AZUL)
	for i = 2, #frente do
		M.vidraca(g, "x", Z0 + 0.5, frente[i], 3.4)
	end
	for _, x in { -X + 0.5, X - 0.5 } do
		for _, v in lado do
			M.vidraca(g, "z", x, v, 4)
		end
	end
	M.portaDeVidro(g, "x", Z0 + 0.5, porta)
	g:caixa("Marquise", -25, -14, F + 10, F + 10.4, Z0 - 4.4, Z0, AZUL)
	g:letreiroGrande("HANGAR DOS PILOTOS", 16, 9.4, Z0 - 0.5, 44, 4.4, AZUL, World.branco)
	-- telhado em arco, com a testeira das duas pontas
	local n = 12
	for i = 0, n - 1 do
		local a, b = -X - 1 + (2 * X + 2) * i / n, -X - 1 + (2 * X + 2) * (i + 1) / n
		local zm = (Z0 + Z1) / 2
		local p, q = Vector3.new(a, arco(a) + 0.3, zm), Vector3.new(b, arco(b) + 0.3, zm)
		local u = (q - p).Unit * 0.15
		I.viga(g, "Telhado", p - u, q + u, Z1 - Z0 + 4, 0.6, if i % 4 == 3 then World.cinzaClaro else A.METAL)
		for z = Z0 + 1.7, Z1 - 1, 10.8 do
			local d = Vector3.new(0, -1.35, z - zm)
			g:barra("Arco", p + d, q + d, 0.8, 1.4, AZUL)
		end
		for _, z in { Z0 + 0.5, Z1 - 0.6 } do
			A.chapa(g, "Oitao", {
				Vector3.new(a, ALTO, z),
				Vector3.new(b, ALTO, z),
				Vector3.new(b, arco(b) + 0.2, z),
				Vector3.new(a, arco(a) + 0.2, z),
			}, 0.8, CHAPA)
		end
	end
	for z = Z0 + 1.7, Z1 - 1, 10.8 do
		for _, s in { -1, 1 } do
			g:caixa("Pilar", s * (X - 1.4) - 0.5, s * (X - 1.4) + 0.5, F, ALTO, z - 0.5, z + 0.5, AZUL)
		end
	end
	-- portas de correr, abertas, uma atrás da outra em cada ponta
	g:enfeite("Trilho", -X, X, ALTO - 0.6, ALTO + 0.4, Z1 - 1.6, Z1 + 2.4, AZUL)
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local a, b = P.lados(s, 39 + k, X)
			local z = Z1 - 0.8 + k * 1.3
			g:caixa("Folha", a, b, F + 0.1, ALTO - 0.6, z, z + 0.7, CHAPA)
			for i = 0, 4 do
				local x = a + (b - a) * i / 4
				g:enfeite("Nervura", x - 0.2, x + 0.2, F + 0.1, ALTO - 0.6, z + 0.7, z + 0.9, A.METAL)
			end
		end
	end
	for _, x in { -25, 10, 34 } do
		for _, z in { 27, 53 } do
			local y = arco(x) - 4
			g:enfeite("Cabo", x - 0.06, x + 0.06, y, arco(x), z - 0.06, z + 0.06, A.ESCURO)
			g:luminaria(x, y, z, 3.4, 3.4, 40, 0.24, true)
		end
	end
end

-- Sala dos pilotos: um andar só, com vidro para o hangar.
local function sala(o: Kit.Obra)
	local g = o:grupo("SalaDosPilotos")
	local x0, x1, z0, z1 = SALA[1], SALA[2], SALA[3], SALA[4]
	local y, teto = F, 10.4
	g:enfeite("Piso", x0, x1, y, y + 0.08, z0, z1, World.betula:Lerp(World.abeto, 0.3), Mat.boardwalk)
	local porta: Kit.Vao = { 27, 31, y, y + 8.4 }
	local v: Kit.Vao = { 13.5, 24.5, y + 3, y + 8.4 }
	g:parede("z", x1, z0, z1, y, teto, 0.6, A.BRANCO, { porta, v }, AZUL)
	M.vidraca(g, "z", x1, v, 4)
	g:portaNoVao("z", x1, porta, A.METAL, A.METAL, true, true)
	local w: Kit.Vao = { -46, -32, y + 3, y + 8.4 }
	g:parede("x", z1, x0, x1 + 0.3, y, teto, 0.6, A.BRANCO, { w }, AZUL)
	M.vidraca(g, "x", z1, w, 4)
	g:caixa("Teto", x0, x1 + 0.6, teto, teto + 0.6, z0, z1 + 0.6, A.BRANCO)
	g:guarda("z", x1, z0 + 0.4, z1, teto + 0.6, AZUL)
	g:guarda("x", z1, x0 + 0.4, x1, teto + 0.6, AZUL)
	local b = em(g, -34, y, 24, 90)
	H.balcao(b, 7, 1, AZUL)
	Moveis.cadeira(em(b, 0, 0, 3, 180), World.azul)
	b:ponto("balcao_dos_pilotos", 0, 3.2, -3.4, 180)
	H.vestiario(em(g, -42, y, z1 - 1.6), 5, AZUL, A.METAL)
	g:ponto("vestiario_dos_pilotos", -42, 3, z1 - 5, 180)
	Moveis.sofa(em(g, -46.6, y, 23, -90), 8, World.azul:Lerp(World.cinza, 0.4))
	Moveis.mesaDeCentro(em(g, -42.4, y, 23, 90), 5, 2.4)
	Moveis.planta(em(g, -47, y, 29), 5)
	Moveis.planta(em(g, -28, y, 14.4), 5)
	-- mapa de voo na parede da frente
	local m = em(g, -38, 0, z0 + 0.4, 180)
	m:enfeite("Mapa", -1.8, 1.8, 3.4, 9, -0.2, 0, World.ciano:Lerp(World.branco, 0.45))
	for _, q in { { -0.8, 4.6 }, { 0.5, 6.2 }, { -0.3, 7.8 } } do
		m:enfeite("Ilha", q[1] - 0.5, q[1] + 0.6, q[2] - 0.3, q[2] + 0.4, -0.26, -0.2, World.folha)
	end
	m:barra("Rota", Vector3.new(-0.7, 4.7, -0.3), Vector3.new(0.4, 7.7, -0.3), 0.12, 0.05, World.vermelho)
	g:luminaria(-43, teto, 22, 2.4, 2.4, 18, 0.24)
	g:luminaria(-31, teto, 22, 2.4, 2.4, 18, 0.24)
end

local function oficina(o: Kit.Obra)
	local g = o:grupo("Manutencao")
	A.monomotor(em(g, -2, F, 49, 180), World.vermelho)
	-- capô aberto: caixa de ferramentas, escada e lona no chão
	g:enfeite("Lona", -7, 3, F, F + 0.04, 53, 63, World.azul:Lerp(World.cinza, 0.5), Enum.Material.Fabric)
	local e = em(g, -7, F, 57, 70)
	for i = 0, 3 do
		e:caixa("Escada", -1.2, 1.2, i * 1.1 + 0.8, i * 1.1 + 1.1, -0.4 + i * 0.7, 0.5 + i * 0.7, World.amarelo)
	end
	for _, x in { -1.2, 1.2 } do
		e:barra("Escada", Vector3.new(x, 0, -0.6), Vector3.new(x, 4.6, 2.4), 0.2, 0.3, World.amarelo)
		e:barra("Escada", Vector3.new(x, 4.4, 2.4), Vector3.new(x, 0, 3.2), 0.2, 0.3, World.amarelo)
	end
	local c = em(g, 4.4, F, 58, 30)
	c:caixa("Carrinho", -1.5, 1.5, 0.5, 3.6, -0.9, 0.9, World.vermelho)
	for i = 0, 3 do
		c:enfeite("Gaveta", -1.3, 1.3, 0.8 + i * 0.7, 1.35 + i * 0.7, -1, -0.9, A.METAL)
	end
	g:ponto("manutencao_de_aviao", -2, 3, 62, 0)
	-- parede do fundo: bancadas, prateleiras e tambores
	for _, x in { -6, 6 } do
		Q.bancada(em(g, x, F, 12.2, 180), 9, A.AZUL)
	end
	for i, q in { { 20, "papelao" }, { 25, "tambor" }, { 30, "papelao" } } do
		Q.carga(em(g, q[1] :: number, F, 15.4), q[2] :: string, 4, i)
	end
	-- motor num cavalete
	local m = em(g, 40, F, 18, 40)
	m:caixa("Cavalete", -2.4, 2.4, 0.4, 0.9, -2.6, 2.6, World.amarelo)
	for _, s in { -2, 2 } do
		m:caixa("Cavalete", s - 0.2, s + 0.2, 0.9, 3.6, -0.3, 0.3, World.amarelo)
	end
	m:disco("Motor", 0, 3.9, 0, 3.4, 5.4, A.METAL, true)
	m:disco("Motor", 0, 3.9, -2.9, 3, 0.6, World.preto)
	m:disco("Motor", 0, 3.9, 3.1, 2.2, 1.6, A.ESCURO)
	for i, q in { { 44, 30 }, { 44, 33 }, { 41.6, 31.4 } } do
		local t = em(g, q[1], F, q[2])
		t:coluna("Tambor", 0, 0, 0, 3.4, 2.4, if i == 2 then World.vermelho else AZUL)
		t:coluna("Tambor", 0, 0, 1.6, 1.8, 2.5, A.ESCURO, false)
	end
	A.bagagem(em(g, 44, F, 42, 10), 0)
	I.extintor(em(g, 15, F, Z0 + 1.2, 180))
	A.cone(em(g, 14, F, 66))
	A.cone(em(g, -18, F, 66))
	-- lugar livre para o avião de um jogador
	g:ponto("vaga_do_hangar", 30, 3, 50, 180)
end

local function fora(o: Kit.Obra)
	local g = o:grupo("Frente")
	g:caixa("Caminho", -24.5, -14.5, -1.4, 0.06, -4, Z0, World.pedra:Lerp(World.quartzo, 0.4), Mat.plaza)
	g:caixa("Degrau", -23.5, -15.5, -1.4, -0.2, Z0 - 0.1, Z0 + 0.2, World.pedra)
	for _, q in { { -51.6, -25 }, { -14, 51.6 } } do
		PatioPecas.gramado(g, q[1], q[2], -3.6, Z0 - 0.8) -- encosta na calçada
		PatioPecas.cerca(g, q[1] + 1, q[2] - 1, 1, 2.2)
	end
	for i, x in { -46, -33, 0, 16, 32, 46 } do
		Moveis.arvore(em(g, x, 0.35, 5.4, i * 43), 12 + i % 2 * 2, 7)
	end
	Moveis.poste(em(g, -27, 0.35, 4), 10)
	Moveis.poste(em(g, -11.6, 0.35, 4), 10)
	Moveis.bancoDePraca(em(g, -30, 0.35, 7.4))
	for _, s in { -1, 1 } do
		I.alambrado(g, Vector3.new(s * 52, 0.1, 5), Vector3.new(s * 52, 0.1, 12), 9)
		I.alambrado(g, Vector3.new(s * 50, 0.1, 12), Vector3.new(s * 52, 0.1, 12), 9)
	end
	-- arandelas do lado do pátio
	for _, x in { -44, -15, 15, 44 } do
		local l = g:enfeite("Lampada", x - 1.4, x + 1.4, ALTO + 1.4, ALTO + 1.8, Z1 + 0.6, Z1 + 1.8, World.quartzo)
		PatioPecas.luz(l, 36, 0.6)
	end
	PatioPecas.noite(g)
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -S.FUNDO / 2))
	galpao(o)
	sala(o)
	oficina(o)
	fora(o)
end

S.INICIO = Vector3.new(-19, 0.1, -2)
S.LIMITES = { -51, 51, -4, 75 }
function S.alvos(): { [string]: Vector3 }
	return {
		galpao = Vector3.new(-19, F, 30),
		sala = Vector3.new(-29, F, 29),
		balcao = Vector3.new(-39, F, 26),
		aviao = Vector3.new(-2, F, 64),
		bancada = Vector3.new(0, F, 19),
		vaga = Vector3.new(30, F, 50),
		patio = Vector3.new(0, F, 74),
	}
end

function S.planta(): any
	return {
		construir = S.construir,
		semChao = true,
		natural = true,
		altura = S.CENTRO.Y,
		faixa = { -12, 16 },
		alem = { { -52, 52, -36, 40 } },
		terreno = function(_x: number, z: number): (number?, Enum.Material)
			return if z > -26 then -1.8 else -0.6, Enum.Material.Ground
		end,
	}
end

return S
