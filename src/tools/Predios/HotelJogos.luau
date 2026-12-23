--!strict
-- Jogos do Salão de Jogos (VOX-29, terraço do Hotel). Só jogos de habilidade, sem aposta de
-- sorte (regras do Roblox, VOX-91), e a Roda da Fortuna do giro diário grátis.
-- Cada função recebe a obra no lugar: origem no piso, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TABUA = Enum.Material.WoodPlanks

local Jogos = {}

local em = P.em
local ESCURO = World.azul:Lerp(World.preto, 0.62)
Jogos.ESCURO = ESCURO

local function bola(o: Kit.Obra, x: number, y: number, z: number, d: number, cor: Color3)
	local p = Pecas.nova(o.pai, "Bola", Vector3.one * d, o.cf * CFrame.new(x, y, z), cor, Mat.built, false)
	p.Shape = Enum.PartType.Ball
end

function Jogos.fliperama(o: Kit.Obra, cor: Color3, nome: string)
	o:caixa("Fliperama", -1.5, 1.5, 0, 3.2, -1.2, 1.6, ESCURO)
	o:caixa("Fliperama", -1.5, 1.5, 3.2, 7.6, 0.2, 1.6, ESCURO)
	for _, s in { -1, 1 } do
		o:enfeite("Lateral", s * 1.55 - 0.1, s * 1.55 + 0.1, 0, 7.8, -0.4, 1.65, cor)
		o:enfeite("Lateral", s * 1.55 - 0.1, s * 1.55 + 0.1, 0, 3.6, -1.6, -0.4, cor)
	end
	o:enfeite("Painel", -1.45, 1.45, 3.1, 3.4, -1.7, 0.2, World.cinza)
	o:enfeite("Tela", -1.25, 1.25, 3.9, 6.1, 0.05, 0.2, cor:Lerp(World.branco, 0.25), LUZ)
	o:enfeite("Jogo", -0.8, -0.3, 4.3, 4.8, 0, 0.06, World.preto)
	o:enfeite("Jogo", 0.1, 0.9, 5.1, 5.4, 0, 0.06, World.preto)
	o:enfeite("Manche", -0.9, -0.7, 3.4, 4, -1, -0.8, World.preto)
	for i = 0, 2 do
		o:enfeite("Botao", 0.1 + i * 0.4, 0.35 + i * 0.4, 3.4, 3.5, -1, -0.75, World.amarelo)
	end
	o:letreiro(nome, 0, 7, 0.1, 2.8, 0.9, cor, World.quartzo)
	o:ponto("fliperama", 0, 3, -3.4, 180)
end

function Jogos.basquete(o: Kit.Obra)
	o:caixa("Basquete", -2, 2, 0, 2.4, -3.6, 3.6, ESCURO)
	o:enfeite("Rampa", -1.8, 1.8, 2.4, 2.6, -3.4, 3.4, World.laranja)
	for _, s in { -1, 1 } do
		o:enfeite("Grade", s * 1.95 - 0.08, s * 1.95 + 0.08, 2.4, 9, -3.4, 3.6, World.vidro, Mat.glass).Transparency =
			0.7
		o:enfeite("Quadro", s * 1.95 - 0.15, s * 1.95 + 0.15, 9, 9.3, -3.6, 3.6, World.laranja)
		o:enfeite("Quadro", s * 1.95 - 0.15, s * 1.95 + 0.15, 0, 9, -3.6, -3.3, World.laranja)
	end
	o:caixa("Tabela", -1.9, 1.9, 5.4, 9, 3.2, 3.5, World.branco)
	o:enfeite("Tabela", -0.8, 0.8, 6.2, 7.6, 3.12, 3.2, World.vermelho)
	o:enfeite("Tabela", -0.6, 0.6, 6.4, 7.4, 3.05, 3.14, World.branco)
	P.anel(em(o, 0, 0, 2.1), 0.85, 6, 0.18, 0.18, 10, World.laranja)
	o:letreiro("0  :  00", 0, 9.9, 3.2, 3.8, 1.2, World.preto, World.amarelo)
	for i, x in { -1, 0, 1 } do
		bola(o, x, 3.1, -2.4 + i % 2 * 0.4, 1.05, World.laranja)
	end
	o:ponto("basquete", 0, 3, -5.6, 180)
end

