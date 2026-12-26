--!strict
-- Traçado das ruas, do calçadão e da linha de trem (VOX-25), em px do esboço
-- (voxel-life-mapa-anotado.png), como a planta da ilha. 1 px = 2,5 studs.
--
-- Cada via é uma lista de pontos: um nome (um nó de NOS, onde vias se cruzam) ou { x, y }.
-- Vias que passam pelo mesmo nó se cruzam ali: as calçadas e a sinalização param antes do
-- cruzamento. curva = true: a via passa por todos os pontos numa curva suave; sem curva,
-- em linhas retas com cantos.

local Tracado = {}

Tracado.FAIXA = 14 -- largura de uma faixa (um carro tem ~8 studs; um caminhão, ~10)

export type Tipo = {
	faixas: number, -- por sentido
	calcada: number, -- largura de cada calçada (0: sem calçada)
	acostamento: number, -- asfalto a mais de cada lado, fora das faixas
	rampa: number, -- subida máxima (studs por stud)
	prioridade: number, -- quem fica por cima no cruzamento (asfalto)
	postes: number, -- distância entre postes (0: sem postes)
	madeira: boolean?, -- calçadão: tábuas no lugar do asfalto
	concreto: boolean?, -- pista de concreto (via expressa)
	mao: boolean?, -- mão única, no sentido dos pontos; calçada só à direita
	doisLados: boolean?, -- mão única com calçada dos dois lados
	orla: boolean?, -- a calçada tem uma faixa de ciclovia (à esquerda) ou de vagas (Orla.luau)
}

export type ParadaDoTrem = {
	nome: string,
	trilho: { number },
	lado: { number },
	reta: { { number } }?,
	propria: boolean?,
	nivel: number?,
}

Tracado.TIPOS = {
	avenida = { faixas = 2, calcada = 10, acostamento = 0, rampa = 0.08, prioridade = 3, postes = 48 },
	rua = { faixas = 1, calcada = 8, acostamento = 0, rampa = 0.12, prioridade = 2, postes = 56 },
	estrada = { faixas = 1, calcada = 0, acostamento = 2, rampa = 0.14, prioridade = 1, postes = 80 },
	-- rua de praia: a calçada inclui a ciclovia ou as vagas (9,5) e o passeio (8)
	orla = { faixas = 1, calcada = 17.5, acostamento = 0, rampa = 0.12, prioridade = 2, postes = 56, orla = true },
	-- alça de acesso da via expressa: uma faixa só (0,5 por sentido) e acostamento
	alca = {
		faixas = 0.5,
		calcada = 10,
		acostamento = 3,
		rampa = 0.08,
		prioridade = 1,
		postes = 56,
		concreto = true,
		mao = true,
	},
	-- rua de mão única da ilha do aeroporto: uma faixa e lugar para encostar
	volta = {
		faixas = 0.5,
		calcada = 8,
		acostamento = 5,
		rampa = 0.1,
		prioridade = 1,
		postes = 52,
		mao = true,
		doisLados = true,
	},
	-- rua de serviço: estreita, dois carros passam devagar
	servico = { faixas = 0.75, calcada = 5, acostamento = 0, rampa = 0.12, prioridade = 1, postes = 60 },
	calcadao = { faixas = 0, calcada = 0, acostamento = 8, rampa = 0.08, prioridade = 0, postes = 40, madeira = true },
} :: { [string]: Tipo }

