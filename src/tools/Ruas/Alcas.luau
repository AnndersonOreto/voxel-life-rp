--!strict
-- Contas da via expressa (VOX-31, pedido de 24/12): o perfil do viaduto (sobe, fica no alto
-- e desce) e as alças que saem da beira de outra via. Só contas: as peças ficam em Viaduto.

local Geometria = require(script.Parent.Geometria)

local Alcas = {}

Alcas.CURVA = 45 -- studs de curva vertical no começo e no fim de cada rampa
Alcas.ENTRADA = 24 -- a alça segue paralela à via por esse tanto
Alcas.FOLGA = 3 -- entre a mureta do viaduto e a beira da alça, onde elas se separam

-- Onde o viaduto muda, em studs desde o começo da via.
export type Viaduto = {
	de: number,
	sobe: number,
	topo: number,
	desce: number,
	base: number,
	ate: number,
	altura: number,
	-- onde a mureta começa e acaba de cada lado (1: esquerda; -1: direita)
	mureta: { [number]: { number } },
}

-- s do ponto da linha mais perto de (x, z), e a distância até ele.
function Alcas.projetar(am: { Geometria.Amostra }, x: number, z: number): (number, number)
	local melhor, melhorS = math.huge, 0
	for i = 1, #am - 1 do
		local a, b = am[i], am[i + 1]
		local d, t = Geometria.distSegmento(x, z, a.x, a.z, b.x, b.z)
		if d < melhor then
			melhor, melhorS = d, a.s + (b.s - a.s) * t
		end
	end
	return melhorS, melhor
end

-- Sobe de 0 a `altura` em L studs: curva, reta e curva.
local function rampa(x: number, L: number, altura: number): number
	local c = math.min(Alcas.CURVA, L / 2)
	local v = altura / (L - c)
	if x <= 0 then
		return 0
	elseif x >= L then
		return altura
	elseif x < c then
		return v * x * x / (2 * c)
	elseif x <= L - c then
		return v * (x - c / 2)
	end
	return altura - v * (L - x) ^ 2 / (2 * c)
end

-- Altura da pista acima do chão, em s.
function Alcas.elevacao(v: Viaduto?, s: number): number
	if not v or s <= v.sobe or s >= v.base then
		return 0
	elseif s < v.topo then
		return rampa(s - v.sobe, v.topo - v.sobe, v.altura)
	elseif s <= v.desce then
		return v.altura
	end
	return rampa(v.base - s, v.base - v.desce, v.altura)
end

function Alcas.viaduto(def: any, am: { Geometria.Amostra }, mundo: (number, number) -> (number, number)): Viaduto
	local function s(p: { number }): number
		local x, z = mundo(p[1], p[2])
		return (Alcas.projetar(am, x, z))
	end
	local v: Viaduto = {
		de = s(def.de),
		sobe = s(def.sobe),
		topo = 0,
		desce = 0,
		base = s(def.base),
		ate = s(def.ate),
		altura = def.altura,
		mureta = {},
	}
	v.topo, v.desce = v.sobe + def.subida, v.base - def.descida
	assert(v.de < v.sobe and v.topo < v.desce and v.base < v.ate, "[Ruas] viaduto: pontos fora de ordem")
	v.mureta = { [1] = { v.sobe, v.base }, [-1] = { v.sobe, v.base } }
	return v
end

export type Ligacao = {
	mae: any, -- a via de onde a alça sai
	s: number,
	sentido: number,
	lado: number, -- lado da mãe em que a alça fica
	naPonta: boolean, -- a mãe começa (ou acaba) ali: a alça já nasce separada
}

-- Pontos da ponta de uma alça na beira da mãe, na ordem de quem passa.
function Alcas.pontas(
	enc: any,
	mae: any,
	meia: number,
	entrando: boolean, -- true: fim da alça (entra na mãe)
	mundo: (number, number) -> (number, number)
): ({ Geometria.P2 }, Ligacao)
	local x, z = mundo(enc.em[1], enc.em[2])
	local s0 = (Alcas.projetar(mae.am, x, z))
	local lado = -enc.sentido -- a direita de quem vai nesse sentido
	local fora = lado * (mae.asfalto / 2 - meia)
	local passo = if mae.am[2] then mae.am[2].s else 4
	local function ponto(t: number): Geometria.P2
		local s = s0 + enc.sentido * t
		local c = math.clamp(s, 0, mae.comprimento)
		local i = math.clamp(math.floor(c / passo) + 1, 1, #mae.am - 1)
		local a, b = mae.am[i], mae.am[i + 1]
		local l = math.max(Geometria.dist(a.x, a.z, b.x, b.z), 1e-6)
		local dx, dz = (b.x - a.x) / l, (b.z - a.z) / l
		local nx, nz = Geometria.normal(dx, dz)
		return { a.x + dx * (s - a.s) + nx * fora, a.z + dz * (s - a.s) + nz * fora }
	end
	local E = Alcas.ENTRADA
	return if entrando then { ponto(-E), ponto(-E / 2), ponto(0) } else { ponto(0), ponto(E / 2), ponto(E) },
		{
			mae = mae,
			s = s0,
			sentido = enc.sentido,
			lado = lado,
			naPonta = s0 < 1 or s0 > mae.comprimento - 1,
		}
end

return Alcas
