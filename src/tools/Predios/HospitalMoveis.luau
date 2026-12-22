--!strict
-- Móveis e aparelhos do Hospital (VOX-29). Como em Moveis.luau: a obra já vem no lugar do
-- móvel, com a origem no piso, no meio dele, e a frente em -Z. Nas macas e nos leitos, a
-- cabeceira fica em +Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local METAL = World.cinzaClaro:Lerp(World.branco, 0.5)

local H = {}

-- Verde do Hospital (a cruz, as placas e os detalhes).
H.VERDE = World.ciano:Lerp(World.lima, 0.42)
H.LENCOL = H.VERDE:Lerp(World.branco, 0.55)

local em = P.em
local VERDE = H.VERDE

function H.cruz(o: Kit.Obra, x: number, y: number, z: number, tamanho: number, cor: Color3, mat: Enum.Material?)
	local m, b = tamanho / 2, tamanho / 6
	o:enfeite("Cruz", x - b, x + b, y - m, y + m, z - 0.3, z, cor, mat)
	o:enfeite("Cruz", x - m, x - b, y - b, y + b, z - 0.3, z, cor, mat)
	o:enfeite("Cruz", x + b, x + m, y - b, y + b, z - 0.3, z, cor, mat)
end

function H.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, VERDE, World.branco)
end

local function rodas(o: Kit.Obra, x: number, z: number)
	for _, a in { -x, x } do
		for _, b in { -z, z } do
			Pecas.cilindro(o.pai, "Roda", 0.7, 0.25, o.cf * CFrame.new(a, 0.35, b), World.preto, Mat.built, false)
		end
	end
end

-- Suporte de soro.
function H.soro(o: Kit.Obra)
	o:enfeite("Soro", -0.7, 0.7, 0, 0.2, -0.12, 0.12, METAL)
	o:enfeite("Soro", -0.12, 0.12, 0, 0.2, -0.7, 0.7, METAL)
	o:coluna("Soro", 0, 0, 0.2, 7, 0.16, METAL, false)
	o:enfeite("Soro", -0.7, 0.7, 6.9, 7.05, -0.06, 0.06, METAL)
	o:enfeite("BolsaDeSoro", 0.3, 0.9, 5.5, 6.8, -0.15, 0.15, World.vidro).Transparency = 0.25
end

-- Monitor de sinais num carrinho.
function H.monitor(o: Kit.Obra)
	o:enfeite("Monitor", -0.8, 0.8, 0.2, 0.45, -0.6, 0.6, METAL)
	o:coluna("Monitor", 0, 0, 0.4, 4.4, 0.25, METAL, false)
	o:caixa("Monitor", -1.2, 1.2, 4.3, 6.1, -0.3, 0.4, World.branco)
	o:enfeite("TelaDoMonitor", -1, 1, 4.5, 5.9, -0.36, -0.3, World.preto)
	for i, cor in { World.lima, World.azulClaro, World.amarelo } do
		local y = 5.75 - i * 0.35
		o:enfeite("Sinal", -0.85, 0.3, y, y + 0.07, -0.4, -0.36, cor, LUZ)
		o:enfeite("Sinal", -0.35, -0.22, y, y + 0.26, -0.4, -0.36, cor, LUZ)
		o:enfeite("Sinal", 0.45, 0.85, y, y + 0.2, -0.4, -0.36, cor, LUZ)
	end
	rodas(o, 0.7, 0.5)
end

