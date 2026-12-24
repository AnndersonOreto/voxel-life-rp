--!strict
-- Casco das empresas com pátio (VOX-31): paredes com base de outra cor, porta de vidro, portão
-- de carga, telhado (serra, arco, duas águas ou plano), escritório do dono e, na frente, duas
-- vagas e a entrada do caminhão. O que muda de uma para a outra está em Empresas.FICHAS.
--
-- Coordenadas: z = 0 na beira do lote (a calçada da rua em -Z), +z para os fundos; x = 0 no
-- meio. As medidas da ficha são do lado "normal"; `s = -1` espelha a empresa inteira.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Praca = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em
local EIXO_Z = Vector3.new(0, 0, 1)

local E = {}

E.PISO = 0.06
E.INTERNA = World.quartzo:Lerp(World.cinzaClaro, 0.38)
E.ESCURO = World.preto:Lerp(World.cinza, 0.45)
E.ACO = World.cinzaClaro:Lerp(World.quartzo, 0.3)
E.PORTA = 8.8 -- altura da porta
E.PORTAO = 11.6 -- altura do portão de carga

export type Ficha = {
	nome: string,
	s: number, -- 1 ou -1 (espelhada)
	largura: number, -- do lote
	fundo: number, -- do lote
	x: number, -- meia largura do prédio
	z0: number, -- frente do prédio (o recuo)
	z1: number, -- fundos do prédio
	alto: number, -- pé-direito
	calcada: number, -- da beira do lote ao meio-fio
	porta: { number }, -- x0, x1
	carga: { { number } }, -- portões: x0, x1
	vagas: { number }, -- meio de cada vaga
	escritorio: { number }, -- x0, x1, fundo da sala
	vidros: { Kit.Vao }, -- vitrines da frente
	altas: { Kit.Vao }?, -- janelas altas da frente
	parede: Color3,
	base: Color3,
	detalhe: Color3,
	piso: Color3,
	telhado: string,
	placa: { number }, -- x, y, largura, altura
	corDaPlaca: Color3,
}

local PISO = E.PISO

-- Vão do lado certo (espelhado ou não).
local function vao(f: Ficha, a: number, b: number, y0: number, y1: number): Kit.Vao
	local x0, x1 = P.lados(f.s, a, b)
	return { x0, x1, y0, y1 }
end
E.vao = vao

local function porCaixa(
	o: Kit.Obra,
	nome: string,
	tamanho: Vector3,
	cf: CFrame,
	cor: Color3,
	material: Enum.Material?
): Part
	return Pecas.nova(o.pai, nome, tamanho, o.cf * cf, cor, material or Mat.built, true)
end

---------------------------------------------------------------------------------------------
-- Telhados: começam em y (topo da laje)

local TELHADOS: { [string]: (Kit.Obra, Ficha, number) -> () } = {}

-- Dentes de serra, com vidro no lado em pé: a cara das fábricas antigas.
function TELHADOS.serra(o: Kit.Obra, f: Ficha, y: number)
	local n = math.max(3, math.floor(f.x * 2 / 11.5 + 0.5))
	local w = f.x * 2 / n
	local meio, fundo = (f.z0 + f.z1) / 2, f.z1 - f.z0
	for i = 0, n - 1 do
		local x0 = -f.x + i * w
		Pecas.cunha(
			o.pai,
			"Dente",
			Vector3.new(fundo, 5, w - 0.4),
			o.cf * CFrame.new(x0 + w / 2 - 0.2, y + 2.5, meio) * CFrame.Angles(0, math.pi / 2, 0),
			f.parede,
			Mat.built,
			true
		)
		local d = Vector3.new(w - 0.4, 5, 0)
		local a = Vector3.new(x0 + w / 2 - 0.2, y + 2.65, meio)
		porCaixa(
			o,
			"Telha",
			Vector3.new(d.Magnitude + 0.4, 0.3, fundo + 1),
			CFrame.fromMatrix(a, d.Unit, EIXO_Z:Cross(d.Unit)),
			World.cinza
		)
		o:enfeite(
			"Vidro",
			x0 + w - 0.4,
			x0 + w - 0.2,
			y + 0.4,
			y + 4.6,
			f.z0 + 0.6,
			f.z1 - 0.6,
			World.azulClaro,
			Mat.glass
		)
	end
