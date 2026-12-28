--!strict
-- Peças do Mercado (VOX-29): caixas, placas, carrinhos, paletes e o caminhão da doca, e as gôndolas,
-- geladeiras, freezers e vitrine de enfeite dos postos, das lanchonetes e da estação. Origem no piso, no meio da peça, com a
-- frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local LENHO = Enum.Material.Wood

local C = {}

C.VERDE = World.verde:Lerp(World.folha, 0.35)
C.ESCURO = World.preto:Lerp(World.cinza, 0.4)
C.CLARO = World.quartzo:Lerp(World.cinzaClaro, 0.2)
C.PAREDE = World.quartzo
C.MADEIRA = World.betula:Lerp(World.carvalho, 0.35)

local em = P.em
local VERDE, ESCURO, MADEIRA = C.VERDE, C.ESCURO, C.MADEIRA
local ACO = World.pedra

-- Cores das embalagens de cada seção.
local SECOES: { [string]: { Color3 } } = {
	mercearia = { World.amarelo, World.vermelho, World.arenito, World.laranja, World.quartzo, World.terracota },
	bebidas = { World.azulClaro, World.lima, World.vermelho, World.laranja, World.roxo, World.ciano },
	limpeza = { World.azul, World.branco, World.rosa, World.lima, World.ciano, World.amarelo },
	doces = { World.rosa, World.magenta, World.amarelo, World.marrom, World.vermelho, World.azulClaro },
	frios = { World.quartzo, World.branco, World.azulClaro, World.amarelo, World.rosa, World.lima },
}

function C.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.4, VERDE, World.quartzo)
end