-- Entradas que não podem ter um poste na frente: { px, py, meia largura em studs }. O poste
-- que cairia ali anda pela calçada até sair da frente.
Tracado.ENTRADAS = {
	{ 633.4, 519.6, 12 }, -- caminho do Banco
	{ 726.8, 519.6, 16 }, -- caminho da Prefeitura
	{ 660, 433.6, 14 }, -- jardim da Agência
	{ 621, 491, 14 }, -- carros do estacionamento da Agência
	{ 900.1, 504.5, 12 }, -- posto, pela Avenida Central
	{ 941.8, 512.1, 14 }, -- posto, pela Rua do Posto
	{ 719.6, 396.8, 27 }, -- escadaria da Estação Centro
	{ 915.7, 552.8, 14 }, -- carros da quadra do Fórum
	{ 790.4, 640.8, 20 }, -- portão dos Estúdios Voxel
	{ 590, 665.6, 24 }, -- escadaria do Teatro
	{ 790.4, 589.2, 22 }, -- escadaria do Fórum
	{ 958.8, 515, 10 }, -- vagas da Fábrica de Gelo (Empresa 9)
	{ 632, 992.6, 14 }, -- carros do estacionamento do Aeroporto
	{ 676.6, 977.6, 31 }, -- entrada do Terminal
	{ 661.8, 977.6, 6 }, -- faixa de pedestres do estacionamento ao Terminal
	{ 764, 942.4, 5 }, -- porta da Torre de controle
	{ 791.6, 942.4, 6 }, -- porta do Hangar
	{ 848, 942.4, 11 }, -- portão do Heliponto
	{ 513.8, 789, 24 }, -- portaria do Porto
	{ 545, 767.2, 12 }, -- porta da Autoridade Portuária
	{ 481, 794.4, 13 }, -- portão da Distribuidora de Água (Empresa 2)
	{ 556.4, 742.6, 10 }, -- saída dos carros comprados na Fusion
	{ 1001.7, 591.5, 10 }, -- carros e caminhões da Loja de Móveis
	{ 298.4, 779.6, 22 }, -- entrada da Oficina
	{ 314.8, 740.6, 14 }, -- entrada do Centro de cargas
	{ 244.2, 740.6, 14 }, -- saída do Centro de cargas
	{ 257.0, 778.4, 14 }, -- eclusa da base do carro-forte
	{ 261.4, 666.8, 12 }, -- caminhões da Estação Industrial
	{ 283, 666.8, 18 }, -- entrada da Estação Industrial
	{ 151.6, 670.6, 16 }, -- entrada da Base de combustível
	{ 136.8, 670.6, 12 }, -- saída da Base de combustível
	{ 229.8, 736.0, 14 }, -- porteira das Fazendas
	{ 368, 693.2, 12 }, -- entrada do Posto 2
	{ 394.4, 693.2, 12 }, -- saída do Posto 2, na alça da via expressa
	{ 410.8, 950.2, 10 }, -- entrada do Posto 3
	{ 409.3, 935, 10 }, -- saída do Posto 3
	{ 275.2, 693.2, 10 }, -- escada do Centro de cargas
	{ 306, 926, 14 }, -- carros do Estacionamento da Praia
	{ 239, 978, 12 }, -- entrada do Restaurante
	{ 306, 978, 12 }, -- entrada do Bar
	{ 301.2, 1002, 14 }, -- entrada da Balada
	{ 243, 1002, 18 }, -- pórtico do Palco
	-- Rua das Mansões: portão de pedestres e entrada de carros de cada casa, da 1 à 20
	{ 460.5, 436.2, 5 },
	{ 466.0, 427.1, 11 },
	{ 451.3, 458.0, 5 },
	{ 454.4, 450.6, 13 },
	{ 443.4, 474.0, 5 },
	{ 436.7, 485.3, 18 },
	{ 420.3, 499.7, 5 },
	{ 429.8, 494.1, 8 },
	{ 396.5, 506.6, 5 },
	{ 407.6, 505.4, 13 },
	{ 376.0, 504.2, 5 },
	{ 384.9, 506.6, 8 },
	{ 349.7, 484.0, 5 },
	{ 346.4, 479.5, 9 },
	{ 352.8, 488.2, 8 },
	{ 343.5, 463.4, 5 },
	{ 344.3, 472.4, 10 },
	{ 346.4, 436.4, 5 },
	{ 343.6, 447.6, 12 },
	{ 365.2, 399.8, 5 },
	{ 357.1, 411.9, 17 },
	{ 381.0, 380.0, 5 },
	{ 373.4, 389.3, 12 },
	{ 392.9, 367.6, 5 },
	{ 388.4, 372.1, 11 },
	{ 485.2, 392.8, 5 },
	{ 474.1, 399.1, 13 },
	{ 460.2, 413.8, 5 },
	{ 455.7, 419.9, 12 },
	{ 445.2, 439.8, 5 },
	{ 450.3, 428.7, 12 },
	{ 439.1, 454.9, 5 },
	{ 435.7, 461.9, 11 },
	{ 358.6, 439.5, 5 },
	{ 360.2, 434.2, 11 },
	{ 367.1, 419.9, 5 },
	{ 371.3, 412.8, 11 },
	{ 381.1, 399.5, 5 },
	{ 386.6, 392.6, 12 },
	{ 398.5, 379.5, 5 },
	{ 403.8, 374.3, 11 },
	-- Casas da Encosta: caminho e entrada de carros, da 1 à 5
	{ 591.1, 306.8, 5 },
	{ 601.4, 305.2, 12 },
	{ 624.3, 304.2, 5 },
	{ 613.5, 304.7, 11 },
	{ 651.6, 304.4, 5 },
	{ 641.6, 304.2, 11 },
	{ 672.4, 304.6, 4 },
	{ 667.0, 304.5, 11 },
	{ 695.1, 304.9, 5 },
	{ 705.5, 305.1, 12 },
	-- Residencial: caminho e entrada de carros, da casa 1 à 23
	{ 1154.0, 785.9, 5 },
	{ 1161.4, 777.9, 11 },
	{ 1144.7, 796.0, 5 },
	{ 1138.4, 802.8, 11 },
	{ 1122.3, 820.2, 5 },
	{ 1129.5, 812.5, 11 },
	{ 1110.0, 836.5, 5 },
	{ 1112.9, 832.2, 7 },
	{ 1100.2, 851.2, 5 },
	{ 1097.4, 855.5, 7 },
	{ 1132.7, 790.1, 5 },
	{ 1139.9, 782.3, 11 },
	{ 1088.4, 795.6, 5 },
	{ 1082.2, 790.8, 7 },
	{ 1097.9, 803.0, 5 },
	{ 1104.7, 808.3, 7 },
	{ 1001.7, 745.1, 5 },
	{ 1009.5, 751.0, 7 },
	{ 1022.5, 760.9, 5 },
	{ 1014.9, 755.1, 7 },
	{ 1055.7, 786.5, 5 },
	{ 1063.0, 792.1, 11 },
	{ 1071.3, 798.5, 5 },
	{ 1078.1, 803.8, 7 },
	{ 1094.5, 816.5, 5 },
	{ 1085.9, 809.9, 11 },
	{ 1006.6, 669.9, 5 },
	{ 1007.2, 664.9, 7 },
	{ 1007.9, 709.2, 5 },
	{ 1007.5, 704.1, 7 },
	{ 1008.9, 722.4, 5 },
	{ 1009.3, 730.2, 7 },
	{ 995.3, 658.3, 5 },
	{ 998.8, 649.2, 7 },
	{ 993.6, 673.3, 5 },
	{ 993.9, 668.1, 7 },
	{ 996.0, 721.7, 5 },
	{ 996.5, 731.3, 7 },
	{ 1077.4, 733.2, 5 },
	{ 1080.6, 729.3, 7 },
	{ 1068.3, 724.1, 5 },
	{ 1071.6, 720.2, 7 },
	{ 1057.5, 737.1, 5 },
	{ 1060.8, 733.1, 7 },
	{ 1050.3, 745.8, 5 },
	{ 1044.1, 753.3, 7 },
} :: { { number } }