-- Maca de rodinhas, com o ponto do paciente.
function H.maca(o: Kit.Obra, tipo: string?)
	o:caixa("Maca", -1.6, 1.6, 2, 2.3, -3.6, 3.6, METAL)
	o:caixa("Colchao", -1.5, 1.5, 2.3, 2.8, -3.5, 3.5, World.branco)
	o:enfeite("Lencol", -1.56, 1.56, 2.2, 2.86, -3.55, 1, H.LENCOL)
	o:enfeite("Travesseiro", -1.1, 1.1, 2.8, 3.2, 2, 3.3, World.quartzo)
	for _, s in { -1, 1 } do
		local x = s * 1.65
		o:enfeite("Grade", x - 0.06, x + 0.06, 3.3, 3.45, -1.6, 2.2, METAL)
		for _, z in { -1.55, 0.3, 2.15 } do
			o:enfeite("Grade", x - 0.06, x + 0.06, 2.2, 3.4, z - 0.06, z + 0.06, METAL)
		end
		-- pernas cruzadas
		o:barra("Perna", Vector3.new(s * 1.2, 0.6, -2.8), Vector3.new(s * 1.2, 2, 2.4), 0.16, 0.16, METAL)
		o:barra("Perna", Vector3.new(s * 1.2, 0.6, 2.8), Vector3.new(s * 1.2, 2, -2.4), 0.16, 0.16, METAL)
	end
	o:enfeite("Base", -1.3, 1.3, 0.55, 0.7, -2.9, 2.9, METAL)
	rodas(o, 1.2, 2.8)
	o:ponto(tipo or "maca", 0, 3.6, 0)
end

-- Leito de internação: cabeceira levantada, mesinha e régua de gases na parede (+Z).
function H.leito(o: Kit.Obra, tipo: string?)
	o:caixa("Leito", -1.9, 1.9, 1.3, 2.1, -3.8, 3.8, World.branco)
	o:caixa("Colchao", -1.75, 1.75, 2.1, 2.7, -3.7, 1.2, World.quartzo)
	o:enfeite("Lencol", -1.82, 1.82, 1.9, 2.78, -3.75, 0.6, H.LENCOL)
	o:enfeite("Dobra", -1.84, 1.84, 2.1, 2.84, 0.1, 0.7, World.branco)
	-- encosto inclinado
	local e = o:em(CFrame.new(0, 2.4, 1.1) * CFrame.Angles(-math.rad(28), 0, 0))
	e:caixa("Colchao", -1.75, 1.75, -0.3, 0.3, 0, 2.9, World.quartzo)
	e:enfeite("Travesseiro", -1.2, 1.2, 0.3, 0.75, 1.3, 2.7, World.branco)
	o:caixa("Cabeceira", -2, 2, 0.6, 4.4, 3.8, 4.1, VERDE)
	o:caixa("Peseira", -2, 2, 0.6, 3.3, -4.1, -3.8, VERDE)
	o:enfeite("Base", -1.4, 1.4, 0.5, 1.3, -3, 3, METAL)
	rodas(o, 1.5, 3.2)
	for _, s in { -1, 1 } do
		o:enfeite("Grade", s * 1.95 - 0.08, s * 1.95 + 0.08, 2.4, 3.5, -1.2, 1.6, METAL)
	end
	-- mesinha com copo e botão de chamar
	o:caixa("Mesinha", 2.6, 4.6, 0, 2.8, 2.2, 4, World.betula)
	o:enfeite("Gaveta", 2.75, 4.45, 1.6, 2.5, 2.12, 2.2, World.quartzo)
	o:enfeite("Copo", 3.1, 3.5, 2.8, 3.3, 2.9, 3.3, World.azulClaro)
	-- régua na parede
	o:enfeite("Regua", -2.8, 4.6, 5.6, 6.5, 4.15, 4.4, World.branco)
	o:enfeite("Regua", -2.6, 4.4, 6.5, 6.65, 4.1, 4.4, World.branco, LUZ)
	for i, cor in { World.lima, World.amarelo, World.azulClaro, World.cinza } do
		o:enfeite("Saida", -2.6 + i * 1.1, -2.1 + i * 1.1, 5.85, 6.25, 4.05, 4.15, cor)
	end
	o:ponto(tipo or "leito", 0, 3.6, -0.5)
end

-- Cortina no trilho, ao longo de x, com dobras.
function H.cortina(o: Kit.Obra, comprimento: number, altura: number)
	local m = comprimento / 2
	o:enfeite("Trilho", -m, m, altura, altura + 0.15, -0.1, 0.1, METAL)
	local n = math.floor(comprimento / 0.9)
	local w = comprimento / n
	for i = 0, n - 1 do
		local z = if i % 2 == 0 then 0.1 else -0.1
		local x = -m + i * w
		o:enfeite(
			"Cortina",
			x,
			x + w,
			0.7,
			altura,
			z - 0.1,
			z + 0.1,
			if i % 2 == 0 then H.LENCOL else VERDE:Lerp(World.branco, 0.42)
		)
	end