-- Fileira de embalagens numa prateleira, de -m a m, com o fundo em z1.
local function produtos(
	o: Kit.Obra,
	m: number,
	y: number,
	alto: number,
	z0: number,
	z1: number,
	secao: string,
	k0: number
)
	local cores = SECOES[secao]
	local x, k = -m + 0.15, k0
	while x < m - 0.7 do
		local w = math.min(0.95 + (k * 5 % 4) * 0.28, m - 0.12 - x)
		local h = alto * (0.62 + (k * 7 % 4) * 0.11)
		o:enfeite("Produto", x, x + w, y, y + h, z0 + (k % 3) * 0.08, z1, cores[(k * 3 + k0) % #cores + 1])
		x += w + (if k % 4 == 3 then 0.35 else 0.1)
		k += 1
	end
end

-- Prateleira de um lado só, com as costas em z = 0.
function C.prateleira(o: Kit.Obra, largura: number, andares: number, secao: string, semente: number?)
	local m = largura / 2
	local alto = 0.5 + andares * 1.55
	o:caixa("Gondola", -m, m, 0, alto + 0.2, -0.12, 0, World.cinzaClaro)
	o:caixa("Gondola", -m, m, 0, 0.5, -1.5, -0.12, ESCURO)
	for i = 0, andares - 1 do
		local y = 0.5 + i * 1.55
		if i > 0 then
			o:caixa("Prateleira", -m, m, y - 0.12, y, -1.3, -0.12, World.branco)
		end
		o:enfeite("Etiquetas", -m, m, y - 0.14, y + 0.08, -1.36 - (if i == 0 then 0.2 else 0), -1.3, World.amarelo)
		produtos(o, m, y, 1.3, -1.2, -0.15, secao, (semente or 0) * 5 + i * 3 + 1)
	end
end

-- Gôndola: duas prateleiras de costas uma para a outra, ao longo de z, com a placa em cima.
function C.gondola(o: Kit.Obra, comprimento: number, esquerda: string, direita: string, semente: number)
	C.prateleira(em(o, 0, 0, 0, 90), comprimento, 4, esquerda, semente)
	C.prateleira(em(o, 0, 0, 0, -90), comprimento, 4, direita, semente + 2)
	for _, s in { -1, 1 } do
		-- ponta de gôndola com a oferta do dia
		local z = s * comprimento / 2
		local p = em(o, 0, 0, z, if s == -1 then 0 else 180)
		p:caixa("Gondola", -1.5, 1.5, 0, 6.9, -0.15, 0, VERDE)
		p:letreiro("OFERTA", 0, 6.2, -0.15, 2.4, 0.8, World.amarelo, World.vermelho)
	end
end

-- Placa de corredor pendurada no teto; lê-se dos dois lados.
function C.corredor(o: Kit.Obra, y: number, teto: number, numero: number, texto: string)
	for _, x in { -2, 2 } do
		o:enfeite("Cabo", x - 0.05, x + 0.05, y + 0.9, teto, -0.05, 0.05, ESCURO)
	end
	for _, g in { 0, 180 } do
		local l = em(o, 0, y, 0, g)
		l:letreiro(`{numero}  {texto}`, 0, 0, 0, 5, 1.8, VERDE, World.quartzo)
	end
end

-- Geladeira de parede com portas de vidro; costas em z = 0.
function C.geladeira(o: Kit.Obra, largura: number, secao: string, semente: number)
	local m = largura / 2
	o:caixa("Geladeira", -m, m, 0, 8, -0.3, 0, World.branco)
	o:caixa("Geladeira", -m, m, 0, 0.8, -2.4, -0.3, ESCURO)
	o:caixa("Geladeira", -m, m, 7, 8, -2.4, -0.3, ESCURO)
	o:enfeite("LuzFria", -m + 0.2, m - 0.2, 6.85, 7, -2.1, -1.8, World.branco, LUZ)
	for i = 0, 3 do
		local y = 0.8 + i * 1.55
		if i > 0 then
			o:enfeite("Prateleira", -m, m, y - 0.1, y, -1.9, -0.3, World.branco)
		end
		produtos(o, m, y, 1.25, -1.8, -0.4, secao, semente * 7 + i * 2)
	end
	local n = math.max(1, math.floor(largura / 3 + 0.5))
	for i = 0, n do
		local x = -m + largura * i / n
		o:enfeite("Montante", x - 0.1, x + 0.1, 0.8, 7, -2.4, -2.2, ACO)
		if i < n then
			o:enfeite("Puxador", x + 0.3, x + 0.42, 3, 5, -2.6, -2.4, ACO)
		end
	end
	local v = o:vidro(-m, m, 0.8, 7, -2.36, -2.26)
	v.Transparency = 0.78
end

-- Freezer de ilha (congelados), aberto em cima; ao longo de z.
function C.freezer(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	o:caixa("Freezer", -2, 2, 0, 1.6, -m, m, World.branco)
	for _, s in { -1, 1 } do
		o:caixa("Freezer", s * 1.85 - 0.15, s * 1.85 + 0.15, 1.6, 3, -m, m, World.branco)
		o:enfeite("Faixa", s * 2.03 - 0.04, s * 2.03 + 0.04, 0.6, 1.1, -m, m, World.azulClaro)
		o:caixa("Freezer", -1.7, 1.7, 1.6, 3, s * (m - 0.15) - 0.15, s * (m - 0.15) + 0.15, World.branco)
	end
	local cores = SECOES.frios
	local n = math.floor((comprimento - 0.6) / 1.5)
	for i = 0, n - 1 do
		local z = -m + 0.45 + i * (comprimento - 0.9) / n
		for k = 0, 1 do
			local x = -1.6 + k * 1.65
			o:enfeite("Congelado", x, x + 1.5, 1.6, 2.3 + (i + k) % 3 * 0.12, z, z + 1.3, cores[(i * 2 + k) % 6 + 1])
		end
	end
	local v = o:vidro(-1.7, 1.7, 2.9, 3, -m + 0.3, m - 0.3)
	v.Transparency = 0.75
end

-- Caixa: a esteira vem de +Z (corredores) e a saída é em -Z. Quem paga passa em -X; quem
-- atende senta em +X.
function C.caixa(o: Kit.Obra, numero: number)
	o:caixa("Caixa", -1, 1, 0, 2.8, -1.4, 4.4, World.branco)
	o:caixa("Caixa", -1, 1, 0, 2.3, -4.4, -1.4, World.branco)
	o:enfeite("Friso", -1.05, 1.05, 0.5, 0.9, -4.45, 4.45, VERDE)
	o:enfeite("Lona", -0.85, 0.5, 2.8, 2.88, -0.6, 4.3, World.preto)
	o:enfeite("Leitor", -0.7, 0.5, 2.8, 2.9, -1.3, -0.7, World.vermelho, LUZ)
	o:enfeite("Tela", 0.55, 0.75, 3.4, 4.7, -2.4, -0.9, World.preto)
	o:enfeite("Tela", 0.6, 0.7, 2.3, 3.4, -1.75, -1.55, ACO)
	o:enfeite("Maquininha", -0.8, -0.3, 2.8, 3.3, 0, 0.5, ESCURO)
	o:enfeite("Mastro", 0.75, 0.95, 2.8, 7.2, 3.6, 3.8, ACO)
	for _, g in { 0, 180 } do
		em(o, 0.85, 7.6, 3.7, g):letreiro(tostring(numero), 0, 0, 0, 1.6, 1.6, VERDE, World.quartzo)
	end
	Moveis.cadeira(em(o, 2, 0, -1.6, 90), ESCURO)
	o:caixa("Baia", 3, 3.2, 0, 3.4, -4.4, 1.6, World.branco)
	o:ponto("caixa_do_mercado", -2.7, 3, -1.6, -90):SetAttribute("lugar", numero)
end

-- Totem de autoatendimento, encostado em +Z.
function C.autoCaixa(o: Kit.Obra)
	o:caixa("AutoCaixa", -1.3, 1.3, 0, 2.6, -1.1, 0, World.branco)
	o:enfeite("AutoCaixa", -1.3, 0.1, 2.6, 2.7, -1, -0.2, World.preto)
	o:enfeite("AutoCaixa", 0.2, 1.2, 2.6, 5.6, -0.5, -0.2, VERDE)
	o:enfeite("Tela", 0.3, 1.1, 3.8, 5.4, -0.55, -0.5, World.azulClaro, LUZ)
end

-- Balcão com vitrine: quem atende fica em +Z. `tipo`: "pao", "carne" ou "queijo".
function C.vitrine(o: Kit.Obra, largura: number, tipo: string)
	local m = largura / 2
	o:caixa("Vitrine", -m, m, 0, 1.8, -1, 1, if tipo == "pao" then MADEIRA else World.branco)
	o:enfeite("Friso", -m, m, 1.5, 1.8, -1.06, -1, VERDE)
	o:caixa("Vitrine", -m, m, 3.7, 3.95, -0.7, 1, World.quartzo)
	local v = o:caixa("Vidro", -m, m, 1.8, 3.8, -1, -0.85, World.vidro, Mat.glass)
	v.Transparency = 0.7
	v.CastShadow = false
	o:enfeite("LuzDaVitrine", -m + 0.2, m - 0.2, 3.58, 3.7, -0.6, -0.4, World.branco, LUZ)
	local n = math.floor(largura / 1.5)
	for i = 0, n - 1 do
		local x = -m + (i + 0.5) * largura / n
		o:enfeite("Bandeja", x - 0.65, x + 0.65, 1.8, 1.9, -0.75, 0.8, if tipo == "pao" then World.betula else ACO)
		for k = 0, 2 do
			local z = -0.5 + k * 0.5
			if tipo == "pao" then
				local cor = if i % 3 == 0 then World.carvalho elseif i % 3 == 1 then World.laranja else World.arenito
				o:enfeite("Pao", x - 0.5, x + 0.5, 1.9, 2.25 + i % 2 * 0.12, z - 0.18, z + 0.18, cor)
			elseif tipo == "carne" then
				local cor = if i % 3 == 2 then World.rosa else World.vermelho:Lerp(World.marrom, 0.25)
				o:enfeite("Carne", x - 0.5, x + 0.4, 1.9, 2.15, z - 0.2, z + 0.2, cor)
				o:enfeite("Gordura", x + 0.4, x + 0.5, 1.9, 2.15, z - 0.2, z + 0.2, World.quartzo)
			else
				local cor = if (i + k) % 2 == 0 then World.amarelo else World.arenito
				o:enfeite("Queijo", x - 0.45, x + 0.3, 1.9, 2.5, z - 0.2, z + 0.2, cor)
			end
		end
	end
	o:enfeite("Balanca", m - 2.4, m - 1.2, 3.95, 4.2, -0.3, 0.7, ACO)
	o:enfeite("Balanca", m - 2.2, m - 1.4, 4.2, 5, 0.4, 0.6, World.preto)
end

-- Carrinho de compras (frente em -Z).
function C.carrinho(o: Kit.Obra)
	o:enfeite("Carrinho", -0.8, 0.8, 1.6, 1.7, -1.4, 1.1, ACO)
	for _, s in { -1, 1 } do
		o:enfeite("Carrinho", s * 0.85 - 0.05, s * 0.85 + 0.05, 1.6, 2.9, -1.4, 1.1, World.cinzaClaro)
		o:enfeite("Carrinho", s * 0.7 - 0.06, s * 0.7 + 0.06, 0.4, 1.6, 0.9, 1.05, ACO)
	end
	o:enfeite("Carrinho", -0.8, 0.8, 1.6, 2.7, -1.45, -1.35, World.cinzaClaro)
	o:enfeite("Carrinho", -0.8, 0.8, 0.4, 0.55, -1.2, 1.1, ACO)
	o:enfeite("Alca", -0.95, 0.95, 3, 3.2, 1.2, 1.4, VERDE)
	for _, x in { -0.7, 0.7 } do
		for _, z in { -1.1, 0.95 } do
			o:enfeite("Roda", x - 0.08, x + 0.08, 0, 0.4, z - 0.2, z + 0.2, World.preto)
		end
	end
end

-- Baia com carrinhos encaixados um no outro.
function C.baiaDeCarrinhos(o: Kit.Obra, n: number)
	for i = 0, n - 1 do
		C.carrinho(em(o, 0, 0, (i - (n - 1) / 2) * 1.1))
	end
	local m = (n - 1) * 0.55 + 1.6
	for _, s in { -1, 1 } do
		o:caixa("Grade", s * 1.3 - 0.08, s * 1.3 + 0.08, 0, 2.2, -m, m, VERDE)
	end
end

function C.cestas(o: Kit.Obra)
	for i = 0, 4 do
		o:enfeite("Cesta", -0.9, 0.9, i * 0.45, i * 0.45 + 0.4, -0.6, 0.6, if i % 2 == 0 then VERDE else World.lima)
	end
	o:caixa("Cesta", -0.92, 0.92, 0, 0.3, -0.62, 0.62, ESCURO)
	o:enfeite("Alca", -0.9, 0.9, 2.7, 2.8, -0.06, 0.06, ESCURO)
end

-- Palete com caixas de papelão.
function C.palete(o: Kit.Obra, andares: number, semente: number)
	o:caixa("Palete", -2, 2, 0, 0.5, -2, 2, World.abeto, LENHO)
	for i = 0, andares - 1 do
		for a = 0, 1 do
			for b = 0, 1 do
				if i < andares - 1 or (a + b + semente) % 3 ~= 0 then
					local x, z = -1.9 + a * 1.95, -1.9 + b * 1.95
					local cor = World.carvalho:Lerp(World.arenito, ((a + b + i) % 3) * 0.25)
					o:caixa("Papelao", x, x + 1.85, 0.5 + i * 1.6, 2.06 + i * 1.6, z, z + 1.85, cor)
				end
			end
		end
	end
end

-- Caminhão-baú parado na doca (enfeite, sem motor): 15 de comprimento, frente em -Z.
function C.caminhao(o: Kit.Obra)
	o:caixa("Chassi", -3.2, 3.2, 1.2, 1.9, -7.2, 7.4, World.preto)
	o:caixa("Bau", -3.7, 3.7, 1.9, 10, -2.6, 7.5, World.quartzo)
	o:caixa("Cabine", -3.4, 3.4, 1.4, 4.6, -7.4, -2.9, VERDE)
	o:caixa("Cabine", -3.4, 3.4, 4.6, 7.8, -5.6, -2.9, VERDE)
	Pecas.cunha(
		o.pai,
		"ParaBrisa",
		Vector3.new(6.6, 3.1, 1.7),
		o.cf * CFrame.new(0, 6.15, -6.45),
		World.vidroEscuro,
		Mat.glass,
		true
	)
	o:enfeite("Grade", -1.9, 1.9, 2.2, 3.8, -7.5, -7.4, ESCURO)
	o:enfeite("ParaChoque", -3.6, 3.6, 1, 1.9, -7.7, -7.2, World.cinza)
	for _, s in { -1, 1 } do
		o:enfeite("Farol", s * 2.7 - 0.5, s * 2.7 + 0.5, 2.6, 3.4, -7.55, -7.4, World.betula)
		o:enfeite("Retrovisor", s * 3.8 - 0.25, s * 3.8 + 0.25, 5, 6.6, -6, -5.7, World.preto)
		local lado = em(o, s * 3.7, 0, 2.4, -s * 90)
		lado:letreiro("MERCADO VOXEL", 0, 6.4, 0.3, 8.4, 1.8, World.quartzo, VERDE)
		lado:enfeite("Faixa", -5, 5, 3.4, 4.1, -0.06, 0, VERDE)
		for _, z in { -5, 3, 5.8 } do
			local roda = o.cf * CFrame.new(s * 3.1, 1.3, z)
			Pecas.cilindro(o.pai, "Pneu", 2.6, 1, roda, World.preto, Mat.built, false)
			Pecas.cilindro(o.pai, "Calota", 1.3, 1.1, roda, World.cinzaClaro, Mat.built, false)
		end
	end
end

-- Mesa quadrada de lanchonete com 2 cadeiras (em x).
function C.mesinha(o: Kit.Obra)
	o:caixa("Mesa", -1.5, 1.5, 2.8, 3.05, -1.5, 1.5, MADEIRA, LENHO)
	o:caixa("Pe", -0.2, 0.2, 0, 2.8, -0.2, 0.2, ESCURO)
	o:enfeite("Pe", -0.9, 0.9, 0, 0.15, -0.9, 0.9, ESCURO)
	o:enfeite("Copo", 0.3, 0.7, 3.05, 3.7, -0.2, 0.2, World.quartzo)
	Moveis.cadeira(em(o, -2.6, 0, 0, -90), VERDE)
	Moveis.cadeira(em(o, 2.6, 0, 0, 90), VERDE)
end

return C
