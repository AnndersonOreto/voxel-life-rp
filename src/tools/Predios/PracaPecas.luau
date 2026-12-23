--!strict
-- Peças do parque (VOX-29): pinheiros, árvores, hortênsias, pedras da margem, luminárias,
-- pilares, ponte, deque, pedalinhos, pórtico, letreiro "Voxel Life" e totem de veículos.
-- Sem textos, a não ser o letreiro (pedido do dono).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local GRAMA = Enum.Material.Grass
local LENHO = Enum.Material.WoodPlanks

local C = {}

C.GRAFITE = World.preto:Lerp(World.cinza, 0.35)
C.TIJOLO = World.terracota:Lerp(World.laranja, 0.3)
C.GRANITO = World.pedra:Lerp(World.quartzo, 0.45)
C.PINHEIRO = {
	World.folha:Lerp(World.preto, 0.42),
	World.folha:Lerp(World.preto, 0.34),
	World.verde:Lerp(World.folha, 0.35),
}
C.OUTONO = { World.laranja:Lerp(World.amarelo, 0.35), World.amarelo:Lerp(World.folha, 0.25) }

local GRAFITE = C.GRAFITE

---------------------------------------------------------------------------------------------
-- Natureza

-- Pinheiro alto, com saias quadradas que vão diminuindo.
function C.pinheiro(o: Kit.Obra, altura: number, raio: number, tom: number)
	o:coluna("Tronco", 0, 0, -2, altura * 0.85, 1.5, World.marrom)
	local n = 5
	for i = 0, n - 1 do
		local r = raio * (1 - i / n * 0.86)
		local y = altura * (0.3 + i * 0.145)
		local f = o:em(CFrame.Angles(0, i * 0.7, 0))
		f:enfeite("Folhas", -r, r, y, y + altura * 0.12, -r, r, C.PINHEIRO[(tom + i) % 3 + 1], GRAMA)
	end
end

function C.frondosa(o: Kit.Obra, altura: number, copa: number, cor: Color3)
	o:coluna("Tronco", 0, 0, -2, altura * 0.6, 1.4, World.marrom)
	for i, t in { { 0, 0.62, 0, 1 }, { 0.22, 0.82, -0.12, 0.8 }, { -0.14, 1, 0.14, 0.55 } } do
		local r = copa / 2 * t[4]
		local c = o:em(CFrame.new(t[1] * copa, altura * t[2], t[3] * copa) * CFrame.Angles(0, i * 0.6, 0))
		c:enfeite("Folhas", -r, r, -r * 0.7, r * 0.7, -r, r, cor, GRAMA)
	end
end

local FLORES = {
	World.azulClaro:Lerp(World.quartzo, 0.35),
	World.azul:Lerp(World.quartzo, 0.4),
	World.rosa:Lerp(World.quartzo, 0.25),
	World.roxo:Lerp(World.quartzo, 0.4),
	World.quartzo,
}