Tracado.NOS = {
	-- Centro (Praça 1, Agência, Banco, Prefeitura, Hospital, Hotel)
	c_no = { 670, 404 },
	c_ne = { 783, 404 },
	c_o = { 670, 505 },
	c_l = { 783, 505 },
	c_so = { 670, 600 },
	c_se = { 783, 600 },
	m_jn = { 595, 505 }, -- Av. Central x Av. da Praia x Mansões x Rua do Sul
	m_n = { 505, 394 }, -- Rua das Mansões x Estrada da Montanha
	m_s = { 597, 600 },
	-- Posto (21) e a saída para a Favela; a Av. Central dobra e segue como Av. do Residencial
	v_topo = { 1000, 455 },
	v_alto = { 962, 490 },
	v_base = { 928, 546 }, -- Av. Central / Av. do Residencial x Rua do Posto
	-- Residencial (Casas 11, Retorno 13)
	r_a = { 1025, 631 },
	r_b = { 1066, 666 },
	r_c = { 1100, 696 },
	r_d = { 1172, 757 },
	r_e = { 1112, 822 },
	r_f = { 1088, 858 },
	r_g = { 1003, 738 },
	r_h = { 1041, 767 },
	-- Industrial e rural (19, 20)
	i_x1 = { 237, 680 },
	i_x2 = { 322, 680 },
	i_b1 = { 237, 771.4 },
	i_b2 = { 322, 771.4 },
	-- Costa sul, a praia e a ilha do aeroporto
	x_o = { 350, 768 }, -- Rua do Sul x Alça Industrial–Praia
	x_l = { 447, 815 }, -- Rua do Sul x Alça Praia–Centro
	a_e = { 558, 1000 }, -- onde a rua da ilha do aeroporto se abre na volta de mão única
	a_n = { 669.2, 936.8 }, -- fim da frente do Terminal: volta para a cidade x rua do Hangar
	b_av = { 401.5, 968 }, -- Avenida da Praia x Rua do Píer
	b_l = { 342, 990 }, -- Rua do Píer x Rua do Coqueiral
	b_o = { 270, 990 },
	-- Montanha (VOX-26)
	e_fim = { 725, 299 }, -- o balão da Estrada da Montanha: dali segue a Estrada das Minas
	e_pico = { 1033, 262 }, -- Estrada das Minas x Estrada do Pico, na garganta
}

