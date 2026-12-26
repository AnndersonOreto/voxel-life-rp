--!strict
-- Alturas e materiais da ilha a partir da Planta (funções puras, testáveis).
--
-- Monta uma grade de células (padrão: 8 studs) com a altura do chão (ou do fundo do mar)
-- e o material de cada célula. O gerador (init.luau) lê a grade em colunas de 4 studs.
--
-- Como a altura sai:
--   terra: planície (10), descendo até a costa (2) numa faixa de 40 studs; nas praias,
--          descendo devagar até a água (1) numa faixa de 160 studs;
--          + montanha: perto da crista, a altura do topo; caindo até o raio; em terraços.
--   água:  o fundo desce de -1 na beira até -30 a 120 studs da costa.

local Serra = require(script.Parent.Serra)

local Altura = {}

Altura.TALUDE = 56 -- em quantos studs uma área plana desce até o chão em volta
Altura.SEM_AGUA = -math.huge

export type Ponto = { number }
export type Grade = {
	celula: number, -- studs por célula
	x0: number, -- X do canto oeste da grade (studs)
	z0: number, -- Z do canto norte da grade (studs)
	nx: number,
	nz: number,
	altura: { number }, -- [i + (k - 1) * nx]
	material: { string }, -- "grama", "montanha", "pedra", "areia", "fundo", "terra", "trilha"
	terra: { boolean },
	agua: { number }, -- nível da água (mar: 0; rio: o nível do rio); SEM_AGUA onde não tem
	maxima: number,
}

-- px do esboço → studs do mundo.
function Altura.mundo(planta: any, px: number, py: number): (number, number)
	return (px - planta.CENTRO[1]) * planta.ESCALA, (py - planta.CENTRO[2]) * planta.ESCALA
end

local function emStuds(planta: any, poligono: { Ponto }): { Ponto }
	local lista = {}
	for _, p in poligono do
		local x, z = Altura.mundo(planta, p[1], p[2])
		table.insert(lista, { x, z })
	end
	return lista
end

-- O ponto (x, z) está dentro do polígono? (par-ímpar)
function Altura.dentro(poligono: { Ponto }, x: number, z: number): boolean
	local dentro = false
	local n = #poligono
	local j = n
	for i = 1, n do
		local a, b = poligono[i], poligono[j]
		if (a[2] > z) ~= (b[2] > z) then
			local cruza = a[1] + (z - a[2]) / (b[2] - a[2]) * (b[1] - a[1])
			if x < cruza then
				dentro = not dentro
			end
		end
		j = i
	end
	return dentro
end

-- Marca na máscara as células cujo centro está dentro de algum dos polígonos (por linhas).
local function pintar(mascara: { boolean }, grade: any, poligonos: { { Ponto } })
	for k = 1, grade.nz do
		local z = grade.z0 + (k - 0.5) * grade.celula
		for _, poligono in poligonos do
			local cortes = {}
			local n = #poligono
			local j = n
			for i = 1, n do
				local a, b = poligono[i], poligono[j]
				if (a[2] > z) ~= (b[2] > z) then
					table.insert(cortes, a[1] + (z - a[2]) / (b[2] - a[2]) * (b[1] - a[1]))
				end
				j = i
			end
			table.sort(cortes)
			for c = 1, #cortes - 1, 2 do
				local i0 = math.max(1, math.ceil((cortes[c] - grade.x0) / grade.celula + 0.5))
				local i1 = math.min(grade.nx, math.floor((cortes[c + 1] - grade.x0) / grade.celula + 0.5))
				for i = i0, i1 do
					mascara[i + (k - 1) * grade.nx] = true
				end
			end
		end
	end
end

