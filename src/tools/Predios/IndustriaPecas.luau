--!strict
-- Peças comuns da zona industrial (VOX-32): nervuras de chapa, alambrado, muro, arame, poste de
-- pátio, vagas pintadas, armário de vestiário e placas. y = 0 é o chão, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local I = {}

I.CONCRETO = World.pedra:Lerp(World.cinzaClaro, 0.4)
I.ESCURO = World.preto:Lerp(World.cinza, 0.45)
I.ACO = World.pedra:Lerp(World.branco, 0.25)
I.PISO = World.cinzaClaro:Lerp(World.cinza, 0.35)

-- Viga de verdade (com colisão) entre dois pontos da obra.
function I.viga(o: Kit.Obra, nome: string, a: Vector3, b: Vector3, larg: number, alt: number, cor: Color3)
	Pecas.viga(o.pai, nome, o.cf * a, o.cf * b, larg, alt, cor, Mat.built, true)
end

-- Nervuras em pé na face de fora de uma parede de chapa. `fora`: -1 ou 1, o lado de fora.
function I.nervuras(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	fora: number,
	faixa: { number }, -- { a, b, y0, y1 }
	vaos: { Kit.Vao },
	passo: number,
	cor: Color3
)
	local n = math.round((faixa[2] - faixa[1]) / passo)
	local c, d = P.lados(fora, 0.5, 0.75)
	for i = 0, n do
		local a = faixa[1] + (faixa[2] - faixa[1]) * i / n
		for _, r in Kit.recortar(a - 0.18, a + 0.18, faixa[3], faixa[4], vaos) do
			if eixo == "x" then
				o:enfeite("Nervura", r[1], r[2], r[3], r[4], pos + c, pos + d, cor)
			else
				o:enfeite("Nervura", pos + c, pos + d, r[3], r[4], r[1], r[2], cor)
			end
		end
	end
end

-- Faixa lisa por fora da parede (base de concreto, cor da empresa), com os vãos.
function I.faixa(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	fora: number,
	faixa: { number },
	vaos: { Kit.Vao },
	cor: Color3
)
	local c, d = P.lados(fora, 0.5, 0.95)
	for _, r in Kit.recortar(faixa[1], faixa[2], faixa[3], faixa[4], vaos) do
		if eixo == "x" then
			o:enfeite("Faixa", r[1], r[2], r[3], r[4], pos + c, pos + d, cor)
		else
			o:enfeite("Faixa", pos + c, pos + d, r[3], r[4], r[1], r[2], cor)
		end
	end
end

-- Alambrado reto: mureta, postes e a tela (um painel que deixa ver através).
function I.alambrado(o: Kit.Obra, a: Vector3, b: Vector3, alto: number)
	local d = (b - a).Magnitude
	local f = o:em(CFrame.lookAt(a, b) * CFrame.Angles(0, math.pi / 2, 0)) -- x corre de a para b
	f:caixa("Mureta", 0, d, -1, 0.9, -0.35, 0.35, I.CONCRETO)
	local tela = f:caixa("Tela", 0, d, 0.9, alto, -0.06, 0.06, World.cinzaClaro)
	tela.Transparency = 0.72
	tela.CastShadow = false
	local n = math.max(1, math.round(d / 9))
	for i = 0, n do
		local x = d * i / n
		f:enfeite("Poste", x - 0.2, x + 0.2, 0.9, alto + 0.3, -0.2, 0.2, World.cinza)
	end
	for _, y in { alto * 0.5, alto } do
		f:enfeite("Travessa", 0, d, y - 0.12, y + 0.12, -0.13, 0.13, World.cinza)
	end
end

