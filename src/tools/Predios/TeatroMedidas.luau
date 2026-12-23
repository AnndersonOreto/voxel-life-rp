--!strict
-- Medidas, cores e pequenos enfeites que todas as partes do Teatro usam (VOX-29).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local D = {}

D.PISO = 4 -- foyer, palco e bastidores
D.ANDAR = 17 -- galeria, balcão e camarotes
D.TETO = 36
D.TORRE = 46 -- alto da caixa do palco
D.MX = 40
D.ZF = -52 -- parede da frente
D.ZS = -26 -- foyer | sala
D.ZC = -21 -- onde a plateia começa a descer
D.ZA = 21 -- beira do palco
D.ZP = 24 -- boca de cena
D.ZB = 48 -- fundo do palco
D.ZT = 65 -- fundos
D.CARGA = { 28, 40 } -- z da porta de carga, no palco
D.FILAS = 10
D.PASSO = 3.8

D.FORA = World.arenito:Lerp(World.quartzo, 0.5)
D.DENTRO = World.quartzo
D.OURO = World.latao
D.VINHO = World.vermelho:Lerp(World.preto, 0.3)

-- Máscara do teatro (alegre ou triste), de frente para -Z.
function D.mascara(o: Kit.Obra, r: number, alegre: boolean, cor: Color3)
	local escuro = World.preto:Lerp(cor, 0.25)
	o:enfeite("Mascara", -r * 0.8, r * 0.8, -r * 0.3, r, -0.3, 0, cor)
	o:enfeite("Mascara", -r * 0.6, r * 0.6, -r * 0.8, -r * 0.3, -0.3, 0, cor)
	o:enfeite("Mascara", -r * 0.3, r * 0.3, -r * 1.1, -r * 0.8, -0.3, 0, cor)
	for _, s in { -1, 1 } do
		local x = s * r * 0.38
		o:enfeite("Olho", x - r * 0.2, x + r * 0.2, r * 0.25, r * 0.5, -0.38, -0.3, escuro)
		local y = if alegre then -r * 0.35 else -r * 0.6
		local bx = s * r * 0.36
		o:enfeite("Boca", bx - r * 0.12, bx + r * 0.12, y, y + r * 0.22, -0.38, -0.3, escuro)
	end
	local y = if alegre then -r * 0.58 else -r * 0.42
	o:enfeite("Boca", -r * 0.26, r * 0.26, y, y + r * 0.22, -0.38, -0.3, escuro)
end

local PECAS = {
	{ "A MEGERA", World.vermelho, World.amarelo },
	{ "O FANTASMA", World.azul, World.quartzo },
	{ "NOITE DE GALA", World.roxo, World.latao },
	{ "SONHO DE VERÃO", World.verde, World.rosa },
}

-- Cartaz emoldurado na parede (+Z).
function D.cartaz(o: Kit.Obra, i: number, y: number, altura: number)
	local c = PECAS[(i - 1) % #PECAS + 1] :: any
	local m = altura * 0.34
	o:enfeite("Moldura", -m - 0.3, m + 0.3, y - 0.3, y + altura + 0.3, -0.2, 0, D.OURO)
	o:enfeite("Cartaz", -m, m, y, y + altura, -0.3, -0.2, c[2])
	o:enfeite("Cartaz", -m, m, y, y + altura * 0.16, -0.34, -0.3, World.preto)
	D.mascara(o:em(CFrame.new(0, y + altura * 0.45, -0.3)), altura * 0.18, i % 2 == 1, c[3])
	o:letreiro(c[1], 0, y + altura * 0.86, -0.3, m * 2 - 1, altura * 0.13, c[2], c[3])
end

return D
