--!strict
-- Peças da Favela (VOX-28): janela simples, telhado de telha ondulada, varanda de tábua, postes
-- com fios, barracas, caixa d'água, antena, moto. y = 0 é o chão ou o piso; a frente é -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood

local Q = {}

Q.POSTE = World.abeto:Lerp(World.marrom, 0.45)
Q.MADEIRA = World.carvalho:Lerp(World.laranja, 0.18)
Q.ESCURA = World.abeto:Lerp(World.preto, 0.2)
Q.PEDRA = World.pedra:Lerp(World.cinzaClaro, 0.5)
Q.TELHA = { World.branco:Lerp(World.cinzaClaro, 0.5), World.cinzaClaro:Lerp(World.cinza, 0.1) }
Q.LONAS = {
	{ World.ciano, World.branco },
	{ World.vermelho, World.branco },
	{ World.amarelo, World.quartzo },
	{ World.verde, World.quartzo },
}

---------------------------------------------------------------------------------------------
-- Casa

-- Janela de casa simples: vidro escuro com uma folha de madeira e o peitoril.
function Q.janela(o: Kit.Obra, eixo: string, pos: number, vao: Kit.Vao, cor: Color3, fora: number)
	local f = o:naParede(eixo, pos, (vao[1] + vao[2]) / 2)
	local m = (vao[2] - vao[1]) / 2
	f:vidro(-m, m, vao[3], vao[4], -0.1, 0.1)
	f:enfeite("Caixilho", -0.12, 0.12, vao[3], vao[4], -0.2, 0.2, cor)
	local z0, z1 = if fora < 0 then -0.9 else 0, if fora < 0 then 0 else 0.9
	f:enfeite("Peitoril", -m - 0.4, m + 0.4, vao[3] - 0.45, vao[3], z0, z1, cor)
end

-- Telhado de telhas onduladas: fiadas claras e escuras, caindo para a frente ou para trás.
function Q.telhado(o: Kit.Obra, w: number, d: number, y: number, tomba: number)
	local beiral = 1.5
	local n = math.max(5, math.round((w + beiral * 2) / 2.7))
	local passo = (w + beiral * 2) / n
	local f = o:em(CFrame.new(0, y + 1.25, 0) * CFrame.Angles(math.rad(tomba), 0, 0))
	for i = 1, n do
		local x = -w / 2 - beiral + (i - 1) * passo
		local alto = if i % 2 == 0 then 0.42 else 0
		f:caixa("Telha", x, x + passo, alto, alto + 0.55, -d / 2 - beiral, d / 2 + beiral, Q.TELHA[i % 2 + 1])
	end
	f:caixa("Caibro", -w / 2 - 0.6, w / 2 + 0.6, -0.5, 0.05, -d / 2 - 0.9, -d / 2 - 0.4, Q.ESCURA)
	f:caixa("Caibro", -w / 2 - 0.6, w / 2 + 0.6, -0.5, 0.05, d / 2 + 0.4, d / 2 + 0.9, Q.ESCURA)
end

-- Varanda de tábua presa na parede da frente (z = 0 é a face da parede).
function Q.varanda(o: Kit.Obra, x0: number, x1: number, avanco: number, tom: number)
	local cor = Q.MADEIRA:Lerp(World.marrom, tom)
	o:caixa("Varanda", x0, x1, -0.45, 0, -avanco, 0, cor, TABUA)
	for _, x in { x0 + 0.2, x1 - 0.2 } do
		o:caixa("Esteio", x - 0.2, x + 0.2, 0, 3.4, -avanco, -avanco + 0.4, Q.ESCURA, LENHO)
		o:barra("MaoFrancesa", Vector3.new(x, -3, 0), Vector3.new(x, -0.4, -avanco + 0.5), 0.35, 0.35, Q.ESCURA)
		o:caixa("Corrimao", x - 0.15, x + 0.15, 2.9, 3.2, -avanco + 0.4, 0, cor, LENHO)
	end
	o:caixa("Corrimao", x0, x1, 2.9, 3.2, -avanco, -avanco + 0.35, cor, LENHO)
	o:caixa("Travessa", x0, x1, 1.3, 1.6, -avanco + 0.05, -avanco + 0.3, cor, LENHO)
end

-- Caixa d'água azul, mais larga em cima, com a tampa e o cano que desce.
function Q.caixaDagua(o: Kit.Obra)
	local azul = World.azulClaro:Lerp(World.azul, 0.12)
	o:caixa("Base", -2.1, 2.1, 0, 0.5, -2.1, 2.1, Q.PEDRA)
	o:coluna("CaixaDagua", 0, 0, 0.5, 2, 3.7, azul)
	o:coluna("CaixaDagua", 0, 0, 2, 3.5, 4.1, azul)
	o:coluna("Aro", 0, 0, 3.3, 3.6, 4.5, azul:Lerp(World.azul, 0.3), false)
	o:coluna("Tampa", 0, 0, 3.6, 4.1, 3.4, azul:Lerp(World.azul, 0.15), false)
	o:enfeite("Cano", 1.9, 2.15, -0.4, 1.4, -0.12, 0.12, World.quartzo)
