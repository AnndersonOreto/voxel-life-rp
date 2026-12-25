--!strict
-- Geometria de um cruzamento (VOX-25): cada via que chega ao nó é um "braço" (direção
-- saindo do nó, meia largura do asfalto, largura da calçada). O cruzamento calcula:
--   * o recuo de cada braço (até onde a via vai; dali para dentro é o miolo do cruzamento);
--   * o miolo de asfalto, em triângulos;
--   * os cantos de calçada entre braços vizinhos, com o meio-fio arredondado;
--   * onde pintar a faixa de pedestre em cada braço.
-- Só contas: quem monta as peças é o init. As posições são Vector3 (Y = altura do chão).

local Cruzamentos = {}

Cruzamentos.RAIO = 9 -- raio do meio-fio nas esquinas
Cruzamentos.RAIO_DA_CURVA = 22 -- raio do meio-fio de dentro onde duas vias só se emendam numa curva
Cruzamentos.RAIO_DA_ROTATORIA = 12 -- raio do meio-fio onde cada via entra na rotatória
Cruzamentos.MINIMO = 4 -- recuo mínimo de um braço
Cruzamentos.MAXIMO = 110 -- vias quase paralelas: o recuo para aqui (e avisa)
Cruzamentos.FAIXA_DE_PEDESTRE = 5 -- largura da faixa de pedestre, logo depois do recuo

export type Braco = {
	id: any,
	dx: number, -- direção saindo do nó (unitária, no plano)
	dz: number,
	meia: number, -- meia largura do asfalto
	calcada: number,
	orla: boolean?, -- rua de praia: do lado reto, Orla.luau faz a calçada passar direto
	-- ponto do braço a t studs do nó, deslocado `lateral` para a esquerda de quem sai do nó
	ponto: (t: number, lateral: number) -> Vector3,
}

export type Canto = {
	a: Braco,
	b: Braco,
	angulo: number,
	convexo: boolean,
	tOa: number?, -- onde as bordas de fora (calçada) se cruzam, ao longo de a e de b
	tOb: number?,
	tIa: number?, -- onde os meios-fios se cruzam
	tIb: number?,
	raio: number,
}

export type Resultado = {
	bracos: { Braco }, -- em ordem de ângulo
	recuo: { [any]: number },
	asfalto: { { Vector3 } },
	calcadas: { { Vector3 } },
	guias: { { Vector3 } }, -- o meio-fio de cada esquina
	pedestres: { { id: any, de: number, ate: number } },
	avisos: { string },
	-- só nas emendas em curva: o eixo do arco, para a sinalização seguir a curva
	arco: ((w: number, lateral: number) -> Vector3)?,
	comprimentoDoArco: number?,
	rotatoria: Rotatoria?,
}

export type Rotatoria = { raio: number, ilha: number }

local function angulo(b: Braco): number
	return math.atan2(b.dz, b.dx)
end

-- Cruza as retas p + d * t e q + e * u (no plano). Devolve t e u.
local function cruzar(
	px: number,
	pz: number,
	dx: number,
	dz: number,
	qx: number,
	qz: number,
	ex: number,
	ez: number
): (number?, number?)
	local det = dx * -ez - dz * -ex
	if math.abs(det) < 1e-9 then
		return nil, nil
	end
	local rx, rz = qx - px, qz - pz
	local t = (rx * -ez - rz * -ex) / det
	local u = (dx * rz - dz * rx) / det
	return t, u
end

-- Canto entre o braço a e o próximo (b), girando no sentido do ângulo crescente. O lado
-- de a voltado para b é a esquerda de a; o de b voltado para a é a direita de b.
local function canto(a: Braco, b: Braco, ang: number): Canto
	local c: Canto = { a = a, b = b, angulo = ang, convexo = ang < math.pi - 0.35, raio = 0 }
	if not c.convexo then
		return c
	end
	-- esquerda de a: (-dz, dx); direita de b: (dz, -dx)
	local function linhas(oa: number, ob: number): (number?, number?)
		return cruzar(-a.dz * oa, a.dx * oa, a.dx, a.dz, b.dz * ob, -b.dx * ob, b.dx, b.dz)
	end
	c.tOa, c.tOb = linhas(a.meia + a.calcada, b.meia + b.calcada)
	c.tIa, c.tIb = linhas(a.meia, b.meia)
	c.raio = Cruzamentos.RAIO
	return c
end

local function tangente(c: Canto): number
	return c.raio / math.tan(c.angulo / 2)