end

-- Arco baixo de chapa, com as pontas fechadas.
function TELHADOS.arco(o: Kit.Obra, f: Ficha, y: number)
	local n, alt = 10, 6.4
	local meio, fundo = (f.z0 + f.z1) / 2, f.z1 - f.z0
	local r = (f.x * f.x + alt * alt) / (2 * alt)
	local function altura(x: number): number
		return math.sqrt(math.max(r * r - x * x, 0)) - (r - alt)
	end
	for i = 0, n - 1 do
		local xa, xb = -f.x + f.x * 2 * i / n, -f.x + f.x * 2 * (i + 1) / n
		local a, b = Vector3.new(xa, y + altura(xa), meio), Vector3.new(xb, y + altura(xb), meio)
		local d = b - a
		porCaixa(
			o,
			"Telha",
			Vector3.new(d.Magnitude + 0.25, 0.35, fundo + 1.4),
			CFrame.fromMatrix((a + b) / 2 + Vector3.yAxis * 0.15, d.Unit, EIXO_Z:Cross(d.Unit)),
			if i % 2 == 0 then f.detalhe else f.detalhe:Lerp(World.cinza, 0.12)
		)
		local baixo, sobe = math.min(a.Y, b.Y), math.abs(b.Y - a.Y)
		local lado = if b.Y > a.Y then 1 else -1
		for _, z in { f.z0 + 0.5, f.z1 - 0.5 } do
			if baixo > y + 0.05 then
				o:caixa("Empena", xa, xb, y, baixo, z - 0.5, z + 0.5, f.parede)
			end
			local cf = CFrame.fromMatrix(
				Vector3.new((xa + xb) / 2, baixo + sobe / 2, z),
				Vector3.new(0, 0, -lado),
				Vector3.yAxis,
				Vector3.new(lado, 0, 0)
			)
			Pecas.cunha(o.pai, "Empena", Vector3.new(1, sobe, xb - xa), o.cf * cf, f.parede, Mat.built, true)
		end
	end
end

-- Duas águas, com a cumeeira da frente para os fundos.
function TELHADOS.agua(o: Kit.Obra, f: Ficha, y: number)
	local alt = f.x * 0.34
	for _, z in { f.z0, f.z1 - 1 } do
		o:frontao(-f.x, f.x, y, y + alt, z, z + 1, f.parede)
	end
	for _, s in { -1, 1 } do
		local a, b = Vector3.new(s * (f.x + 1.4), y - 0.4, 0), Vector3.new(0, y + alt + 0.1, 0)
		local d = (b - a) * -s -- sempre para +x
		porCaixa(
			o,
			"Telhado",
			Vector3.new(d.Magnitude, 0.5, f.z1 - f.z0 + 2.4),
			CFrame.fromMatrix((a + b) / 2 + Vector3.zAxis * (f.z0 + f.z1) / 2, d.Unit, EIXO_Z:Cross(d.Unit)),
			f.detalhe
		)
	end
	o:caixa("Cumeeira", -0.7, 0.7, y + alt - 0.1, y + alt + 0.6, f.z0 - 1.3, f.z1 + 1.3, f.base)
	for i = 1, 2 do
		local z = f.z0 + (f.z1 - f.z0) * i / 3
		o:coluna("Exaustor", 0, z, y + alt, y + alt + 2, 2.6, World.cinzaClaro, false)
		o:coluna("Exaustor", 0, z, y + alt + 2, y + alt + 2.5, 3.6, World.cinza, false)
	end