end

-- Cadeiras de espera numa barra só.
function H.longarina(o: Kit.Obra, n: number, cor: Color3?)
	local m = n * 1.3
	o:enfeite("Longarina", -m, m, 1, 1.25, 0, 0.3, METAL)
	for i = 1, n do
		local x = -m + (i - 0.5) * 2.6
		o:caixa("Assento", x - 1.15, x + 1.15, 1.4, 1.75, -1.1, 1, cor or VERDE)
		o:caixa("Assento", x - 1.15, x + 1.15, 1.9, 4.2, 0.95, 1.25, cor or VERDE)
	end
	for _, x in { -m + 1.3, m - 1.3 } do
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.4, 0, 0.3, METAL)
		o:enfeite("Pe", x - 0.15, x + 0.15, 0, 0.18, -1, 1.2, METAL)
	end
end

-- Balcão de atendimento com n postos; quem atende fica em +Z.
function H.balcao(o: Kit.Obra, largura: number, n: number, cor: Color3)
	local m = largura / 2
	o:caixa("Balcao", -m, m, 0, 3.2, -0.8, 0.8, World.branco)
	o:caixa("Tampo", -m - 0.25, m + 0.25, 3.2, 3.5, -1.15, 1.1, World.betula)
	o:enfeite("Painel", -m + 0.4, m - 0.4, 0.8, 2.8, -0.95, -0.8, cor)
	o:enfeite("Filete", -m, m, 0.3, 0.5, -0.92, -0.8, World.branco, LUZ)
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		o:enfeite("Tela", x - 1, x + 1, 4, 5.3, 0.1, 0.3, World.preto)
		o:enfeite("Tela", x - 0.15, x + 0.15, 3.5, 4.1, 0.1, 0.3, World.cinza)
		o:enfeite("Teclado", x - 0.8, x + 0.8, 3.5, 3.6, 0.5, 1, World.cinza)
	end
end

function H.pia(o: Kit.Obra)
	o:caixa("Pia", -1.8, 1.8, 0, 3, -1, 1, World.branco)
	o:enfeite("Cuba", -1.1, 1.1, 3, 3.05, -0.7, 0.5, World.cinzaClaro)
	o:enfeite("Torneira", -0.12, 0.12, 3, 4, 0.5, 0.74, METAL)
	o:enfeite("Torneira", -0.12, 0.12, 3.85, 4, -0.2, 0.6, METAL)
	local espelho = o:enfeite("Espelho", -1.5, 1.5, 4.8, 7.8, 0.88, 1, World.vidro, Mat.glass)
	espelho.Reflectance = 0.4
end

-- Armário de vidro com caixas e frascos.
function H.armario(o: Kit.Obra, largura: number, altura: number)
	local m = largura / 2
	o:caixa("Armario", -m, m, 0, altura, 0.3, 0.8, World.branco)
	o:caixa("Armario", -m, -m + 0.25, 0, altura, -0.8, 0.3, World.branco)
	o:caixa("Armario", m - 0.25, m, 0, altura, -0.8, 0.3, World.branco)
	local n = math.max(2, math.floor(altura / 1.9))
	local cores =
		{ World.branco, World.azulClaro, World.vermelho, World.lima, World.laranja, World.ciano, World.amarelo }
	for i = 0, n do
		local y = i * (altura - 0.2) / n
		o:enfeite("Prateleira", -m, m, y, y + 0.2, -0.8, 0.3, World.branco)
		if i < n then
			local x, k = -m + 0.45, i * 3
			while x < m - 1 do
				local w = 0.7 + (k * 5 % 4) * 0.22
				w = math.min(w, m - 0.35 - x)
				o:enfeite("Remedio", x, x + w, y + 0.2, y + 0.9 + (k * 7 % 3) * 0.2, -0.55, 0.2, cores[k * 3 % 7 + 1])
				x += w + (if k % 3 == 2 then 0.6 else 0.12)
				k += 1
			end
		end
	end
end

