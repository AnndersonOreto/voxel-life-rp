--!strict
-- A natureza da montanha (pedido do dono em 25/12): onde não há estrada nem construção, os
-- terraços se desfazem numa encosta irregular, com três lagos em cascata, dois laguinhos e uma
-- trilha que passa por todos. Funções puras; quem usa é Altura.grade.
--
-- Tudo em STUDS do mundo (e não em px do esboço), porque encosta em ruas e trilhas prontas.

local Serra = {}

export type Lago = {
	nome: string,
	x: number,
	z: number,
	nivel: number, -- altura da água
	rx: number,
	rz: number,
	fundo: number, -- profundidade no meio
	saida: number?, -- x por onde a água cai para o sul (cachoeira)
}

-- Onde o relevo se desfaz: { polígono, força }. A força cresce da beira para dentro.
Serra.AREAS = {
	-- o corpo da montanha, entre o trilho, a Madeireira, a Estrada das Minas e a da Montanha
	{
		forca = 1,
		poligono = {
			{ -805, -985 },
			{ -770, -1046 },
			{ -690, -1106 },
			{ -650, -1166 },
			{ -600, -1208 },
			{ -530, -1236 },
			{ -470, -1270 },
			{ -400, -1298 },
			{ -326, -1300 },
			{ -318, -1238 },
			{ -205, -1228 },
			{ -190, -1160 },
			{ -20, -1156 },
			{ 24, -1190 },
			{ 120, -1186 },
			{ 190, -1168 },
			{ 214, -1130 },
			{ 206, -1020 },
			{ 240, -985 },
			{ 246, -905 },
			{ -100, -900 },
			{ -330, -903 },
			{ -430, -925 },
			{ -500, -965 },
			{ -560, -985 },
			{ -700, -975 },
			{ -770, -945 },
		},
	},
	-- a encosta do oeste, entre as mansões e o trilho
	{
		forca = 0.55,
		poligono = {
			{ -885, -905 },
			{ -850, -950 },
			{ -790, -960 },
			{ -745, -930 },
			{ -742, -880 },
			{ -790, -800 },
			{ -800, -730 },
			{ -955, -730 },
			{ -955, -830 },
		},
	},
} :: { any }
Serra.BEIRA = 46 -- em quantos studs a força chega ao máximo

-- De baixo para cima: o de cima manda na beira que divide com o de baixo.
Serra.LAGOS = {
	{ nome = "Lago de baixo", x = -125, z = -912, nivel = 90, rx = 54, rz = 20, fundo = 7 },
	{ nome = "Lago do meio", x = -128, z = -968, nivel = 130, rx = 40, rz = 15, fundo = 6, saida = -126 },
	{ nome = "Lago de cima", x = -132, z = -1036, nivel = 170, rx = 47, rz = 22, fundo = 8, saida = -130 },
	{ nome = "Laguinho dos pinheiros", x = -430, z = -1096, nivel = 129, rx = 27, rz = 16, fundo = 5 },
	{ nome = "Laguinho do oeste", x = -640, z = -1062, nivel = 90, rx = 20, rz = 13, fundo = 4 },
} :: { Lago }

-- A trilha do alto até a Estrada da Montanha: { x, z, altura }.
Serra.TRILHA = {
	{ 238, -1066, 212 },
	{ 150, -1086, 212 },
	{ 60, -1092, 211 },
	{ -10, -1080, 200 },
	{ -66, -1056, 176 },
	{ -78, -1040, 172 },
	{ -64, -1012, 170 },
	{ 0, -994, 155 },
	{ 62, -982, 138 },
	{ 76, -966, 133 },
	{ 30, -954, 132.4 },
	{ -40, -960, 132 },
	{ -78, -966, 131.6 },
	{ -40, -960, 132 },
	{ 30, -954, 132.4 },
	{ 104, -950, 124 },
	{ 156, -936, 112 },
	{ 112, -920, 101 },
	{ 50, -914, 93 },
	{ -58, -914, 91.6 },
	{ 10, -905, 88 },
	{ 62, -893, 76 },
	{ 112, -880, 64 },
	{ 146, -866, 56 },
}
Serra.LARGURA = 5 -- meia largura plana da trilha
Serra.TALUDE = 13 -- em quantos studs ela volta à encosta