-- Moita de hortênsias. `n`: varia o tamanho e a cor.
function C.hortensia(o: Kit.Obra, n: number)
	local r = 1.3 + n % 3 * 0.25
	o:enfeite("Folhagem", -r, r, -0.8, 1.2, -r, r, World.folha:Lerp(World.verde, 0.4), GRAMA)
	local cor = FLORES[n // 4 % #FLORES + 1]
	for i, p in { { -0.5, 0.35, 1.5 }, { 0.55, -0.4, 1.3 }, { 0.35, 0.65, 1 }, { -0.6, -0.6, 1.1 } } do
		local s = 0.5 + (n + i) % 2 * 0.12
		local x, z = p[1] * r, p[2] * r
		o:enfeite("Flor", x - s, x + s, p[3] - 0.3, p[3] + 0.5, z - s, z + s, cor)
	end
end

-- Pedra da margem. Não colide: quem cai no lago sai andando pelo barranco.
function C.pedra(o: Kit.Obra, n: number)
	local a, b = 1.3 + n * 7 % 5 * 0.16, 1 + n * 3 % 4 * 0.15
	local p = o:enfeite("Pedra", -a, a, -2.6, 0.5 + n * 5 % 4 * 0.22, -b, b, World.pedra, Enum.Material.Rock)
	p.CFrame *= CFrame.Angles(0.12 * (n % 3 - 1), n * 0.5, 0.1 * (n % 2))
end

---------------------------------------------------------------------------------------------
-- Luz e pedra

local function globo(o: Kit.Obra, y: number, d: number, alcance: number, brilho: number)
	local p = o:enfeite("Lampada", -d / 2, d / 2, y, y + d, -d / 2, d / 2, World.betula:Lerp(World.quartzo, 0.4))
	p.Shape = Enum.PartType.Ball
	PatioPecas.luz(p, alcance, brilho)
	local luz = p:FindFirstChildOfClass("PointLight")
	if luz then
		luz.Color = Color3.fromRGB(255, 226, 180)
	end
end

-- Poste antigo de ferro, com globo de vidro.
function C.poste(o: Kit.Obra)
	local g = o:grupo("PosteDoParque")
	g:coluna("Haste", 0, 0, -1.4, 0.7, 1.7, GRAFITE)
	g:coluna("Haste", 0, 0, 0.7, 1.8, 1.1, GRAFITE)
	g:coluna("Haste", 0, 0, 1.8, 10, 0.5, GRAFITE)
	g:coluna("Haste", 0, 0, 9.6, 10.1, 1.2, GRAFITE)
	globo(g, 10, 1.7, 28, 0.7)
	g:coluna("Haste", 0, 0, 11.6, 11.95, 0.9, GRAFITE)
	PatioPecas.noite(g)
end

-- Pilar de pedra das entradas, com luz em cima.
function C.pilar(o: Kit.Obra, altura: number)
	local g = o:grupo("Pilar")
	g:caixa("Pilar", -1.1, 1.1, -1.6, altura, -1.1, 1.1, World.pedra, Enum.Material.Rock)
	g:caixa("Pilar", -1.4, 1.4, altura, altura + 0.5, -1.4, 1.4, C.GRANITO)
	globo(g, altura + 0.5, 1.5, 20, 0.5)
	PatioPecas.noite(g)
end

-- Mureta baixa de pedra com cerca-viva atrás, de x0 a x1; a frente é -Z.
function C.mureta(o: Kit.Obra, x0: number, x1: number)
	o:caixa("Mureta", x0, x1, -1.6, 1.9, 0, 1.4, World.pedra, Enum.Material.Rock)
	o:caixa("Mureta", x0, x1, 1.9, 2.2, -0.2, 1.6, C.GRANITO)
	o:enfeite("CercaViva", x0, x1, -0.6, 3, 1.6, 3.8, World.folha:Lerp(World.verde, 0.35), GRAMA)
end

-- Pórtico de madeira da entrada do parque, com telhadinho de duas águas. Vão de 13 studs.
function C.portico(o: Kit.Obra)
	for _, s in { -1, 1 } do
		o:caixa("Base", s * 7.6 - 1.1, s * 7.6 + 1.1, -1.6, 3, -1.1, 1.1, World.pedra, Enum.Material.Rock)
		o:caixa("Coluna", s * 7.6 - 0.5, s * 7.6 + 0.5, 3, 11, -0.5, 0.5, World.abeto)
		o:barra("Braco", Vector3.new(s * 7.6, 8, 0), Vector3.new(s * 4.8, 10.8, 0), 0.5, 0.5, World.abeto)
	end
	o:caixa("Viga", -9.2, 9.2, 10.8, 11.7, -0.6, 0.6, World.abeto)
	for _, s in { -1, 1 } do
		Pecas.viga(
			o.pai,
			"Telhado",
			o.cf:PointToWorldSpace(Vector3.new(0, 13.9, s * -0.15)),
			o.cf:PointToWorldSpace(Vector3.new(0, 11.6, s * 3.4)),
			20,
			0.4,
			World.marrom,
			LENHO,
			false
		)
		o:enfeite("Tesoura", s * 7.6 - 0.25, s * 7.6 + 0.25, 11.7, 13.6, -0.25, 0.25, World.abeto)
	end
	local g = o:grupo("LuzDoPortico")
	local p = g:enfeite("Lampada", -0.6, 0.6, 9.3, 10.4, -0.6, 0.6, World.betula)
	PatioPecas.luz(p, 22, 0.5)
	g:enfeite("Haste", -0.08, 0.08, 10.4, 10.8, -0.08, 0.08, GRAFITE)
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- No lago

-- Ponte de madeira em arco. A obra começa numa ponta, com -Z para a outra; y = 0 é o chão.
function C.ponte(o: Kit.Obra, comprimento: number, alto: number)
	local n = 14
	local function topo(t: number): Vector3
		return Vector3.new(0, 0.15 + 4 * alto * t * (1 - t), -comprimento * t)
	end
	for i = 0, n - 1 do
		local a, b = topo(i / n), topo((i + 1) / n)
		local d = (b - a).Unit
		Pecas.viga(
			o.pai,
			"Tabuleiro",
			o.cf:PointToWorldSpace(a - d * 0.1 - Vector3.new(0, 0.3, 0)),
			o.cf:PointToWorldSpace(b + d * 0.1 - Vector3.new(0, 0.3, 0)),
			7.6,
			0.6,
			if i % 2 == 0 then World.carvalho else World.carvalho:Lerp(World.abeto, 0.3),
			LENHO,
			true
		)
		for _, s in { -1, 1 } do
			local x = Vector3.new(s * 3.6, 0, 0)
			o:barra("Corrimao", a + x + Vector3.yAxis * 3, b + x + Vector3.yAxis * 3, 0.5, 0.35, World.abeto)
			o:barra("Corrimao", a + x + Vector3.yAxis * 1.6, b + x + Vector3.yAxis * 1.6, 0.25, 0.25, World.abeto)
			o:barra("Longarina", a + x - Vector3.yAxis * 0.9, b + x - Vector3.yAxis * 0.9, 0.6, 0.9, World.marrom)
			-- guarda-corpo que segura o jogador
			local g = o:em(CFrame.lookAt((a + b) / 2 + x, b + x))
			local v = g:caixa("GuardaCorpo", -0.1, 0.1, 0, 3, -comprimento / n / 2, comprimento / n / 2, World.abeto)
			v.Transparency = 1
			v.CanQuery = false
			o:caixa("Balaustre", x.X - 0.25, x.X + 0.25, a.Y - 0.6, a.Y + 3.3, a.Z - 0.25, a.Z + 0.25, World.abeto)
		end
	end
	for _, t in { 0.27, 0.73 } do
		for _, s in { -1, 1 } do
			local p = topo(t)
			o:coluna("Estaca", s * 2.8, p.Z, -11, p.Y - 0.6, 1, World.marrom)
		end
	end
end

-- Deque dos pedalinhos: sai da margem para -Z e abre num T. y = 0 é o chão.
function C.deque(o: Kit.Obra, comprimento: number)
	local z1 = -comprimento
	o:caixa("Deque", -4, 4, -0.5, 0.1, z1 + 9, 0, World.carvalho, LENHO)
	o:caixa("Deque", -10, 10, -0.5, 0.1, z1, z1 + 9, World.carvalho:Lerp(World.abeto, 0.25), LENHO)
	for _, p in { { -9.5, z1 + 0.5 }, { 9.5, z1 + 0.5 }, { -9.5, z1 + 8.5 }, { 9.5, z1 + 8.5 }, { 0, z1 + 0.5 } } do
		o:coluna("Estaca", p[1], p[2], -10, 1.8, 0.9, World.marrom)
	end
	local z = z1 + 14
	while z < -6 do
		for _, s in { -1, 1 } do
			o:coluna("Estaca", s * 3.7, z, -8, 0.05, 0.8, World.marrom)
		end
		z += 9
	end
	o:ponto("pedalinho", 0, 3.1, z1 + 4.5, 0)
end

-- Pedalinho em forma de cisne; y = 0 é a água.
function C.pedalinho(o: Kit.Obra)
	local branco, laranja = World.quartzo, World.laranja
	o:caixa("Casco", -2.2, 2.2, -0.6, 1, -3.2, 3.2, branco)
	o:caixa("Casco", -1.5, 1.5, -0.5, 1.1, -4.4, -3.2, branco)
	o:caixa("Casco", -1.5, 1.5, -0.4, 1.6, 3.2, 4.2, branco)
	for _, s in { -1, 1 } do
		o:enfeite("Asa", s * 2.3 - 0.35, s * 2.3 + 0.35, 0.5, 2.2, -1.6, 3, branco)
		o:enfeite("Banco", s * 1 - 0.8, s * 1 + 0.8, 1, 1.5, 0.4, 1.9, World.azulClaro)
	end
	o:enfeite("Encosto", -1.9, 1.9, 1.5, 3, 1.9, 2.3, World.azulClaro)
	o:enfeite("Pescoco", -0.45, 0.45, 1, 4.6, -4, -3.1, branco)
	o:enfeite("Cabeca", -0.6, 0.6, 4.4, 5.5, -4.8, -3.1, branco)
	o:enfeite("Bico", -0.3, 0.3, 4.6, 5, -5.7, -4.8, laranja)
	for _, s in { -1, 1 } do
		o:enfeite("Olho", s * 0.62 - 0.05, s * 0.62 + 0.05, 5, 5.25, -4.5, -4.25, GRAFITE)
	end
end

---------------------------------------------------------------------------------------------
-- Letreiro e totem

local LETRAS: { [string]: { string } } = {
	V = { "X...X", "X...X", "X...X", "X...X", ".X.X.", ".X.X.", "..X.." },
	O = { ".XXX.", "X...X", "X...X", "X...X", "X...X", "X...X", ".XXX." },
	X = { "X...X", "X...X", ".X.X.", "..X..", ".X.X.", "X...X", "X...X" },
	E = { "XXXXX", "X....", "X....", "XXXX.", "X....", "X....", "XXXXX" },
	L = { "X....", "X....", "X....", "X....", "X....", "X....", "XXXXX" },
	I = { "XXX", ".X.", ".X.", ".X.", ".X.", ".X.", "XXX" },
	F = { "XXXXX", "X....", "X....", "XXXX.", "X....", "X....", "X...." },
}

-- Largura do texto, em quadradinhos.
local function larguraDe(texto: string): number
	local n = 0
	for i = 1, #texto do
		local desenho = LETRAS[string.sub(texto, i, i)]
		n += if desenho then #desenho[1] + 1 else 3
	end
	return n - 1
end

-- Letras grandes de pé no chão, para tirar foto ao lado. Meio em x = 0, base em y = 0, lidas
-- por quem está em -Z. `cores`: uma para cada palavra. Acendem à noite.
function C.letreiro(o: Kit.Obra, texto: string, lado: number, fundo: number, cores: { Color3 })
	local palavra = 1
	-- quem olha de frente vê o x crescer para a esquerda
	local x = larguraDe(texto) * lado / 2
	for i = 1, #texto do
		local desenho = LETRAS[string.sub(texto, i, i)]
		if not desenho then
			palavra += 1
			x -= 3 * lado
			continue
		end
		local n = #desenho[1]
		for linha, pontos in desenho do
			local y = (7 - linha) * lado
			local a = 1
			while a <= n do
				if string.sub(pontos, a, a) ~= "X" then
					a += 1
					continue
				end
				local b = a
				while b < n and string.sub(pontos, b + 1, b + 1) == "X" do
					b += 1
				end
				local x0, x1 = x - b * lado, x - (a - 1) * lado
				o:caixa("Letra", x0, x1, y, y + lado, -fundo / 2, fundo / 2, cores[palavra])
				-- só a face da frente acende: a letra inteira em neon perde o relevo
				local f = o:enfeite("Face", x0, x1, y, y + lado, -fundo / 2 - 0.08, -fundo / 2, cores[palavra])
				f:SetAttribute("Lampada", true)
				a = b + 1
			end
		end
		x -= (n + 1) * lado
	end
end

-- Totem para retirar veículos: tela com o desenho de um carro. Quem usa fica em -Z.
function C.totem(o: Kit.Obra)
	o:caixa("Totem", -1.5, 1.5, 0, 0.4, -0.9, 0.9, C.GRANITO)
	o:caixa("Totem", -1.2, 1.2, 0.4, 6.4, -0.4, 0.4, GRAFITE)
	o:caixa("Totem", -1.3, 1.3, 6.4, 6.7, -0.6, 0.6, World.azul)
	o:enfeite("Tela", -1, 1, 3, 6, -0.5, -0.4, World.azul)
	local function icone(x0: number, x1: number, y0: number, y1: number, cor: Color3, z: number)
		o:enfeite("Icone", x0, x1, y0, y1, -0.5 - z, -0.5, cor)
	end
	icone(-0.75, 0.75, 4.3, 4.75, World.branco, 0.06)
	icone(-0.45, 0.4, 4.75, 5.15, World.branco, 0.06)
	icone(-0.55, -0.25, 4.1, 4.4, GRAFITE, 0.1)
	icone(0.25, 0.55, 4.1, 4.4, GRAFITE, 0.1)
	o:ponto("retirada_de_veiculo", 0, 3, -3.4, 180)
end

-- Balizador: poste baixo que segura os carros.
function C.balizador(o: Kit.Obra)
	o:coluna("Balizador", 0, 0, -0.4, 2.4, 0.9, GRAFITE)
	o:coluna("Balizador", 0, 0, 2.4, 2.7, 1, C.GRANITO)
end

return C
