--!strict
-- Peças do porto (VOX-119): contêiner leve de empilhar, guindaste de cais, pórtico do pátio,
-- empilhadeira de contêiner, cavalo mecânico com carreta, torre de luz, cabeço, defensa, bobina
-- de aço, feixes e o farolete. Cores gastas de porto de verdade. y = 0 é o chão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local N = {}

N.FERRUGEM = World.terracota:Lerp(World.marrom, 0.45)
N.GUINDASTE = World.cinzaClaro:Lerp(World.vidroEscuro, 0.25):Lerp(World.cinza, 0.15)
local AZUL = World.azul:Lerp(World.verde, 0.35):Lerp(World.cinza, 0.5)
N.AMARELO = World.amarelo:Lerp(World.marrom, 0.3)
N.BORRACHA = World.preto:Lerp(World.cinza, 0.3)
N.CORES = {
	N.FERRUGEM,
	AZUL,
	World.verde:Lerp(World.cinza, 0.6),
	World.cinzaClaro:Lerp(World.pedra, 0.4),
	N.FERRUGEM:Lerp(World.cinza, 0.35),
	World.pedra:Lerp(World.betula, 0.35),
	AZUL:Lerp(World.preto, 0.35),
	World.quartzo:Lerp(World.pedra, 0.3),
} :: { Color3 }

N.CONTEINER = Vector3.new(8, 8.4, 20) -- a mesma medida de I.conteiner

-- Contêiner fechado, ao longo de z. `lados`: quais dos lados -x e +x aparecem (os de dentro da
-- pilha ficam lisos).
function N.conteiner(o: Kit.Obra, cor: Color3, menos: boolean, mais: boolean)
	local g = o:grupo("Conteiner")
	local escuro = cor:Lerp(World.preto, 0.22)
	g:caixa("Corpo", -3.9, 3.9, 0.15, 8.3, -9.9, 9.9, cor)
	for _, z in { -9.95, 9.65 } do
		g:enfeite("Quadro", -4, 4, 0, 0.5, z, z + 0.3, escuro)
		g:enfeite("Quadro", -4, 4, 7.9, 8.4, z, z + 0.3, escuro)
	end
	for _, s in { -1, 1 } do
		if (s == -1 and menos) or (s == 1 and mais) then
			for i = 0, 6 do
				local z = -8.1 + i * 2.7
				g:enfeite("Friso", s * 3.96 - 0.08, s * 3.96 + 0.08, 0.6, 7.8, z - 0.55, z + 0.55, escuro)
			end
		end
		g:enfeite("Tranca", s * 1 - 0.1, s * 1 + 0.1, 0.5, 7.9, -10.06, -9.9, I.ACO)
		g:enfeite("Tranca", s * 2.8 - 0.1, s * 2.8 + 0.1, 0.5, 7.9, -10.06, -9.9, I.ACO)
	end
end

local function lampadaVermelha(o: Kit.Obra, x: number, y: number, z: number)
	local g = o:grupo("LuzDeTopo")
	local l = g:enfeite("Lampada", x - 0.5, x + 0.5, y, y + 1, z - 0.5, z + 0.5, World.vermelho)
	PatioPecas.luz(l, 18, 0.8);
	(l:FindFirstChildOfClass("PointLight") :: PointLight).Color = Color3.fromRGB(255, 70, 60)
	PatioPecas.noite(g)
end

-- Rodízios de trilho embaixo de uma perna (ao longo de x).
local function rodizio(g: Kit.Obra, x: number, z: number, cor: Color3)
	g:caixa("Truque", x - 4, x + 4, 1.4, 3.2, z - 0.9, z + 0.9, cor)
	for _, d in { -3, -1, 1, 3 } do
		local cf = g.cf * CFrame.new(x + d, 0.95, z) * CFrame.Angles(0, math.pi / 2, 0)
		Pecas.cilindro(g.pai, "Roda", 1.7, 0.7, cf, I.ESCURO, Mat.built, false)
	end
end

N.TRILHOS = 12 -- meia distância entre os dois trilhos do guindaste
N.LANCA = 47 -- altura da lança

