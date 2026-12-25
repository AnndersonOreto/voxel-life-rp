--!strict
-- Marina do norte (VOX-27): um galpão de madeira vermelha na prainha em frente à Estação
-- Montanha, com uma vaga na água para a manutenção de um barco. O barco entra pelo mar, por
-- baixo do portão de enrolar, e o guincho o ergue pelas cintas. Em volta da vaga ficam a oficina
-- de motores, a pintura e o balcão. Do lado de fora, um deque leva ao flutuante.
--
-- Coordenadas: z = 0 no alto da escada (a terra em -Z), +z para o mar; +x é o lado da estação.
-- y = 0 é o piso do galpão, na altura fixa Marina.ALTURA; o mar fica em AGUA.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local E = require(script.Parent.EmpresaPecas)
local G = require(script.Parent.MontanhaPecas)
local Ilha = require(script.Parent.Parent.Ilha)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LanchaPecas)
local M = require(script.Parent.MansaoPecas)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local CONCRETO = Mat.sidewalk
local TABUA = Mat.boardwalk
local em = P.em

local Marina = {}

Marina.ALTURA = 5 -- no mundo
Marina.LARGURA = 100
Marina.FUNDO = 130
Marina.VAGA = { -12, 12, 46, 84 } -- a água dentro do galpão: x0, x1, z0, z1

local AGUA = -Marina.ALTURA
local TERRA = 10.1 -- o chão da estação, no alto da escada
local X, Z0, Z1, ALTO, CUMEEIRA = 27, 28, 84, 20, 11
local LEITO = -17 -- fundo da vaga
local ESTACA = -34
local BARCO = { 66, -4.1 } -- z do meio e y da quilha do barco no guincho
local DEQUE = { 27.5, 38, 98 } -- x0, x1, z do fim
local FLUTUANTE = -3.5

local TINTA = World.vermelho:Lerp(World.marrom, 0.42)
local RIPA = TINTA:Lerp(World.preto, 0.2)
local INTERNA = B.CLARA
local TELHA = World.cinza:Lerp(World.preto, 0.3)
local PEDRA = World.cinzaClaro:Lerp(World.cinza, 0.25)
local GUINCHO = World.azul:Lerp(World.preto, 0.15)

local PORTA: Kit.Vao = { -5, 5, 0, 10 }
local PORTAO: Kit.Vao = { -12, 12, 0, 15 }
local VAOS: { [string]: { Kit.Vao } } = {
	frente = { PORTA, { -22, -11, 4, 11 }, { 11, 22, 4, 11 } },
	mar = { PORTAO, { 15.5, 23.5, 5, 12 }, { -23.5, -15.5, 5, 12 } },
	leste = { { 33, 41, 5, 12 }, { 63, 75, 6, 12 } },
	estacao = { { 36, 42, 0, 9 }, { 61, 71, 6, 12 } },
}

local function terreno(x: number, z: number): (number?, Enum.Material, number?)
	local fundo = Ilha.MATERIAIS.fundo.material
	if z >= 42 then
		-- -3: dois studs acima do mar, para a água encher o mesmo voxel que a de fora
		return if math.abs(x) <= 13.5 and z <= 88 then LEITO else nil, fundo, AGUA + 2
	elseif z >= 16 then
		return -1, Ilha.MATERIAIS.areia.material, nil
	elseif math.abs(x) <= 8 then
		-- rente ao patamar; debaixo da escada, a terra fica abaixo dos degraus
		local h = if z < -2 then TERRA - 0.2 else TERRA - (z + 2) / 2 - 2
		return h, Ilha.MATERIAIS.trilha.material, nil
	end
	return nil, fundo, nil
end