-- Máquina de lanches.
function H.maquina(o: Kit.Obra, cor: Color3)
	o:caixa("Maquina", -1.9, 1.9, 0, 7.6, -1.2, 1.4, cor)
	o:enfeite("Vitrine", -1.6, 0.8, 2, 7, -1.25, -1.2, World.preto)
	for i = 0, 3 do
		for k = 0, 2 do
			local x, y = -1.4 + k * 0.75, 2.3 + i * 1.15
			local c = { World.vermelho, World.amarelo, World.lima, World.azulClaro, World.laranja }
			o:enfeite("Lanche", x, x + 0.5, y, y + 0.75, -1.32, -1.25, c[(i * 2 + k) % 5 + 1])
		end
	end
	o:enfeite("Teclado", 1, 1.6, 4, 5.4, -1.28, -1.2, World.branco, LUZ)
	o:enfeite("Saida", -1.5, 0.7, 0.6, 1.5, -1.25, -1.2, World.cinza)
	o:ponto("maquina_de_lanches", 0, 3, -3.6, 180)
end

-- Armários de aço da sala dos médicos.
function H.vestiario(o: Kit.Obra, n: number, cor: Color3?, outra: Color3?)
	for i = 1, n do
		local x = (i - (n + 1) / 2) * 2.2
		o:caixa("Armario", x - 1.08, x + 1.08, 0, 7, -1, 1, if i % 2 == 0 then cor or VERDE else outra or H.LENCOL)
		for k = 0, 2 do
			o:enfeite("Fresta", x - 0.6, x + 0.6, 5.7 + k * 0.3, 5.8 + k * 0.3, -1.05, -1, World.cinza)
		end
		o:enfeite("Puxador", x + 0.6, x + 0.75, 3.2, 4, -1.12, -1, METAL)
	end
end

-- Jaleco pendurado na parede (+Z).
function H.jaleco(o: Kit.Obra)
	o:enfeite("Cabide", -0.1, 0.1, 6.4, 6.6, -0.5, 0, METAL)
	o:enfeite("Jaleco", -0.9, 0.9, 2.6, 6.3, -0.55, -0.1, World.branco)
	o:enfeite("Jaleco", -1.35, -0.9, 3.8, 6.1, -0.5, -0.15, World.branco)
	o:enfeite("Jaleco", 0.9, 1.35, 3.8, 6.1, -0.5, -0.15, World.branco)
	o:enfeite("Jaleco", -0.06, 0.06, 2.6, 6.3, -0.6, -0.55, World.cinzaClaro)
	H.cruz(o, 0.5, 5.2, -0.55, 0.5, VERDE)
end

-- Foco cirúrgico no teto (y = teto).
function H.foco(o: Kit.Obra, y: number)
	o:coluna("Foco", 0, 0, y - 2.4, y, 0.4, METAL, false)
	for _, s in { -1, 1 } do
		o:barra("Braco", Vector3.new(0, y - 2.2, 0), Vector3.new(s * 1.9, y - 2.9, 0), 0.25, 0.25, METAL)
		o:coluna("Foco", s * 1.9, 0, y - 3.5, y - 2.9, 3, World.branco, false)
		o:coluna("Foco", s * 1.9, 0, y - 3.6, y - 3.5, 2.4, World.branco, false).Material = LUZ
	end
end

function H.mesaCirurgica(o: Kit.Obra)
	o:coluna("Mesa", 0, 0, 0, 2.6, 1.6, METAL)
	o:enfeite("Base", -1.3, 1.3, 0, 0.4, -2, 2, World.cinza)
	o:caixa("Mesa", -1.5, 1.5, 2.6, 2.9, -3.6, 3.6, METAL)
	o:caixa("Colchao", -1.4, 1.4, 2.9, 3.3, -3.5, 3.5, World.ciano)
	o:enfeite("Travesseiro", -0.9, 0.9, 3.3, 3.6, 2.2, 3.3, World.branco)
	for _, s in { -1, 1 } do
		o:enfeite("ApoioDeBraco", math.min(s * 1.4, s * 3.4), math.max(s * 1.4, s * 3.4), 3, 3.2, 1.2, 1.9, World.ciano)
	end
	o:ponto("cirurgia", 0, 4.2, 0)