-- Guindaste de cais. A água fica em +z; os trilhos correm em x, em z = ±TRILHOS. `erguida`: a
-- lança sobe, como fica sem navio. `carga`: contêiner pendurado.
function N.guindaste(o: Kit.Obra, erguida: boolean, carga: Color3?)
	local g = o:grupo("GuindasteDeCais")
	local cor, r, h = N.GUINDASTE, N.TRILHOS, N.LANCA
	local escura = cor:Lerp(World.preto, 0.25)
	for _, x in { -9, 9 } do
		for _, z in { -r, r } do
			rodizio(g, x, z, escura)
			g:caixa("Perna", x - 1.1, x + 1.1, 3.2, h, z - 1.1, z + 1.1, cor)
			-- ferrugem que escorre das emendas
			g:enfeite("Ferrugem", x - 0.5, x + 0.3, 14, 18.6, z - 1.16, z + 1.16, N.FERRUGEM)
			g:enfeite("Ferrugem", x - 1.16, x + 1.16, 3.3, 4.6, z - 0.8, z + 0.6, N.FERRUGEM)
		end
		I.viga(g, "Travessa", Vector3.new(x, 20, -r), Vector3.new(x, 20, r), 1.6, 2.4, cor)
		g:barra("Diagonal", Vector3.new(x, 21, -r), Vector3.new(x, h - 1, r), 1, 1, cor)
		g:barra("Diagonal", Vector3.new(x, 34, -r), Vector3.new(x, h - 1, -r + 8), 0.8, 0.8, cor)
	end
	for _, z in { -r, r } do
		g:caixa("Travessa", -9, 9, 18.8, 21.2, z - 0.8, z + 0.8, cor)
		g:caixa("Travessa", -9, 9, h - 2, h, z - 0.8, z + 0.8, cor)
	end
	-- viga de trás, casa de máquinas e contrapeso
	for _, x in { -3, 3 } do
		g:caixa("Lanca", x - 0.7, x + 0.7, h, h + 3, -36, r + 2, cor)
	end
	for i = 0, 5 do
		g:enfeite("Travessao", -3, 3, h + 0.3, h + 1.1, -35 + i * 9, -34.2 + i * 9, escura)
	end
	g:caixa("CasaDeMaquinas", -5.5, 5.5, h + 3, h + 11, -34, -18, World.quartzo:Lerp(World.pedra, 0.35))
	g:enfeite("Faixa", -5.6, 5.6, h + 3, h + 4.2, -34.1, -17.9, escura)
	for _, x in { -5.56, 5.56 } do
		g:enfeite("Veneziana", x - 0.06, x + 0.06, h + 6, h + 9.4, -31, -21, I.ESCURO)
	end
	-- torre em A e tirantes
	local topo = Vector3.new(0, h + 27, r - 4)
	for _, x in { -6, 6 } do
		I.viga(g, "TorreEmA", Vector3.new(x, h, r), topo + Vector3.new(x * 0.4, 0, 0), 1.3, 1.3, cor)
		g:barra("TorreEmA", Vector3.new(x, h, -r), topo + Vector3.new(x * 0.4, 0, 0), 0.9, 0.9, cor)
		g:barra("Tirante", topo + Vector3.new(x * 0.4, 0, 0), Vector3.new(x * 0.5, h + 3, -34), 0.45, 0.45, escura)
	end
	g:caixa("Topo", -3.4, 3.4, topo.Y - 0.8, topo.Y + 0.8, topo.Z - 1, topo.Z + 1, cor)
	lampadaVermelha(g, 0, topo.Y + 0.8, topo.Z)
	-- lança sobre a água
	local l = g:em(CFrame.new(0, h + 1.5, r + 2) * CFrame.Angles(math.rad(if erguida then -78 else 0), 0, 0))
	local compr = 54
	for _, x in { -3, 3 } do
		l:caixa("Lanca", x - 0.7, x + 0.7, -1.5, 1.5, 0, compr, cor)
	end
	for i = 0, 6 do
		l:enfeite("Travessao", -3, 3, -1.2, -0.4, i * 8.8, i * 8.8 + 0.8, escura)
	end
	for _, t in { 0.45, 0.95 } do
		for _, x in { -3, 3 } do
			local ponta = g.cf:PointToObjectSpace(l.cf * Vector3.new(x, 1.5, compr * t))
			g:barra("Tirante", topo + Vector3.new(x * 0.8, 0, 0), ponta, 0.45, 0.45, escura)
		end
	end
	-- cabine do operador e o carro com o quadro que pega o contêiner
	local z = if erguida then -2 else 20
	g:caixa("Cabine", 3.8, 9, h - 7, h - 1, z - 3, z + 3, World.quartzo:Lerp(World.pedra, 0.35))
	g:enfeite("Vidro", 3.7, 9.1, h - 5.6, h - 2.4, z - 1.6, z + 3.1, World.vidroEscuro, Mat.glass)
	g:caixa("Carro", -4, 4, h - 1.6, h, z - 4, z + 4, escura)
	local y = if carga then 26 else 33
	for _, x in { -2.6, 2.6 } do
		for _, d in { -3, 3 } do
			g:enfeite("Cabo", x - 0.1, x + 0.1, y, h - 1.6, z + d - 0.1, z + d + 0.1, I.ESCURO)
		end
	end
	local q = em(g, 0, 0, z, 90)
	q:caixa("Quadro", -1.2, 1.2, y - 1, y, -10, 10, N.AMARELO)
	for _, d in { -9.4, 9.4 } do
		q:caixa("Quadro", -4, 4, y - 1.2, y - 0.2, d - 0.5, d + 0.5, N.AMARELO)
	end
	if carga then
		N.conteiner(em(q, 0, y - 9.7, 0), carga, true, true)
	end
	-- escada de mão até a passarela das travessas, a 21 de altura
	local truss = Instance.new("TrussPart")
	truss.Name = "EscadaDeMao"
	truss.Anchored = true
	truss.Size = Vector3.new(2, 22, 2)
	truss.CFrame = g.cf * CFrame.new(-9, 11.1, -r - 2.3)
	truss.Color = N.AMARELO
	truss.Material = Mat.built
	truss.Parent = g.pai
	g:caixa("Passarela", -7.8, 9, 21.2, 21.6, -r - 4, -r + 0.8, I.ACO, Enum.Material.DiamondPlate)
	for _, y1 in { 23.2, 25 } do
		g:barra("GuardaCorpo", Vector3.new(-7.6, y1, -r - 3.8), Vector3.new(9, y1, -r - 3.8), 0.2, 0.2, N.AMARELO)
	end
	for i = 0, 4 do
		local x = -7.6 + i * 4.15
		g:barra("GuardaCorpo", Vector3.new(x, 21.6, -r - 3.8), Vector3.new(x, 25, -r - 3.8), 0.2, 0.2, N.AMARELO)
	end
	g:caixa("Barreira", -7.8, 9, 21.6, 25, -r - 4, -r - 3.7, I.ACO).Transparency = 1
	-- refletores embaixo das travessas
	for _, x in { -6, 6 } do
		local p = g:enfeite("Lampada", x - 0.9, x + 0.9, 18.3, 18.8, -r - 0.6, -r + 0.6, World.quartzo)
		PatioPecas.luz(p, 40, 0.7)
	end
	PatioPecas.noite(g)
