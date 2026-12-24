--!strict
-- As plantas das casas do Residencial (VOX-30), no estilo de subúrbio americano. Cada função
-- devolve uma casa nova (sem as cores), no formato de MansaoCasa: x com 0 no meio da casa, z
-- com 0 na parede da frente (a varanda fica em z negativo) e a rua em -Z. CasasFichas escolhe
-- a planta de cada terreno, espelha, afasta da rua e pinta.

local Plantas = {}

export type Casa = { [string]: any }

local function v(x0: number, x1: number, z0: number, z1: number, resto: { [string]: any }): any
	resto.x, resto.z = { x0, x1 }, { z0, z1 }
	return resto
end

local function b(vol: number, x0: number, x1: number, z0: number, z1: number, parede: string, em: number): any
	return {
		v = vol,
		x = { x0, x1 },
		z = { z0, z1 },
		parede = parede,
		porta = if parede == "t" then "f" else "t",
		em = em,
	}
end

local function garagem(
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	n: number,
	teto: string,
	inclina: number?,
	fundos: string?
): any
	return v(x0, x1, z0, z1, {
		garagem = { lado = "f", n = n },
		d = "altinha",
		t = fundos or "altinha",
		teto = teto,
		inclina = inclina,
		avanco = 1,
		ponta = 0.7,
	})
end

local function varanda(x0: number, x1: number, fundo: number, h: number): any
	return v(x0, x1, -fundo, 0, { aberto = true, h = h, teto = "agua" })
end

---------------------------------------------------------------------------------------------
-- Casas simples: 37,4 studs de largura, garagem para 1

-- Térrea com varanda na frente inteira.
function Plantas.bangalo(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 26, {
				f = "janelas",
				t = "fundos",
				e = "janelas",
				teto = "duasx",
				inclina = 0.55,
				avanco = 1.2,
				ponta = 0.8,
			}),
			garagem(5.3, 18.7, 3, 26, 1, "duasx", 0.45),
			varanda(-18.7, 5.3, 7, 9.6),
		},
		cozinha = { v = 1, lado = "t", a = -1, largura = 11 },
		banheiros = { b(1, -6.7, 5.3, 0, 9, "f", -3.7) },
		porta = { v = 1, lado = "f", a = -12.4, largura = 5 },
		servico = 14,
	}
end

-- Dois andares iguais, venezianas e telhadinho na porta.
function Plantas.sobrado(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 24, { f = "janelas", t = "fundos", e = "janelas" }),
			v(-18.7, 5.3, 0, 24, {
				y = 12,
				f = "venezianas",
				t = "janelas",
				e = "janelas",
				d = "altinha",
				teto = "duasx",
				inclina = 0.55,
				avanco = 1.2,
				ponta = 0.8,
			}),
			garagem(5.3, 18.7, 4, 24, 1, "duasx", 0.5),
		},
		escadas = { { x = { -18.2, -13.2 }, z = { 18.5, 4.1 }, y = 0 } },
		cozinha = { v = 1, lado = "t", a = -2, largura = 12 },
		banheiros = { b(2, -6.7, 5.3, 15, 24, "t", 0.3) },
		paredes = { { eixo = "z", pos = -6.7, a = { 0, 15 }, y = 12, portas = { 8 } } },
		porta = { v = 1, lado = "f", a = -7.6, largura = 5, cobertura = "oitao" },
		servico = 11,
	}
end

-- Térrea em L, com uma empena virada para a rua.
function Plantas.rancho(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 22, {
				f = "janelas",
				t = "cega",
				e = "janelas",
				teto = "duasx",
				inclina = 0.5,
				avanco = 1.2,
				ponta = 0.8,
			}),
			v(-18.7, -6.7, -8, 0, {
				f = "venezianas",
				e = "janelas",
				teto = "duasz",
				inclina = 0.5,
				avanco = 1.2,
				ponta = 1,
			}),
			garagem(5.3, 18.7, 1, 22, 1, "duasx", 0.45, "servico"),
			varanda(-6.7, 5.3, 6, 9.6),
		},
		cozinha = { v = 1, lado = "t", a = -12.5, largura = 11 },
		banheiros = { b(1, -6.7, 5.3, 13, 22, "t", -3.7) },
		porta = { v = 1, lado = "f", a = -0.7, largura = 5 },
		servico = 7,
	}
end