-- Distância (studs, aproximada em 8 direções) de cada célula até a célula mais perto em que
-- alvo(célula) é verdadeiro. Duas passadas (chanfro).
function Altura.distancia(nx: number, nz: number, celula: number, alvo: (number) -> boolean): { number }
	local grande = math.huge
	local d = table.create(nx * nz, grande)
	local reto, diagonal = celula, celula * math.sqrt(2)
	for idx = 1, nx * nz do
		if alvo(idx) then
			d[idx] = 0
		end
	end
	for k = 1, nz do
		for i = 1, nx do
			local idx = i + (k - 1) * nx
			local v = d[idx]
			if i > 1 then
				v = math.min(v, d[idx - 1] + reto)
			end
			if k > 1 then
				v = math.min(v, d[idx - nx] + reto)
				if i > 1 then
					v = math.min(v, d[idx - nx - 1] + diagonal)
				end
				if i < nx then
					v = math.min(v, d[idx - nx + 1] + diagonal)
				end
			end
			d[idx] = v
		end
	end
	for k = nz, 1, -1 do
		for i = nx, 1, -1 do
			local idx = i + (k - 1) * nx
			local v = d[idx]
			if i < nx then
				v = math.min(v, d[idx + 1] + reto)
			end
			if k < nz then
				v = math.min(v, d[idx + nx] + reto)
				if i < nx then
					v = math.min(v, d[idx + nx + 1] + diagonal)
				end
				if i > 1 then
					v = math.min(v, d[idx + nx - 1] + diagonal)
				end
			end
			d[idx] = v
		end
	end
	return d
end

