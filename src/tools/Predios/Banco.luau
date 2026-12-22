--!strict
-- Banco (VOX-29): fachada clássica com escadaria, seis colunas e frontão; dentro, saguão com
-- fila e caixas, sala do gerente, arquivo e o cofre com porta redonda.
-- Medidas da planta: 55 x 75 studs. Lote maior: o prédio fica centralizado, encostado na frente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Banco = {}

Banco.LARGURA = 55
Banco.FUNDO = 75

local PAREDE = World.arenito
local INTERNA = World.betula
local PEDRA = World.cinzaClaro
local MADEIRA = World.abeto
local OURO = World.latao
local ACO = World.pedra
local PISO = 2.4 -- piso do banco, acima da calçada
local TETO = PISO + 17
local TOPO = PISO + 21

local function mesa(o: Kit.Obra, x: number, z: number, lx: number, lz: number)
	o:caixa("Mesa", x - lx / 2, x + lx / 2, PISO + 2.6, PISO + 3, z - lz / 2, z + lz / 2, MADEIRA)
	o:caixa(
		"Mesa",
		x - lx / 2 + 0.3,
		x - lx / 2 + 1.5,
		PISO,
		PISO + 2.6,
		z - lz / 2 + 0.3,
		z + lz / 2 - 0.3,
		World.marrom
	)
	o:caixa(
		"Mesa",
		x + lx / 2 - 1.5,
		x + lx / 2 - 0.3,
		PISO,
		PISO + 2.6,
		z - lz / 2 + 0.3,
		z + lz / 2 - 0.3,
		World.marrom
	)
end

-- Cadeira virada para `graus` (0 = para a rua).
local function cadeira(o: Kit.Obra, x: number, z: number, graus: number, cor: Color3)
	local c = o:em(CFrame.new(x, PISO, z) * CFrame.Angles(0, math.rad(graus), 0))
	c:caixa("Cadeira", -1.1, 1.1, 1.4, 1.8, -1.1, 1.1, cor)
	c:caixa("Cadeira", -1.1, 1.1, 1.8, 4.4, 0.8, 1.1, cor)
	c:enfeite("Pe", -0.2, 0.2, 0, 1.4, -0.2, 0.2, World.cinza)
	c:enfeite("Pe", -0.9, 0.9, 0, 0.2, -0.9, 0.9, World.cinza)
end

local function computador(o: Kit.Obra, x: number, z: number, graus: number)
	local c = o:em(CFrame.new(x, PISO + 3, z) * CFrame.Angles(0, math.rad(graus), 0))
	c:enfeite("Tela", -1, 1, 0.5, 1.8, -0.1, 0.1, World.preto)
	c:enfeite("Tela", -0.15, 0.15, 0, 0.6, -0.1, 0.1, World.cinza)
	c:enfeite("Teclado", -0.8, 0.8, 0, 0.1, 0.6, 1.1, World.cinza)
end

local function fora(o: Kit.Obra)
	-- embasamento e escadaria
	o:caixa("Base", -27.5, 27.5, -6, PISO, -33, 37.5, PEDRA)
	o:caixa("Degrau", -23, 23, -2, 0.8, -37.5, -33, PEDRA)
	o:caixa("Degrau", -23, 23, 0.8, 1.6, -36, -33, PEDRA)
	for _, lado in { -1, 1 } do
		o:caixa("Muro", math.min(lado * 23, lado * 27.5), math.max(lado * 23, lado * 27.5), -2, 3.4, -37.5, -33, PAREDE)
		o:coluna("Vaso", lado * 25.2, -35.2, 3.4, 5.4, 2.6, World.terracota)
		o:enfeite("Planta", lado * 25.2 - 1.3, lado * 25.2 + 1.3, 5.2, 7.8, -36.5, -33.9, World.verde)
	end
	-- colunas com base e capitel
	for i = 0, 5 do
		local x = -23.5 + i * 9.4
		o:caixa("BaseDaColuna", x - 1.6, x + 1.6, PISO, PISO + 0.8, -32.6, -29.4, PAREDE)
		o:coluna("Coluna", x, -31, PISO + 0.8, TETO - 1, 2.4, World.branco)
		o:enfeite("Capitel", x - 1.6, x + 1.6, TETO - 1, TETO, -32.6, -29.4, PAREDE)
	end
	-- viga, letreiro e frontão
	o:caixa("Viga", -27.5, 27.5, TETO, TOPO, -33, -27, PAREDE)
	o:enfeite("Friso", -28, 28, TOPO - 0.8, TOPO + 0.2, -33.6, -26, World.branco)
	o:letreiro("BANCO CENTRAL", 0, TETO + 1.7, -33, 30, 2.6, PAREDE, World.azul)
	o:frontao(-27.5, 27.5, TOPO + 0.2, TOPO + 9, -32.4, -27, PAREDE)
	o:frontao(-28.6, 28.6, TOPO + 0.2, TOPO + 9.7, -33.4, -32.4, World.branco)
	o:frontao(-24, 24, TOPO + 1, TOPO + 8, -33.6, -33.4, World.azulClaro)
	o:disco("Brasao", 0, TOPO + 3.7, -33.8, 5, 0.4, OURO)
	o:letreiro("$", 0, TOPO + 3.7, -34, 3, 3.6, OURO, World.azul)