-- Empena alta para a rua, varanda inteira e garagem solta nos fundos.
function Plantas.fazenda(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 26, { f = "janelas", t = "fundos", e = "janelas", d = "janelas" }),
			v(-18.7, 5.3, 0, 26, {
				y = 12,
				f = "janelas",
				t = "janelas",
				e = "janelas",
				d = "altinha",
				teto = "duasz",
				inclina = 0.8,
				avanco = 1,
				ponta = 1.2,
			}),
			garagem(5.6, 18.7, 27.5, 48.5, 1, "duasz", 0.6),
			varanda(-18.7, 5.3, 7, 10.4),
		},
		escadas = { { x = { -18.2, -13.2 }, z = { 19.5, 5.1 }, y = 0 } },
		cozinha = { v = 1, lado = "t", a = -4, largura = 12 },
		banheiros = { b(2, -6.7, 5.3, 17, 26, "t", 0.3) },
		paredes = { { eixo = "z", pos = -6.7, a = { 0, 17 }, y = 12, portas = { 9 } } },
		porta = { v = 1, lado = "f", a = -9.4, largura = 5 },
	}
end

-- Térrea dos anos 60: teto reto, janelas grandes e ripas.
function Plantas.moderna(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 25, { f = "grandes", t = "cega", e = "fita", beiral = 1.3, acab = { f = "ripa" } }),
			v(5.3, 18.7, -4, 18, {
				cor = "base",
				garagem = { lado = "f", n = 1 },
				d = "altinha",
				t = "servico",
				beiral = 1.3,
			}),
		},
		cozinha = { v = 1, lado = "t", a = -12.5, largura = 11 },
		banheiros = { b(1, -6.7, 5.3, 16, 25, "t", -3.7) },
		porta = { v = 1, lado = "f", a = -0.9, largura = 5, vidro = true, cobertura = "marquise" },
		servico = 9,
	}
end

-- Quadrada, dois andares, telhado de quatro águas e varanda.
function Plantas.quadrada(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 24, { f = "janelas", t = "fundos", e = "janelas" }),
			v(-18.7, 5.3, 0, 24, {
				y = 12,
				f = "janelas",
				t = "janelas",
				e = "janelas",
				d = "altinha",
				teto = "quatro",
				inclina = 0.55,
				avanco = 1.4,
			}),
			garagem(5.3, 18.7, 6, 26, 1, "duasx", 0.5),
			varanda(-18.7, 5.3, 7, 10.4),
		},
		escadas = { { x = { -18.2, -13.2 }, z = { 18.5, 4.1 }, y = 0 } },
		cozinha = { v = 1, lado = "t", a = -2, largura = 12 },
		banheiros = { b(2, -6.7, 5.3, 15, 24, "t", 0.3) },
		paredes = { { eixo = "z", pos = -6.7, a = { 0, 15 }, y = 12, portas = { 8 } } },
		porta = { v = 1, lado = "f", a = -1, largura = 5 },
		servico = 11,
	}
end

-- Telhado bem inclinado, sem forro, com um mezanino em cima da entrada.
function Plantas.chale(): Casa
	return {
		volumes = {
			v(-18.7, 5.3, 0, 30, {
				f = "janelas",
				t = "fundos",
				e = "janelas",
				teto = "duasz",
				inclina = 0.95,
				avanco = 1,
				ponta = 1.5,
				vao = true,
				tirante = 6,
				oitao = { f = "vidro", t = "vidro" },
			}),
			v(5.3, 18.7, 6, 28, {
				h = 11.4,
				garagem = { lado = "f", n = 1 },
				d = "altinha",
				t = "altinha",
				teto = "duasz",
				inclina = 0.5,
				avanco = 1,
				ponta = 0.8,
			}),
		},
		escadas = { { x = { -13, -8 }, z = { 25.4, 11 }, y = 0, solta = true } },
		mezaninos = { { x = { -18.2, 4.8 }, z = { 0.6, 11 }, y = 12, escada = { -13, -8 } } },
		cozinha = { v = 1, lado = "t", a = -0.9, largura = 11 },
		banheiros = { b(1, -6.7, 5.3, 0, 9, "f", -3.7) },
		porta = { v = 1, lado = "f", a = -12, largura = 5, cobertura = "oitao" },
		servico = 16,
	}
end