local function suave(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Corta uma altura em terraços: cada degrau é plano e sobe num barranco no fim (barranco =
-- parte da subida que é barranco; padrão 0.35).
function Altura.terraco(valor: number, degrau: number, parteBarranco: number?): number
	if valor <= 0 then
		return 0
	end
	local nivel = math.floor(valor / degrau)
	local f = valor / degrau - nivel
	local barranco = parteBarranco or 0.35
	if f > 1 - barranco then
		return (nivel + suave((f - (1 - barranco)) / barranco)) * degrau
	end
	return nivel * degrau
end

-- Altura da montanha (antes dos terraços) num ponto: a crista é uma linha com alturas.
function Altura.montanha(crista: { Ponto }, raio: number, curva: number, x: number, z: number): number
	local melhor, alturaTopo = math.huge, 0
	for i = 1, #crista - 1 do
		local a, b = crista[i], crista[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		local px, pz = a[1] + t * dx, a[2] + t * dz
		local d = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
		if d < melhor then
			melhor = d
			alturaTopo = a[3] + t * (b[3] - a[3])
		end
	end
	local u = melhor / raio
	if u >= 1 then
		return 0
	end
	return alturaTopo * (1 - u) ^ curva
end

-- Ponto mais perto do rio: distância (studs), nível da água e largura ali (interpolados).
-- rio: pontos { x, z, nível, largura } em studs.
function Altura.rio(rio: { Ponto }, x: number, z: number): (number, number, number)
	local melhor, nivel, largura = math.huge, 0, 0
	for i = 1, #rio - 1 do
		local a, b = rio[i], rio[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		local d = math.sqrt((x - a[1] - t * dx) ^ 2 + (z - a[2] - t * dz) ^ 2)
		if d < melhor then
			melhor = d
			nivel = a[3] + t * (b[3] - a[3])
			largura = a[4] + t * (b[4] - a[4])
		end
	end
	return melhor, nivel, largura
end

-- Os bairros da planta (Planta.BAIRROS) em pontos de 8 em 8 studs: { x, z, altura, raio,
-- transição }.
function Altura.bairros(planta: any): { { Ponto } }
	local lista = {}
	for _, linha in planta.BAIRROS or {} do
		local pontos = {}
		for i = 1, #linha - 1 do
			local a, b = linha[i], linha[i + 1]
			local ax, az = Altura.mundo(planta, a[1], a[2])
			local bx, bz = Altura.mundo(planta, b[1], b[2])
			local n = math.max(1, math.ceil(math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) / 8))
			for k = if i == 1 then 0 else 1, n do
				local t = k / n
				local p = { ax + (bx - ax) * t, az + (bz - az) * t }
				for c = 3, 5 do
					p[c] = a[c] + (b[c] - a[c]) * t
				end
				table.insert(pontos, p)
			end
		end
		table.insert(lista, pontos)
	end
	return lista
end

-- A altura da ladeira do bairro num ponto (a média da linha, pesada pela distância) e quanto
-- ela vale ali: 1 perto da linha, 0 fora do alcance.
local caixas: { [any]: { number } } = setmetatable({}, { __mode = "k" }) :: any

function Altura.ladeira(pontos: { Ponto }, x: number, z: number): (number, number)
	-- fora da caixa do bairro não há o que somar (a ilha tem centenas de milhares de pontos)
	local c = caixas[pontos]
	if not c then
		c = { math.huge, -math.huge, math.huge, -math.huge }
		for _, p in pontos do
			local r = p[4] + p[5]
			c[1], c[2] = math.min(c[1], p[1] - r), math.max(c[2], p[1] + r)
			c[3], c[4] = math.min(c[3], p[2] - r), math.max(c[4], p[2] + r)
		end
		caixas[pontos] = c
	end
	if x < c[1] or x > c[2] or z < c[3] or z > c[4] then
		return 0, 0
	end
	local soma, pesos, vale = 0, 0, 0
	for _, p in pontos do
		local d2 = (x - p[1]) ^ 2 + (z - p[2]) ^ 2
		local peso = 1 / ((d2 / 100) ^ 5 + 1e-6)
		soma += p[3] * peso
		pesos += peso
		local alcance = p[4] + p[5]
		if d2 < alcance * alcance then
			vale = math.max(vale, 1 - suave((math.sqrt(d2) - p[4]) / p[5]))
		end
	end
	return soma / pesos, vale
end

-- Quanto um dos morros baixos da planta (Planta.MORROS) sobe em (x, z), em studs do mundo: o lado
-- é íngreme no meio e a beira é irregular. 0 = fora de todos.
function Altura.morros(planta: any, x: number, z: number): number
	local melhor = 0
	for _, linha in planta.MORROS or {} do
		for i = 1, #linha - 1 do
			local a, b = linha[i], linha[i + 1]
			local ax, az = Altura.mundo(planta, a[1], a[2])
			local bx, bz = Altura.mundo(planta, b[1], b[2])
			local dx, dz = bx - ax, bz - az
			local t = math.clamp(((x - ax) * dx + (z - az) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
			local d = math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
			local largura = a[4] + (b[4] - a[4]) * t
			if d >= largura then
				continue
			end
			-- a beira entra até 22% (nunca sai: as ruas ficam livres)
			largura *= 0.89 + 0.11 * Altura.ruido(x, z, { { 34, 1 }, { 15, 0.5 } }, 61)
			if d < largura then
				local topo = a[3] + (b[3] - a[3]) * t
				topo *= 1 + 0.3 * Altura.ruido(x, z, { { 30, 1 }, { 13, 0.7 } }, 23)
				melhor = math.max(melhor, topo * suave((largura - d) / (largura * 0.72)))
			end
		end
	end
	return melhor
end

-- Ruído suave e determinístico em [-1, 1] (aprox.), somando oitavas { comprimento em studs,
-- peso }.
function Altura.ruido(x: number, z: number, oitavas: { { number } }, semente: number): number
	local soma, pesos = 0, 0
	for _, o in oitavas do
		soma += math.noise(x / o[1], z / o[1], semente + 0.37) * o[2]
		pesos += o[2]
	end
	return math.clamp(soma / pesos * 2, -1, 1)
end

export type Deformacao = {
	amplitude: number, -- quanto a costa entra ou sai, no máximo (studs)
	oitavas: { { number } },
	semente: number,
	noPlano: number?, -- fração da amplitude dentro das áreas planas (como a pista do aeroporto)
}

-- Deixa o contorno irregular: cada célula passa a valer o que estava numa célula próxima,
-- deslocada por um ruído (baías, pontas e prainhas). Dentro das áreas planas (plano), o
-- deslocamento é menor, para não comer uma pista de pouso.
function Altura.deformar(mascara: { boolean }, grade: any, def: Deformacao?, plano: { boolean }?): { boolean }
	if def == nil or def.amplitude <= 0 then
		return mascara
	end
	local nx, nz, tamanho = grade.nx, grade.nz, grade.celula
	local nova = table.create(nx * nz, false)
	for k = 1, nz do
		local z = grade.z0 + (k - 0.5) * tamanho
		for i = 1, nx do
			local idx = i + (k - 1) * nx
			local x = grade.x0 + (i - 0.5) * tamanho
			local a = def.amplitude
			if plano and plano[idx] then
				a *= def.noPlano or 0.25
			end
			local dx = Altura.ruido(x, z, def.oitavas, def.semente) * a
			local dz = Altura.ruido(x, z, def.oitavas, def.semente + 100) * a
			local i2 = math.clamp(math.floor((x + dx - grade.x0) / tamanho) + 1, 1, nx)
			local k2 = math.clamp(math.floor((z + dz - grade.z0) / tamanho) + 1, 1, nz)
			nova[idx] = mascara[i2 + (k2 - 1) * nx]
		end
	end
	return nova
end

export type OpcoesGrade = { terracos: boolean? }

-- A grade inteira. celula: studs por célula (padrão 8). opcoes.terracos: sobrepõe
-- planta.TERRACOS (false = encosta natural).
function Altura.grade(planta: any, celula: number?, opcoes: OpcoesGrade?): Grade
	local tamanho = celula or 8
	local terracos = planta.TERRACOS ~= false
	if opcoes and opcoes.terracos ~= nil then
		terracos = opcoes.terracos
	end
	local alt, larg = planta.ALTURA, planta.LARGURA
	local costa = emStuds(planta, planta.COSTA)
	local terras = { costa }
	for _, ilhota in planta.ILHOTAS do
		table.insert(terras, emStuds(planta, ilhota))
	end
	local praias, planos, semDeformar = {}, {}, {}
	for _, p in planta.PRAIAS do
		table.insert(praias, emStuds(planta, p))
	end
	for _, p in planta.PLANOS do
		table.insert(planos, emStuds(planta, p))
	end
	for _, p in planta.SEM_DEFORMAR or {} do
		table.insert(semDeformar, emStuds(planta, p))
	end
	local crista = {}
	for _, p in planta.CRISTA do
		local x, z = Altura.mundo(planta, p[1], p[2])
		table.insert(crista, { x, z, p[3] })
	end
	local raio = planta.RAIO * planta.ESCALA
	local rio = {}
	local rioMin, rioMax = { math.huge, math.huge }, { -math.huge, -math.huge }
	local margemRio = larg.margemRio or 24
	for _, p in planta.RIO or {} do
		local x, z = Altura.mundo(planta, p[1], p[2])
		table.insert(rio, { x, z, p[3], p[4] })
		local alcance = p[4] / 2 + margemRio
		rioMin = { math.min(rioMin[1], x - alcance), math.min(rioMin[2], z - alcance) }
		rioMax = { math.max(rioMax[1], x + alcance), math.max(rioMax[2], z + alcance) }
	end

	-- Limites: a ilha mais o mar em volta, alinhados à célula.
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, poligono in terras do
		for _, p in poligono do
			minX, maxX = math.min(minX, p[1]), math.max(maxX, p[1])
			minZ, maxZ = math.min(minZ, p[2]), math.max(maxZ, p[2])
		end
	end
	local x0 = math.floor((minX - larg.mar) / tamanho) * tamanho
	local z0 = math.floor((minZ - larg.mar) / tamanho) * tamanho
	local nx = math.ceil((maxX + larg.mar - x0) / tamanho)
	local nz = math.ceil((maxZ + larg.mar - z0) / tamanho)
	local grade: any = { celula = tamanho, x0 = x0, z0 = z0, nx = nx, nz = nz }
	local total = nx * nz

	local terra = table.create(total, false)
	pintar(terra, grade, terras)
	local praia = table.create(total, false)
	pintar(praia, grade, praias)
	local plano = table.create(total, false)
	pintar(plano, grade, planos)
	-- Nas áreas planas e nas SEM_DEFORMAR, a costa quase não se mexe.
	local calma = table.clone(plano)
	pintar(calma, grade, semDeformar)
	local desenho = terra
	terra = Altura.deformar(terra, grade, planta.DEFORMACAO, calma)
	-- numa área plana a costa é a do desenho, reta: é aterro
	for idx = 1, total do
		if plano[idx] then
			terra[idx] = desenho[idx]
		end
	end
	praia = Altura.deformar(praia, grade, planta.DEFORMACAO_PRAIA)

	local ateAgua = Altura.distancia(nx, nz, tamanho, function(idx)
		return not terra[idx]
	end)
	local ateTerra = Altura.distancia(nx, nz, tamanho, function(idx)
		return terra[idx]
	end)

	-- em volta de uma área plana o chão desce aos poucos (sem degrau até a praia)
	local atePlano = Altura.distancia(nx, nz, tamanho, function(idx)
		return plano[idx]
	end)

	local bairros = Altura.bairros(planta)
	local altura = table.create(total, 0)
	local agua = table.create(total, Altura.SEM_AGUA)
	local noRio = table.create(total, false)
	local montanhaDe = table.create(total, 0)
	local morro = table.create(total, 0)
	-- a natureza da montanha (Serra.luau): quanto o relevo se desfaz em cada célula
	local solta = table.create(total, 0)
	local daAgua = table.create(total, math.huge) -- studs até o lago mais perto
	if planta.SERRA then
		for _, area in Serra.AREAS do
			local dentroDela = table.create(total, false)
			pintar(dentroDela, grade, { area.poligono })
			local ateBeira = Altura.distancia(nx, nz, tamanho, function(idx)
				return not dentroDela[idx]
			end)
			for idx = 1, total do
				if dentroDela[idx] then
					solta[idx] = math.max(solta[idx], suave(ateBeira[idx] / Serra.BEIRA) * area.forca)
				end
			end
		end
	end
	local function lisa(x: number, z: number): number
		return Altura.montanha(crista, raio, planta.CURVA, x, z)
	end
	local pedral = table.create(total, false) -- beira de mar na encosta de um morro: rocha até a água
	local maxima = -math.huge
	for k = 1, nz do
		local z = z0 + (k - 0.5) * tamanho
		for i = 1, nx do
			local idx = i + (k - 1) * nx
			local x = x0 + (i - 0.5) * tamanho
			local h
			if terra[idx] then
				local d = ateAgua[idx]
				if plano[idx] then
					-- aterro: plano até perto da água, onde acaba num enrocamento de pedra
					h = alt.costa + (alt.planicie - alt.costa) * suave(d / (tamanho * 2))
				elseif praia[idx] then
					h = alt.praia + (alt.planicie - alt.praia) * suave(d / larg.praia)
				else
					h = alt.costa + (alt.planicie - alt.costa) * suave(d / larg.costa)
				end
				if not plano[idx] then
					local perto = suave(1 - atePlano[idx] / Altura.TALUDE)
					h += math.max(alt.planicie - h, 0) * perto * suave(d / 24)
					local m = Altura.montanha(crista, raio, planta.CURVA, x, z) * suave(d / 80)
					montanhaDe[idx] = m
					local sobe = if terracos then Altura.terraco(m, alt.degrau, planta.BARRANCO) else m
					if solta[idx] > 0 then
						local natural = Serra.encosta(lisa, Altura.terraco, alt.degrau, x, z) * suave(d / 80)
						sobe += (natural - sobe) * solta[idx]
					end
					h += sobe
				end
				for _, bairro in bairros do
					local ladeira, vale = Altura.ladeira(bairro, x, z)
					if vale > 0 then
						h += (ladeira - h) * vale
						montanhaDe[idx] *= 1 - vale
					end
				end
				if planta.SERRA then
					local trilha, vale = Serra.trilha(x, z)
					h += (trilha - h) * vale
					local nivel, perto
					h, nivel, perto = Serra.lagos(x, z, h)
					daAgua[idx] = perto
					agua[idx] = nivel or agua[idx]
				end
				-- morros baixos da praia: perto do mar acabam numa falésia
				local alto = Altura.morros(planta, x, z)
				if alto > 0 then
					local perto = suave((d - tamanho / 4) / (tamanho * 1.3))
					morro[idx] = alto * perto
					pedral[idx] = alto > 4
					h += (math.max(h, alt.planicie) - h) * perto * suave(alto / 6) + morro[idx]
				end
				-- Rio: um canal em U com a água no nível do rio; dos lados, o barranco desce até
				-- o rio (na montanha, vira a parede do cânion).
				if #rio > 1 and x > rioMin[1] and x < rioMax[1] and z > rioMin[2] and z < rioMax[2] then
					local dr, nivel, largura = Altura.rio(rio, x, z)
					local meia = largura / 2
					if dr < meia then
						local profundidade = 3 + largura * 0.1
						h = math.min(h, nivel - profundidade * (1 - (dr / meia) ^ 2))
						agua[idx] = nivel
						noRio[idx] = true
					elseif dr < meia + margemRio then
						local beira = nivel + 1
						h = math.min(h, beira + (h - beira) * suave((dr - meia) / margemRio))
					end
				end
			else
				h = -1 + (alt.fundo + 1) * suave(ateTerra[idx] / larg.rampaDoFundo)
				agua[idx] = 0
			end
			altura[idx] = h
			maxima = math.max(maxima, h)
		end
	end

	-- Material: areia nas praias e na beira; pedra nos barrancos; grama mais escura no alto.
	local material = table.create(total, "grama")
	for k = 1, nz do
		for i = 1, nx do
			local idx = i + (k - 1) * nx
			if not terra[idx] or noRio[idx] then
				material[idx] = "fundo"
			elseif plano[idx] then
				material[idx] = if ateAgua[idx] < tamanho * 2 then "pedra" else "grama"
			elseif morro[idx] < 1.5 and not pedral[idx] and (praia[idx] or ateAgua[idx] < larg.areia) then
				material[idx] = "areia"
			else
				local h = altura[idx]
				local inclinacao = 0
				if i > 1 and i < nx and k > 1 and k < nz then
					local gx = (altura[idx + 1] - altura[idx - 1]) / (2 * tamanho)
					local gz = (altura[idx + nx] - altura[idx - nx]) / (2 * tamanho)
					inclinacao = math.sqrt(gx * gx + gz * gz)
				end
				-- Pedra só onde é íngreme: nos degraus, o barranco; na encosta natural, que é
				-- inclinada em toda parte, só o que é bem íngreme (perto do topo e no cânion).
				if daAgua[idx] < 5 then
					-- lago: lama no fundo e na beira, com pedras aqui e ali
					local pedras = math.noise(i / 2.3, k / 2.3, 3.1) > 0.08
					material[idx] = if pedras then "pedra" else "trilha"
				elseif solta[idx] > 0.12 and inclinacao < 1.05 then
					-- encosta solta: pedra em manchas, terra nas falhas, dois tons de grama
					local mancha = math.noise(i / 5.2, k / 5.2, 7.7)
					if mancha > 0.3 or (inclinacao > 0.8 and mancha > -0.1) then
						material[idx] = "pedra"
					elseif math.noise(i / 4.1, k / 4.1, 2.2) > 0.27 then
						material[idx] = "terra"
					elseif math.noise(i / 7.5, k / 7.5, 5.4) > -0.05 then
						material[idx] = "montanha"
					end
				elseif
					inclinacao > (if terracos then 0.55 else 0.95)
					or (morro[idx] > 0 and inclinacao > 0.42)
					or (pedral[idx] and ateAgua[idx] < larg.areia)
				then
					material[idx] = "pedra"
				elseif montanhaDe[idx] > 40 and h > alt.planicie + alt.degrau then
					material[idx] = "montanha"
				end
			end
		end
	end

	grade.altura = altura
	grade.material = material
	grade.terra = terra
	grade.agua = agua
	grade.maxima = maxima
	return grade :: Grade
end

-- Altura no ponto (X, Z) em studs, interpolando as 4 células em volta.
function Altura.em(grade: Grade, x: number, z: number): number
	local fx = (x - grade.x0) / grade.celula - 0.5
	local fz = (z - grade.z0) / grade.celula - 0.5
	local i = math.clamp(math.floor(fx), 0, grade.nx - 2)
	local k = math.clamp(math.floor(fz), 0, grade.nz - 2)
	local tx, tz = math.clamp(fx - i, 0, 1), math.clamp(fz - k, 0, 1)
	local base = (i + 1) + k * grade.nx
	local a, b = grade.altura[base], grade.altura[base + 1]
	local c, d = grade.altura[base + grade.nx], grade.altura[base + grade.nx + 1]
	return (a * (1 - tx) + b * tx) * (1 - tz) + (c * (1 - tx) + d * tx) * tz
end

-- Nível da água na célula que contém (X, Z), ou nil se ali não tem água.
function Altura.aguaEm(grade: Grade, x: number, z: number): number?
	local i = math.clamp(math.floor((x - grade.x0) / grade.celula) + 1, 1, grade.nx)
	local k = math.clamp(math.floor((z - grade.z0) / grade.celula) + 1, 1, grade.nz)
	local nivel = grade.agua[i + (k - 1) * grade.nx]
	if nivel == Altura.SEM_AGUA then
		return nil
	end
	return nivel
end

-- Material da célula que contém (X, Z).
function Altura.materialEm(grade: Grade, x: number, z: number): string
	local i = math.clamp(math.floor((x - grade.x0) / grade.celula) + 1, 1, grade.nx)
	local k = math.clamp(math.floor((z - grade.z0) / grade.celula) + 1, 1, grade.nz)
	return grade.material[i + (k - 1) * grade.nx]
end

return Altura