-- A trilha de terra da porta da estação até a escada (a altura do chão não muda).
local function esculpir(cf: CFrame, terrain: Terrain)
	local terra = Ilha.MATERIAIS.trilha.material
	local a, b = cf * Vector3.new(4, 0, -9), cf * Vector3.new(66, 0, -9)
	local regiao =
		Region3.new(Vector3.new(math.min(a.X, b.X), 4, a.Z - 12), Vector3.new(math.max(a.X, b.X), 28, a.Z + 12))
			:ExpandToGrid(4)
	local mats, occ = terrain:ReadVoxels(regiao, 4)
	local canto = regiao.CFrame.Position - regiao.Size / 2
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local p = cf:PointToObjectSpace(canto + Vector3.new(i - 0.5, 0, k - 0.5) * 4)
			if math.abs(p.Z + 5 + math.noise(p.X / 14, 2.7) * 3) > 4.6 then
				continue
			end
			for n = mats.Size.Y, 1, -1 do
				local m = mats[i][n][k]
				if occ[i][n][k] > 0 then
					if m == Enum.Material.Grass or m == Enum.Material.LeafyGrass then
						mats[i][n][k] = terra
						if n > 1 then
							mats[i][n - 1][k] = terra
						end
					end
					break
				end
			end
		end
	end
	terrain:WriteVoxels(regiao, 4, mats, occ)
end

function Marina.planta(): any
	return {
		construir = Marina.construir,
		semChao = true,
		natural = true,
		altura = Marina.ALTURA,
		alem = {
			{ -13.5, 13.5, 42 - Marina.FUNDO / 2, 88 - Marina.FUNDO / 2 },
			{
				-30,
				40,
				-8 - Marina.FUNDO / 2,
				30 - Marina.FUNDO / 2,
			},
		},
		terreno = function(x: number, z: number)
			return terreno(x, z + Marina.FUNDO / 2)
		end,
		faixa = { -40, 20 },
		esculpir = function(cf: CFrame, terrain: Terrain)
			esculpir(cf * CFrame.new(0, 0, -Marina.FUNDO / 2), terrain)
		end,
	}
end

---------------------------------------------------------------------------------------------
-- Cais e casca

-- Pneu de defensa pendurado na parede do cais (a parede em +Z).
local function defensa(o: Kit.Obra)
	o:disco("Defensa", 0, 0, -0.35, 2.6, 0.7, World.preto)
	o:disco("Defensa", 0, 0, -0.72, 1.3, 0.1, World.cinza)
	o:enfeite("Corda", -0.1, 0.1, 1.2, 2.9, -0.5, -0.3, B.CORDA)
end

local function cunho(o: Kit.Obra)
	o:caixa("Cunho", -0.35, 0.35, 0, 0.7, -0.35, 0.35, L.ESCURO)
	o:caixa("Cunho", -1, 1, 0.7, 1.1, -0.3, 0.3, L.ESCURO)
end

local function cais(o: Kit.Obra)
	local v = Marina.VAGA
	local f = X + 0.5
	o:caixa("Cais", -f, f, LEITO - 5, 0, Z0 - 0.5, v[3], PEDRA, CONCRETO)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, v[2], f)
		o:caixa("Cais", a, b, LEITO - 5, 0, v[3], Z1 + 0.5, PEDRA, CONCRETO)
		a, b = P.lados(s, v[2], v[2] + 0.7)
		o:enfeite("Faixa", a, b, 0, 0.04, v[3], Z1 - 0.5, World.amarelo)
		-- a linha da maré e as defensas, por dentro e por fora
		a, b = P.lados(s, v[2] - 0.06, v[2])
		o:enfeite("Musgo", a, b, AGUA - 1.5, AGUA + 0.9, v[3], Z1 + 0.5, World.verde:Lerp(World.preto, 0.3))
		a, b = P.lados(s, f, f + 0.06)
		o:enfeite("Musgo", a, b, AGUA - 1.5, AGUA + 0.9, Z0, Z1 + 0.5, World.verde:Lerp(World.preto, 0.3))
		for _, z in { 62, 70, 79 } do
			defensa(em(o, s * v[2], -2.6, z, s * -90 + 180))
		end
		for _, z in { 50, 81 } do
			cunho(em(o, s * 14.4, 0, z, 90))
		end
	end
	-- pátio em frente à porta e a escada até o chão da estação
	o:caixa("Patio", -f, DEQUE[2], -9, 0, 17.5, Z0 - 0.5, PEDRA, CONCRETO)
	o:caixa("Patamar", -6, 6, TERRA - 3, TERRA, -8, -2, PEDRA, CONCRETO)
	o:lance(-6, 6, -2, 18, TERRA, 0, -6, PEDRA)
	for _, x in { -5.6, 5.6 } do
		G.corrimao(o, Vector3.new(x, TERRA, -2), Vector3.new(x, 0, 18), false)
	end
	G.corrimao(o, Vector3.new(-f + 0.4, 0, 18), Vector3.new(-f + 0.4, 0, Z0 - 1), false)
	for _, s in { { -f + 0.4, -6.4 }, { 6.4, DEQUE[2] - 0.4 } } do
		G.corrimao(o, Vector3.new(s[1], 0, 18), Vector3.new(s[2], 0, 18), false)
	end
	-- degraus para sair da água, dentro da vaga
	o:lance(6.8, v[2], v[3], v[3] + 9, 0, AGUA - 3, nil, PEDRA)
	G.corrimao(o, Vector3.new(-v[2] + 0.4, 0, v[3] - 0.4), Vector3.new(6.6, 0, v[3] - 0.4), false)