end

-- Mesinha de instrumentos.
function H.instrumentos(o: Kit.Obra)
	o:enfeite("Mesa", -1.6, 1.6, 3, 3.15, -0.9, 0.9, METAL)
	for _, x in { -1.4, 1.4 } do
		o:enfeite("Pe", x - 0.08, x + 0.08, 0.6, 3, -0.08, 0.08, METAL)
	end
	o:enfeite("Pano", -1.4, 1.4, 3.15, 3.2, -0.7, 0.7, World.azulClaro)
	for i = 0, 5 do
		o:enfeite("Instrumento", -1.1 + i * 0.42, -1 + i * 0.42, 3.2, 3.26, -0.5, 0.35, World.branco)
	end
	rodas(o, 1.4, 0.3)
end

-- Torre de anestesia, com telas e cilindros.
function H.anestesia(o: Kit.Obra)
	o:caixa("Anestesia", -1.4, 1.4, 0.5, 4, -1, 1, World.branco)
	o:enfeite("Gaveta", -1.2, 1.2, 0.9, 1.9, -1.08, -1, H.LENCOL)
	o:enfeite("Gaveta", -1.2, 1.2, 2.1, 3.1, -1.08, -1, H.LENCOL)
	o:enfeite("Tela", -1.2, 1.2, 4.6, 6.4, -0.3, 0, World.preto)
	o:enfeite("Sinal", -1, 0.9, 5.6, 5.7, -0.35, -0.3, World.lima, LUZ)
	o:enfeite("Sinal", -1, 0.9, 5.1, 5.2, -0.35, -0.3, World.amarelo, LUZ)
	o:enfeite("Haste", -0.15, 0.15, 4, 4.7, -0.2, 0.1, METAL)
	o:coluna("Cilindro", -0.8, 1.4, 0.4, 4.6, 0.8, World.lima, false)
	o:coluna("Cilindro", 0.8, 1.4, 0.4, 4.6, 0.8, World.cinza, false)
	rodas(o, 1.1, 0.8)
end

-- Tomógrafo: anel em pé com a mesa que entra nele (a mesa vem de -Z).
function H.tomografo(o: Kit.Obra)
	local y = 4.8
	local anel = o:em(CFrame.new(0, y, 2) * CFrame.Angles(math.pi / 2, 0, 0))
	P.anel(anel, 3.3, -1.3, 2.6, 2.6, 16, World.branco)
	P.anel(anel, 2.05, -1.36, 2.72, 0.3, 16, VERDE)
	o:caixa("Tomografo", -4.4, 4.4, 0, 2.2, 0.8, 3.2, World.branco)
	for _, s in { -1, 1 } do
		o:caixa("Tomografo", s * 4 - 0.6, s * 4 + 0.6, 0, y + 1.6, 0.7, 3.3, World.branco)
		o:enfeite("Tela", s * 4 - 0.4, s * 4 + 0.4, y + 0.6, y + 1.3, 0.62, 0.7, World.ciano, LUZ)
	end
	o:caixa("Mesa", -1.2, 1.2, 0, 3, -6, -2.4, World.quartzo)
	o:caixa("Mesa", -1.3, 1.3, 3, 3.4, -6.6, 2, World.branco)
	o:enfeite("Colchao", -1.1, 1.1, 3.4, 3.6, -6.4, 1.8, World.ciano)
	o:ponto("tomografia", 0, 4.4, -2.4)
end

-- Aparelho de raio-X: coluna com o tubo e a chapa de tórax na parede (+Z).
function H.raioX(o: Kit.Obra)
	o:caixa("Chapa", -1.7, 1.7, 3.2, 7.4, 0.4, 0.8, World.branco)
	o:enfeite("Chapa", -1.4, 1.4, 3.5, 7.1, 0.3, 0.4, World.cinza)
	o:enfeite("Chapa", -0.3, 0.3, 0, 3.2, 0.5, 0.8, METAL)
	o:caixa("Coluna", -0.4, 0.4, 0, 9, -5.4, -4.6, METAL)
	o:enfeite("Tubo", -0.4, 0.4, 5.1, 5.7, -4.6, -3.4, METAL)
	o:enfeite("Tubo", -0.9, 0.9, 4.6, 6.2, -3.9, -2.5, World.branco)
	o:enfeite("Tubo", -0.5, 0.5, 4.9, 5.9, -2.5, -2.2, World.amarelo, LUZ)
	o:ponto("raio_x", 0, 3, -1.2, 180)