-- Nós em que as vias se encontram numa rotatória (studs): raio do asfalto e da ilha do meio. Em
-- volta da ilha há uma faixa de pedra em que só a roda de trás dos caminhões sobe.
Tracado.ROTATORIAS = {
	i_x1 = { raio = 39, ilha = 16 },
} :: { [string]: { raio: number, ilha: number } }

-- Trecho elevado de uma avenida (via expressa de concreto). de/ate: onde começam e acabam as
-- alças (a calçada para ali); sobe: onde a subida começa; base: onde a descida acaba.
export type Viaduto = {
	de: { number },
	sobe: { number },
	subida: number, -- comprimento da subida e da descida (studs)
	base: { number },
	descida: number,
	ate: { number },
	altura: number,
	rampa: number,
}

-- Ponta de uma alça, na beira de outra via: sai (ou entra) pela faixa da direita de quem vai
-- em `sentido` (1: no sentido dos pontos da via; -1: ao contrário).
export type Encaixe = { via: string, em: { number }, sentido: number }

export type Via = {
	nome: string,
	tipo: string,
	pontos: { any },
	curva: boolean?,
	retorno: boolean?, -- termina num balão de retorno
	levadica: boolean?, -- a ponte mais comprida da via vira uma ponte de içamento
	viaduto: Viaduto?,
	inicio: Encaixe?,
	fim: Encaixe?,
	praia: any?, -- calçada de praia (Orla.luau): true, ou { de, ate } em px, só nesse trecho
	raio: number?, -- raio do meio-fio de dentro nas dobras (padrão: Ruas.RAIO_DAS_DOBRAS)
}