-- Uma parte de dois andares na frente e a outra térrea, com varandinha.
function Plantas.recorte(): Casa
	return {
		volumes = {
			v(-18.7, -6.7, -6, 22, { f = "janelas", t = "fundos", e = "janelas" }),
			v(-18.7, -6.7, -6, 22, {
				y = 12,
				f = "venezianas",
				t = "janelas",
				e = "janelas",
				d = "altinha",
				teto = "duasz",
				inclina = 0.75,
				avanco = 1,
				ponta = 1,
			}),
			v(-6.7, 5.3, 0, 22, {
				f = "janelas",
				t = "cega",
				teto = "duasx",
				inclina = 0.5,
				avanco = 1.2,
				ponta = 0.8,
			}),
			garagem(5.3, 18.7, 2, 22, 1, "duasx", 0.45),
			varanda(-6.7, 5.3, 6, 9.6),
		},
		escadas = { { x = { -18.2, -13.2 }, z = { 12.4, -2 }, y = 0 } },
		cozinha = { v = 3, lado = "t", a = -0.7, largura = 11 },
		banheiros = { b(2, -18.7, -6.7, 13, 22, "t", -9.7) },
		porta = { v = 3, lado = "f", a = -0.7, largura = 5 },
		servico = 8,
	}
end

---------------------------------------------------------------------------------------------
-- Casas médias: 46 a 57 studs, garagem para 2

-- Colonial: dois andares e a garagem ao lado.
function Plantas.colonial(): Casa
	return {
		volumes = {
			v(-23, 1, 0, 26, { f = "janelas", t = "fundos", e = "janelas" }),
			v(-23, 1, 0, 26, {
				y = 12,
				f = "venezianas",
				t = "janelas",
				e = "janelas",
				d = "altinha",
				teto = "duasx",
				inclina = 0.55,
				avanco = 1.2,
				ponta = 0.8,
			}),
			garagem(1, 23, 3, 25, 2, "duasx", 0.5),
		},
		escadas = { { x = { -22.5, -17.5 }, z = { 19.5, 5.1 }, y = 0 } },
		cozinha = { v = 1, lado = "t", a = -5.2, largura = 12, ilha = 7 },
		banheiros = { b(2, -11, 1, 17, 26, "t", -4), b(1, -11, 1, 0, 9, "f", -8.6) },
		paredes = { { eixo = "z", pos = -11, a = { 0, 17 }, y = 12, portas = { 9 } } },
		porta = { v = 1, lado = "f", a = -14.4, largura = 5, cobertura = "oitao" },
		servico = 14,
	}
end

-- Quarto em cima da garagem, com a empena para a rua, e varanda ao lado.
function Plantas.familia(): Casa
	return {
		volumes = {
			v(-23, 1, 0, 22, { f = "janelas", t = "fundos", e = "janelas" }),
			v(-23, 1, 0, 22, {
				y = 12,
				f = "janelas",
				t = "janelas",
				e = "janelas",
				teto = "duasx",
				inclina = 0.55,
				avanco = 1.2,
				ponta = 0.8,
			}),
			v(1, 23, -5, 24.5, { garagem = { lado = "f", n = 2 }, d = "altinha", t = "altinha" }),
			v(1, 23, -5, 24.5, {
				y = 12,
				f = "venezianas",
				t = "janelas",
				d = "janelas",
				teto = "duasz",
				inclina = 0.7,
				avanco = 1.2,
				ponta = 1,
			}),
			varanda(-23, 1, 6, 10.4),
		},
		escadas = { { x = { -22.5, -17.5 }, z = { 18, 3.6 }, y = 0 } },
		cozinha = { v = 1, lado = "t", a = -6, largura = 12, ilha = 6 },
		banheiros = { b(2, -11, 1, 13, 22, "t", -4), b(4, 11, 23, 15.5, 24.5, "t", 14) },
		paredes = { { eixo = "z", pos = -11, a = { 0, 13 }, y = 12, portas = { 7 } } },
		porta = { v = 1, lado = "f", a = -11, largura = 5 },
		servico = 9,
	}
end

