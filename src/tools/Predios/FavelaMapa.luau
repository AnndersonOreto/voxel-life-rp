--!strict
-- O traçado da Favela (VOX-28), na encosta leste, tirado do desenho do dono: as vielas com a
-- altura de cada ponto, de que lado cada uma tem muro de arrimo, o relevo em patamares e onde
-- cabe cada casa. Tudo em coordenadas do mundo; sul (+z) é o pé do morro, de frente para a
-- cidade. Só contas: não cria nada.

local Chales = require(script.Parent.Chales)
local Mansoes = require(script.Parent.Mansoes)

local F = {}

export type Tipo = "rua" | "escadaria" | "beco"
export type Amostra =
	{ x: number, y: number, z: number, s: number, hx: number, hz: number, muro: number, dupla: boolean }
export type Via = { nome: string, tipo: Tipo, largura: number, am: { Amostra }, comprimento: number, semCasas: boolean }
export type Casa = {
	x: number,
	z: number,
	y: number, -- piso do térreo
	angulo: number, -- radianos; a frente é -Z
	largura: number,
	fundo: number,
	andares: number,
	via: string,
	n: number,
	venda: string?, -- ponto de função da casa que vende escondido
}

F.PISTA = 1.2 -- a grossura da pista por cima da terra

-- Cada via: pontos { x, z, altura } e os muros { lado, do ponto, ao ponto }. Lado 1 é à esquerda
-- de quem segue a lista; -1, à direita.
F.TRACADO = {
	{
		nome = "pe",
		tipo = "rua",
		largura = 15,
		nos = {
			{ 748, -460.6, 12.62 },
			{ 774, -484, 12.62 },
			{ 806, -497, 12.62 },
			{ 846, -486, 12.62 },
			{ 888, -455, 12.62 },
			{ 940, -431, 12.62 },
			{ 1000, -423, 12.62 },
			{ 1060, -423, 12.62 },
			{ 1116, -428, 13 },
			{ 1166, -440, 17.6 },
			{ 1198, -466, 23.4 },
			{ 1207, -499, 28.4 },
			{ 1190, -526, 32.6 },
			{ 1162, -535, 34 },
		},
		muros = { { 1, 10, 14 } },
	},
	{
		nome = "baixa",
		tipo = "rua",
		largura = 14,
		nos = {
			{ 1162, -535, 34 },
			{ 1133, -517, 34 },
			{ 1106, -506, 34 },
			{ 1078, -513, 34 },
			{ 1047, -506, 34 },
		},
		muros = { { 1, 1, 5 } },
	},
	{
		nome = "frente",
		tipo = "rua",
		largura = 14,
		nos = {
			{ 1047, -506, 34 },
			{ 1049, -484, 34 },
			{ 1028, -466, 34 },
			{ 986, -459, 34 },
			{ 942, -466, 34 },
			{ 914, -486, 34 },
			{ 902, -514, 35.5 },
			{ 902, -546, 39.5 },
			{ 914, -576, 44 },
		},
		muros = { { 1, 1, 9 } },
	},
	{
		nome = "meia",
		tipo = "rua",
		largura = 13,
		nos = {
			{ 1047, -506, 34 },
			{ 1014, -536, 36 },
			{ 978, -556, 39.4 },
			{ 940, -568, 42.4 },
			{ 914, -576, 44 },
		},
		muros = {},
	},
	{
		nome = "media",
		tipo = "rua",
		largura = 13,
		nos = {
			{ 1162, -535, 34 },
			{ 1130, -558, 38 },
			{ 1083, -580, 43.6 },
			{ 1022, -606, 50.6 },
			{ 967, -638, 57 },
		},
		muros = {},
	},
	{
		nome = "ladeira",
		tipo = "rua",
		largura = 13,
		nos = { { 914, -576, 44 }, { 940, -606, 50.1 }, { 967, -638, 57 } },
		muros = {},
	},
	{
		nome = "subida",
		tipo = "rua",
		largura = 13,
		nos = {
			{ 967, -638, 57 },
			{ 988, -672, 62.6 },
			{ 1028, -704, 70.4 },
			{ 1076, -714, 77.4 },
			{ 1114, -731, 84 },
		},
		muros = { { -1, 3, 5 } },
	},
	{
		nome = "cruz",
		tipo = "rua",
		largura = 13,
		nos = { { 914, -576, 44 }, { 890, -600, 47.6 }, { 864, -618, 50 } },
		muros = {},
	},
	{
		nome = "mirante",
		tipo = "rua",
		largura = 12,
		nos = { { 864, -618, 50 }, { 832, -627, 50 } },
		muros = {},
	},
	{
		nome = "escadaria",
		tipo = "escadaria",
		largura = 14,
		nos = {
			{ 864, -618, 50 },
			{ 876, -642, 53 },
			{ 869, -668, 58 },
			{ 847, -692, 64 },
			{ 837, -724, 72 },
			{ 848, -758, 80 },
			{ 876, -784, 84 },
		},
		muros = { { 1, 1, 7 } },
		dupla = 17, -- no fim há barranco dos dois lados
	},
	{
		nome = "alto",
		tipo = "rua",
		largura = 14,
		nos = {
			{ 876, -784, 84 },
			{ 912, -792, 84 },
			{ 948, -788, 84 },
			{ 988, -770, 84 },
			{ 1036, -767, 84 },
			{ 1084, -752, 84 },
			{ 1114, -731, 84 },
		},
		muros = { { -1, 1, 6 } },
	},
	{
		nome = "laco",
		tipo = "rua",
		largura = 14,
		nos = {
			{ 1114, -731, 84 },
			{ 1146, -714, 84 },
			{ 1184, -709, 84 },
			{ 1216, -720, 84 },
			{ 1231, -746, 84 },
			{ 1222, -772, 84.6 },
			{ 1198, -787, 86 },
			{ 1168, -793, 87 },
		},
		muros = { { -1, 1, 7 } },
	},
	-- becos a pé, entre as casas de trás
	{
		nome = "beco-do-varal",
		tipo = "beco",
		largura = 6,
		nos = { { 852, -700, 65.6 }, { 884, -704, 65.6 }, { 920, -700, 65.6 }, { 958, -692, 65.6 }, { 996, -680, 64 } },
		muros = {},
	},
	{
		nome = "beco-da-ladeira",
		tipo = "beco",
		largura = 6,
		nos = { { 872, -652, 54.6 }, { 900, -650, 55.4 }, { 930, -648, 56 }, { 966, -640, 57 } },
		muros = {},
	},
	{
		nome = "beco-da-pedra",
		tipo = "beco",
		largura = 6,
		nos = { { 1026, -604, 50.2 }, { 1042, -634, 56 }, { 1050, -664, 62.6 }, { 1046, -704, 73 } },
		muros = {},
	},
	{
		nome = "beco-do-mercado",
		tipo = "beco",
		largura = 6,
		nos = { { 1046, -644, 58 }, { 1080, -640, 58 }, { 1116, -630, 56 }, { 1134, -600, 48 }, { 1130, -560, 38.4 } },
		muros = {},
	},
	{
		nome = "beco-da-feira",
		tipo = "beco",
		largura = 6,
		nos = { { 906, -520, 36 }, { 940, -514, 36 }, { 980, -508, 35 }, { 1030, -500, 34 } },
		muros = {},
	},
	{
		nome = "beco-de-cima",
		tipo = "beco",
		largura = 6,
		nos = { { 1130, -722, 84 }, { 1140, -748, 84.6 }, { 1168, -754, 85 }, { 1200, -752, 84.6 }, { 1228, -748, 84 } },
		muros = {},
	},
	-- a trilha de degraus até a torre, no alto do morro
	{
		nome = "trilha-da-torre",
		tipo = "beco",
		largura = 5,
		nos = {
			{ 864, -784, 84 },
			{ 851, -798, 90 },
			{ 847, -818, 101 },
			{ 856, -838, 113 },
			{ 874, -850, 124 },
			{ 900, -850, 131 },
			{ 940, -848, 133 },
			{ 990, -848, 131 },
			{ 1040, -848, 129.4 },
			{ 1072, -847, 128 },
		},
		muros = {},
		semCasas = true,
	},
} :: { any }