Tracado.VIAS = {
	{
		nome = "Avenida Central",
		tipo = "avenida",
		pontos = { "m_jn", "c_o", "c_l", { 882, 506 }, "v_base" },
	},
	{
		nome = "Avenida Industrial",
		tipo = "avenida",
		curva = true,
		pontos = { { 390, 680 }, "i_x2", "i_x1" },
	},
	{
		-- da rotatória até a base de combustível; termina num balão, com um mirante para o mar
		nome = "Rua dos Tanques",
		tipo = "rua",
		retorno = true,
		pontos = { "i_x1", { 108, 680 } },
	},
	{
		nome = "Avenida do Residencial",
		tipo = "avenida",
		pontos = { "v_base", "r_a", "r_b", "r_c", "r_d" },
	},
	{
		-- do centro até a praia; no caminho vira via expressa e passa por cima da Alça
		-- Industrial–Centro e da Rua do Sul (pedido de 24/12: o viaduto divide a cidade)
		nome = "Avenida da Praia",
		tipo = "avenida",
		curva = true,
		praia = { { 397, 925 }, { 401.5, 968 } },
		viaduto = {
			de = { 503, 551 },
			sobe = { 480.5, 600 },
			subida = 225,
			base = { 397, 886 },
			descida = 212,
			ate = { 397, 922 },
			altura = 19,
			rampa = 0.115,
		},
		pontos = {
			"m_jn",
			{ 550, 509 },
			{ 520, 522 },
			{ 505, 545 },
			{ 497.8, 570 },
			{ 485.9, 590.7 },
			{ 462, 627 },
			{ 447, 657 },
			{ 436, 688 },
			{ 426, 718 },
			{ 414, 748 },
			{ 404, 778 },
			{ 398, 810 },
			{ 397, 845 },
			{ 397, 900 },
			{ 397, 945 },
			"b_av",
		},
	},
	-- A ilha do aeroporto (pedido de 25/12): rua simples até lá e, na ilha, uma volta de mão
	-- única que passa na porta do Terminal. A avenida não atravessa mais a ilha.
	{
		nome = "Rua do Aeroporto",
		tipo = "rua",
		curva = true,
		levadica = true, -- a ponte até a ilha sobe para os barcos passarem
		praia = { { 401.5, 968 }, { 458, 1003 } },
		pontos = { "b_av", { 413, 987 }, { 432, 1000 }, { 545, 1000 }, "a_e" },
	},
	{ nome = "Embarque do Aeroporto", tipo = "volta", raio = 22, pontos = { "a_e", { 669.2, 1000 }, "a_n" } },
	{
		nome = "Saída do Aeroporto",
		tipo = "volta",
		curva = true,
		pontos = { "a_n", { 650, 936.8 }, { 628, 940 }, { 605.6, 948.8 }, { 583.2, 966 }, { 568, 983.2 }, "a_e" },
	},
	{ nome = "Rua do Hangar", tipo = "servico", retorno = true, pontos = { "a_n", { 888, 936.8 } } },
	-- a rua da Oficina e do carro-forte: a beira do lado deles é a da avenida que havia aqui
	{ nome = "Rua Industrial Sul", tipo = "rua", pontos = { "i_b1", "i_b2" } },
	-- alças da via expressa, na mão de quem passa
	{
		nome = "Alça Centro–Industrial",
		tipo = "alca",
		curva = true,
		inicio = { via = "Avenida da Praia", em = { 503, 551 }, sentido = 1 },
		pontos = {
			{ 488.5, 566.5 },
			{ 480, 576 },
			{ 471, 586 },
			{ 463, 596 },
			{ 455, 606 },
			{ 447, 619.5 },
			{ 437, 637 },
			{ 425.6, 657.8 },
			{ 414.6, 668.8 },
		},
		fim = { via = "Avenida Industrial", em = { 390, 680 }, sentido = 1 },
	},
	{
		-- a beira de fora é a da avenida antiga (o muro da Delegacia não muda)
		nome = "Alça Industrial–Centro",
		tipo = "alca",
		curva = true,
		inicio = { via = "Avenida Industrial", em = { 390, 680 }, sentido = -1 },
		pontos = {
			{ 415, 690 },
			{ 436, 687.5 },
			{ 452, 679 },
			{ 464, 665 },
			{ 470.6, 650.4 },
			{ 482.7, 629 },
			{ 493.9, 607.3 },
			{ 503.1, 584.3 },
			{ 506.4, 571.7 },
		},
		fim = { via = "Avenida da Praia", em = { 503, 551 }, sentido = -1 },
	},
	{
		nome = "Alça Industrial–Praia",
		tipo = "alca",
		curva = true,
		pontos = { "x_o", { 351.5, 788 }, { 357.5, 817 }, { 367, 848 }, { 378, 875 }, { 387.4, 898.7 } },
		fim = { via = "Avenida da Praia", em = { 397, 922 }, sentido = 1 },
	},
	{
		nome = "Alça Praia–Centro",
		tipo = "alca",
		curva = true,
		inicio = { via = "Avenida da Praia", em = { 397, 922 }, sentido = -1 },
		pontos = { { 414.5, 884 }, { 425, 861 }, { 436, 838 }, "x_l" },
	},
	{ nome = "Rua Norte da Praça", tipo = "rua", pontos = { "c_no", "c_ne", { 866, 406 }, "v_alto" } },
	{ nome = "Rua Oeste da Praça", tipo = "rua", pontos = { "c_no", "c_o", "c_so" } },
	{ nome = "Rua Leste da Praça", tipo = "rua", pontos = { "c_ne", "c_l", "c_se" } },
	{ nome = "Rua do Hotel", tipo = "rua", pontos = { "m_s", "c_so", "c_se" } },
	-- U pelo distrito comercial (9): desce da Rua Oeste da Praça e volta pela Rua Leste. Os
	-- lotes de empresa ficam dos dois lados dela (pedido de 21/12).
	{
		nome = "Rua do Comércio",
		tipo = "rua",
		raio = 55, -- cantos bem abertos: o caminhão de entrega cabe na faixa de dentro
		pontos = { "c_so", { 670, 700 }, { 783, 700 }, "c_se" },
	},
	{ nome = "Rua do Posto", tipo = "rua", pontos = { "v_topo", "v_alto", "v_base" } },
	{
		-- da cidade para o alto do morro; termina num balão, em frente à maior mansão
		nome = "Rua das Mansões",
		tipo = "rua",
		curva = true,
		retorno = true,
		pontos = {
			"m_jn",
			{ 588, 485 },
			{ 575, 452 },
			{ 555, 420 },
			{ 530, 400 },
			"m_n",
			{ 477, 405 },
			{ 457, 430 },
			{ 442, 463 },
			{ 425, 489 },
			{ 400, 500 },
			{ 372, 496 },
			{ 353, 477 },
			{ 350, 450 },
			{ 360, 420 },
			{ 385, 385 },
			{ 415, 355 },
		},
	},
	{
		nome = "Estrada da Montanha",
		tipo = "estrada",
		curva = true,
		pontos = {
			"m_n",
			{ 508, 362 },
			{ 522, 333 },
			{ 548, 315 },
			{ 588, 301 },
			{ 620, 298 },
			{ 655, 298 },
			"e_fim",
		},
		retorno = true,
	},
	{
		-- para as minas e a Madeireira, no lado norte da montanha
		nome = "Estrada das Minas",
		tipo = "estrada",
		curva = true,
		retorno = true,
		pontos = {
			"e_fim",
			{ 760, 299 },
			{ 800, 297 },
			{ 850, 297 },
			{ 900, 299 },
			{ 945, 299 },
			{ 985, 296 },
			{ 1015, 291 },
			{ 1030, 277 },
			"e_pico",
			{ 1029, 246 },
			{ 1008, 233 },
			{ 975, 219 },
			{ 945, 206 },
			{ 915, 193 },
			{ 885, 178 },
			{ 850, 167 },
			{ 815, 163 },
			{ 780, 157 },
			{ 745, 147 },
			{ 712, 138 },
			{ 680, 134 },
			{ 655, 134 },
			{ 634, 135 },
		},
	},
	{
		-- pela crista, até o base jump
		nome = "Estrada do Pico",
		tipo = "estrada",
		curva = true,
		retorno = true,
		pontos = {
			"e_pico",
			{ 1005, 264 },
			{ 978, 269 },
			{ 950, 264 },
			{ 920, 250 },
			{ 885, 234 },
			{ 850, 227 },
		},
	},
	{
		nome = "Rua do Sul",
		tipo = "rua",
		curva = true,
		pontos = {
			"m_jn",
			"m_s",
			{ 598, 690 },
			{ 580, 733 },
			{ 545, 760 },
			{ 470, 810 },
			"x_l",
			{ 430, 810 },
			{ 411, 797 },
			{ 391, 781 },
			{ 371, 769 },
			"x_o",
			"i_b2",
		},
	},
	{ nome = "Rua Industrial 1", tipo = "rua", pontos = { "i_x1", "i_b1" } },
	{ nome = "Rua Industrial 2", tipo = "rua", pontos = { "i_x2", "i_b2" } },
	{ nome = "Rua das Casas 1", tipo = "rua", pontos = { "r_d", "r_e", "r_f" } },
	{ nome = "Rua das Casas 2", tipo = "rua", pontos = { "r_g", "r_h", "r_e" } },
	{ nome = "Rua das Casas 3", tipo = "rua", curva = true, pontos = { "r_a", { 1003, 656 }, "r_g" } },
	{
		nome = "Rua do Retorno",
		tipo = "rua",
		retorno = true,
		curva = true,
		pontos = { "r_b", { 1100, 620 }, { 1125, 587 }, { 1198, 584 } },
	},
	{ nome = "Rua das Casas 4", tipo = "rua", retorno = true, pontos = { "r_c", "r_h", { 1022, 790 } } },
	{
		-- as duas ruas do lazer, na praia do sudoeste (pedido de 24/12): da avenida até o píer...
		nome = "Rua do Píer",
		tipo = "orla",
		praia = true,
		curva = true,
		retorno = true,
		pontos = { "b_av", { 372, 980 }, "b_l", { 306, 990 }, "b_o", { 236, 990 }, { 203, 990 } },
	},
	-- ... e a volta na quadra do bar
	{
		nome = "Rua do Coqueiral",
		tipo = "rua",
		praia = true,
		raio = 38,
		pontos = { "b_l", { 342, 932.6 }, { 270, 932.6 }, "b_o" },
	},
	{
		nome = "Calçadão",
		tipo = "calcadao",
		curva = true,
		pontos = { { 1012.4, 955.6 }, { 1035, 929 }, { 1060, 897 }, "r_f" },
	},
} :: { Via }