end

function TELHADOS.plano(o: Kit.Obra, f: Ficha, y: number)
	local x = f.x
	for _, z in { f.z0, f.z1 - 1 } do
		o:caixa("Platibanda", -x, x, y, y + 2.4, z, z + 1, f.parede)
	end
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, x - 1, x)
		o:caixa("Platibanda", a, b, y, y + 2.4, f.z0 + 1, f.z1 - 1, f.parede)
	end
	o:enfeite("Rufo", -x - 0.25, x + 0.25, y + 2.4, y + 2.8, f.z0 - 0.25, f.z0 + 1.2, f.detalhe)
	for i = 0, 2 do
		local z = f.z0 + (f.z1 - f.z0) * (0.35 + i * 0.22)
		local xa = (if i % 2 == 0 then -1 else 1) * x * 0.42
		o:caixa("ArCondicionado", xa - 2.6, xa + 2.6, y, y + 3, z - 1.9, z + 1.9, World.quartzo)
		o:coluna("Ventilador", xa, z, y + 3, y + 3.2, 3, World.cinza, false)
	end
end

---------------------------------------------------------------------------------------------

local function paredes(o: Kit.Obra, f: Ficha)
	local x, z0, z1 = f.x, f.z0, f.z1
	local porta = vao(f, f.porta[1], f.porta[2], PISO, PISO + E.PORTA)
	local frente: { Kit.Vao } = { porta }
	for _, q in f.carga do
		table.insert(frente, vao(f, q[1], q[2], PISO, PISO + E.PORTAO))
	end
	for _, v in f.vidros do
		local w = vao(f, v[1], v[2], v[3], v[4])
		table.insert(frente, w)
		M.vidraca(o, "x", z0 + 0.5, w, 4.4)
		o:enfeite("Peitoril", w[1] - 0.4, w[2] + 0.4, w[3] - 0.5, w[3], z0 - 0.4, z0 + 0.4, f.detalhe)
	end
	for _, v in f.altas or {} do
		local w = vao(f, v[1], v[2], v[3], v[4])
		table.insert(frente, w)
		M.vidraca(o, "x", z0 + 0.5, w, 3.4)
	end
	for _, q in { { PISO, 3.6, f.base }, { 3.6, f.alto, f.parede } } do
		local a, b, cor = q[1] :: number, q[2] :: number, q[3] :: Color3
		o:parede("x", z0 + 0.5, -x, x, a, b, 1, cor, frente, E.INTERNA)
		o:parede("x", z1 - 0.5, -x, x, a, b, 1, E.INTERNA, nil, cor)
		o:parede("z", -x + 0.5, z0 + 1, z1 - 1, a, b, 1, cor, nil, E.INTERNA)
		o:parede("z", x - 0.5, z0 + 1, z1 - 1, a, b, 1, E.INTERNA, nil, cor)
	end
	M.portaDeVidro(o, "x", z0 + 0.5, porta)
	-- marquise da porta, com lâmpada
	local pm = (porta[1] + porta[2]) / 2
	o:caixa("Marquise", pm - 4.4, pm + 4.4, 9.9, 10.5, z0 - 3.4, z0, f.detalhe)
	local noite = o:grupo("LuzDaFrente")
	PatioPecas.luz(noite:enfeite("Lampada", pm - 1.2, pm + 1.2, 9.78, 9.9, z0 - 2.4, z0 - 1.4, World.betula), 18, 0.5)
	for _, q in f.carga do
		local v = vao(f, q[1], q[2], PISO, PISO + E.PORTAO)
		local m = (v[1] + v[2]) / 2
		-- portão de enrolar, aberto: tambor em cima, trilhos e protetores
		o:caixa("Tambor", v[1] - 0.6, v[2] + 0.6, v[4], v[4] + 1.8, z0 + 1, z0 + 2.8, World.cinza)
		for i = 0, 2 do
			o:enfeite("Portao", v[1], v[2], v[4] - 0.4 - i * 0.45, v[4] - i * 0.45, z0 + 0.3, z0 + 0.6, E.ACO)
		end
		for _, a in { v[1], v[2] } do
			o:enfeite("Trilho", a - 0.3, a + 0.3, PISO, v[4], z0 - 0.15, z0 + 1.2, World.cinza)
			local lado = if a == v[1] then -1 else 1
			o:coluna("Protetor", a + lado * 0.9, z0 - 1.2, 0, 3.4, 0.8, World.amarelo)
			o:coluna("Protetor", a + lado * 0.9, z0 - 1.2, 2.2, 2.8, 0.86, E.ESCURO, false)
		end
		PatioPecas.luz(
			noite:enfeite("Lampada", m - 1.6, m + 1.6, v[4] + 1.4, v[4] + 1.9, z0 - 0.8, z0, World.betula),
			24,
			0.6
		)
	end
	PatioPecas.noite(noite)