end

-- Pórtico de pneus do pátio: passa por cima de um bloco de contêineres. O vão é em x.
function N.portico(o: Kit.Obra, meia: number, alto: number, carga: Color3)
	local g = o:grupo("PorticoDoPatio")
	local cor = N.AMARELO:Lerp(World.cinza, 0.15)
	for _, s in { -1, 1 } do
		local x = s * meia
		for _, z in { -9, 9 } do
			g:caixa("Perna", x - 0.9, x + 0.9, 3.4, alto, z - 0.9, z + 0.9, cor)
			local cf = g.cf * CFrame.new(x, 1.8, z)
			Pecas.cilindro(g.pai, "Pneu", 3.6, 2, cf, N.BORRACHA, Mat.built, true)
			Pecas.cilindro(g.pai, "Calota", 1.7, 2.1, cf, World.cinzaClaro, Mat.built, false)
		end
		g:caixa("Longarina", x - 1, x + 1, 2.8, 4.6, -11, 11, cor)
		g:caixa("Longarina", x - 0.8, x + 0.8, alto - 2, alto, -10, 10, cor)
		g:enfeite("Ferrugem", x - 1.06, x + 1.06, 2.9, 3.6, -7, -2, N.FERRUGEM)
	end
	g:caixa("Motor", meia - 1.6, meia + 1.6, 4.6, 8.4, -5, 4, World.pedra)
	for _, z in { -4, 4 } do
		g:caixa("Viga", -meia - 2, meia + 2, alto, alto + 2.6, z - 0.8, z + 0.8, cor)
	end
	local c = em(g, -4.4, 0, 0)
	c:caixa("Carro", -5, 5, alto + 2.6, alto + 5, -5, 5, I.ESCURO)
	c:caixa("Cabine", 5, 9, alto - 7, alto - 1.4, -2.4, 2.4, World.quartzo:Lerp(World.pedra, 0.35))
	c:enfeite("Vidro", 4.9, 9.1, alto - 6, alto - 3, -2.5, 1.4, World.vidroEscuro, Mat.glass)
	for _, x in { -2.6, 2.6 } do
		for _, z in { -5, 5 } do
			c:enfeite("Cabo", x - 0.1, x + 0.1, alto - 5, alto + 2.6, z * 0.6 - 0.1, z * 0.6 + 0.1, I.ESCURO)
		end
	end
	c:caixa("Quadro", -1.2, 1.2, alto - 6, alto - 5, -10, 10, World.cinza)
	N.conteiner(em(c, 0, alto - 14.6, 0), carga, true, true)