end

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, w: number): Vector3
	local m = 1 - w
	return p0 * (m * m) + p1 * (2 * m * w) + p2 * (w * w)
end

-- Duas vias que só se emendam (sem cruzamento): a emenda é um arco, com o asfalto e as
-- duas calçadas acompanhando a curva. Devolve false se elas seguem quase retas.
local function emenda(centro: Vector3, a: Braco, b: Braco, res: Resultado): boolean
	local cosTheta = math.clamp(a.dx * b.dx + a.dz * b.dz, -1, 1)
	local theta = math.acos(cosTheta) -- ângulo entre os dois braços (pi = reto)
	local giro = math.pi - theta
	if giro < 0.12 then
		return false
	end
	local meia = math.max(a.meia, b.meia)
	local rc = Cruzamentos.RAIO_DA_CURVA + meia -- raio do eixo
	local t = rc * math.tan(giro / 2)
	if t > Cruzamentos.MAXIMO then
		t = Cruzamentos.MAXIMO
		rc = t / math.tan(giro / 2)
		table.insert(res.avisos, string.format("curva fechada demais (raio %.0f)", rc - meia))
	end
	res.recuo[a.id] = t
	res.recuo[b.id] = t
	local pa, pb = a.ponto(t, 0), b.ponto(t, 0)
	local bx, bz = a.dx + b.dx, a.dz + b.dz
	local bl = math.sqrt(bx * bx + bz * bz)
	local dc = rc / math.sin(theta / 2)
	local cx, cz = centro.X + bx / bl * dc, centro.Z + bz / bl * dc
	local fa = math.atan2(pa.Z - cz, pa.X - cx)
	local fb = math.atan2(pb.Z - cz, pb.X - cx)
	local d = fb - fa
	while d > math.pi do
		d -= 2 * math.pi
	end
	while d < -math.pi do
		d += 2 * math.pi
	end
	local partes = math.max(4, math.ceil(math.abs(d) * rc / 5))
	local function ponto(k: number, r: number): Vector3
		local w = k / partes
		local f = fa + d * w
		local y = pa.Y + (pb.Y - pa.Y) * w
		return Vector3.new(cx + math.cos(f) * r, y, cz + math.sin(f) * r)
	end
	local function faixa(lista: { { Vector3 } }, r0: (number) -> number, r1: (number) -> number)
		for k = 0, partes - 1 do
			local w0, w1 = k / partes, (k + 1) / partes
			local p0, p1 = ponto(k, r0(w0)), ponto(k + 1, r0(w1))
			local q0, q1 = ponto(k, r1(w0)), ponto(k + 1, r1(w1))
			table.insert(lista, { p0, q0, q1 })
			table.insert(lista, { p0, q1, p1 })
		end
	end
	local function mistura(x: number, y: number): (number) -> number
		return function(w: number): number
			return x + (y - x) * w
		end
	end
	local meiaW, calW = mistura(a.meia, b.meia), mistura(a.calcada, b.calcada)
	-- lateral > 0: para o lado de fora da curva
	res.arco = function(w: number, lateral: number): Vector3
		local f = fa + d * w
		local r = rc + lateral
		return Vector3.new(cx + math.cos(f) * r, pa.Y + (pb.Y - pa.Y) * w, cz + math.sin(f) * r)
	end
	res.comprimentoDoArco = math.abs(d) * rc
	faixa(res.asfalto, function(w)
		return rc - meiaW(w)
	end, function(w)
		return rc + meiaW(w)
	end)
	if a.calcada > 0 or b.calcada > 0 then
		faixa(res.calcadas, function(w)
			return rc - meiaW(w) - calW(w)
		end, function(w)
			return rc - meiaW(w)
		end)
		faixa(res.calcadas, function(w)
			return rc + meiaW(w)
		end, function(w)
			return rc + meiaW(w) + calW(w)
		end)
	end
	return true
end