end

-- Tesouras de aço e luminárias.
local function forro(o: Kit.Obra, f: Ficha)
	local x, y = f.x - 1, f.alto
	o:caixa("Laje", -f.x, f.x, y, y + 0.6, f.z0, f.z1, E.INTERNA)
	local n = math.max(2, math.floor((f.z1 - f.z0) / 11))
	local passo = (f.z1 - f.z0) / n
	for i = 1, n - 1 do
		local z = f.z0 + i * passo
		o:enfeite("Tesoura", -x, x, y - 0.35, y, z - 0.3, z + 0.3, World.cinza)
		o:enfeite("Tesoura", -x, x, y - 1.9, y - 1.6, z - 0.2, z + 0.2, World.cinza)
		local k = math.floor(x * 2 / 6)
		local w = x * 2 / k
		for j = 0, k - 1 do
			local a, b = -x + j * w, -x + (j + 1) * w
			local ya, yb = y - 0.3, y - 1.7
			if j % 2 == 1 then
				ya, yb = yb, ya
			end
			o:barra("Tesoura", Vector3.new(a, ya, z), Vector3.new(b, yb, z), 0.2, 0.2, World.cinza)
		end
	end
	for i = 0, n - 1 do
		for _, a in { -0.55, 0.55 } do
			o:luminaria(f.x * a, y - 0.6, f.z0 + (i + 0.5) * passo, 7, 1, 30, 0.34, true)
		end
	end
end

-- Escritório do dono, na frente, com janela para o salão.
local function escritorio(o: Kit.Obra, f: Ficha)
	local g = o:grupo("Escritorio")
	local a, b, d = f.escritorio[1], f.escritorio[2], f.escritorio[3]
	local x0, x1 = P.lados(f.s, a, b)
	local z0, z1 = f.z0 + 1, f.z0 + 1 + d
	local alto = 10.4
	local pos = f.s * b -- parede do corredor de entrada
	local porta = { z0 + d - 4.6, z0 + d - 1, PISO, PISO + 8.2 }
	local visor = { z0 + 1.2, z0 + d - 6, 4, 8.4 }
	g:parede("z", pos, z0, z1, PISO, alto, 0.6, E.INTERNA, { porta, visor })
	g:portaNoVao("z", pos, porta, M.MADEIRA, World.cinza, false, true)
	M.vidraca(g, "z", pos, visor, 3)
	local fundos = { x0 + 2, x1 - 2, 4, 8.4 }
	g:parede("x", z1 + 0.3, x0 - 0.3, x1 + 0.3, PISO, alto, 0.6, E.INTERNA, { fundos })
	M.vidraca(g, "x", z1 + 0.3, fundos, 3.6)
	g:caixa("Teto", x0 - 0.3, x1 + 0.3, alto, alto + 0.5, z0, z1 + 0.6, World.quartzo)
	g:enfeite("Piso", x0, x1, PISO, PISO + 0.05, z0, z1, World.carvalho, Mat.boardwalk)
	-- mesa do dono com o painel da empresa, visitas, arquivo e planta
	local dentro = math.min(d - 3, 5)
	Moveis.escrivaninha(em(g, f.s * (a + 6.4), PISO, z0 + dentro, 0), math.min(7.4, b - a - 5.5), World.abeto)
	Moveis.cadeira(em(g, f.s * (a + 6.4), PISO, z0 + dentro + 2.8, 0), f.corDaPlaca)
	Moveis.cadeira(em(g, f.s * (a + 5), PISO, z0 + dentro - 3, 180), World.cinza)
	Moveis.arquivo(em(g, f.s * (a + 1.5), PISO, z1 - 2.8, -90 * f.s), 2)
	Moveis.planta(em(g, f.s * (a + 1.8), PISO, z0 + 1.8), 5)
	g:luminaria((x0 + x1) / 2, alto, (z0 + z1) / 2, 4, 1.4, 20, 0.4, true)
	g:ponto("escritorio", f.s * (a + 9.2), PISO + 3, z0 + dentro + 3, 0)