end

-- Empilhadeira de contêiner (reach stacker), com a frente em -z e um contêiner erguido.
function N.empilhadeira(o: Kit.Obra, carga: Color3?)
	local g = o:grupo("EmpilhadeiraDeConteiner")
	local cor = N.AMARELO
	g:caixa("Chassi", -3.6, 3.6, 2.4, 5, -9, 10, cor)
	g:caixa("Contrapeso", -4, 4, 2.2, 6.6, 7, 11.4, World.cinza)
	g:caixa("Cabine", -2, 2, 5, 10, 0.4, 5.4, I.ESCURO)
	g:enfeite("Vidro", -2.06, 2.06, 6.6, 9.6, 0.3, 4.8, World.vidroEscuro, Mat.glass)
	for _, s in { -1, 1 } do
		for _, q in { { -6.4, 4.8 }, { 6.6, 4 } } do
			local cf = g.cf * CFrame.new(s * 4.4, q[2] / 2, q[1])
			Pecas.cilindro(g.pai, "Pneu", q[2], 2, cf, N.BORRACHA, Mat.built, true)
			Pecas.cilindro(g.pai, "Calota", q[2] * 0.5, 2.1, cf, cor, Mat.built, false)
		end
	end
	I.viga(g, "Lanca", Vector3.new(0, 8.4, 9), Vector3.new(0, 19.4, -13), 1.7, 1.9, cor)
	g:barra("Pistao", Vector3.new(-1.3, 5, -4), Vector3.new(-1.3, 13, -2.5), 0.6, 0.6, I.ACO)
	g:barra("Pistao", Vector3.new(1.3, 5, -4), Vector3.new(1.3, 13, -2.5), 0.6, 0.6, I.ACO)
	g:caixa("Garra", -0.9, 0.9, 16.4, 19.4, -14.4, -12.6, I.ESCURO)
	local q = em(g, 0, 0, -13.6, 90)
	q:caixa("Quadro", -1.2, 1.2, 15.4, 16.4, -10, 10, World.cinza)
	if carga then
		N.conteiner(em(q, 0, 7, 0), carga, true, true)
	end
end

-- Cavalo mecânico do pátio com carreta (frente em -z; 34 de comprimento). O contêiner é opcional.
function N.carreta(o: Kit.Obra, cor: Color3, carga: Color3?)
	local g = o:grupo("Carreta")
	g:caixa("Cabine", -3.8, 3.8, 1.8, 9.2, -17, -11.4, cor)
	g:enfeite("ParaBrisa", -3.4, 3.4, 5.6, 8.5, -17.1, -17, World.vidroEscuro, Mat.glass)
	g:enfeite("Janela", -3.86, 3.86, 5.8, 8.3, -15.8, -12.6, World.vidroEscuro, Mat.glass)
	g:enfeite("Grade", -2.4, 2.4, 2.6, 4.8, -17.1, -17, I.ESCURO)
	g:caixa("ParaChoque", -4, 4, 1, 2.2, -17.6, -16.8, World.cinza)
	for _, s in { -1, 1 } do
		g:enfeite("Farol", s * 3.1 - 0.5, s * 3.1 + 0.5, 2.6, 3.4, -17.16, -17, World.betula)
		g:enfeite("Escapamento", s * 3.3 - 0.3, s * 3.3 + 0.3, 3, 11, -11.2, -10.6, I.ACO)
	end
	g:caixa("Chassi", -1.5, 1.5, 2, 3, -11.4, 17, I.ESCURO)
	g:caixa("Prancha", -3.9, 3.9, 3, 3.6, -7, 17, World.cinza)
	g:enfeite("Lanterna", -3.8, 3.8, 2.3, 2.9, 16.9, 17.05, World.vermelho:Lerp(World.preto, 0.25))
	for _, z in { -14.4, -8, -4.8, 8.6, 12, 15.2 } do
		for _, s in { -1, 1 } do
			local cf = g.cf * CFrame.new(s * 3.3, 1.45, z)
			Pecas.cilindro(g.pai, "Pneu", 2.9, 1.2, cf, N.BORRACHA, Mat.built, false)
			Pecas.cilindro(g.pai, "Calota", 1.5, 1.3, cf, World.cinzaClaro, Mat.built, false)
		end
	end
	if carga then
		N.conteiner(em(g, 0, 3.6, 6.4), carga, true, true)
	end