end

local function paredes(o: Kit.Obra)
	-- frente do saguão: porta no meio e duas janelas altas de cada lado
	o:caixa("Parede", -27.5, -21, PISO, TETO, -28, -27, PAREDE)
	o:caixa("Parede", 21, 27.5, PISO, TETO, -28, -27, PAREDE)
	for _, lado in { -1, 1 } do
		local function parede(a: number, b: number, y0: number, y1: number)
			o:caixa("Parede", math.min(lado * a, lado * b), math.max(lado * a, lado * b), y0, y1, -28, -27, PAREDE)
		end
		parede(4, 7, PISO, TETO)
		parede(12, 16, PISO, TETO)
		for _, a in { 7, 16 } do
			parede(a, a + 5, PISO, PISO + 3)
			parede(a, a + 5, PISO + 14, TETO)
			local x0, x1 = math.min(lado * a, lado * (a + 5)), math.max(lado * a, lado * (a + 5))
			o:vidro(x0, x1, PISO + 3, PISO + 14, -27.6, -27.4)
			o:enfeite("Caixilho", (x0 + x1) / 2 - 0.15, (x0 + x1) / 2 + 0.15, PISO + 3, PISO + 14, -27.8, -27.2, OURO)
			o:enfeite("Caixilho", x0, x1, PISO + 10, PISO + 10.3, -27.8, -27.2, OURO)
			o:enfeite("Peitoril", x0 - 0.4, x1 + 0.4, PISO + 2.5, PISO + 3, -28.5, -26.7, World.branco)
		end
	end
	o:caixa("Verga", -4, 4, PISO + 10, TETO, -28, -27, PAREDE)
	o:enfeite("Moldura", -4.8, -4, PISO, PISO + 10.8, -28.4, -26.8, World.azul)
	o:enfeite("Moldura", 4, 4.8, PISO, PISO + 10.8, -28.4, -26.8, World.azul)
	o:enfeite("Moldura", -4, 4, PISO + 10, PISO + 10.8, -28.4, -26.8, World.azul)
	o:porta(-4, -27.5, PISO, 4, 10, 1, 85, World.azul, true)
	o:porta(4, -27.5, PISO, 4, 10, -1, 85, World.azul, true)
	-- lados, fundos e teto
	o:caixa("Parede", -27.5, -26.5, PISO, TETO, -27, 36.5, PAREDE)
	o:caixa("Parede", 26.5, 27.5, PISO, TETO, -27, 36.5, PAREDE)
	o:caixa("Parede", -27.5, 27.5, PISO, TETO, 36.5, 37.5, PAREDE)
	o:caixa("Teto", -27.5, 27.5, TETO, TETO + 1, -27, 37.5, World.quartzo)
	o:caixa("Platibanda", -27.5, -26.5, TETO + 1, TOPO + 1.5, -27, 37.5, PAREDE)
	o:caixa("Platibanda", 26.5, 27.5, TETO + 1, TOPO + 1.5, -27, 37.5, PAREDE)
	o:caixa("Platibanda", -26.5, 26.5, TETO + 1, TOPO + 1.5, 36.5, 37.5, PAREDE)
	o:enfeite("Laje", -26.5, 26.5, TETO + 1, TETO + 1.2, -27, 36.5, World.cinza)
	for _, z in { 0, 20 } do
		o:enfeite("ArCondicionado", -16, -11, TETO + 1, TETO + 4.4, z - 2, z + 2, World.branco)
		o:coluna("Ventilador", -13.5, z, TETO + 4.4, TETO + 4.6, 3, World.cinza, false)
	end
end