end

-- Moldura listrada no piso: aqui a mercadoria chega.
function E.areaDeEntrega(o: Kit.Obra, x: number, z: number, lx: number, lz: number)
	local g = o:grupo("Entrega")
	local mx, mz = lx / 2, lz / 2
	for _, q in
		{
			{ x - mx, x + mx, z - mz, z - mz + 0.5 },
			{ x - mx, x + mx, z + mz - 0.5, z + mz },
			{ x - mx, x - mx + 0.5, z - mz, z + mz },
			{ x + mx - 0.5, x + mx, z - mz, z + mz },
		}
	do
		g:enfeite("Faixa", q[1], q[2], PISO, PISO + 0.05, q[3], q[4], World.amarelo)
	end
	for i = 0, 3 do
		local xa = x - mx + lx * (i + 0.5) / 4
		Pecas.nova(
			g.pai,
			"Faixa",
			Vector3.new(0.5, 0.04, lz * 0.8),
			g.cf * CFrame.new(xa, PISO + 0.02, z) * CFrame.Angles(0, math.rad(35), 0),
			World.amarelo,
			Mat.built,
			false
		)
	end
	g:ponto("entrega_de_mercadoria", x, PISO + 3, z, 0)
end

local function patio(o: Kit.Obra, f: Ficha)
	local g = o:grupo("Patio")
	local z = f.z0
	-- vagas do dono e dos funcionários
	local menor, maior = math.huge, -math.huge
	for i, v in f.vagas do
		local x = f.s * v
		menor, maior = math.min(menor, x - 4.5), math.max(maior, x + 4.5)
		g:ponto("vaga", x, 3, math.min(z - 8, 8.4), 0):SetAttribute("numero", i)
	end
	PatioPecas.asfalto(g, menor, maior, 0, z - 1.4)
	for i = 0, #f.vagas do
		local x = menor + i * 9
		PatioPecas.linha(g, x - 0.18, x + 0.18, 0.6, z - 1.8)
	end
	for _, v in f.vagas do
		g:caixa("Batente", f.s * v - 2.4, f.s * v + 2.4, 0, 0.6, z - 2.6, z - 2, World.cinzaClaro)
	end
	PatioPecas.entrada(em(g, (menor + maior) / 2, 0, 0), (maior - menor) / 2, f.calcada)
	-- entrada do caminhão, até o portão
	for _, q in f.carga do
		local x0, x1 = P.lados(f.s, q[1] - 0.6, q[2] + 0.6)
		PatioPecas.asfalto(g, x0, x1, 0, z)
		PatioPecas.entrada(em(g, (x0 + x1) / 2, 0, 0), (x1 - x0) / 2, f.calcada)
	end
end