end

-- Ripas em pé por fora da parede e o rodapé de pedra. `fora`: -1 ou 1, o lado de fora.
local function ripas(o: Kit.Obra, eixo: string, pos: number, fora: number, a: number, b: number, vaos: { Kit.Vao })
	local function por(nome: string, r: Kit.Vao, grossa: number, cor: Color3)
		local c, d = P.lados(fora, 0.5, 0.5 + grossa)
		if eixo == "x" then
			o:enfeite(nome, r[1], r[2], r[3], r[4], pos + c, pos + d, cor)
		else
			o:enfeite(nome, pos + c, pos + d, r[3], r[4], r[1], r[2], cor)
		end
	end
	local n = math.round((b - a) / 2.8)
	for i = 0, n do
		local x = a + (b - a) * i / n
		for _, r in Kit.recortar(x - 0.16, x + 0.16, 2, ALTO, vaos) do
			por("Ripa", r, 0.2, RIPA)
		end
	end
	for _, r in Kit.recortar(a, b, 0, 2, vaos) do
		por("Rodape", r, 0.35, PEDRA:Lerp(World.cinza, 0.4))
	end
end

local function casca(o: Kit.Obra)
	o:parede("x", Z0, -X - 0.5, X + 0.5, 0, ALTO, 1, TINTA, VAOS.frente, INTERNA)
	o:parede("x", Z1, -X - 0.5, X + 0.5, 0, ALTO, 1, INTERNA, VAOS.mar, TINTA)
	o:parede("z", -X, Z0 + 0.5, Z1 - 0.5, 0, ALTO, 1, TINTA, VAOS.leste, INTERNA)
	o:parede("z", X, Z0 + 0.5, Z1 - 0.5, 0, ALTO, 1, INTERNA, VAOS.estacao, TINTA)
	ripas(o, "x", Z0, -1, -X, X, VAOS.frente)
	ripas(o, "x", Z1, 1, -X, X, VAOS.mar)
	ripas(o, "z", -X, -1, Z0, Z1, VAOS.leste)
	ripas(o, "z", X, 1, Z0, Z1, VAOS.estacao)
	o:portaNoVao("x", Z0, PORTA, World.azul:Lerp(World.preto, 0.35), B.BRANCO, true)
	o:portaNoVao("z", X, VAOS.estacao[1], World.azul:Lerp(World.preto, 0.35), B.BRANCO, true, true)
	for i = 2, 3 do
		o:janela("x", Z0, VAOS.frente[i], B.BRANCO, B.BRANCO)
		o:janela("x", Z1, VAOS.mar[i], B.BRANCO, B.BRANCO)
	end
	for _, v in VAOS.leste do
		o:janela("z", -X, v, B.BRANCO, B.BRANCO)
	end
	o:janela("z", X, VAOS.estacao[2], B.BRANCO, B.BRANCO)
	for _, x in { -X - 0.8, X } do
		for _, z in { Z0 - 0.8, Z1 } do
			o:caixa("Quina", x, x + 0.8, 0, ALTO, z, z + 0.8, B.BRANCO)
		end
	end
	-- portão de enrolar para o mar, aberto
	o:enfeite("Rolo", -13, 13, 15, 18, Z1 - 2.8, Z1 - 0.5, World.cinza)
	for i = 0, 2 do
		o:enfeite("Lamina", -12, 12, 13.2 + i * 0.6, 13.7 + i * 0.6, Z1 - 0.2, Z1 + 0.2, World.cinzaClaro)
	end
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 11.6, 12.4)
		o:caixa("Trilho", a, b, 0, 15, Z1 - 0.7, Z1 + 0.8, B.BRANCO)
	end
	o:enfeite("Verga", -12.8, 12.8, 15, 16, Z1 + 0.4, Z1 + 0.9, B.BRANCO)
	-- telhado com a cumeeira para o mar: a obra gira, x dela corre em -z
	local t = o:em(CFrame.Angles(0, math.pi / 2, 0))
	B.duasAguas(t, { -Z1 - 0.5, -Z0 + 0.5, -X - 0.5, X + 0.5 }, ALTO, CUMEEIRA, 2.4, TELHA, TINTA)
	local cai = CUMEEIRA / (X + 0.5)
	for _, s in { -1, 1 } do
		local fora = X + 2.9
		for z = Z0 - 2, Z1 + 2, 5 do
			o:barra(
				"Nervura",
				Vector3.new(0, ALTO + CUMEEIRA + 0.6, z),
				Vector3.new(s * fora, ALTO + CUMEEIRA + 0.6 - fora * cai, z),
				0.3,
				0.3,
				TELHA:Lerp(World.preto, 0.25)
			)
		end
		-- tabeiras brancas nas duas pontas
		for _, z in { Z0 - 3, Z1 + 3 } do
			o:barra(
				"Tabeira",
				Vector3.new(0, ALTO + CUMEEIRA + 0.1, z),
				Vector3.new(s * fora, ALTO + CUMEEIRA + 0.1 - fora * cai, z),
				0.4,
				1.1,
				B.BRANCO
			)
		end
	end
	-- tesouras aparentes
	for z = Z0 + 8, Z1 - 8, 10 do
		o:enfeite("Tesoura", -X + 0.5, X - 0.5, ALTO - 0.6, ALTO + 0.3, z - 0.35, z + 0.35, B.VIGA)
		o:enfeite("Tesoura", -0.35, 0.35, ALTO + 0.3, ALTO + CUMEEIRA - 0.3, z - 0.35, z + 0.35, B.VIGA)
		for _, s in { -1, 1 } do
			o:barra(
				"Tesoura",
				Vector3.new(s * 1, ALTO + 0.4, z),
				Vector3.new(s * 13, ALTO + CUMEEIRA * 0.48, z),
				0.6,
				0.6,
				B.VIGA
			)
		end
	end
	local letra = World.azul:Lerp(World.preto, 0.45)
	o:letreiroGrande("MARINA", 0, 15.2, Z0 - 0.75, 20, 4, letra, B.BRANCO)
	em(o, 0, 24, Z1 + 0.5, 180):letreiroGrande("MARINA", 0, 0, -0.1, 20, 4, letra, B.BRANCO)
	for _, x in { -7.4, 7.4 } do
		M.arandela(em(o, x, 8, Z0 - 0.7))
		M.arandela(em(o, x * 1.85, 9, Z1 + 0.8, 180))
	end