function Jogos.hoquei(o: Kit.Obra)
	o:caixa("Hoquei", -2.2, 2.2, 1.2, 3, -4.2, 4.2, World.azul)
	for _, z in { -3.4, 3.4 } do
		o:caixa("Pe", -1.6, 1.6, 0, 1.2, z - 0.4, z + 0.4, ESCURO)
	end
	o:enfeite("Mesa", -1.95, 1.95, 3, 3.06, -3.95, 3.95, World.branco)
	o:enfeite("Linha", -1.95, 1.95, 3.06, 3.09, -0.08, 0.08, World.vermelho)
	for _, s in { -1, 1 } do
		o:enfeite("Borda", s * 2.1 - 0.15, s * 2.1 + 0.15, 3, 3.4, -4.2, 4.2, World.ciano, LUZ)
		o:enfeite("Gol", -0.8, 0.8, 2.5, 3.1, s * 4.2 - 0.06, s * 4.2 + 0.06, World.preto)
		o:coluna("Batedor", s * 0.4, s * 2.8, 3.06, 3.45, 0.7, World.vermelho, false)
	end
	o:coluna("Disco", 0.3, 0.6, 3.06, 3.16, 0.5, World.preto, false)
	o:enfeite("Placar", -1.4, 1.4, 7, 8.2, -0.3, 0.3, World.preto)
	o:enfeite("Suporte", -2.25, -2.1, 3, 8, -0.15, 0.15, World.cinza)
	o:enfeite("Suporte", -2.25, -1.4, 7.8, 8, -0.15, 0.15, World.cinza)
	o:ponto("hoquei_de_mesa", 0, 3, -6.2, 180)
	o:ponto("hoquei_de_mesa", 0, 3, 6.2, 0)
end

function Jogos.sinuca(o: Kit.Obra)
	o:caixa("Sinuca", -4.4, 4.4, 1.9, 3.1, -2.5, 2.5, M.MADEIRA)
	for _, x in { -3.6, 3.6 } do
		for _, z in { -1.8, 1.8 } do
			o:caixa("Pe", x - 0.4, x + 0.4, 0, 1.9, z - 0.4, z + 0.4, M.MADEIRA)
		end
	end
	o:enfeite("Feltro", -4, 4, 3.1, 3.16, -2.1, 2.1, World.verde, Enum.Material.Fabric)
	for _, z in { -2.3, 2.3 } do
		o:enfeite("Tabela", -4.4, 4.4, 3.1, 3.4, z - 0.2, z + 0.2, M.MADEIRA)
		for _, x in { -4, 0, 4 } do
			o:coluna("Cacapa", x, z * 0.91, 3.14, 3.2, 0.6, World.preto, false)
		end
	end
	for _, x in { -4.2, 4.2 } do
		o:enfeite("Tabela", x - 0.2, x + 0.2, 3.1, 3.4, -2.1, 2.1, M.MADEIRA)
	end
	local cores = { World.amarelo, World.azul, World.vermelho, World.roxo, World.laranja, World.preto }
	local n = 0
	for i = 0, 2 do
		for k = 0, i do
			n += 1
			bola(o, 1.6 + i * 0.4, 3.34, (k - i / 2) * 0.44, 0.38, cores[n])
		end
	end
	bola(o, -2.2, 3.34, 0.2, 0.38, World.branco)
	o:barra("Taco", Vector3.new(-2.6, 3.5, 0.2), Vector3.new(-6, 4, 0.5), 0.12, 0.12, World.betula)
	o:ponto("sinuca", 0, 3, -4.6, 180)
end

-- Pista de boliche: quem joga fica em -Z; os pinos, em +Z. 5 de largura, `comprimento` de
-- pista.
function Jogos.boliche(o: Kit.Obra, comprimento: number, numero: number, teto: number)
	o:enfeite("Pista", -1.7, 1.7, 0, 0.1, 0, comprimento, World.betula, TABUA)
	for _, s in { -1, 1 } do
		o:enfeite("Canaleta", s * 2 - 0.3, s * 2 + 0.3, 0, 0.06, 0, comprimento, World.preto)
		o:caixa("Mureta", s * 2.4 - 0.1, s * 2.4 + 0.1, 0, 0.5, 0, comprimento, ESCURO)
		o:enfeite("Fita", s * 2.4 - 0.08, s * 2.4 + 0.08, 0.5, 0.6, 0, comprimento, World.magenta, LUZ)
	end
	o:enfeite("Falta", -1.7, 1.7, 0.1, 0.14, 0, 0.25, World.vermelho)
	for i, x in { -0.9, 0, 0.9 } do
		o:enfeite("Mira", x - 0.12, x + 0.12, 0.1, 0.13, 8 + i % 2, 9 + i % 2, World.marrom)
	end
	for i = 0, 3 do
		for k = 0, i do
			local x, z = (k - i / 2) * 0.85, comprimento - 3.4 + i * 0.75
			o:coluna("Pino", x, z, 0.1, 1.3, 0.45, World.branco, false)
			o:coluna("Pino", x, z, 1.3, 1.7, 0.28, World.vermelho, false)
			o:coluna("Pino", x, z, 1.7, 2.05, 0.36, World.branco, false)
		end
	end
	o:caixa("Fundo", -2.5, 2.5, 0, teto, comprimento, comprimento + 0.4, World.preto)
	o:enfeite("Mascara", -2.5, 2.5, 3.2, 6.4, comprimento - 4.6, comprimento - 4.2, World.roxo)
	o:letreiro(tostring(numero), 0, 4.8, comprimento - 4.6, 2.4, 2, World.roxo, World.amarelo)
	o:ponto("boliche", 0, 3, -2.4, 180)
end