-- Linha de trem: um anel em volta da montanha, por fora e na altura da cidade (sentido
-- horário, começando perto da estação da Montanha). No norte, a montanha desce até o mar:
-- o trilho passa pela faixa baixa da costa, num corte em degraus onde o pé da montanha
-- encosta, e por dentro do túnel.
Tracado.TREM = {
	bitola = 5, -- distância entre os trilhos
	lastro = 12, -- largura da faixa de pedra
	rampa = 0.035,
	pontos = {
		-- norte: na faixa baixa da costa, ao pé do primeiro terraço da montanha
		{ 610, 99 },
		{ 660, 98 },
		{ 700, 94 },
		{ 750, 93 },
		{ 800, 94 },
		{ 840, 97 },
		{ 870, 104 },
		{ 890, 116 },
		{ 910, 131 },
		{ 930, 142 },
		{ 950, 152 },
		{ 968, 162 },
		{ 992, 172 },
		{ 1020, 182 },
		{ 1045, 193 },
		{ 1062, 203 },
		{ 1075, 213 },
		{ 1085, 225 },
		{ 1103, 242 },
		{ 1128, 257 },
		{ 1153, 271 },
		{ 1172, 288 },
		{ 1186, 305 },
		{ 1198, 320 },
		{ 1220, 342 },
		{ 1245, 362 },
		{ 1268, 390 },
		{ 1288, 430 },
		{ 1290, 470 },
		{ 1273, 505 },
		{ 1240, 530 },
		{ 1190, 542 },
		{ 1120, 550 },
		-- curva aberta depois da estação Leste e reta até a Rua do Posto (quase em ângulo reto)
		{ 1086, 551 },
		{ 1070, 549 },
		{ 1055, 542 },
		{ 1042, 532 },
		{ 1020, 508 },
		{ 1000, 486 },
		{ 985, 469 },
		{ 971, 454 },
		{ 945, 425 },
		-- estação Centro: reta comprida, da ponta oeste da gare ao fim da extensão
		{ 912, 400 },
		{ 888, 387 },
		{ 865, 378.5 },
		{ 841, 375 },
		{ 800, 375 },
		{ 727, 375 },
		{ 663, 375 },
		{ 643, 376.5 },
		{ 619, 381 },
		{ 599, 388.5 },
		-- cruza a Rua das Mansões em reta, quase em ângulo reto
		{ 581, 397 },
		{ 556, 421 },
		{ 534, 442 },
		{ 512, 463 },
		{ 491, 484 },
		{ 472, 508 },
		{ 452, 540 },
		{ 430, 573 },
		{ 408, 602 },
		{ 397, 616 },
		{ 384, 629 },
		{ 367.5, 637.2 },
		{ 349.4, 640 },
		-- estação Industrial: reta comprida, com espaço para o prédio até a avenida
		{ 336, 640 },
		{ 322, 640 },
		{ 236, 640 },
		{ 224, 640 },
		{ 205, 636.2 },
		{ 188.6, 625.4 },
		{ 177.8, 609 },
		{ 174, 590 },
		{ 174, 568 },
		{ 177, 540 },
		{ 180, 480 },
		{ 190, 430 },
		{ 205, 395 },
		{ 225, 355 },
		{ 250, 315 },
		-- noroeste: contorna o fundo da baía, pela praia
		{ 275, 292 },
		{ 300, 282 },
		{ 325, 272 },
		{ 342, 255 },
		{ 352, 238 },
		{ 365, 222 },
		{ 378, 208 },
		{ 398, 190 },
		{ 425, 170 },
		{ 455, 150 },
		{ 482, 133 },
		{ 512, 119 },
		{ 545, 108 },
		{ 575, 101 },
	},
	-- Estações: onde fica no trilho e de que lado fica a plataforma (um ponto daquele lado).
	estacoes = {
		-- na praia, ao pé da montanha (a encosta fica do outro lado do trilho). propria: o prédio é
		-- uma planta de Predios ("estacao-montanha"); aqui fica só a marca. nivel: o trilho, que ali
		-- sobe e desce com a praia, fica plano nessa altura ao longo da plataforma.
		{ nome = "Montanha", trilho = { 582, 100 }, lado = { 582, 88 }, propria = true, nivel = 15.23 },
		{ nome = "Leste", trilho = { 1157, 545.8 }, lado = { 1157, 558 }, propria = true },
		-- reta: as duas pontas do trecho reto
		{
			nome = "Centro",
			trilho = { 719.6, 375 },
			lado = { 719.6, 363 },
			reta = { { 841, 375 }, { 663, 375 } },
			propria = true,
		},
		{
			nome = "Industrial",
			trilho = { 283, 640 },
			lado = { 283, 652 },
			reta = { { 338, 640 }, { 228, 640 } },
			propria = true,
		},
		-- era a do aeroporto, que foi para a ilha do sul (24/12)
		{ nome = "Oeste", trilho = { 212, 380 }, lado = { 200, 372 }, propria = true },
	} :: { ParadaDoTrem },
	-- O túnel curto: um "dente" do primeiro terraço da montanha chega até o mar e o trilho
	-- passa por dentro dele, logo a leste da estação da Montanha.
	tunel = { de = { 722, 93 }, ate = { 792, 94 } },
}

return Tracado