end

-- Torre de luz do pátio, com seis refletores.
function N.torreDeLuz(o: Kit.Obra, alto: number)
	local g = o:grupo("TorreDeLuz")
	g:caixa("Base", -1.8, 1.8, -0.5, 2.4, -1.8, 1.8, I.CONCRETO)
	g:enfeite("Faixa", -1.84, 1.84, 1.4, 2, -1.84, 1.84, N.AMARELO)
	g:coluna("Mastro", 0, 0, 2.4, alto, 1.1, I.ACO)
	g:coluna("Coroa", 0, 0, alto - 0.6, alto, 5, World.cinza, false)
	for i = 0, 5 do
		local c = g:em(
			CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, alto - 0.9, -3) * CFrame.Angles(math.rad(-28), 0, 0)
		)
		c:enfeite("Refletor", -1.1, 1.1, -0.9, 0.9, -0.5, 0.4, I.ESCURO)
		local l = c:enfeite("Lampada", -0.9, 0.9, -0.7, 0.7, -0.62, -0.5, World.quartzo)
		if i % 2 == 0 then
			PatioPecas.luz(l, 60, 1.1)
		else
			l:SetAttribute("Lampada", true)
		end
	end
	PatioPecas.noite(g)
end

-- Cabeço de amarração, com uma volta de cabo em alguns.
function N.cabeco(o: Kit.Obra, comCabo: boolean)
	local g = o:grupo("Cabeco")
	g:caixa("Base", -1.5, 1.5, 0, 0.35, -1.5, 1.5, I.ESCURO)
	g:coluna("Cabeco", 0, 0, 0.35, 2, 1.5, I.ESCURO)
	g:coluna("Cabeca", 0, 0, 2, 2.7, 2.3, I.ESCURO)
	if comCabo then
		g:coluna("Cabo", 0, 0, 0.4, 1.1, 2.1, World.betula:Lerp(World.marrom, 0.35), false)
		g:coluna("Cabo", 3, 0.4, 0, 0.5, 3.4, World.betula:Lerp(World.marrom, 0.35), false)
		g:coluna("Cabo", 3, 0.4, 0.5, 0.54, 1.5, I.ESCURO, false)
	end
end

-- Defensa de borracha na parede do cais (a parede em -z), com a corrente.
function N.defensa(o: Kit.Obra)
	local g = o:grupo("Defensa")
	g:caixa("Borracha", -1.5, 1.5, -11, -2.4, 0, 1.6, N.BORRACHA)
	g:enfeite("Placa", -1.7, 1.7, -10.4, -3, 1.6, 1.9, I.ESCURO)
	for _, x in { -1.2, 1.2 } do
		g:barra("Corrente", Vector3.new(x, -0.4, 0.1), Vector3.new(x, -3, 1.6), 0.22, 0.22, N.FERRUGEM)
	end
end

-- Bobina de aço deitada em z, no berço de madeira.
function N.bobina(o: Kit.Obra, d: number, largura: number)
	local g = o:grupo("Bobina")
	local y = d / 2 + 0.3
	local cf = g.cf * CFrame.new(0, y, 0) * CFrame.Angles(0, math.pi / 2, 0)
	Pecas.cilindro(g.pai, "Bobina", d, largura, cf, I.ACO:Lerp(World.cinza, 0.25), Mat.built, true)
	Pecas.cilindro(g.pai, "Miolo", d * 0.42, largura + 0.06, cf, I.ESCURO, Mat.built, false)
	Pecas.cilindro(g.pai, "Volta", d * 0.75, largura + 0.03, cf, I.ACO:Lerp(World.cinza, 0.5), Mat.built, false)
	for _, x in { -d * 0.32, d * 0.32 } do
		g:caixa("Berco", x - 0.4, x + 0.4, 0, 1, -largura / 2 - 0.4, largura / 2 + 0.4, World.abeto, Mat.boardwalk)
	end