-- Faixa que sobra entre o prédio e a beira do lote: gramado, cerca-viva e árvores.
local function jardins(o: Kit.Obra, f: Ficha)
	local a, b = f.x + 0.6, f.largura / 2
	if b - a < 3 then
		return
	end
	local g = o:grupo("Jardim")
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, a, b)
		PatioPecas.gramado(g, x0, x1, 0.2, f.fundo - 0.2)
		local c0, c1 = P.lados(s, b - 2, b - 0.8)
		PatioPecas.cerca(g, c0, c1, 2, f.fundo - 2)
		for i = 0, 2 do
			local z = f.fundo * (0.24 + i * 0.27)
			Praca.frondosa(em(g, s * (a + 2.4), 0.3, z, i * 40), 7 + i % 2 * 2, 5, World.folha)
		end
	end
end

-- O nome fica num Part só, "LetreiroDaEmpresa": o módulo de empresas troca o texto dele.
local function letreiro(o: Kit.Obra, f: Ficha)
	local p = f.placa
	local parte = o:letreiroGrande(f.nome, f.s * p[1], p[2], f.z0 - 0.3, p[3], p[4], f.corDaPlaca, World.branco)
	parte.Name = "LetreiroDaEmpresa"
	o:enfeite(
		"Moldura",
		f.s * p[1] - p[3] / 2 - 0.4,
		f.s * p[1] + p[3] / 2 + 0.4,
		p[2] - p[4] / 2 - 0.4,
		p[2] + p[4] / 2 + 0.4,
		f.z0 - 0.4,
		f.z0,
		f.detalhe
	)
end

-- Placa de venda em pé, perto da porta: some na compra (grupo AVenda).
function E.vendeSe(o: Kit.Obra)
	local g = o:grupo("AVenda")
	for _, x in { -1.9, 1.9 } do
		g:caixa("Pe", x - 0.15, x + 0.15, 0, 5, -0.15, 0.15, World.abeto)
	end
	g:letreiro("VENDE-SE", 0, 4, -0.1, 4.6, 1.8, World.vermelho, World.branco)
	em(g, 0, 0, 0.1, 180):letreiro("VENDE-SE", 0, 4, 0, 4.6, 1.8, World.vermelho, World.branco)
end

function E.construir(o: Kit.Obra, f: Ficha)
	local p = o:grupo("Predio")
	p:caixa("Base", -f.x - 0.2, f.x + 0.2, -2.4, PISO, f.z0 - 0.2, f.z1 + 0.2, World.cinza)
	p:enfeite("Piso", -f.x + 1, f.x - 1, PISO - 0.02, PISO + 0.02, f.z0 + 1, f.z1 - 1, f.piso, Mat.sidewalk)
	paredes(p, f)
	forro(p, f)
	for _, z in { f.z0, f.z1 } do
		local a, b = if z == f.z0 then z - 0.35 else z, if z == f.z0 then z else z + 0.35
		p:enfeite("Friso", -f.x - 0.3, f.x + 0.3, f.alto - 0.8, f.alto + 0.2, a, b, f.detalhe)
	end
	TELHADOS[f.telhado](o:grupo("Telhado"), f, f.alto + 0.6)
	letreiro(p, f)
	escritorio(o, f)
	patio(o, f)
	jardins(o, f)
	local q = f.carga[1]
	E.areaDeEntrega(o, f.s * (q[1] + q[2]) / 2, f.z0 + 7.5, 9, 8)
	local meio = f.s * (f.porta[1] + f.porta[2]) / 2
	o:ponto("empresa", meio, 3, f.z0 - 5, 180)
	E.vendeSe(em(o, f.s * (f.porta[2] + 3.4), 0, 3.4))
	local flor = math.min(6, f.carga[1][1] - f.porta[2] - 4)
	U.floreira(em(o, f.s * (f.porta[2] + 2.4 + flor / 2), 0, f.z0 - 3.8), flor, Random.new(#f.nome))
end

return E