-- Rotatória: um círculo de asfalto em volta da ilha. Entre dois braços o meio-fio sai de um,
-- abre numa curva, segue o círculo e fecha no outro; a calçada acompanha por fora.
local function rotatoria(centro: Vector3, res: Resultado, rot: Rotatoria)
	local bracos, n = res.bracos, #res.bracos
	local R, f = rot.raio, Cruzamentos.RAIO_DA_ROTATORIA
	local abre: { [any]: number } = {} -- ângulo, a partir do braço, em que o círculo começa
	for _, b in bracos do
		local l = b.meia + f
		res.recuo[b.id] = math.sqrt((R + f) ^ 2 - l * l)
		abre[b.id] = math.asin(l / (R + f))
		local t = res.recuo[b.id]
		table.insert(res.pedestres, { id = b.id, de = t + 0.5, ate = t + 0.5 + Cruzamentos.FAIXA_DE_PEDESTRE })
	end
	local function direcao(ang: number): Vector3
		return Vector3.new(math.cos(ang), 0, math.sin(ang))
	end
	local contorno: { Vector3 } = {}
	for k = 1, n do
		local a, b = bracos[k], bracos[k % n + 1]
		local ga, gb = angulo(a), angulo(b)
		if gb <= ga then
			gb += 2 * math.pi
		end
		local de, ate = ga + abre[a.id], gb - abre[b.id]
		if ate < de then
			table.insert(res.avisos, "rotatória pequena demais para os braços")
		end
		-- pontos do meio-fio (no plano, a partir do centro) e a direção da calçada em cada um
		local pontos: { { Vector3 } } = {}
		local function curva(ang: number, de0: Vector3, volta: boolean)
			local c = direcao(ang) * (R + f)
			for i = 0, 6 do
				local w = if volta then 1 - i / 6 else i / 6
				local v = de0:Lerp(-direcao(ang), w).Unit
				table.insert(pontos, { c + v * f, -v })
			end
		end
		curva(de, Vector3.new(a.dz, 0, -a.dx), false)
		local partes = math.max(1, math.ceil((ate - de) * R / 6))
		for i = 1, partes - 1 do
			local v = direcao(de + (ate - de) * i / partes)
			table.insert(pontos, { v * R, v })
		end
		curva(ate, Vector3.new(-b.dz, 0, b.dx), true)
		local ya, yb = a.ponto(res.recuo[a.id], 0).Y, b.ponto(res.recuo[b.id], 0).Y
		local guia: { Vector3 }, fora: { Vector3 } = {}, {}
		for i, q in pontos do
			local w = (i - 1) / (#pontos - 1)
			local p = Vector3.new(centro.X + q[1].X, ya + (yb - ya) * w, centro.Z + q[1].Z)
			table.insert(guia, p)
			table.insert(contorno, p)
			table.insert(fora, p + q[2] * (a.calcada + (b.calcada - a.calcada) * w))
		end
		table.insert(res.guias, guia)
		if a.calcada > 0 or b.calcada > 0 then
			for i = 1, #guia - 1 do
				table.insert(res.calcadas, { guia[i], fora[i], fora[i + 1] })
				table.insert(res.calcadas, { guia[i], fora[i + 1], guia[i + 1] })
			end
		end
	end
	for j = 1, #contorno do
		table.insert(res.asfalto, { centro, contorno[j], contorno[j % #contorno + 1] })
	end
	res.rotatoria = rot
end

function Cruzamentos.calcular(centro: Vector3, lista: { Braco }, rot: Rotatoria?): Resultado
	local bracos = table.clone(lista)
	table.sort(bracos, function(x, y)
		return angulo(x) < angulo(y)
	end)
	local n = #bracos
	local res: Resultado =
		{ bracos = bracos, recuo = {}, asfalto = {}, calcadas = {}, guias = {}, pedestres = {}, avisos = {} }
	if n < 2 then
		return res
	end
	if rot then
		rotatoria(centro, res, rot)
		return res
	end
	if n == 2 and emenda(centro, bracos[1], bracos[2], res) then
		return res
	end
	local cantos: { Canto } = {}
	local pedido: { [any]: number } = {}
	for _, b in bracos do
		pedido[b.id] = Cruzamentos.MINIMO
	end
	for k = 1, n do
		local a, b = bracos[k], bracos[k % n + 1]
		local ang = angulo(b) - angulo(a)
		if ang <= 1e-6 then
			ang += 2 * math.pi
		end
		local c = canto(a, b, ang)
		if c.convexo and c.tOa and c.tOb and c.tIa and c.tIb then
			local tg = tangente(c)
			pedido[a.id] = math.max(pedido[a.id], c.tOa, c.tIa + tg)
			pedido[b.id] = math.max(pedido[b.id], c.tOb, c.tIb + tg)
		end
		cantos[k] = c
	end
	for _, b in bracos do
		local t = pedido[b.id]
		if t > Cruzamentos.MAXIMO then
			table.insert(res.avisos, string.format("braço %s quase paralelo a outro (recuo %.0f)", tostring(b.id), t))
			t = Cruzamentos.MAXIMO
		end
		res.recuo[b.id] = t
	end

	-- Contorno do miolo (asfalto), no sentido do ângulo; e os cantos de calçada.
	local contorno: { Vector3 } = {}
	for k = 1, n do
		local c = cantos[k]
		local a, b = c.a, c.b
		local ta, tb = res.recuo[a.id], res.recuo[b.id]
		table.insert(contorno, a.ponto(ta, -a.meia))
		local ain = a.ponto(ta, a.meia)
		table.insert(contorno, ain)
		local bin = b.ponto(tb, -b.meia)
		local curva: { Vector3 } = {}
		if c.convexo and c.tIa and c.tIb then
			local tg = tangente(c)
			local tA = math.min(c.tIa + tg, ta)
			local tB = math.min(c.tIb + tg, tb)
			local pA, pB = a.ponto(tA, a.meia), b.ponto(tB, -b.meia)
			-- o canto dos meios-fios, na altura média dos dois pontos de tangência
			local ix = a.ponto(c.tIa, a.meia)
			local iy = (pA.Y + pB.Y) / 2
			local pI = Vector3.new(ix.X, iy, ix.Z)
			table.insert(curva, pA)
			for _, w in { 0.2, 0.4, 0.6, 0.8 } do
				table.insert(curva, bezier(pA, pI, pB, w))
			end
			table.insert(curva, pB)
		end
		for _, p in curva do
			table.insert(contorno, p)
		end
		local direto = not c.convexo and a.orla == true and b.orla == true
		if a.calcada > 0 and b.calcada > 0 and not direto then
			table.insert(res.guias, if #curva > 0 then table.clone(curva) else { ain, bin })
			if #curva > 0 then
				local g = res.guias[#res.guias]
				table.insert(g, 1, ain)
				table.insert(g, bin)
			end
		end
		-- calçada do canto
		if a.calcada > 0 and b.calcada > 0 then
			local aout = a.ponto(ta, a.meia + a.calcada)
			local bout = b.ponto(tb, -(b.meia + b.calcada))
			if c.convexo and c.tOa and #curva > 0 then
				local o = a.ponto(c.tOa :: number, a.meia + a.calcada)
				o = Vector3.new(o.X, (aout.Y + bout.Y) / 2, o.Z)
				-- polígono: aout, o, bout, bin, curva (de b para a), ain; leque a partir de o
				local anel = { bout, bin }
				for j = #curva, 1, -1 do
					table.insert(anel, curva[j])
				end
				table.insert(anel, ain)
				table.insert(anel, aout)
				for j = 1, #anel - 1 do
					table.insert(res.calcadas, { o, anel[j], anel[j + 1] })
				end
			elseif not c.convexo and not direto and c.angulo < 1.6 * math.pi then
				table.insert(res.calcadas, { ain, aout, bout })
				table.insert(res.calcadas, { ain, bout, bin })
			end
		elseif (a.calcada > 0 or b.calcada > 0) and #curva > 0 then
			-- só um lado tem calçada (ex.: rua com calçada x estrada sem): a calçada dobra a
			-- esquina pelo meio-fio e termina no começo da via sem calçada
			local largura = math.max(a.calcada, b.calcada)
			local foraA = Vector3.new(-a.dz, 0, a.dx)
			local foraB = Vector3.new(b.dz, 0, -b.dx)
			local dentro: { Vector3 } = {}
			local normais: { Vector3 } = {}
			if a.calcada > 0 then
				table.insert(dentro, ain)
				table.insert(normais, foraA)
			end
			for j, p in curva do
				local w = (j - 1) / (#curva - 1)
				table.insert(dentro, p)
				table.insert(normais, (foraA * (1 - w) + foraB * w).Unit)
			end
			if b.calcada > 0 then
				table.insert(dentro, bin)
				table.insert(normais, foraB)
			end
			for j = 1, #dentro - 1 do
				local p, q = dentro[j], dentro[j + 1]
				local po, qo = p + normais[j] * largura, q + normais[j + 1] * largura
				table.insert(res.calcadas, { p, po, qo })
				table.insert(res.calcadas, { p, qo, q })
			end
		end
	end
	for j = 1, #contorno do
		table.insert(res.asfalto, { centro, contorno[j], contorno[j % #contorno + 1] })
	end
	if n >= 3 then
		for _, b in bracos do
			if b.calcada > 0 then
				local t = res.recuo[b.id]
				table.insert(res.pedestres, { id = b.id, de = t + 0.5, ate = t + 0.5 + Cruzamentos.FAIXA_DE_PEDESTRE })
			end
		end
	end
	return res
end

return Cruzamentos