local function saguao(o: Kit.Obra)
	-- piso claro com tapete azul até os caixas; lambri de madeira nas paredes
	o:enfeite("Piso", -26.5, 26.5, PISO, PISO + 0.05, -27, 9, World.cinzaClaro)
	o:enfeite("Lambri", -26.5, -26.3, PISO, PISO + 4, -27, 9, MADEIRA)
	o:enfeite("Lambri", 26.3, 26.5, PISO, PISO + 4, -27, 9, MADEIRA)
	o:enfeite("Forro", -26.5, -26.4, PISO + 4, TETO, -27, 9, INTERNA)
	o:enfeite("Forro", 26.4, 26.5, PISO + 4, TETO, -27, 9, INTERNA)
	o:enfeite("Tapete", -4, 4, PISO + 0.05, PISO + 0.12, -27, -5, World.azul)
	for _, x in { -4.3, 4.3 } do
		o:enfeite("Tapete", x - 0.3, x + 0.3, PISO + 0.05, PISO + 0.13, -27, -5, OURO)
	end
	-- pilares internos e rodateto
	for _, x in { -18, 18 } do
		o:caixa("Pilar", x - 1.2, x + 1.2, PISO, TETO, -15.2, -12.8, World.branco)
		o:caixa("Pilar", x - 1.6, x + 1.6, PISO, PISO + 1.4, -15.6, -12.4, PEDRA)
	end
	o:enfeite("Rodateto", -26.5, -26, TETO - 1.2, TETO, -27, 9, OURO)
	o:enfeite("Rodateto", 26, 26.5, TETO - 1.2, TETO, -27, 9, OURO)
	-- balcão dos caixas
	o:caixa("Balcao", -20, 12, PISO, PISO + 3.4, -4, -2, MADEIRA)
	o:caixa("Balcao", -20.3, 12.3, PISO + 3.4, PISO + 3.8, -4.5, -1.6, World.quartzo)
	for i = 0, 3 do
		local x = -16 + i * 8
		o:enfeite("Almofada", x - 3, x + 3, PISO + 0.7, PISO + 2.8, -4.15, -4, World.marrom)
		o:vidro(x - 3.6, x - 1, PISO + 3.8, PISO + 8.4, -3.1, -2.9)
		o:vidro(x + 1, x + 3.6, PISO + 3.8, PISO + 8.4, -3.1, -2.9)
		o:vidro(x - 1, x + 1, PISO + 5.2, PISO + 8.4, -3.1, -2.9)
		o:letreiro(`Caixa {4 - i}`, x, PISO + 9.4, -3, 4.4, 1.4, World.azul, World.branco)
		computador(o, x - 2, -2.3, 0)
		cadeira(o, x, 0.8, 0, World.azul)
		o:ponto("caixa", x, PISO + 3, -6.5, 180)
	end
	for i = 0, 4 do
		local x = -20 + i * 8
		o:caixa("Montante", x - 0.25, x + 0.25, PISO + 3.8, PISO + 10.4, -3.25, -2.75, OURO)
	end
	o:enfeite("Viga", -20.4, 12.4, PISO + 10.2, PISO + 10.8, -3.4, -2.6, OURO)
	-- portinha dos funcionários
	o:caixa("Portinha", -26.5, -20.3, PISO, PISO + 3.4, -3.2, -2.8, MADEIRA)
	-- fila
	for _, x in { -9, -3, 3, 9 } do
		for _, z in { -10, -14 } do
			o:enfeite("Fila", x - 0.6, x + 0.6, PISO, PISO + 0.2, z - 0.6, z + 0.6, World.cinza)
			o:enfeite("Fila", x - 0.12, x + 0.12, PISO, PISO + 3.2, z - 0.12, z + 0.12, OURO)
		end
	end
	for _, z in { -10, -14 } do
		o:enfeite("Corda", -9, -3, PISO + 2.7, PISO + 2.95, z - 0.1, z + 0.1, World.vermelho)
		o:enfeite("Corda", 3, 9, PISO + 2.7, PISO + 2.95, z - 0.1, z + 0.1, World.vermelho)
	end
	-- espera e balcão de formulários
	for i = 0, 3 do
		cadeira(o, -24.8, -23 + i * 2.8, -90, World.azul)
		cadeira(o, 24.8, -23 + i * 2.8, 90, World.azul)
	end
	for _, x in { -14, 14 } do
		o:coluna("Pedestal", x, -20, PISO, PISO + 3.2, 0.8, World.cinza)
		o:coluna("MesaAlta", x, -20, PISO + 3.2, PISO + 3.6, 4, MADEIRA)
	end
	for _, x in { -24.5, 24.5 } do
		o:coluna("Vaso", x, -9.6, PISO, PISO + 1.8, 2, World.terracota)
		o:enfeite("Planta", x - 1.1, x + 1.1, PISO + 1.7, PISO + 5, -10.7, -8.5, World.verde)
	end
	for _, x in { -13, 0, 13 } do
		o:luminaria(x, TETO, -18, 6, 3, 34)
	end
	o:luminaria(-13, TETO, 3, 6, 3, 28, 0.55)
	o:luminaria(3, TETO, 3, 6, 3, 28, 0.55)