end

-- Caixa d'água no alto de quatro pés de tijolo, acima da telha.
function Q.torreDagua(o: Kit.Obra, alto: number, tijolo: Color3)
	for _, x in { -1.6, 1.6 } do
		for _, z in { -1.6, 1.6 } do
			o:caixa("PeDaCaixa", x - 0.4, x + 0.4, 0, alto, z - 0.4, z + 0.4, tijolo)
		end
	end
	o:caixa("LajeDaCaixa", -2.4, 2.4, alto, alto + 0.4, -2.4, 2.4, Q.PEDRA)
	Q.caixaDagua(o:em(CFrame.new(0, alto + 0.4, 0)))
end

function Q.antena(o: Kit.Obra)
	o:enfeite("Haste", -0.12, 0.12, 0, 2.2, -0.12, 0.12, World.cinza)
	local f = o:em(CFrame.new(0, 2.4, 0) * CFrame.Angles(math.rad(-55), 0, 0))
	f:coluna("Prato", 0, 0, -0.15, 0.15, 2.4, World.branco, false)
	f:enfeite("Braco", -0.08, 0.08, 0, 1.3, -0.08, 0.08, World.cinza)
end

function Q.arCondicionado(o: Kit.Obra)
	o:enfeite("Condensadora", -1.1, 1.1, 0, 1.6, -0.9, 0, World.branco)
	o:enfeite("Grade", -0.7, 0.5, 0.25, 1.35, -0.98, -0.88, World.cinza)
end

---------------------------------------------------------------------------------------------
-- Rua

