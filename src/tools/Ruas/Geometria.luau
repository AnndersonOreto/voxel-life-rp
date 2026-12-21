--!strict
-- Contas das ruas e dos trilhos (VOX-25), sem nada do Roblox: curvas, amostras ao longo
-- da via, perfil de altura (suave e com rampa máxima), simplificação e recortes nos
-- cruzamentos. Tudo em studs, no plano X/Z (Y é a altura).

local Geometria = {}

export type P2 = { number } -- { x, z }
export type Amostra = { x: number, z: number, s: number }

local function dist(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	return math.sqrt(dx * dx + dz * dz)
end
Geometria.dist = dist

-- Catmull-Rom centrípeta: uma curva suave que passa por todos os pontos (os cruzamentos
-- ficam no lugar). passo: distância aproximada entre os pontos da curva. Devolve os
-- pontos e, para cada ponto original, o índice dele na lista nova.
function Geometria.curva(pontos: { P2 }, passo: number, fechada: boolean?): ({ P2 }, { number })
	local n = #pontos
	local function p(i: number): P2
		if fechada then
			return pontos[((i - 1) % n) + 1]
		end
		if i < 1 then
			-- ponto fantasma: reflete o segundo ponto no primeiro
			local a, b = pontos[1], pontos[2]
			return { 2 * a[1] - b[1], 2 * a[2] - b[2] }
		elseif i > n then
			local a, b = pontos[n], pontos[n - 1]
			return { 2 * a[1] - b[1], 2 * a[2] - b[2] }
		end
		return pontos[i]
	end
	local saida: { P2 } = {}
	local indices: { number } = {}
	local ultimo = if fechada then n else n - 1
	for i = 1, ultimo do
		local p0, p1, p2, p3 = p(i - 1), p(i), p(i + 1), p(i + 2)
		local function t(ti: number, a: P2, b: P2): number
			return ti + math.max(dist(a[1], a[2], b[1], b[2]), 1e-3) ^ 0.5
		end
		local t0 = 0
		local t1 = t(t0, p0, p1)
		local t2 = t(t1, p1, p2)
		local t3 = t(t2, p2, p3)
		indices[i] = #saida + 1
		local partes = math.max(1, math.ceil(dist(p1[1], p1[2], p2[1], p2[2]) / passo))
		for k = 0, partes - 1 do
			local tt = t1 + (t2 - t1) * k / partes
			local function lerp(a: P2, b: P2, ta: number, tb: number): P2
				local f = (tt - ta) / (tb - ta)
				return { a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f }
			end
			local a1 = lerp(p0, p1, t0, t1)
			local a2 = lerp(p1, p2, t1, t2)
			local a3 = lerp(p2, p3, t2, t3)
			local b1 = lerp(a1, a2, t0, t2)
			local b2 = lerp(a2, a3, t1, t3)
			table.insert(saida, lerp(b1, b2, t1, t2))
		end
	end
	if fechada then
		table.insert(saida, { pontos[1][1], pontos[1][2] })
		indices[n + 1] = #saida
	else
		table.insert(saida, { pontos[n][1], pontos[n][2] })
		indices[n] = #saida
	end
	return saida, indices
end

-- Arredonda os cantos de uma linha quebrada: cada ponto do meio que não é fixo (os nós
-- ficam no lugar) vira um arco de raio `raio`, menor se os trechos forem curtos. Devolve os
-- pontos e, para cada ponto original, o índice dele na lista nova (o meio do arco).
function Geometria.arredondar(
	pontos: { P2 },
	raio: number,
	fixos: { [number]: boolean },
	passo: number
): ({ P2 }, { number })
	local n = #pontos
	local function preso(i: number): boolean
		return i == 1 or i == n or fixos[i] == true
	end
	local saida: { P2 } = {}
	local indices: { number } = {}
	for i = 1, n do
		local b = pontos[i]
		local feito = false
		if not preso(i) then
			local a, c = pontos[i - 1], pontos[i + 1]
			local ux, uz = a[1] - b[1], a[2] - b[2]
			local vx, vz = c[1] - b[1], c[2] - b[2]
			local la, lc = math.sqrt(ux * ux + uz * uz), math.sqrt(vx * vx + vz * vz)
			if la > 1e-3 and lc > 1e-3 then
				ux, uz, vx, vz = ux / la, uz / la, vx / lc, vz / lc
				local theta = math.acos(math.clamp(ux * vx + uz * vz, -1, 1))
				local giro = math.pi - theta
				if giro > 0.05 then
					-- um nó vizinho precisa de espaço para o cruzamento; um canto vizinho, de metade
					local limite =
						math.min(la * (if preso(i - 1) then 0.6 else 0.5), lc * (if preso(i + 1) then 0.6 else 0.5))
					local r = raio
					local tang = r * math.tan(giro / 2)
					if tang > limite then
						tang = limite
						r = tang / math.tan(giro / 2)
					end
					local t1x, t1z = b[1] + ux * tang, b[2] + uz * tang
					local t2x, t2z = b[1] + vx * tang, b[2] + vz * tang
					local bx, bz = ux + vx, uz + vz
					local bl = math.sqrt(bx * bx + bz * bz)
					local dc = r / math.sin(theta / 2)
					local cx, cz = b[1] + bx / bl * dc, b[2] + bz / bl * dc
					local f1 = math.atan2(t1z - cz, t1x - cx)
					local f2 = math.atan2(t2z - cz, t2x - cx)
					local d = f2 - f1
					while d > math.pi do
						d -= 2 * math.pi
					end
					while d < -math.pi do
						d += 2 * math.pi
					end
					local partes = math.max(2, math.ceil(math.abs(d) * r / passo))
					local inicio = #saida + 1
					for k = 0, partes do
						local f = f1 + d * k / partes
						table.insert(saida, { cx + math.cos(f) * r, cz + math.sin(f) * r })
					end
					indices[i] = inicio + partes // 2
					feito = true
				end
			end
		end
		if not feito then
			indices[i] = #saida + 1
			table.insert(saida, b)
		end
	end
	return saida, indices
end

-- Amostras a cada `passo` studs ao longo da linha (a última cai no fim exato). Devolve
-- também a distância (s) de cada vértice da linha.
function Geometria.amostrar(pontos: { P2 }, passo: number): ({ Amostra }, { number })
	local sv: { number } = { 0 }
	for i = 2, #pontos do
		sv[i] = sv[i - 1] + dist(pontos[i - 1][1], pontos[i - 1][2], pontos[i][1], pontos[i][2])
	end
	local total = sv[#pontos]
	local n = math.max(1, math.ceil(total / passo))
	local amostras: { Amostra } = {}
	local seg = 1
	for k = 0, n do
		local s = total * k / n
		while seg < #pontos - 1 and sv[seg + 1] < s do
			seg += 1
		end
		local a, b = pontos[seg], pontos[seg + 1]
		local len = sv[seg + 1] - sv[seg]
		local f = if len > 0 then math.clamp((s - sv[seg]) / len, 0, 1) else 0
		table.insert(amostras, { x = a[1] + (b[1] - a[1]) * f, z = a[2] + (b[2] - a[2]) * f, s = s })
	end
	return amostras, sv
end

-- Média móvel (janela de `raio` amostras para cada lado).
function Geometria.media(valores: { number }, raio: number): { number }
	local n = #valores
	local saida = table.create(n, 0)
	for i = 1, n do
		local soma, conta = 0, 0
		for j = math.max(1, i - raio), math.min(n, i + raio) do
			soma += valores[j]
			conta += 1
		end
		saida[i] = soma / conta
	end
	return saida
end

export type Pino = { s: number, y: number }

-- Puxa o perfil para as alturas fixas (cruzamentos), com efeito que some em `alcance` studs.
function Geometria.fixar(ys: { number }, amostras: { Amostra }, pinos: { Pino }, alcance: number): { number }
	local saida = table.clone(ys)
	for _, pino in pinos do
		-- diferença no ponto do pino (interpolada)
		local base = ys[1]
		for i = 1, #amostras - 1 do
			local a, b = amostras[i], amostras[i + 1]
			if pino.s >= a.s and pino.s <= b.s then
				local f = if b.s > a.s then (pino.s - a.s) / (b.s - a.s) else 0
				base = ys[i] + (ys[i + 1] - ys[i]) * f
				break
			end
		end
		local delta = pino.y - base
		for i, a in amostras do
			local d = math.abs(a.s - pino.s)
			if d < alcance then
				local peso = 1 - d / alcance
				peso = peso * peso * (3 - 2 * peso)
				saida[i] += delta * peso
			end
		end
	end
	return saida
end

-- Limita a rampa (subida por stud). `fixos[i] = true` não muda (cruzamentos).
function Geometria.limitarRampa(
	ys: { number },
	amostras: { Amostra },
	rampa: number,
	fixos: { [number]: boolean }?
): { number }
	local saida = table.clone(ys)
	local trava = fixos or {}
	for _ = 1, 2 do
		for i = 2, #saida do
			if not trava[i] then
				local d = (amostras[i].s - amostras[i - 1].s) * rampa
				saida[i] = math.clamp(saida[i], saida[i - 1] - d, saida[i - 1] + d)
			end
		end
		for i = #saida - 1, 1, -1 do
			if not trava[i] then
				local d = (amostras[i + 1].s - amostras[i].s) * rampa
				saida[i] = math.clamp(saida[i], saida[i + 1] - d, saida[i + 1] + d)
			end
		end
	end
	return saida
end

-- Simplifica a linha 3D (Ramer-Douglas-Peucker): devolve os índices dos vértices que ficam.
-- `manter[i] = true` sempre fica.
function Geometria.simplificar(
	xs: { number },
	ys: { number },
	zs: { number },
	tolerancia: number,
	manter: { [number]: boolean }?
): { number }
	local n = #xs
	local fica = table.create(n, false)
	fica[1], fica[n] = true, true
	if manter then
		for i in manter do
			fica[i] = true
		end
	end
	local function distLinha(i: number, a: number, b: number): number
		local ax, ay, az = xs[a], ys[a], zs[a]
		local bx, by, bz = xs[b] - ax, ys[b] - ay, zs[b] - az
		local px, py, pz = xs[i] - ax, ys[i] - ay, zs[i] - az
		local l2 = bx * bx + by * by + bz * bz
		local f = if l2 > 0 then math.clamp((px * bx + py * by + pz * bz) / l2, 0, 1) else 0
		local dx, dy, dz = px - bx * f, py - by * f, pz - bz * f
		return math.sqrt(dx * dx + dy * dy + dz * dz)
	end
	local pilha = {}
	-- intervalos entre vértices que já ficam
	local anterior = 1
	for i = 2, n do
		if fica[i] then
			table.insert(pilha, { anterior, i })
			anterior = i
		end
	end
	while #pilha > 0 do
		local par = table.remove(pilha) :: { number }
		local a, b = par[1], par[2]
		local pior, idx = 0, -1
		for i = a + 1, b - 1 do
			local d = distLinha(i, a, b)
			if d > pior then
				pior, idx = d, i
			end
		end
		if pior > tolerancia and idx > 0 then
			fica[idx] = true
			table.insert(pilha, { a, idx })
			table.insert(pilha, { idx, b })
		end
	end
	local saida = {}
	for i = 1, n do
		if fica[i] then
			table.insert(saida, i)
		end
	end
	return saida
end

-- Ângulo da curva em b (radianos, 0 = reto) e o lado: 1 vira para a esquerda (normal
-- +), -1 para a direita.
function Geometria.giro(ax: number, az: number, bx: number, bz: number, cx: number, cz: number): (number, number)
	local ux, uz = bx - ax, bz - az
	local vx, vz = cx - bx, cz - bz
	local lu, lv = math.sqrt(ux * ux + uz * uz), math.sqrt(vx * vx + vz * vz)
	if lu < 1e-6 or lv < 1e-6 then
		return 0, 1
	end
	local cos = math.clamp((ux * vx + uz * vz) / (lu * lv), -1, 1)
	local cruz = ux * vz - uz * vx
	-- normal esquerda de (dx, dz) é (dz, -dx): virar para ela é cruz < 0
	return math.acos(cos), if cruz < 0 then 1 else -1
end

-- Normal "esquerda" da direção (dx, dz), unitária.
function Geometria.normal(dx: number, dz: number): (number, number)
	local l = math.sqrt(dx * dx + dz * dz)
	if l < 1e-9 then
		return 0, 0
	end
	return dz / l, -dx / l
end

-- Tira de [a, b] os intervalos `cortes` (cada um { de, ate }). Devolve o que sobra, sem
-- pedaços menores que `minimo`.
function Geometria.recortar(a: number, b: number, cortes: { { number } }, minimo: number?): { { number } }
	local partes = { { a, b } }
	for _, c in cortes do
		local novas = {}
		for _, p in partes do
			if c[2] <= p[1] or c[1] >= p[2] then
				table.insert(novas, p)
			else
				if c[1] > p[1] then
					table.insert(novas, { p[1], c[1] })
				end
				if c[2] < p[2] then
					table.insert(novas, { c[2], p[2] })
				end
			end
		end
		partes = novas
	end
	local m = minimo or 0
	local saida = {}
	for _, p in partes do
		if p[2] - p[1] >= m then
			table.insert(saida, p)
		end
	end
	return saida
end

-- Distância do ponto (px, pz) ao segmento a-b e a fração (0 a 1) do ponto mais perto.
function Geometria.distSegmento(
	px: number,
	pz: number,
	ax: number,
	az: number,
	bx: number,
	bz: number
): (number, number)
	local dx, dz = bx - ax, bz - az
	local l2 = dx * dx + dz * dz
	local f = if l2 > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / l2, 0, 1) else 0
	return dist(px, pz, ax + dx * f, az + dz * f), f
end

-- Raio da curva no ponto b (círculo que passa por a, b e c). math.huge se for reto.
function Geometria.raio(ax: number, az: number, bx: number, bz: number, cx: number, cz: number): number
	local A = dist(ax, az, bx, bz)
	local B = dist(bx, bz, cx, cz)
	local C = dist(ax, az, cx, cz)
	local area2 = math.abs((bx - ax) * (cz - az) - (bz - az) * (cx - ax))
	if area2 < 1e-6 then
		return math.huge
	end
	return A * B * C / (2 * area2)
end

return Geometria