end

local function gerente(o: Kit.Obra)
	-- sala de vidro na direita, de z = -7 a 5; atrás dela passa o corredor para o arquivo
	o:enfeite("Piso", 13.5, 26.5, PISO + 0.05, PISO + 0.12, -7, 5, World.marrom)
	o:caixa("Divisoria", 13, 13.5, PISO, PISO + 3, -7, 5, MADEIRA)
	o:vidro(13.15, 13.35, PISO + 3, PISO + 10, -7, 5)
	o:caixa("Divisoria", 13, 13.5, PISO + 10, PISO + 10.6, -7, 5, MADEIRA)
	o:caixa("Divisoria", 13, 18, PISO, PISO + 3, -7.5, -7, MADEIRA)
	o:vidro(13.5, 18, PISO + 3, PISO + 10, -7.35, -7.15)
	o:caixa("Divisoria", 22.5, 26.5, PISO, PISO + 10, -7.5, -7, MADEIRA)
	o:caixa("Divisoria", 13, 26.5, PISO + 10, PISO + 10.6, -7.5, -7, MADEIRA)
	o:letreiro("Gerência", 20.2, PISO + 9.2, -7.5, 4.5, 1.4, World.azul, World.branco)
	o:porta(22.5, -7.25, PISO, 4.5, 8.4, -1, 85, MADEIRA)
	o:caixa("Parede", 13, 26.5, PISO, PISO + 10.6, 5, 5.5, INTERNA)
	mesa(o, 20, -0.6, 7, 2.6)
	computador(o, 21.5, -0.6, 0)
	cadeira(o, 20, 1.9, 0, World.preto)
	cadeira(o, 18.4, -3.6, 180, World.azul)
	cadeira(o, 21.8, -3.6, 180, World.azul)
	o:caixa("Estante", 14.5, 25.5, PISO, PISO + 7, 3.7, 5, World.marrom)
	for i = 0, 2 do
		for k = 0, 6 do
			local cores = { World.vermelho, World.azul, World.verde, OURO }
			local x = 15.2 + k * 1.4
			o:enfeite("Livros", x, x + 1.1, PISO + 1 + i * 2, PISO + 2.5 + i * 2, 3.5, 3.8, cores[(k * 3 + i) % 4 + 1])
		end
	end
	o:luminaria(20, TETO, -1, 5, 3, 24)
	o:ponto("gerencia", 20, PISO + 3, -3.6, 180)
end