-- Muro alto de concreto, com pilares, pingadeira e três fios de arame no topo.
function I.muro(o: Kit.Obra, a: Vector3, b: Vector3, alto: number, cor: Color3)
	local d = (b - a).Magnitude
	local f = o:em(CFrame.lookAt(a, b) * CFrame.Angles(0, math.pi / 2, 0))
	f:caixa("Muro", 0, d, -4, alto, -0.6, 0.6, cor)
	f:enfeite("Rodape", 0, d, 0, 1.4, -0.75, 0.75, cor:Lerp(World.cinza, 0.5))
	f:caixa("Pingadeira", -0.2, d + 0.2, alto, alto + 0.5, -0.9, 0.9, World.cinza)
	local n = math.max(1, math.round(d / 11))
	for i = 0, n do
		local x = d * i / n
		f:enfeite("Pilar", x - 0.7, x + 0.7, 0, alto, -0.95, 0.95, cor:Lerp(World.cinza, 0.22))
		f:barra("Haste", Vector3.new(x, alto + 0.5, 0), Vector3.new(x, alto + 2.2, 0), 0.18, 0.18, I.ESCURO)
	end
	for i = 0, 2 do
		local y = alto + 1 + i * 0.55
		f:enfeite("Arame", 0, d, y - 0.05, y + 0.05, -0.05, 0.05, World.cinza)
	end
end

-- Poste de pátio com um ou dois refletores: acende à noite.
function I.poste(o: Kit.Obra, alto: number, dois: boolean)
	local g = o:grupo("PosteDePatio")
	g:caixa("Base", -0.8, 0.8, -0.5, 1.6, -0.8, 0.8, I.CONCRETO)
	g:caixa("Poste", -0.3, 0.3, 1.6, alto, -0.3, 0.3, World.cinza)
	for _, s in if dois then { -1, 1 } else { -1 } do
		local a, b = P.lados(s, 0.2, 2.6)
		g:enfeite("Braco", -0.15, 0.15, alto - 0.4, alto - 0.1, a, b, World.cinza)
		a, b = P.lados(s, 1.6, 3.2)
		g:enfeite("Refletor", -1.1, 1.1, alto - 0.6, alto - 0.1, a, b, I.ESCURO)
		local l = g:enfeite("Lampada", -0.9, 0.9, alto - 0.75, alto - 0.6, a + 0.2, b - 0.2, World.quartzo)
		PatioPecas.luz(l, 44, 0.75)
	end
	PatioPecas.noite(g)
end

-- Vaga pintada no asfalto: aberta em -Z, de z = 0 até `fundo`.
function I.vaga(o: Kit.Obra, meia: number, fundo: number, cor: Color3)
	for _, x in { -meia, meia } do
		PatioPecas.linha(o, x - 0.2, x + 0.2, 0, fundo, cor)
	end
	PatioPecas.linha(o, -meia, meia, fundo - 0.4, fundo, cor)
	o:caixa("Batente", -meia + 2, meia - 2, 0, 0.6, fundo - 2.2, fundo - 1.6, World.amarelo)
end

-- Número pintado no chão, lido por quem olha para +Z da obra (de -Z).
function I.numero(o: Kit.Obra, texto: string, x: number, z: number, tamanho: number, cor: Color3)
	local p = o:enfeite("Numero", x - tamanho / 2, x + tamanho / 2, 0.02, 0.08, z - tamanho / 2, z + tamanho / 2, cor)
	p.Transparency = 1
	p.CFrame = o.cf * CFrame.new(x, 0.05, z) * CFrame.Angles(math.rad(90), math.pi, 0)
	p.Size = Vector3.new(tamanho, tamanho, 0.05)
	Pecas.escrever(p, texto, cor, { Enum.NormalId.Front })
end

-- Fileira de armários de vestiário, com as costas em z = 0.
function I.armarios(o: Kit.Obra, n: number, cor: Color3)
	local m = n * 0.95
	o:caixa("Armario", -m, m, 0.3, 7.2, -1.8, 0, cor)
	o:enfeite("Base", -m, m, 0, 0.3, -1.6, 0, I.ESCURO)
	for i = 0, n - 1 do
		local x = -m + 0.95 + i * 1.9
		o:enfeite("Porta", x - 0.86, x + 0.86, 0.5, 7, -1.9, -1.8, cor:Lerp(World.branco, 0.18))
		o:enfeite("Grade", x - 0.5, x + 0.5, 5.9, 6.4, -1.95, -1.9, I.ESCURO)
		o:enfeite("Puxador", x + 0.5, x + 0.66, 3.4, 4.2, -2.02, -1.9, I.ACO)
	end
end

