--!strict
-- Medidas, cores e pequenos enfeites que todas as partes do Teatro usam (VOX-29).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local D = {}

D.PISO = 4 -- foyer, palco e bastidores
D.ANDAR = 19 -- galeria, 1º balcão e camarotes de baixo
D.ANDAR2 = 33 -- 2º balcão, camarotes de cima e sala de ensaio
D.TETO = 50
D.TORRE = 62 -- alto da caixa do palco
D.MX = 50 -- paredes de fora
D.HX = 39 -- paredes da sala (entre as duas ficam os corredores)
D.ZF = -60 -- parede da frente
D.ZS = -32 -- foyer | sala
D.ZC = -26 -- onde a plateia começa a descer
D.ZA = 26 -- beira do palco
D.ZP = 29 -- boca de cena
D.ZB = 54 -- fundo do palco
D.ZT = 70 -- fundos
D.CARGA = { 31, 43 } -- z da porta de carga, no palco
D.FILAS = 12
D.PASSO = 3.8
D.CORREDOR = { 40.4, 44.4 } -- x das portas dos corredores, iguais nos três andares
D.ESCADA = { 43.8, -27, -12 } -- escada para o 2º balcão: x de dentro, z de baixo e de cima

-- prédio antigo: tijolo escurecido, pedra gasta, ardósia e ferro
D.TIJOLO =
	World.tijolo:Lerp(World.marrom, 0.5):Lerp(World.vermelho, 0.12):Lerp(World.cinza, 0.3):Lerp(World.preto, 0.12)
D.TIJOLO2 = D.TIJOLO:Lerp(World.preto, 0.22)
D.PEDRA = World.arenito:Lerp(World.pedra, 0.68):Lerp(World.marrom, 0.1)
D.PEDRA2 = D.PEDRA:Lerp(World.cinza, 0.28)
D.ARDOSIA = World.cinza:Lerp(World.cinzaClaro, 0.14)
D.FERRO = World.preto:Lerp(World.cinza, 0.45)
-- por dentro: creme, madeira escura, bronze e vinho fechado
D.DENTRO = World.arenito:Lerp(World.quartzo, 0.4):Lerp(World.pedra, 0.2)
D.MADEIRA = World.marrom:Lerp(World.preto, 0.42)
D.OURO = World.latao:Lerp(World.marrom, 0.28)
D.VINHO = World.vermelho:Lerp(World.preto, 0.62)
D.VELUDO = World.vermelho:Lerp(World.preto, 0.4)

local PECAS = { "HAMLET", "MACBETH", "OTELO", "ANTÍGONA" }
local FUNDOS = { D.VINHO, World.preto:Lerp(World.cinza, 0.5), World.verde:Lerp(World.preto, 0.5) }

-- Cartaz sóbrio numa moldura de madeira, na parede (+Z): só o título e dois fios de bronze.
function D.cartaz(o: Kit.Obra, i: number, y: number, altura: number)
	local cor = FUNDOS[(i - 1) % #FUNDOS + 1]
	local m = altura * 0.34
	o:enfeite("Moldura", -m - 0.35, m + 0.35, y - 0.35, y + altura + 0.35, -0.22, 0, D.MADEIRA)
	o:enfeite("Cartaz", -m, m, y, y + altura, -0.3, -0.22, cor)
	for _, h in { 0.3, 0.7 } do
		o:enfeite("Fio", -m + 0.5, m - 0.5, y + altura * h, y + altura * h + 0.12, -0.34, -0.3, D.OURO)
	end
	o:letreiro(PECAS[(i - 1) % #PECAS + 1], 0, y + altura * 0.51, -0.3, m * 2 - 0.8, altura * 0.17, cor, D.DENTRO)
end

-- Espelho com moldura de bronze na parede (+Z).
function D.espelho(o: Kit.Obra, y: number, largura: number, altura: number)
	local m = largura / 2
	o:enfeite("Moldura", -m - 0.4, m + 0.4, y - 0.4, y + altura + 0.4, -0.2, 0, D.OURO)
	local e = o:enfeite("Espelho", -m, m, y, y + altura, -0.28, -0.2, World.vidro, Style.Material.glass)
	e.Reflectance = 0.35
end

-- Placa de madeira com letras de bronze; graus como em P.placa.
function D.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	local f = o:em(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus), 0))
	f:letreiro(texto, 0, 0, 0, largura, 1.5, D.MADEIRA, D.OURO:Lerp(World.quartzo, 0.35))
end

-- Arandela de bronze na parede (+Z). Só o vidro brilha: a luz vem do teto.
function D.arandela(o: Kit.Obra, y: number)
	o:enfeite("Arandela", -0.35, 0.35, y - 1.2, y + 0.4, -0.2, 0, D.OURO)
	o:enfeite("Arandela", -0.7, 0.7, y, y + 0.2, -0.9, -0.2, D.OURO)
	o:enfeite("Arandela", -0.45, 0.45, y + 0.2, y + 1.3, -0.8, -0.2, World.betula, Style.Material.light)
end

return D