end

---------------------------------------------------------------------------------------------
-- Dentro

local function guincho(o: Kit.Obra)
	local z0, z1 = BARCO[1] - 8, BARCO[1] + 6 -- as seções 4 e 2 do casco
	for _, x in { -13.6, 13.6 } do
		for _, z in { 55.5, 74.5 } do
			o:caixa("Poste", x - 0.5, x + 0.5, 0, 15.4, z - 0.5, z + 0.5, GUINCHO)
			o:caixa("Sapata", x - 1, x + 1, 0, 0.4, z - 1, z + 1, L.ESCURO)
		end
		o:caixa("Viga", x - 0.6, x + 0.6, 15.4, 16.6, 53, 77, GUINCHO)
	end
	for i, z in { z0, z1 } do
		o:caixa("Ponte", -14.4, 14.4, 16.6, 17.8, z - 0.6, z + 0.6, World.amarelo)
		for _, x in { -5, 5 } do
			o:enfeite("Talha", x - 1, x + 1, 15.6, 16.6, z - 0.9, z + 0.9, L.ESCURO)
		end
		L.cinta(em(o, 0, 0, z), if i == 1 then 4 else 2, BARCO[2], 15.6)
	end
	-- botoeira pendurada
	o:enfeite("Cabo", 13.9, 14, 5, 15.4, 64.9, 65, World.preto)
	o:enfeite("Botoeira", 13.7, 14.2, 3.8, 5.2, 64.6, 65.3, World.amarelo)
	L.lancha(em(o, 0, BARCO[2], BARCO[1]), B.BRANCO, World.vermelho:Lerp(World.preto, 0.3), World.azul)
	-- prancha para embarcar
	o:caixa("Prancha", 4.6, 12.6, 1.1, 1.4, 69, 71.6, B.CLARA, TABUA)
	o:ponto("vaga_de_manutencao", 15, 3, 62, 90)