end

-- Bancada comprida com armários; quem usa fica em -Z.
function H.bancada(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:caixa("Bancada", -m, m, 0, 3, -1, 1.1, World.branco)
	o:caixa("Tampo", -m - 0.1, m + 0.1, 3, 3.3, -1.2, 1.1, World.cinza)
	local n = math.max(1, math.floor(largura / 2.4))
	for i = 0, n - 1 do
		local x = -m + i * largura / n
		o:enfeite("Porta", x + 0.1, x + largura / n - 0.1, 0.4, 2.8, -1.08, -1, H.LENCOL)
	end
end

function H.microscopio(o: Kit.Obra, y: number)
	o:enfeite("Microscopio", -0.5, 0.5, y, y + 0.2, -0.6, 0.6, World.preto)
	o:enfeite("Microscopio", -0.2, 0.2, y + 0.2, y + 1.6, 0.3, 0.6, World.branco)
	o:enfeite("Microscopio", -0.4, 0.4, y + 0.7, y + 0.8, -0.5, 0.4, World.preto)
	local t = o:em(CFrame.new(0, y + 1.5, 0.1) * CFrame.Angles(math.rad(25), 0, 0))
	t:enfeite("Microscopio", -0.22, 0.22, -0.6, 0.8, -0.22, 0.22, World.branco)
end

function H.frascos(o: Kit.Obra, y: number, n: number)
	local cores = { World.vermelho, World.azulClaro, World.lima, World.amarelo, World.roxo }
	for i = 1, n do
		local x = (i - (n + 1) / 2) * 0.7
		local h = 0.6 + (i * 5 % 3) * 0.2
		o:coluna("Frasco", x, 0, y, y + h + 0.3, 0.46, World.vidro, false).Transparency = 0.5
		o:coluna("Frasco", x, 0, y + 0.03, y + h * 0.7, 0.36, cores[i % 5 + 1], false)
	end
end

-- Maca de exame do consultório.
function H.macaDeExame(o: Kit.Obra)
	o:caixa("Maca", -1.5, 1.5, 0.3, 2.4, -3, 3, World.betula)
	o:caixa("Colchao", -1.6, 1.6, 2.4, 2.9, -3.2, 3.2, VERDE)
	o:enfeite("Papel", -1.1, 1.1, 2.9, 2.94, -3.21, 3.21, World.branco)
	o:enfeite("Travesseiro", -1, 1, 2.94, 3.3, 2, 3.1, World.branco)
	o:caixa("Degrau", -1.3, 1.3, 0, 0.9, -4.6, -3.3, METAL)
	o:ponto("maca_de_exame", 0, 3.8, 0)
end

-- Cartaz de letras do exame de vista, na parede (+Z).
function H.cartaz(o: Kit.Obra, y: number)
	o:enfeite("Cartaz", -1.3, 1.3, y - 2, y + 2, -0.12, 0, World.branco)
	for i, t in { "E", "F P", "T O Z", "L P E D" } do
		local h = 1.1 - i * 0.18
		local yy = y + 2.3 - i * 0.95
		o:letreiro(t, 0, yy, -0.05, 2.2, h, World.branco, World.preto)
	end
end

function H.balanca(o: Kit.Obra)
	o:caixa("Balanca", -0.9, 0.9, 0, 0.35, -1.1, 1, World.cinza)
	o:enfeite("Balanca", -0.15, 0.15, 0.35, 5, 0.6, 0.9, World.branco)
	o:enfeite("Balanca", -1.1, 1.1, 4.8, 5.1, 0.6, 0.9, World.branco)
	o:enfeite("Balanca", 0.2, 0.5, 4.7, 5.2, 0.5, 0.95, World.preto)
end

-- Fisioterapia: esteira, barras paralelas e bolas.
function H.esteira(o: Kit.Obra)
	o:caixa("Esteira", -1.5, 1.5, 0, 0.6, -3, 3, World.cinza)
	o:enfeite("Lona", -1.1, 1.1, 0.6, 0.65, -2.9, 2.6, World.preto)
	for _, s in { -1, 1 } do
		o:enfeite("Esteira", s * 1.4 - 0.12, s * 1.4 + 0.12, 0.6, 4.2, 2.4, 2.7, METAL)
		o:enfeite("Esteira", s * 1.4 - 0.12, s * 1.4 + 0.12, 3.6, 3.85, 0.4, 2.6, METAL)
	end
	o:enfeite("Painel", -1.5, 1.5, 4, 5, 2.4, 2.8, World.preto)
	o:enfeite("Painel", -0.9, 0.9, 4.25, 4.75, 2.34, 2.4, World.lima, LUZ)
end

function H.barras(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	o:enfeite("Colchonete", -m, m, 0, 0.15, -1.9, 1.9, World.azulClaro)
	for _, z in { -1.7, 1.7 } do
		o:enfeite("Barra", -m, m, 3.1, 3.35, z - 0.14, z + 0.14, World.betula)
		for _, x in { -m + 0.4, 0, m - 0.4 } do
			o:enfeite("Barra", x - 0.12, x + 0.12, 0, 3.1, z - 0.12, z + 0.12, METAL)
		end
	end
	o:ponto("fisioterapia", 0, 3, 0, 90)
end

function H.bola(o: Kit.Obra, diametro: number, cor: Color3)
	local p =
		Pecas.nova(o.pai, "Bola", Vector3.one * diametro, o.cf * CFrame.new(0, diametro / 2, 0), cor, Mat.built, false)
	p.Shape = Enum.PartType.Ball
end

-- Mesa redonda da lanchonete com três cadeiras.
function H.mesaRedonda(o: Kit.Obra, cor: Color3?)
	o:coluna("Pe", 0, 0, 0, 0.2, 2, World.cinza, false)
	o:coluna("Pe", 0, 0, 0.2, 2.8, 0.4, World.cinza)
	o:coluna("Mesa", 0, 0, 2.8, 3.1, 4.4, World.betula)
	for i = 0, 2 do
		local c = o:em(CFrame.Angles(0, i * 2 * math.pi / 3, 0) * CFrame.new(0, 0, 3.1))
		c:caixa("Cadeira", -0.95, 0.95, 1.5, 1.8, -0.9, 0.9, cor or VERDE)
		c:caixa("Cadeira", -0.95, 0.95, 1.8, 4, 0.7, 0.95, cor or VERDE)
		for _, x in { -0.75, 0.75 } do
			c:enfeite("Pe", x - 0.1, x + 0.1, 0, 1.5, -0.75, -0.55, World.cinza)
			c:enfeite("Pe", x - 0.1, x + 0.1, 0, 1.5, 0.6, 0.8, World.cinza)
		end
	end
	o:enfeite("Xicara", 0.5, 0.9, 3.1, 3.5, -0.7, -0.3, World.branco)
end

-- Ambulância parada (enfeite, sem motor): 18 de comprimento, frente em -Z.
function H.ambulancia(o: Kit.Obra)
	local branco = World.branco
	o:caixa("Chassi", -3.4, 3.4, 1, 1.9, -8.6, 8.8, World.preto)
	-- baú
	o:caixa("Bau", -3.8, 3.8, 1.9, 9, -2, 8.8, branco)
	o:enfeite("Teto", -3.6, 3.6, 9, 9.3, -1.8, 8.6, World.quartzo)
	-- cabine: capô, para-brisa inclinado e teto
	o:caixa("Capo", -3.5, 3.5, 1.9, 4.6, -8.8, -5.4, branco)
	o:caixa("Cabine", -3.5, 3.5, 1.9, 4.7, -5.4, -2, branco)
	local tam = Vector3.new(6.6, 3, 2)
	Pecas.cunha(o.pai, "ParaBrisa", tam, o.cf * CFrame.new(0, 6.2, -4.9), World.vidroEscuro, Mat.glass, true)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 3.3, 3.5)
		Pecas.cunha(
			o.pai,
			"Coluna",
			Vector3.new(0.2, 3, 2),
			o.cf * CFrame.new((a + b) / 2, 6.2, -4.9),
			branco,
			Mat.built,
			false
		)
	end
	o:caixa("Cabine", -3.5, 3.5, 4.7, 7.7, -3.9, -2, World.vidroEscuro)
	o:caixa("Cabine", -3.5, 3.5, 7.7, 8.1, -4.1, -2, branco)
	o:enfeite("Cabine", -3.52, 3.52, 4.7, 7.7, -2.5, -2, branco)
	-- giroflex
	o:enfeite("Giroflex", -2.8, 2.8, 8.1, 8.4, -3.7, -2.4, World.cinza)
	o:enfeite("Giroflex", -2.7, -0.6, 8.4, 9.1, -3.6, -2.5, World.vermelho)
	o:enfeite("Giroflex", 0.6, 2.7, 8.4, 9.1, -3.6, -2.5, World.azul)
	for _, s in { -1, 1 } do
		o:enfeite("Giroflex", s * 3 - 0.6, s * 3 + 0.6, 8.2, 8.8, 8.8, 8.95, World.vermelho)
	end
	-- frente
	o:enfeite("Grade", -1.9, 1.9, 2.6, 3.9, -8.9, -8.8, World.cinza)
	o:enfeite("ParaChoque", -3.7, 3.7, 1.2, 2.2, -9.1, -8.6, World.cinza)
	o:enfeite("Faixa", -3.55, 3.55, 4.1, 4.5, -8.85, -5.4, VERDE)
	for _, s in { -1, 1 } do
		o:enfeite("Farol", s * 2.75 - 0.55, s * 2.75 + 0.55, 2.8, 3.8, -8.95, -8.8, World.quartzo)
		o:enfeite("Retrovisor", s * 3.9 - 0.35, s * 3.9 + 0.35, 5, 6.2, -5, -4.7, World.preto)
		o:enfeite("Lanterna", s * 3.3 - 0.3, s * 3.3 + 0.3, 2.4, 3.8, 8.8, 8.9, World.vermelho)
		-- faixa, cruz e nome dos dois lados
		local lado = o:em(CFrame.new(s * 3.8, 0, 3.4) * CFrame.Angles(0, -s * math.pi / 2, 0))
		lado:enfeite("Faixa", -5.4, 5.4, 3.4, 4.5, -0.08, 0, VERDE)
		lado:enfeite("Faixa", -5.4, 5.4, 4.65, 4.85, -0.08, 0, World.amarelo)
		H.cruz(lado, 3.4 * s, 6.8, 0.2, 2.2, VERDE)
		lado:letreiro("AMBULÂNCIA", -1.4 * s, 6.8, 0.3, 6.6, 1.5, branco, VERDE)
		for _, z in { -6.2, 5.6 } do
			local roda = o.cf * CFrame.new(s * 3.3, 1.4, z)
			Pecas.cilindro(o.pai, "Pneu", 2.8, 1.1, roda, World.preto, Mat.built, false)
			Pecas.cilindro(o.pai, "Calota", 1.5, 1.2, roda, METAL, Mat.built, false)
		end
		o:enfeite("Macaneta", s * 3.5 - 0.08, s * 3.5 + 0.08, 4.2, 4.4, -3, -2.4, World.preto)
	end
	-- portas de trás
	local tras = o:em(CFrame.new(0, 0, 8.8) * CFrame.Angles(0, math.pi, 0))
	tras:enfeite("Fresta", -0.06, 0.06, 2.2, 8.4, -0.06, 0, World.cinza)
	for _, s in { -1, 1 } do
		tras:enfeite("Janela", s * 1.6 - 1, s * 1.6 + 1, 6, 7.8, -0.08, 0, World.vidroEscuro)
		tras:enfeite("Puxador", s * 0.6 - 0.1, s * 0.6 + 0.1, 4, 5.2, -0.2, 0, World.cinza)
	end
	tras:enfeite("Faixa", -2.8, 2.8, 2.8, 3.6, -0.08, 0, VERDE)
end

return H