-- Muros soltos, que fecham o vão entre o muro de uma via e uma construção: do fim do muro do
-- laço até o pátio da base da facção. { de, até }, com a altura do chão.
F.FECHOS = {
	{ Vector3.new(1201, 86, -794.6), Vector3.new(1184.6, 87, -801.6) },
}

F.MIRANTE = { x = 815, z = -634, y = 50, r = 25 }
F.FAROL = { x = 1070, z = -470, y = 13, meia = 9 }
F.ANTENA = { x = 1088, z = -846, y = 128, meia = 15 }
F.BASE = { x = 1166, z = -822, y = 88, angulo = math.pi, largura = 38, fundo = 30 }

-- Alturas de fora das vielas: o alto do morro e o gramado do pé. { x, z, altura }
F.CONTROLES = {
	{ 884, -768, 67 },
	{ 916, -772, 66 },
	{ 948, -768, 66 },
	{ 980, -752, 67 },
	{ 1010, -748, 70 },
	{ 1036, -746, 73 },
	{ 1064, -738, 77 },
	{ 868, -742, 68 },
	{ 882, -836, 133 },
	{ 905, -838, 134 },
	{ 945, -842, 134 },
	{ 985, -846, 132 },
	{ 1022, -850, 130 },
	{ 1056, -850, 129 },
	{ 1088, -846, 128 },
	{ 1112, -850, 122 },
	{ 930, -424, 12 },
	{ 1000, -402, 12 },
	{ 1060, -400, 12 },
	{ 1110, -402, 12 },
	{ 1150, -412, 13 },
	{ 1190, -436, 16 },
	{ 1000, -442, 13 },
	{ 1040, -444, 13 },
	{ 1070, -470, 13 },
	{ 1070, -486, 14 },
	{ 1110, -472, 13.4 },
	{ 1150, -470, 14 },
	{ 1180, -490, 16 },
	{ 890, -482, 14 },
	{ 884, -520, 17 },
	{ 882, -552, 24 },
} :: { { number } }