end

-- Oficina de motores, no lado leste (-x).
local function motores(o: Kit.Obra)
	E.bancada(em(o, -X + 0.5, 0, 52, -90), 14, World.vermelho)
	o:ponto("bancada", -X + 5.6, 3, 52, 90)
	-- cavalete com os motores de popa
	for i, z in { 63.5, 68.5, 73.5 } do
		local c = em(o, -X + 3, 0, z, -90)
		c:caixa("Suporte", -1.6, 1.6, 4.8, 5.2, -0.4, 0.4, World.cinza)
		for _, x in { -1.4, 1.4 } do
			c:caixa("Suporte", x - 0.2, x + 0.2, 0, 4.8, -0.2, 0.2, World.cinza)
			c:caixa("Suporte", x - 0.2, x + 0.2, 0, 0.3, -1.6, 1.6, World.cinza)
		end
		L.motor(em(c, 0, 5.1, -0.3, 180), ({ World.preto, World.vermelho, World.azul })[i])
	end
	E.compressor(em(o, -X + 3.4, 0, 79.4, -90))
	-- hélices na parede
	for i = 0, 2 do
		L.helice(em(o, -X + 0.8, 14.4, 47 + i * 4.4, -90), 1.5 - i * 0.2)
	end
	-- carrinho de ferramentas
	local k = em(o, -17.6, 0, 60, 20)
	k:caixa("Carrinho", -1.5, 1.5, 0.6, 3.6, -0.9, 0.9, World.vermelho)
	for i = 0, 3 do
		k:enfeite("Gaveta", -1.3, 1.3, 0.9 + i * 0.68, 1.4 + i * 0.68, -1, -0.9, World.cinzaClaro)
	end
	k:enfeite("Tampo", -1.6, 1.6, 3.6, 3.8, -1, 1, L.ESCURO)
	o:enfeite("Mancha", -20, -17, 0, 0.03, 66, 69, World.cinza:Lerp(World.preto, 0.3))
end