end

-- Feixe de tubos ao longo de z, em camadas.
function N.tubos(o: Kit.Obra, comprimento: number, base: number, d: number)
	local g = o:grupo("Tubos")
	for camada = 0, base - 2 do
		for i = 1, base - camada do
			local x = (i - (base - camada + 1) / 2) * d
			local cf = g.cf * CFrame.new(x, 0.4 + d / 2 + camada * d * 0.87, 0) * CFrame.Angles(0, math.pi / 2, 0)
			local cor = if (i + camada) % 3 == 0 then N.FERRUGEM else World.cinza:Lerp(World.pedra, 0.4)
			Pecas.cilindro(g.pai, "Tubo", d, comprimento, cf, cor, Mat.built, camada == 0 or i == 1)
			Pecas.cilindro(g.pai, "Boca", d * 0.8, comprimento + 0.05, cf, World.preto, Mat.built, false)
		end
	end
	for _, z in { -comprimento * 0.33, comprimento * 0.33 } do
		g:caixa("Calco", -base * d / 2 - 0.6, base * d / 2 + 0.6, 0, 0.4, z - 0.4, z + 0.4, World.abeto, Mat.boardwalk)
	end
end

-- Caixote de madeira de exportação.
function N.caixote(o: Kit.Obra, lx: number, ly: number, lz: number, s: Random)
	local g = o:grupo("Caixote")
	local cor = World.betula:Lerp(World.carvalho, s:NextNumber(0.2, 0.7))
	local ripa = cor:Lerp(World.marrom, 0.35)
	local x, z = lx / 2, lz / 2
	g:caixa("Caixote", -x, x, 0.4, ly, -z, z, cor, Mat.boardwalk)
	for _, a in { -x, x - 0.5 } do
		g:enfeite("Ripa", a, a + 0.5, 0.4, ly, -z - 0.12, z + 0.12, ripa, Mat.boardwalk)
	end
	for _, y in { 0.4, ly - 0.5 } do
		g:enfeite("Ripa", -x - 0.1, x + 0.1, y, y + 0.5, -z - 0.14, z + 0.14, ripa, Mat.boardwalk)
	end
	for _, a in { -x * 0.6, x * 0.6 } do
		g:caixa("Pe", a - 0.4, a + 0.4, 0, 0.4, -z, z, ripa, Mat.boardwalk)
	end
end

-- Farolete da ponta do molhe: torre de concreto com lanterna que acende à noite.
function N.farolete(o: Kit.Obra)
	local g = o:grupo("Farolete")
	g:coluna("Base", 0, 0, -1, 1.6, 9, I.CONCRETO)
	local y, d = 1.6, 6
	for i = 1, 4 do
		local cor = if i == 3 then World.vermelho:Lerp(World.marrom, 0.35) else World.quartzo:Lerp(World.pedra, 0.25)
		g:coluna("Torre", 0, 0, y, y + 5, d, cor)
		y += 5
		d -= 0.6
	end
	g:coluna("Balcao", 0, 0, y, y + 0.6, 6.4, I.CONCRETO)
	g:coluna("Lanterna", 0, 0, y + 0.6, y + 3.8, 3, World.vidroEscuro, false)
	local l = g:coluna("Lampada", 0, 0, y + 1.2, y + 3.2, 1.5, World.vermelho, false)
	PatioPecas.luz(l, 60, 2);
	(l:FindFirstChildOfClass("PointLight") :: PointLight).Color = Color3.fromRGB(255, 80, 70)
	g:coluna("Teto", 0, 0, y + 3.8, y + 4.4, 4, I.ESCURO, false)
	g:enfeite("Porta", -1.2, 1.2, 1.6, 6.6, -3.1, -2.8, I.ESCURO)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local p = Vector3.new(math.cos(a) * 3, y + 0.6, math.sin(a) * 3)
		g:barra("GuardaCorpo", p, p + Vector3.yAxis * 2, 0.15, 0.15, I.ESCURO)
	end
	PatioPecas.noite(g)
end

return N