local function gancho(p: BasePart, rel: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = rel
	a.Parent = p
	return a
end

-- Poste de madeira com duas cruzetas. Devolve os ganchos dos fios. `luz`: com luminária.
-- `desvia`: quanto as cruzetas vão para o lado da rua (-X), quando tem casa colada no poste.
function Q.poste(o: Kit.Obra, alto: number, luz: boolean, trafo: boolean, desvia: number): { Attachment }
	o:coluna("Poste", 0, 0, -3, alto, 1, Q.POSTE).Material = LENHO
	local ganchos = {}
	for i, y in { alto - 1.2, alto - 3.4 } do
		local c = o:caixa("Cruzeta", -2.6 - desvia, 2.6 - desvia, y - 0.2, y + 0.2, -0.75, -0.4, Q.POSTE, LENHO, false)
		for _, x in if i == 1 then { -2.3, 2.3 } else { 1.6 } do
			o:enfeite("Isolador", x - desvia - 0.18, x - desvia + 0.18, y + 0.2, y + 0.65, -0.75, -0.4, World.quartzo)
			table.insert(ganchos, gancho(c, Vector3.new(x, 0.6, 0)))
		end
	end
	if trafo then
		o:coluna("Transformador", 1.1, 0, alto - 7, alto - 4.4, 1.6, World.cinzaClaro, false)
	end
	if luz then
		local n = o:grupo("Luz")
		n:enfeite("Braco", -3.4, 0, alto - 6.2, alto - 5.9, -0.15, 0.15, World.cinza)
		local l = n:enfeite("Lampada", -4, -2.8, alto - 6.5, alto - 6.2, -0.45, 0.45, World.betula)
		PatioPecas.luz(l, 25, 0.42);
		(l:FindFirstChildWhichIsA("PointLight") :: PointLight).Color = Color3.fromRGB(255, 214, 158)
		PatioPecas.noite(n)
	end
	return ganchos
end

-- Fio entre dois ganchos, com a barriga do peso dele.
function Q.fio(a: Attachment, b: Attachment, barriga: number)
	local d = b.WorldPosition - a.WorldPosition
	local desce = Vector3.new(0, -barriga * 1.35, 0)
	local ida, volta = d / 3 + desce, d / 3 - desce
	-- a curva sai pelo eixo X de cada ponta
	local pa, pb = a:Clone(), b:Clone()
	pa.Parent, pb.Parent = a.Parent, b.Parent
	pa.WorldCFrame = CFrame.fromMatrix(a.WorldPosition, ida.Unit, ida.Unit:Cross(Vector3.zAxis).Unit)
	pb.WorldCFrame = CFrame.fromMatrix(b.WorldPosition, volta.Unit, volta.Unit:Cross(Vector3.zAxis).Unit)
	local f = Instance.new("Beam")
	f.Name = "Fio"
	f.Attachment0, f.Attachment1 = pa, pb
	f.CurveSize0, f.CurveSize1 = ida.Magnitude, volta.Magnitude
	f.Segments = 8
	f.Width0, f.Width1 = 0.14, 0.14
	f.FaceCamera = true
	f.Color = ColorSequence.new(World.preto)
	f.Transparency = NumberSequence.new(0)
	f.LightInfluence = 1
	f.Parent = a.Parent
end

-- Varal de roupa entre dois pontos da obra.
function Q.varal(o: Kit.Obra, a: Vector3, b: Vector3, s: Random)
	o:barra("Varal", a, b, 0.08, 0.08, World.branco)
	local d = b - a
	local n = math.max(2, math.floor(d.Magnitude / 2.6))
	local cores = { World.vermelho, World.branco, World.azulClaro, World.amarelo, World.rosa, World.lima }
	for i = 1, n do
		local p = a + d * ((i - 0.5) / n)
		local f = o:em(CFrame.lookAt(p, p + Vector3.new(-d.Z, 0, d.X)))
		local w, h = s:NextNumber(0.6, 0.95), s:NextNumber(1.5, 2.6)
		f:enfeite("Roupa", -w, w, -h, 0.05, -0.08, 0.08, cores[s:NextInteger(1, #cores)], Enum.Material.Fabric)
	end
end

-- Barraca de feira com toldo listrado e caixotes. `tom` escolhe a lona e o que ela vende.
function Q.barraca(o: Kit.Obra, w: number, tom: number)
	local m = w / 2
	for _, x in { -m + 0.3, m - 0.3 } do
		o:caixa("Esteio", x - 0.25, x + 0.25, 0, 7.4, -2.4, -1.9, Q.MADEIRA, LENHO)
		o:caixa("Esteio", x - 0.25, x + 0.25, 0, 8.6, 2.6, 3.1, Q.MADEIRA, LENHO)
	end
	o:caixa("Piso", -m - 0.8, m + 0.8, -2, 0.06, -3, 3.6, Q.PEDRA)
	o:caixa("Balcao", -m, m, 0, 2.9, -2.2, -0.9, Q.MADEIRA:Lerp(World.marrom, 0.3), TABUA)
	o:caixa("Prateleira", -m + 0.6, m - 0.6, 0, 4.4, 2.2, 3, Q.MADEIRA, TABUA)
	local lona = Q.LONAS[tom % #Q.LONAS + 1]
	local f = o:em(CFrame.new(0, 8.1, 0.3) * CFrame.Angles(math.rad(-11), 0, 0))
	local n = math.max(4, math.round(w / 1.8))
	local passo = (w + 1.6) / n
	for i = 1, n do
		local x = -m - 0.8 + (i - 1) * passo
		f:enfeite("Lona", x, x + passo, 0, 0.25, -4.2, 3.6, lona[i % 2 + 1], Enum.Material.Fabric)
	end
	local frutas = { World.laranja, World.vermelho, World.lima, World.amarelo, World.roxo }
	local k = math.max(2, math.floor(w / 2.6))
	for i = 1, k do
		local x = -m + (i - 0.5) * w / k
		o:enfeite("Caixote", x - 0.95, x + 0.95, 2.9, 3.4, -2.3, -0.8, Q.ESCURA)
		o:enfeite("Frutas", x - 0.8, x + 0.8, 3.4, 3.75, -2.15, -0.95, frutas[(i + tom) % #frutas + 1])
	end
end

function Q.caixote(o: Kit.Obra, l: number, cor: Color3?)
	local m = l / 2
	o:caixa("Caixote", -m, m, 0, l * 0.8, -m, m, cor or Q.MADEIRA, TABUA)
	o:enfeite("Cinta", -m - 0.06, m + 0.06, l * 0.3, l * 0.45, -m - 0.06, m + 0.06, Q.ESCURA)
end

function Q.moto(o: Kit.Obra, cor: Color3)
	for _, z in { -2.1, 2.1 } do
		local f = o:em(CFrame.new(0, 1, z))
		f:naParede("z", 0, 0):disco("Roda", 0, 0, 0, 2, 0.45, World.preto, false)
		f:naParede("z", 0, 0):disco("Cubo", 0, 0, 0, 0.8, 0.5, World.cinzaClaro, false)
	end
	o:caixa("Motor", -0.4, 0.4, 0.8, 1.9, -0.9, 0.9, World.cinza)
	o:enfeite("Tanque", -0.5, 0.5, 1.9, 2.7, -1.2, 0.3, cor)
	o:enfeite("Banco", -0.45, 0.45, 2.1, 2.5, 0.3, 2.4, World.preto)
	o:enfeite("Paralama", -0.3, 0.3, 2, 2.2, 1.6, 3, cor)
	o:barra("Garfo", Vector3.new(0, 1, -2.1), Vector3.new(0, 3.3, -1.2), 0.3, 0.3, World.cinzaClaro)
	o:enfeite("Guidao", -1.2, 1.2, 3.2, 3.4, -1.3, -1.1, World.preto)
	o:enfeite("Farol", -0.3, 0.3, 2.6, 3.2, -1.75, -1.4, World.betula)
end

-- Engradado comprido com tampa solta (o que a facção guarda).
function Q.engradado(o: Kit.Obra, cor: Color3)
	o:caixa("Engradado", -2.2, 2.2, 0, 1.5, -0.9, 0.9, cor, TABUA)
	for _, x in { -1.5, 1.5 } do
		o:enfeite("Cinta", x - 0.2, x + 0.2, -0.02, 1.56, -0.95, 0.95, World.cinza)
	end
end

return Q