-- Casco e pintura, no lado da estação (+x).
local function pintura(o: Kit.Obra)
	local e = em(o, X - 0.5, 0, 52.5, 90)
	for _, x in { -5.8, 5.4 } do
		e:caixa("Estante", x, x + 0.4, 0, 9.4, -2, 0, World.cinza)
	end
	for k = 0, 3 do
		local y = 0.4 + k * 2.7
		e:caixa("Prateleira", -5.8, 5.8, y, y + 0.25, -2, 0, B.VIGA)
		for i = 0, 6 do
			if (i * 3 + k) % 8 ~= 5 then
				local cor = B.VIVAS[(i + k * 3) % #B.VIVAS + 1]
				local x = -4.8 + i * 1.6
				e:coluna("Lata", x, -1, y + 0.25, y + 1.5, 1.15, World.cinzaClaro, false)
				e:coluna("Rotulo", x, -1, y + 0.5, y + 1.2, 1.22, cor, false)
			end
		end
	end
	-- um barco de madeira nos cavaletes, com metade do casco já pintada
	for _, z in { 70, 77.4 } do
		L.cavalete(em(o, 20.6, 0, z), 3, 2.4)
	end
	B.barco(em(o, 20.6, 2.4, 73.6), World.betula:Lerp(World.quartzo, 0.2), World.verde)
	o:enfeite("Lona", 16, 25.4, 0, 0.05, 65, 82, World.azulClaro:Lerp(World.cinzaClaro, 0.4))
	for i = 0, 1 do
		o:coluna("Lata", 16.8, 66.6 + i * 1.6, 0.05, 1.3, 1.2, if i == 0 then World.verde else World.cinzaClaro, false)
	end
end

-- Balcão e espera, na entrada.
local function entrada(o: Kit.Obra)
	local b = em(o, -19.6, 0, 37, -90)
	b:caixa("Balcao", -6.4, 6.4, 0, 3.3, -1, 1, World.azul:Lerp(World.preto, 0.35))
	for i = 0, 7 do
		b:enfeite("Ripa", -6.2 + i * 1.6, -5 + i * 1.6, 0.4, 3, -1.12, -1, B.CLARA)
	end
	b:caixa("Tampo", -6.8, 6.8, 3.3, 3.65, -1.4, 1.2, B.VIGA)
	b:enfeite("Tela", -4.6, -2.6, 4.1, 5.5, 0, 0.2, World.preto)
	b:enfeite("Tela", -3.8, -3.4, 3.65, 4.1, 0, 0.2, World.preto)
	b:ponto("balcao_da_marina", -3, 3, -3.4, 180)
	b:ponto("venda_de_barco", 3, 3, -3.4, 180)
	-- maquetes de barcos no balcão e na prateleira de trás
	local mini = { { World.vermelho, 1.6 }, { World.verde, 4.6 } }
	for _, q in mini do
		local m = em(b, q[2] :: number, 3.65, 0, 90)
		m:enfeite("Maquete", -0.5, 0.5, 0.3, 0.8, -1, 1, q[1] :: Color3)
		m:enfeite("Maquete", -0.3, 0.3, 0.4, 0.8, -1.6, -1, q[1] :: Color3)
		m:enfeite("Maquete", -0.35, 0.35, 0.8, 1.2, -0.3, 0.6, B.BRANCO)
		m:enfeite("Base", -0.2, 0.2, 0, 0.3, -0.7, 0.7, B.VIGA)
	end
	-- espera: banco de madeira, boias e coletes
	local e = em(o, 16.5, 0, Z0 + 2, 180)
	B.assento(e:caixa("Banco", -4.4, 4.4, 1.5, 1.9, -1, 0.8, B.CLARA, TABUA))
	for _, x in { -3.8, 3.8 } do
		e:caixa("Pe", x - 0.3, x + 0.3, 0, 1.5, -0.8, 0.6, B.VIGA)
	end
	local r = em(o, X - 0.5, 0, 31.8, 90)
	r:caixa("Cabideiro", -2.6, 2.6, 7.6, 7.9, -0.7, 0, B.VIGA)
	for i = 0, 2 do
		local x = -1.8 + i * 1.8
		r:enfeite("Colete", x - 0.7, x + 0.7, 4.6, 7.5, -0.75, -0.1, if i == 1 then World.amarelo else World.laranja)
		r:enfeite("Colete", x - 0.7, x + 0.7, 5.6, 6, -0.82, -0.75, B.BRANCO)
	end
	for i = 0, 1 do
		local a = em(o, 24.6, 13.4, Z0 + 0.8)
		a:disco("Boia", -i * 4.4, 0, 0, 3, 0.5, if i == 0 then World.vermelho else World.laranja)
		a:disco("Boia", -i * 4.4, 0, 0.05, 1.6, 0.5, INTERNA)
	end
	-- cordas enroladas perto da vaga
	for i, x in { -14.4, -16.8 } do
		o:coluna("Corda", x, 44.2, 0, 0.7 + i * 0.3, 2, B.CORDA, false)
		o:coluna("Corda", x, 44.2, 0.7 + i * 0.3, 0.75 + i * 0.3, 0.9, B.VIGA, false)
	end
end

local function luzes(o: Kit.Obra)
	for _, x in { -19.5, 19.5 } do
		for _, z in { 37, 55, 74 } do
			o:enfeite("Haste", x - 0.06, x + 0.06, 17, ALTO, z - 0.06, z + 0.06, World.preto)
			o:luminaria(x, 17, z, 2.4, 2.4, 26, 0.4, true)
		end
	end
	o:luminaria(0, ALTO - 0.6, 46, 2, 2, 28, 0.4, true)
end

---------------------------------------------------------------------------------------------
-- Fora

local function deque(o: Kit.Obra)
	local x0, x1, fim = DEQUE[1], DEQUE[2], DEQUE[3]
	o:caixa("Deque", x0, x1, -0.9, 0, Z0 - 0.5, fim, B.DEQUE, TABUA)
	for _, x in { x0 + 0.5, x1 - 0.4 } do
		o:enfeite("Longarina", x - 0.35, x + 0.35, -1.8, -0.9, Z0, fim, B.VIGA)
	end
	for z = 36, fim, 12.4 do
		o:coluna("Estaca", x1 - 0.7, z, ESTACA, 0, 1.4, B.VIGA)
		o:enfeite("Travessa", x0, x1, -2.6, -1.8, z - 0.4, z + 0.4, B.VIGA)
	end
	o:coluna("Estaca", x0 + 1, fim - 0.8, ESTACA, 0, 1.4, B.VIGA)
	G.corrimao(o, Vector3.new(x1 - 0.4, 0, 18), Vector3.new(x1 - 0.4, 0, fim), false)
	G.corrimao(o, Vector3.new(x0 + 0.4, 0, Z1 + 1.4), Vector3.new(x0 + 0.4, 0, fim), false)
	-- descida para o flutuante, com dois barcos amarrados
	o:lance(x0 + 1.4, x1 - 1.4, fim, fim + 7, 0, FLUTUANTE, nil, B.DEQUE)
	o:caixa("Flutuante", x0, x1, AGUA - 0.8, FLUTUANTE, fim + 7, fim + 29, B.DEQUE, TABUA)
	for _, z in { fim + 8.4, fim + 27.6 } do
		for _, x in { x0 - 0.7, x1 + 0.7 } do
			o:coluna("Estaca", x, z, ESTACA, 1.6, 1.2, B.VIGA)
			o:coluna("Topo", x, z, 1.6, 1.9, 1.4, B.BRANCO, false)
		end
	end
	for i, s in { -1, 1 } do
		local x = if s == 1 then x1 else x0
		cunho(em(o, x - s * 1, FLUTUANTE, fim + 18, 90))
		B.barco(em(o, x + s * 4, AGUA - 0.5, fim + 18, 180), if i == 1 then World.azul else World.verde, B.BRANCO)
		o:ponto("atracadouro", x - s * 3, FLUTUANTE + 3, fim + 18, s * -90)
	end
end

-- Luz de entrada do canal: verde de um lado, vermelha do outro.
local function sinal(o: Kit.Obra, cor: Color3)
	local g = o:grupo("Sinal")
	g:caixa("Poste", -0.3, 0.3, 0, 5, -0.3, 0.3, B.BRANCO)
	local l = g:enfeite("Lampada", -0.6, 0.6, 5, 6.2, -0.6, 0.6, cor)
	g:enfeite("Tampa", -0.8, 0.8, 6.2, 6.5, -0.8, 0.8, World.preto)
	PatioPecas.luz(l, 16, 0.6)
	local luz = l:FindFirstChildOfClass("PointLight")
	if luz then
		luz.Color = cor
	end
	PatioPecas.noite(g)
end

local function fora(o: Kit.Obra)
	local s = Random.new(2727)
	sinal(em(o, -14.4, 0, Z1 - 1.6), World.verde)
	sinal(em(o, 14.4, 0, Z1 - 1.6), World.vermelho)
	-- pátio: caixotes, tambores e boias
	for i, q in { { -24, 21, 2.8 }, { -20.8, 20.6, 2.2 }, { -24, 24.4, 2.2 } } do
		local c = em(o, q[1], 0, q[2], i * 9)
		c:caixa("Caixote", -q[3] / 2, q[3] / 2, 0, q[3], -q[3] / 2, q[3] / 2, B.CLARA, Enum.Material.Wood)
		c:enfeite(
			"Cinta",
			-q[3] / 2 - 0.05,
			q[3] / 2 + 0.05,
			q[3] * 0.4,
			q[3] * 0.6,
			-q[3] / 2 - 0.05,
			q[3] / 2 + 0.05,
			B.VIGA
		)
	end
	for i, x in { 16, 18.8 } do
		o:coluna("Tambor", x, 20.4, 0, 3.4, 2.4, if i == 1 then World.azul else World.vermelho)
		o:coluna("Aro", x, 20.4, 1.6, 1.8, 2.5, World.cinza, false)
	end
	for i = 0, 2 do
		B.boiaDoMar(em(o, 23 + i * 2.6, 0.8, 20.2), if i == 1 then World.amarelo else World.laranja)
	end
	B.boiaDoMar(em(o, -18, AGUA, 104), World.vermelho)
	B.boiaDoMar(em(o, 14, AGUA, 108), World.verde)
	-- pedras no pé do cais, gaivotas e plantas
	for _, q in Marina.PEDRAS do
		B.rochedo(em(o, q[1], q[2], q[3]), q[4], s)
	end
	B.gaivota(em(o, DEQUE[2] - 0.4, 3.4, 60, -90))
	B.gaivota(em(o, 0, ALTO + CUMEEIRA + 0.7, 50, 120))
	B.gaivota(em(o, DEQUE[1] - 0.7, 1.9, DEQUE[3] + 27.6, 30))
	for _, q in Marina.PLANTAS do
		local g = em(o, q[1], q[2], q[3])
		if q[4] > 6 then
			G.pinheiro(g, q[4], s)
		else
			MataPecas.arbusto(g, q[4], s)
		end
	end
	for _, q in Marina.LAMPIOES do
		B.lampiao(em(o, q[1], q[2], q[3], 180), 9)
	end
end

-- { x, y, z, tamanho }: as alturas são as do chão da ilha ali.
Marina.PEDRAS = {
	{ -33, -4, 34, 5 },
	{ -31.6, -6.6, 46, 6 },
	{ -36, -1, 24, 3.4 },
	{ 44, -2.8, 32, 4 },
	{ 45, 0.2, 20, 3 },
}
Marina.PLANTAS = {
	{ -16, 5, 0, 26 },
	{ -26, 1.2, 2, 20 },
	{ 18, 7.7, 4, 2.4 },
	{ -11, 4.6, 6, 2.2 },
	{ 30, 7.2, 4, 2 },
	{ 48, 3.4, 8, 22 },
}
Marina.LAMPIOES = {
	{ -9, 10, -5 },
	{ 20, 10, -1 },
	{ 46, 10, -1 },
}

function Marina.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Marina.FUNDO / 2))
	cais(o:grupo("Cais"))
	casca(o:grupo("Casca"))
	guincho(o:grupo("Vaga"))
	motores(o:grupo("Motores"))
	pintura(o:grupo("Pintura"))
	entrada(o:grupo("Entrada"))
	luzes(o:grupo("Luzes"))
	deque(o:grupo("Deque"))
	fora(o:grupo("Fora"))
end

function Marina.alvos(): { [string]: Vector3 }
	return {
		entrada = Vector3.new(0, 0, 34),
		balcao = Vector3.new(-15, 0, 37),
		bancada = Vector3.new(-21, 0, 52),
		motores = Vector3.new(-18, 0, 72),
		guincho = Vector3.new(16, 0, 62),
		pintura = Vector3.new(24.8, 0, 66),
		degraus_da_vaga = Vector3.new(9.4, -5, 52.6),
		deque = Vector3.new(33, 0, 60),
		flutuante = Vector3.new(33, FLUTUANTE, 120),
	}
end

return Marina