local function fundos(o: Kit.Obra)
	-- parede que separa a área dos caixas do cofre (x < 9) e do arquivo
	o:caixa("Parede", -26.5, -13, PISO, TETO, 9, 10.5, ACO)
	o:caixa("Parede", -3, 11, PISO, TETO, 9, 10.5, ACO)
	o:caixa("Parede", -13, -3, PISO + 9.6, TETO, 9, 10.5, ACO)
	o:caixa("Parede", 15.5, 26.5, PISO, TETO, 9, 10.5, PAREDE)
	o:caixa("Parede", 11, 15.5, PISO + 8.4, TETO, 9, 10.5, PAREDE)
	o:caixa("Parede", 9, 10, PISO, TETO, 10.5, 36.5, ACO)
	-- moldura e porta redonda do cofre, aberta para a área dos caixas
	o:enfeite("MolduraDoCofre", -14, -13, PISO, PISO + 10.6, 8.6, 9, World.cinza)
	o:enfeite("MolduraDoCofre", -3, -2, PISO, PISO + 10.6, 8.6, 9, World.cinza)
	o:enfeite("MolduraDoCofre", -13, -3, PISO + 9.6, PISO + 10.6, 8.6, 9, World.cinza)
	local grupo = o:grupo("PortaDoCofre")
	local p = grupo:em(CFrame.new(-13.4, PISO + 4.9, 7.9) * CFrame.Angles(0, math.rad(100), 0) * CFrame.new(5, 0, 0))
	p:disco("Porta", 0, 0, 0, 9.4, 1.4, ACO, true)
	p:disco("Porta", 0, 0, -0.8, 7.6, 0.4, World.cinzaClaro)
	p:disco("Porta", 0, 0, 0.9, 8, 0.5, World.cinza)
	p:disco("Volante", 0, 0, -1.5, 3.4, 0.3, OURO)
	p:disco("Volante", 0, 0, -1.6, 2.6, 0.32, World.cinzaClaro)
	for i = 0, 2 do
		local a = i * math.pi / 3
		local v = Vector3.new(math.cos(a), math.sin(a), 0) * 1.5
		p:barra("Volante", v + Vector3.new(0, 0, -1.7), -v + Vector3.new(0, 0, -1.7), 0.3, 0.3, OURO)
	end
	for i = 0, 7 do
		local a = i * math.pi / 4
		p:disco("Trava", math.cos(a) * 3.1, math.sin(a) * 3.1, -1.1, 0.8, 0.4, World.cinza)
	end
	-- cofre: piso de aço, gavetas numeradas e mesas com dinheiro e ouro
	o:enfeite("Piso", -26.5, 9, PISO, PISO + 0.05, 10.5, 36.5, World.cinza)
	o:caixa("Gavetas", -26.5, -25, PISO, PISO + 11, 12, 36, World.cinzaClaro)
	o:caixa("Gavetas", -25, 8, PISO, PISO + 11, 35, 36.5, World.cinzaClaro)
	for i = 1, 6 do
		local y = PISO + i * 1.75
		o:enfeite("Fresta", -25.02, -24.95, y, y + 0.12, 12, 35, World.preto)
		o:enfeite("Fresta", -25, 8, y, y + 0.12, 34.95, 35.02, World.preto)
	end
	for i = 0, 10 do
		local z = 12 + i * 2.1
		o:enfeite("Fresta", -25.02, -24.95, PISO, PISO + 11, z, z + 0.12, World.preto)
	end
	for i = 0, 15 do
		local x = -25 + i * 2.1
		o:enfeite("Fresta", x, x + 0.12, PISO, PISO + 11, 34.95, 35.02, World.preto)
	end
	for _, x in { -17, -2 } do
		o:caixa("Mesa", x - 4, x + 4, PISO + 2.4, PISO + 2.8, 21, 26, ACO)
		for _, a in { -3.6, 3.2 } do
			o:enfeite("Pe", x + a, x + a + 0.4, PISO, PISO + 2.4, 21.3, 25.7, World.cinza)
		end
	end
	for i = 0, 3 do
		for k = 0, 2 do
			local x, z = -20.2 + i * 1.8, 21.6 + k * 1.4
			o:enfeite("Dinheiro", x, x + 1.4, PISO + 2.8, PISO + 3.6 + ((i + k) % 3) * 0.5, z, z + 0.9, World.verde)
		end
	end
	for n = 0, 2 do
		for i = 0, 3 - n do
			local x = -4.6 + i * 1.5 + n * 0.75
			o:enfeite("Ouro", x, x + 1.3, PISO + 2.8 + n * 0.7, PISO + 3.4 + n * 0.7, 22, 25, World.amarelo)
		end
	end
	o:luminaria(-17, TETO, 23, 5, 3, 28, 0.55)
	o:luminaria(-2, TETO, 23, 5, 3, 28, 0.55)
	o:ponto("cofre", -9, PISO + 3, 23, 0)
	-- arquivo
	o:enfeite("Piso", 10, 26.5, PISO, PISO + 0.05, 10.5, 36.5, World.betula)
	o:porta(11, 9.75, PISO, 4.5, 8.4, 1, 85, MADEIRA)
	for i = 0, 5 do
		local z = 14 + i * 3.4
		o:caixa("Arquivo", 23.5, 26.5, PISO, PISO + 5.6, z, z + 3, World.cinza)
		for k = 0, 2 do
			local y = PISO + 0.6 + k * 1.7
			o:enfeite("Gaveta", 23.3, 23.5, y, y + 1.4, z + 0.2, z + 2.8, World.cinzaClaro)
		end
	end
	mesa(o, 16, 32, 7, 3)
	computador(o, 16, 32, 180)
	cadeira(o, 16, 29, 180, World.preto)
	o:luminaria(17, TETO, 23, 5, 3, 28, 0.55)
end

function Banco.construir(modelo: Model, cf: CFrame, fundo: number)
	-- encostado na frente do lote
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, (Banco.FUNDO - fundo) / 2))
	fora(o:grupo("Fachada"))
	paredes(o:grupo("Paredes"))
	saguao(o:grupo("Saguao"))
	gerente(o:grupo("Gerencia"))
	fundos(o:grupo("Fundos"))
	-- sem a etiqueta LuzNoturna: ela apagaria de dia as luzes de dentro
end

return Banco