-- Banco comprido de madeira para sentar.
function I.banco(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	local p = o:caixa("Banco", -m, m, 1.5, 1.85, -0.8, 0.8, World.abeto, Mat.boardwalk)
	game:GetService("CollectionService"):AddTag(p, "Assento")
	for _, x in { -m + 0.6, m - 0.6 } do
		o:caixa("Pe", x - 0.2, x + 0.2, 0, 1.5, -0.6, 0.6, World.cinza)
	end
end

-- Extintor na parede (costas em z = 0).
function I.extintor(o: Kit.Obra)
	o:enfeite("Fundo", -0.8, 0.8, 2.6, 5.6, -0.08, 0, World.branco)
	o:coluna("Extintor", 0, -0.45, 2.8, 4.6, 0.75, World.vermelho, false)
	o:enfeite("Valvula", -0.2, 0.2, 4.6, 5, -0.6, -0.3, World.preto)
end

-- Faixa zebrada no chão, ao longo de x.
function I.zebra(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, y: number)
	local n = math.max(2, math.round((x1 - x0) / 1.6))
	for i = 0, n - 1 do
		local a = x0 + (x1 - x0) * i / n
		local cor = if i % 2 == 0 then World.amarelo else I.ESCURO
		o:enfeite("Zebra", a, a + (x1 - x0) / n, y, y + 0.05, z0, z1, cor)
	end
end

-- Guarita com telhado, porta aberta e cancela levantada. A janela olha para -Z.
function I.guarita(o: Kit.Obra, cor: Color3)
	o:caixa("Piso", -3, 3, -0.5, 0.25, -3, 3, I.CONCRETO)
	local janela: Kit.Vao = { -2, 2, 3.4, 7 }
	o:parede("x", -2.8, -3, 3, 0.25, 8.4, 0.4, World.quartzo, { janela })
	o:parede("x", 2.8, -3, 3, 0.25, 8.4, 0.4, World.quartzo, { { -1.6, 1.6, 0.25, 7.6 } })
	for _, x in { -2.8, 2.8 } do
		o:parede("z", x, -2.6, 2.6, 0.25, 8.4, 0.4, World.quartzo, { { -1.8, 1.8, 3.4, 7 } })
		o:vidro(x - 0.06, x + 0.06, 3.4, 7, -1.8, 1.8)
	end
	o:vidro(-2, 2, 3.4, 7, -2.86, -2.74)
	o:enfeite("Faixa", -3.05, 3.05, 2.2, 3, -3.05, -2.6, cor)
	o:caixa("Telhado", -3.8, 3.8, 8.4, 9, -3.8, 3.8, cor)
	o:caixa("Mesa", -2.4, 2.4, 2.8, 3.1, -2.6, -1.3, World.abeto)
	o:luminaria(0, 8.4, 0, 1.4, 1.4, 12, 0.35)
end

-- Pilha de contêineres ou um só: 8 x 20 (ao longo de z), 8,4 de altura.
function I.conteiner(o: Kit.Obra, cor: Color3, aberto: boolean?)
	local e = 0.3
	local lado = cor:Lerp(World.preto, 0.18)
	o:caixa("Piso", -4, 4, 0, 0.5, -10, 10, I.ESCURO)
	o:caixa("Teto", -4, 4, 8.1, 8.4, -10, 10, cor)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 4 - e, 4)
		o:caixa("Lado", a, b, 0.5, 8.1, -10, 10, cor)
		a, b = P.lados(s, 4, 4.14)
		for i = 0, 8 do
			local z = -8.8 + i * 2.2
			o:enfeite("Frisos", a, b, 0.7, 7.9, z - 0.4, z + 0.4, lado)
		end
	end
	o:caixa("Fundo", -3.7, 3.7, 0.5, 8.1, 10 - e, 10, cor)
	if not aberto then
		o:caixa("Portas", -3.7, 3.7, 0.5, 8.1, -10, -10 + e, cor)
		for _, x in { -2.8, -0.9, 0.9, 2.8 } do
			o:enfeite("Tranca", x - 0.1, x + 0.1, 0.6, 8, -10.12, -10, I.ACO)
		end
	else
		for _, s in { -1, 1 } do
			local f = em(o, s * 3.9, 0, -10, 0):em(CFrame.Angles(0, math.rad(s * 28), 0))
			f:caixa("Porta", -0.15, 0.15, 0.5, 8.1, -3.7, 0, cor)
		end
	end
end

return I