-- Rancho comprido, térreo, com uma suíte na ponta.
function Plantas.ranchoLongo(): Casa
	return {
		volumes = {
			v(-27, 5, 0, 28, {
				f = "janelas",
				t = "fundos",
				e = "janelas",
				teto = "duasx",
				inclina = 0.5,
				avanco = 1.2,
				ponta = 0.8,
			}),
			v(-27, -15, -8, 0, {
				f = "venezianas",
				e = "janelas",
				teto = "duasz",
				inclina = 0.5,
				avanco = 1.2,
				ponta = 1,
			}),
			garagem(5, 27, 0.5, 24.5, 2, "duasx", 0.45),
			varanda(-15, 5, 6, 9.6),
		},
		cozinha = { v = 1, lado = "t", a = -1.6, largura = 12, ilha = 6 },
		banheiros = { b(1, -27, -15, 19, 28, "t", -18), b(1, -7, 5, 0, 9, "f", -1.4) },
		paredes = { { eixo = "z", pos = -15, a = { 0, 19 }, y = 0, portas = { 8 } } },
		porta = { v = 1, lado = "f", a = -11, largura = 6 },
		servico = 13,
	}
end

-- Três partes: a empena alta no meio, uma ala de cada lado.
function Plantas.tresPartes(): Casa
	return {
		volumes = {
			v(-17.5, 6.5, 0, 28, { f = "grandes", t = "fundos" }),
			v(-17.5, 6.5, 0, 28, {
				y = 12,
				f = "janelas",
				t = "janelas",
				e = "altinha",
				d = "altinha",
				teto = "duasz",
				inclina = 0.8,
				avanco = 1,
				ponta = 1.2,
			}),
			v(-28.5, -17.5, 6, 24, {
				f = "venezianas",
				t = "janelas",
				e = "janelas",
				teto = "duasx",
				inclina = 0.5,
				avanco = 1,
				ponta = 0.7,
			}),
			garagem(6.5, 28.3, 5, 27, 2, "duasx", 0.5),
			varanda(-17.5, 6.5, 7, 10.4),
		},
		escadas = { { x = { 1, 6 }, z = { 18, 3.6 }, y = 0 } },
		cozinha = { v = 1, lado = "t", a = -9, largura = 14, ilha = 8 },
		banheiros = { b(2, -17.5, -5.5, 19, 28, "t", -8.5) },
		paredes = { { eixo = "z", pos = -5.5, a = { 0, 19 }, y = 12, portas = { 9 } } },
		porta = { v = 1, lado = "f", a = -5.5, largura = 6 },
		servico = 24.4,
	}
end

---------------------------------------------------------------------------------------------

local TROCA = { e = "d", d = "e", f = "f", t = "t" } :: { [string]: string }

local function virar(q: { number }): { number }
	return { -q[2], -q[1] }
end

-- Troca a esquerda com a direita.
function Plantas.espelhar(c: Casa)
	for _, w in c.volumes do
		w.x = virar(w.x)
		w.e, w.d = w.d, w.e
		for _, campo in { "acab", "oitao" } do
			local t = w[campo]
			if t then
				t.e, t.d = t.d, t.e
			end
		end
	end
	for _, e in c.escadas or {} do
		e.x = virar(e.x)
	end
	for _, m in c.mezaninos or {} do
		m.x, m.escada = virar(m.x), virar(m.escada)
	end
	c.cozinha.a, c.porta.a = -c.cozinha.a, -c.porta.a
	for _, q in c.banheiros do
		q.x, q.em, q.porta = virar(q.x), -q.em, TROCA[q.porta]
	end
	for _, w in c.paredes or {} do
		w.pos, w.inverte = -w.pos, not w.inverte
	end
	for _, q in c.chamines or {} do
		q[1] = -q[1]
	end
end

-- Leva a casa dx para o lado e dz para o fundo do terreno.
function Plantas.mover(c: Casa, dx: number, dz: number)
	local function soma(q: { number }, n: number)
		q[1] += n
		q[2] += n
	end
	for _, lista in { c.volumes, c.escadas or {}, c.mezaninos or {}, c.banheiros } do
		for _, q in lista do
			soma(q.x, dx)
			soma(q.z, dz)
			if q.escada then
				soma(q.escada, dx)
			end
			if q.em then
				q.em += dx
			end
		end
	end
	c.cozinha.a += dx
	c.porta.a += dx
	for _, w in c.paredes or {} do
		w.pos += dx
		soma(w.a, dz)
		for i in w.portas do
			w.portas[i] += dz
		end
	end
	for _, q in c.chamines or {} do
		q[1] += dx
		q[2] += dz
	end
	if c.servico then
		c.servico += dz
	end
end

return Plantas