-- Suporte com as bolas de boliche.
function Jogos.bolas(o: Kit.Obra)
	o:caixa("Suporte", -2.6, 2.6, 0, 1.8, -0.8, 0.8, ESCURO)
	for i, cor in { World.vermelho, World.azulClaro, World.lima, World.magenta, World.laranja } do
		bola(o, -2.9 + i * 0.98, 2.2, 0, 0.92, cor)
	end
end

function Jogos.danca(o: Kit.Obra)
	o:caixa("Danca", -3.4, 3.4, 0, 0.6, -3, 0.8, ESCURO)
	for _, s in { -1, 1 } do
		for i, p in { { 0, -2.3 }, { -1.05, -1.2 }, { 1.05, -1.2 }, { 0, -0.1 } } do
			local x, z = s * 1.7 + p[1] * 0.95, p[2]
			local cor = if i % 2 == 0 then World.ciano else World.magenta
			o:enfeite("Seta", x - 0.45, x + 0.45, 0.6, 0.66, z - 0.5, z + 0.5, cor, LUZ)
		end
		o:caixa("Caixa", s * 2.8 - 0.6, s * 2.8 + 0.6, 0, 8, 0.8, 2, ESCURO)
		o:enfeite("Luz", s * 2.8 - 0.4, s * 2.8 + 0.4, 5.6, 7.6, 0.7, 0.8, World.magenta, LUZ)
	end
	o:enfeite("Barra", -3, 3, 3.6, 3.85, 0.5, 0.75, World.pedra)
	o:caixa("Gabinete", -2.2, 2.2, 0, 7, 0.9, 2, World.roxo)
	o:enfeite("Tela", -1.9, 1.9, 3.8, 6.6, 0.82, 0.9, World.ciano, LUZ)
	o:letreiro("DANCE!", 0, 7.8, 1.3, 4.4, 1.4, World.magenta, World.quartzo)
	o:ponto("danca", 0, 3.6, -1.1, 180)
end

-- Alvo de dardos na parede de +Z.
function Jogos.dardos(o: Kit.Obra)
	o:enfeite("Quadro", -2.2, 2.2, 3.2, 7.6, -0.2, 0, World.preto)
	for i, c in
		{
			{ 3.4, World.branco },
			{ 2.7, World.vermelho },
			{ 2, World.branco },
			{ 1.3, World.verde },
			{ 0.5, World.vermelho },
		}
	do
		o:disco("Alvo", 0, 5.4, -0.2 - i * 0.04, c[1] :: number, 0.1, c[2] :: Color3)
	end
	o:enfeite("Linha", -1.6, 1.6, 0.1, 0.14, -7.2, -6.9, World.amarelo)
	o:ponto("dardos", 0, 3, -8, 180)
end

-- Roda da Fortuna do giro diário grátis: palco redondo, roda em pé e o ponteiro.
function Jogos.roda(o: Kit.Obra)
	local cy, raio = 6, 4
	local cores = {
		World.vermelho,
		World.amarelo,
		World.azulClaro,
		World.lima,
		World.magenta,
		World.laranja,
		World.ciano,
		World.roxo,
	}
	local roda = o:grupo("RodaDaFortuna")
	roda:disco("Aro", 0, cy, 0.3, raio * 2 + 1, 0.6, M.METAL)
	local centro = roda.cf * CFrame.new(0, cy, -0.12)
	for i = 0, 7 do
		-- cada fatia é um triângulo de duas cunhas, com o preço na ponta
		local a, b = i * math.pi / 4, (i + 1) * math.pi / 4
		local function borda(t: number): Vector3
			return centro:PointToWorldSpace(Vector3.new(math.sin(t) * raio, math.cos(t) * raio, 0))
		end
		Pecas.triangulo(roda.pai, "Fatia", centro.Position, borda(a), borda(b), 0.2, cores[i + 1], Mat.built)
		local t = (a + b) / 2
		roda:disco("Premio", math.sin(t) * raio * 0.7, cy + math.cos(t) * raio * 0.7, -0.3, 1.1, 0.16, World.quartzo)
		roda:disco(
			"Lampada",
			math.sin(a) * (raio + 0.25),
			cy + math.cos(a) * (raio + 0.25),
			-0.06,
			0.5,
			0.3,
			World.betula
		).Material =
			LUZ
	end
	for _, p in roda.pai:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CastShadow = false
		end
	end
	roda:disco("Miolo", 0, cy, -0.4, 1.5, 0.5, M.METAL)
	o:enfeite("Ponteiro", -0.35, 0.35, cy + raio - 0.2, cy + raio + 1.6, -0.8, -0.5, World.branco)
	for _, s in { -1, 1 } do
		o:caixa("Suporte", s * 2.6 - 0.4, s * 2.6 + 0.4, 0, cy, 0.7, 1.5, M.METAL)
	end
	o:caixa("Suporte", -3, 3, 0, 1, 0.4, 1.8, M.METAL)
	o:ponto("giro_diario", 0, 3, -4.6, 180)
end

return Jogos