local function suave(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function ruido(x: number, z: number, onda: number, semente: number): number
	return math.clamp(math.noise(x / onda, z / onda, semente + 0.37) * 2, -1, 1)
end

-- Altura da encosta natural em (x, z), acima da planície. `montanha`: a altura lisa dela;
-- `terraco`: a mesma função que corta os degraus do resto da ilha.
function Serra.encosta(
	montanha: (number, number) -> number,
	terraco: (number, number, number?) -> number,
	degrau: number,
	x: number,
	z: number
): number
	-- os degraus entortam: a curva de nível é a de um ponto vizinho
	local mx = x + ruido(x, z, 95, 41) * 34 + ruido(x, z, 34, 42) * 10
	local mz = z + ruido(x, z, 95, 43) * 26 + ruido(x, z, 34, 44) * 9
	local m = montanha(mx, mz)
	local solto = math.max(0, m + ruido(x, z, 150, 45) * 13)
	local h = terraco(solto, degrau, 0.6) * 0.5 + m * 0.5
	-- espinhaços de pedra e grotas
	local crista = 1 - math.abs(math.noise(x / 62, z / 48, 46.4)) * 2.6
	h += math.max(crista, -0.7) * 9 - 3
	h += ruido(x, z, 22, 47) * 2.6 + ruido(x, z, 10, 48) * 1.1
	return math.max(h, 0)
end

-- A trilha em (x, z): altura, quanto ela vale ali (1 no meio, 0 longe) e a distância dela.
function Serra.trilha(x: number, z: number): (number, number, number)
	local t = Serra.TRILHA
	local soma, pesos, melhor = 0, 0, math.huge
	for i = 1, #t - 1 do
		local a, b = t[i], t[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local q = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		local d = math.sqrt((x - a[1] - dx * q) ^ 2 + (z - a[2] - dz * q) ^ 2)
		if d < Serra.LARGURA + Serra.TALUDE then
			local peso = 1 / (d ^ 4 + 1)
			soma += (a[3] + (b[3] - a[3]) * q) * peso
			pesos += peso
			melhor = math.min(melhor, d)
		end
	end
	if pesos == 0 then
		return 0, 0, math.huge
	end
	return soma / pesos, 1 - suave((melhor - Serra.LARGURA) / Serra.TALUDE), melhor
end

-- Distância (studs) até a margem do lago; negativa dentro dele.
function Serra.margem(lago: Lago, x: number, z: number): number
	local dx, dz = x - lago.x, z - lago.z
	local longe = math.sqrt(dx * dx + dz * dz)
	local a = math.atan2(dz, dx)
	local torto = 1 + 0.13 * math.sin(a * 3 + lago.x) + 0.07 * math.sin(a * 5 + lago.z)
	local d = math.sqrt((dx / lago.rx) ^ 2 + (dz / lago.rz) ^ 2) / torto
	if longe < 1 then
		return -math.min(lago.rx, lago.rz)
	end
	return longe - longe / math.max(d, 0.001)
end

-- Studs até a margem do lago mais perto (negativo: dentro dele).
function Serra.daAgua(x: number, z: number): number
	local menor = math.huge
	for _, lago in Serra.LAGOS do
		menor = math.min(menor, Serra.margem(lago, x, z))
	end
	return menor
end

-- Cava os lagos: devolve a altura, o nível da água (se ali é lago) e a distância da margem mais
-- perto.
function Serra.lagos(x: number, z: number, h: number): (number, number?, number)
	local agua: number? = nil
	local perto = math.huge
	for _, lago in Serra.LAGOS do
		if math.abs(x - lago.x) > lago.rx + 50 or math.abs(z - lago.z) > lago.rz + 50 then
			continue
		end
		local d = Serra.margem(lago, x, z)
		perto = math.min(perto, d)
		if d < 0 then
			h = lago.nivel - 1.6 - (lago.fundo - 1.6) * suave(-d / 11)
			agua = lago.nivel
		else
			-- a beira segura a água; dali o barranco pode subir ou cair
			h = math.min(h, lago.nivel + 1.4 + d * 4.4)
			if d < 9 then
				local saida = lago.saida
				local cai = saida and z > lago.z and math.abs(x - saida) < 9
				h = if cai then lago.nivel - 0.8 else math.max(h, lago.nivel + 1.4)
				agua = nil
			end
		end
	end
	return h, agua, perto
end

return Serra