-- A área toda da favela: aqui o relevo é só o dela; em volta, emenda no morro da ilha.
F.AREA = {
	{ 780, -640 },
	{ 868, -560 },
	{ 880, -480 },
	{ 940, -412 },
	{ 1130, -412 },
	{ 1210, -452 },
	{ 1216, -510 },
	{ 1170, -560 },
	{ 1160, -640 },
	{ 1176, -700 },
	{ 1228, -706 },
	{ 1242, -746 },
	{ 1210, -800 },
	{ 1130, -846 },
	{ 1088, -864 },
	{ 860, -864 },
	{ 834, -826 },
	{ 824, -740 },
	{ 806, -664 },
}
F.EMENDA = 46

---------------------------------------------------------------------------------------------
-- Vias

local PASSO = 3

local function curva(a: number, b: number, c: number, d: number, t: number): number
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end

local vias: { Via }? = nil

-- Onde ruas se encontram há um patamar plano deste tamanho, para o carro passar sem degrau.
F.PATAMAR = 9

local function encontro(no: { number }): boolean
	local n = 0
	for _, v in F.TRACADO do
		local nos = v.nos :: { { number } }
		if v.tipo ~= "beco" then
			for _, p in { nos[1], nos[#nos] } do
				if p[1] == no[1] and p[2] == no[2] then
					n += 1
				end
			end
		end
	end
	return n > 1
end

function F.vias(): { Via }
	if vias then
		return vias
	end
	local lista: { Via } = {}
	for _, v in F.TRACADO do
		local nos = v.nos :: { { number } }
		local am: { Amostra } = {}
		local marcas: { number } = {}
		local total = 0
		for i = 1, #nos - 1 do
			local a, b, c, d = nos[math.max(i - 1, 1)], nos[i], nos[i + 1], nos[math.min(i + 2, #nos)]
			local n = math.max(2, math.round(math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) / PASSO))
			for k = 0, if i == #nos - 1 then n else n - 1 do
				local t = k / n
				local p: Amostra = {
					x = curva(a[1], b[1], c[1], d[1], t),
					z = curva(a[2], b[2], c[2], d[2], t),
					y = b[3] + (c[3] - b[3]) * t,
					s = 0,
					hx = 1,
					hz = 0,
					muro = 0,
					dupla = false,
				}
				local antes = am[#am]
				if antes then
					total += math.sqrt((p.x - antes.x) ^ 2 + (p.z - antes.z) ^ 2)
				end
				p.s = total
				table.insert(am, p)
				if k == 0 then
					marcas[i] = #am
				end
			end
		end
		marcas[#nos] = #am
		-- a altura vai pelo quanto se andou, alisada: sem quinas na mudança de inclinação
		for k = 1, #nos - 1 do
			local de, ate = am[marcas[k]].s, am[marcas[k + 1]].s
			if k == 1 and encontro(nos[1]) then
				de += F.PATAMAR
			end
			if k == #nos - 1 and encontro(nos[#nos]) then
				ate -= F.PATAMAR
			end
			for i = marcas[k], marcas[k + 1] do
				am[i].y = nos[k][3] + (nos[k + 1][3] - nos[k][3]) * math.clamp((am[i].s - de) / (ate - de), 0, 1)
			end
		end
		for _ = 1, 6 do
			local velhas = {}
			for i, p in am do
				velhas[i] = p.y
			end
			for i = 2, #am - 1 do
				am[i].y = (velhas[i - 1] + velhas[i] + velhas[i + 1]) / 3
			end
		end
		for i, p in am do
			local a, b = am[math.max(i - 1, 1)], am[math.min(i + 1, #am)]
			local dx, dz = b.x - a.x, b.z - a.z
			local l = math.sqrt(dx * dx + dz * dz)
			p.hx, p.hz = dx / l, dz / l
		end
		for _, m in v.muros do
			for i = marcas[m[2]], marcas[m[3]] do
				am[i].muro = m[1]
			end
		end
		for _, p in am do
			p.dupla = p.muro ~= 0 and p.s > total - (v.dupla or 0)
		end
		table.insert(lista, {
			nome = v.nome,
			tipo = v.tipo,
			largura = v.largura,
			am = am,
			comprimento = total,
			semCasas = v.semCasas == true,
		})
	end
	vias = lista
	return lista
end

function F.via(nome: string): Via
	for _, v in F.vias() do
		if v.nome == nome then
			return v
		end
	end
	error(`a favela não tem a via {nome}`)
end

-- O ponto da via mais perto: distância até o eixo, a amostra e o lado (1 esquerda, -1 direita).
function F.perto(via: Via, x: number, z: number): (number, Amostra, number)
	local menor, qual = math.huge, via.am[1]
	for _, p in via.am do
		local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
		if d < menor then
			menor, qual = d, p
		end
	end
	-- a amostra é um ponto a cada 3 studs: desconta o quanto o ponto está adiantado no eixo
	local dx, dz = x - qual.x, z - qual.z
	local junto = math.clamp(dx * qual.hx + dz * qual.hz, -PASSO / 2, PASSO / 2)
	local d = math.sqrt((dx - qual.hx * junto) ^ 2 + (dz - qual.hz * junto) ^ 2)
	return d, qual, if dx * qual.hz - dz * qual.hx >= 0 then 1 else -1
end

-- Quanto falta para a beira da via mais perto (negativo: em cima da pista), e a altura dela.
function F.beira(x: number, z: number, menos: string?): (number, number)
	local menor, y = math.huge, 0
	for _, v in F.vias() do
		if v.nome ~= menos then
			local d, p = F.perto(v, x, z)
			if d - v.largura / 2 < menor then
				menor, y = d - v.largura / 2, p.y
			end
		end
	end
	local m = F.MIRANTE
	local d = math.sqrt((x - m.x) ^ 2 + (z - m.z) ^ 2) - m.r
	if d < menor then
		menor, y = d, m.y
	end
	return menor, y
end

---------------------------------------------------------------------------------------------
-- Relevo

function F.dentro(x: number, z: number): boolean
	local sim = false
	local j = #F.AREA
	for i, a in F.AREA do
		local b = F.AREA[j]
		if (a[2] > z) ~= (b[2] > z) and x < (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) + a[1] then
			sim = not sim
		end
		j = i
	end
	return sim
end

-- Distância até a área da favela (0 dentro dela).
function F.longe(x: number, z: number): number
	if F.dentro(x, z) then
		return 0
	end
	local menor = math.huge
	local j = #F.AREA
	for i, a in F.AREA do
		local b = F.AREA[j]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		menor = math.min(menor, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
		j = i
	end
	return menor
end

-- O morro da ilha, sem a favela.
function F.natural(x: number, z: number): number
	return Chales.contexto().chao.altura(x, z)
end

local trilho: { { number } }? = nil

-- Distância até o eixo dos trilhos do trem (só os que passam em volta do morro).
function F.aoTrilho(x: number, z: number): number
	local lista = trilho
	if not lista then
		lista = {}
		for _, a in Chales.contexto().trilho do
			if a.x > 660 and a.x < 1400 and a.z < -180 then
				table.insert(lista :: { { number } }, { a.x, a.z })
			end
		end
		trilho = lista
	end
	local menor = math.huge
	for _, a in lista :: { { number } } do
		menor = math.min(menor, (a[1] - x) ^ 2 + (a[2] - z) ^ 2)
	end
	return math.sqrt(menor)
end

local function suave(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

-- (x, z) está dentro de uma casa, com esta folga em volta?
function F.emCasa(x: number, z: number, folga: number): boolean
	for _, c in F.casas() do
		if math.abs(c.x - x) < 30 and math.abs(c.z - z) < 30 then
			local lx, lz = F.naCasa(c, x, z)
			if math.abs(lx) < c.largura / 2 + folga and math.abs(lz) < c.fundo / 2 + folga then
				return true
			end
		end
	end
	return false
end

-- O chão entre as vielas, sem as casas: cada ponto de via puxa para a altura dele, menos para o
-- lado que tem muro. O segundo valor é a distância até a beira de uma via (negativo: em cima).
function F.morro(x: number, z: number): (number, number)
	local soma, peso = 0, 0
	local menor, pista = math.huge, 0
	for _, v in F.vias() do
		local meia = v.largura / 2
		for i, p in v.am do
			local dx, dz = x - p.x, z - p.z
			local d2 = dx * dx + dz * dz
			if d2 > 32400 then
				continue
			end
			if d2 < (menor + meia) ^ 2 or menor < 0 then
				local junto = math.clamp(dx * p.hx + dz * p.hz, -PASSO / 2, PASSO / 2)
				local d = math.sqrt((dx - p.hx * junto) ^ 2 + (dz - p.hz * junto) ^ 2) - meia
				if d < menor then
					menor, pista = d, p.y
				end
			end
			local lateral = (dx * p.hz - dz * p.hx) * p.muro
			if p.muro ~= 0 and (if p.dupla then math.abs(lateral) else lateral) > meia - 2.5 then
				continue
			end
			if i % 2 == 0 then
				local w = 1 / math.max(d2, 9) ^ 2
				soma += p.y * w
				peso += w
			end
		end
	end
	for _, c in F.CONTROLES do
		local w = 6 / math.max((x - c[1]) ^ 2 + (z - c[2]) ^ 2, 9) ^ 2
		soma += c[3] * w
		peso += w
	end
	local m = F.MIRANTE
	local dm = math.sqrt((x - m.x) ^ 2 + (z - m.z) ^ 2) - m.r
	if dm < menor then
		menor, pista = dm, m.y
	end
	if menor <= -2.5 then
		return pista - F.PISTA, menor
	end
	local h = if peso > 0 then soma / peso else 12
	local longe = F.longe(x, z)
	if longe > 0 then
		-- perto do trem o chão fica como está
		local t = math.max(suave(longe / F.EMENDA), 1 - suave((F.aoTrilho(x, z) - 14) / 22))
		h = h * (1 - t) + F.natural(x, z) * t
	end
	if menor > 6 then
		h += math.noise(x / 19, z / 19, 28.3) * math.min((menor - 6) * 0.12, 1.6)
	end
	return h, menor
end

---------------------------------------------------------------------------------------------
-- Casas

local function semente(n: number, k: number): number
	local v = math.sin(n * 127.1 + k * 311.7) * 43758.5453
	return v - math.floor(v)
end

-- A casa em coordenadas dela: (0, 0) é o meio.
function F.naCasa(c: Casa, x: number, z: number): (number, number)
	local dx, dz = x - c.x, z - c.z
	local co, si = math.cos(c.angulo), math.sin(c.angulo)
	return dx * co - dz * si, dx * si + dz * co
end

function F.cf(c: Casa): CFrame
	return CFrame.new(c.x, c.y, c.z) * CFrame.Angles(0, c.angulo, 0)
end

local function cantos(c: Casa, folga: number): { { number } }
	local lista = {}
	local co, si = math.cos(c.angulo), math.sin(c.angulo)
	for i = 0, 4 do
		for j = 0, 4 do
			local lx = (i / 4 - 0.5) * (c.largura + folga * 2)
			local lz = (j / 4 - 0.5) * (c.fundo + folga * 2)
			table.insert(lista, { c.x + lx * co + lz * si, c.z - lx * si + lz * co })
		end
	end
	return lista
end

-- Lugares reservados: { x, z, raio }
F.RESERVAS = {
	{ F.FAROL.x, F.FAROL.z, 15 },
	{ F.BASE.x, F.BASE.z, 27 },
	{ 1024, -488, 15 }, -- a feira da ponta
} :: { { number } }

-- Casas de beco que vendem escondido: { via, qual delas, ponto }
F.VENDAS = {
	{ "beco-do-varal", 3, "venda_de_contrabando" },
	{ "beco-da-feira", 2, "venda_de_contrabando" },
	{ "beco-do-mercado", 4, "venda_de_armas" },
	{ "beco-da-pedra", 2, "venda_de_armas" },
} :: { { any } }

local function cabe(c: Casa, feitas: { Casa }, muro: boolean): boolean
	for _, p in cantos(c, 1) do
		if F.beira(p[1], p[2]) < 0.6 or not F.dentro(p[1], p[2]) then
			return false
		end
		for _, r in F.RESERVAS do
			if (p[1] - r[1]) ^ 2 + (p[2] - r[2]) ^ 2 < r[3] ^ 2 then
				return false
			end
		end
		for _, o in feitas do
			local lx, lz = F.naCasa(o, p[1], p[2])
			if math.abs(lx) < o.largura / 2 + 1 and math.abs(lz) < o.fundo / 2 + 1 then
				return false
			end
		end
	end
	for _, o in feitas do
		if (o.x - c.x) ^ 2 + (o.z - c.z) ^ 2 < 1600 then
			for _, p in cantos(o, 1) do
				local lx, lz = F.naCasa(c, p[1], p[2])
				if math.abs(lx) < c.largura / 2 + 1 and math.abs(lz) < c.fundo / 2 + 1 then
					return false
				end
			end
		end
	end
	return muro
end

local casas: { Casa }? = nil

-- As casas, em fila dos dois lados de cada via: a frente acompanha a viela e o piso fica na
-- altura dela. Sempre as mesmas.
function F.casas(): { Casa }
	if casas then
		return casas
	end
	local feitas: { Casa } = {}
	local n = 0
	for _, v in F.vias() do
		if v.nome == "pe" or v.nome == "mirante" or v.semCasas then
			continue
		end
		for _, lado in { 1, -1 } do
			local i = 3
			while i <= #v.am - 1 do
				local p = v.am[i]
				if p.muro == lado or p.dupla then
					i += 1
					continue
				end
				local achou = false
				for tenta = 1, 5 do
					local largura = if tenta == 1
						then 21 + math.round(semente(n, 1) * 5)
						elseif tenta == 2 then 20
						elseif tenta <= 4 then 18
						else 16
					local fundo = if tenta <= 2 then 17 + math.round(semente(n, 2) * 3) elseif tenta == 3 then 16 else 14
					local fora = v.largura / 2 + 1.8 + (if v.tipo == "beco" then 0 else semente(n, 3) * 1.6)
					local nx, nz = p.hz * lado, -p.hx * lado
					local c: Casa = {
						x = p.x + nx * (fora + fundo / 2),
						z = p.z + nz * (fora + fundo / 2),
						y = p.y + 0.5,
						angulo = math.atan2(nx, nz), -- o fundo (+Z da casa) aponta para longe da via
						largura = largura,
						fundo = fundo,
						andares = 1,
						via = v.nome,
						n = n + 1,
					}
					if cabe(c, feitas, true) then
						-- a frente inteira fica por cima da viela, mesmo na ladeira
						local alto = p.y
						for _, q in v.am do
							if math.abs(q.s - p.s) < largura / 2 then
								alto = math.max(alto, q.y)
							end
						end
						c.y = (p.y + alto) / 2 + 0.5
						local sorte = semente(n, 4)
						c.andares = if sorte < 0.16 then 1 elseif sorte < 0.58 then 2 elseif sorte < 0.9 then 3 else 4
						n += 1
						table.insert(feitas, c)
						achou = true
						i += math.max(3, math.floor((largura + 2) / PASSO))
						break
					end
				end
				if not achou then
					i += 1
				end
			end
		end
	end
	for _, q in F.VENDAS do
		local k = 0
		for _, c in feitas do
			if c.via == q[1] then
				k += 1
				if k == q[2] then
					c.venda = q[3] :: string
				end
			end
		end
	end
	casas = feitas
	return feitas
end

---------------------------------------------------------------------------------------------
-- O chão pronto

local MARGEM = 2.6

-- Altura da terra em (x, z), com as casas, o farol, a torre e a base. O segundo valor é a
-- distância até a beira da via mais perto.
function F.solo(x: number, z: number): (number, number)
	local h, beira = F.morro(x, z)
	if beira <= -2.5 then
		return h, beira
	end
	for _, c in F.casas() do
		if math.abs(c.x - x) > 24 or math.abs(c.z - z) > 24 then
			continue
		end
		local lx, lz = F.naCasa(c, x, z)
		local ax, az = math.abs(lx) - c.largura / 2, math.abs(lz) - c.fundo / 2
		if ax < 0 and az < 0 then
			return math.min(h, c.y - 1.6), beira
		elseif ax < MARGEM and az < MARGEM then
			h = math.min(h, c.y - 1.2)
		end
	end
	local a = F.ANTENA
	local d = math.max(math.abs(x - a.x), math.abs(z - a.z)) - a.meia
	if d < 4 then
		h = a.y - 0.8
	elseif d < 16 then
		h = a.y - 0.8 + (h - a.y + 0.8) * suave((d - 4) / 12)
	end
	local b = F.BASE
	local bx, bz = math.abs(x - b.x) - b.largura / 2, math.abs(z - b.z) - b.fundo / 2
	if bx < 4 and bz < 4 then
		h = math.min(h, b.y - 1.6)
	end
	return h, beira
end

-- Cabe uma planta de raio `r`?
function F.livre(x: number, z: number, r: number): boolean
	if F.beira(x, z) < r + 1 then
		return false
	end
	for _, c in F.casas() do
		if math.abs(c.x - x) < 30 and math.abs(c.z - z) < 30 then
			local lx, lz = F.naCasa(c, x, z)
			if math.abs(lx) < c.largura / 2 + r and math.abs(lz) < c.fundo / 2 + r then
				return false
			end
		end
	end
	for _, q in
		{
			{ F.FAROL.x, F.FAROL.z, 11, 11 },
			{ F.ANTENA.x, F.ANTENA.z, F.ANTENA.meia + 2, F.ANTENA.meia + 2 },
			{ F.BASE.x, F.BASE.z, F.BASE.largura / 2 + 2, F.BASE.fundo / 2 + 2 },
		}
	do
		if math.abs(x - q[1]) < q[3] + r and math.abs(z - q[2]) < q[4] + r then
			return false
		end
	end
	local ctx = Chales.contexto()
	for _, v in ctx.vias do
		if Mansoes.perto(v.am, x, z, v.total / 2 + 1.5 + r) then
			return false
		end
	end
	return not Mansoes.perto(ctx.trilho, x, z, 12 + r)
end

return F
