--!strict
-- Planta da ilha (VOX-22): o esboço aprovado, traçado à mão, em PIXELS da imagem
-- "voxel-life-mapa-anotado.png" (Brief › Planta da cidade). O gerador converte para studs.
--
-- Escala: 1 px do esboço = 2,5 studs. O centro da imagem (700, 640) vira o ponto (0, 0)
-- do mundo; x da imagem → X do mundo, y da imagem (para baixo) → Z do mundo (sul = +Z).
-- Tamanho da ilha: ~3.160 x 2.700 studs (de 66 a 1330 px em x e de 42 a 1122 px em y).
--
-- Para mudar a forma: edite os pontos abaixo (em px, olhando o esboço com uma grade) e
-- gere de novo (veja src/tools/README.md).

local Planta = {}

Planta.ESCALA = 2.5 -- studs por px do esboço
Planta.CENTRO = { 700, 640 } -- px do esboço que vira X = 0, Z = 0

-- Alturas em studs (o nível do mar é Y = 0).
Planta.ALTURA = {
	planicie = 10, -- chão da cidade
	costa = 2, -- na linha da costa
	praia = 1, -- areia na beira da água
	fundo = -30, -- fundo do mar longe da costa
	degrau = 40, -- altura de cada terraço da montanha
}

-- Larguras em studs.
Planta.LARGURA = {
	costa = 40, -- faixa em que o chão desce da planície até a costa
	praia = 160, -- faixa em que a praia desce até a água
	areia = 16, -- faixa de areia em toda costa que não é praia
	mar = 1500, -- quanto de mar em volta da ilha (não dá para ver a borda do alto da montanha)
	rampaDoFundo = 120, -- até onde o fundo desce perto da costa
	margemRio = 24, -- barranco de cada lado do rio (no alto da montanha vira a parede do cânion)
}

-- Contorno da ilha principal (sentido horário, começando no canto noroeste da linha do trem).
-- A península do aeroporto, a noroeste, saiu do mapa (pedido de 24/12): a costa passa ao lado
-- do trilho.
Planta.COSTA = {
	-- costa norte (pé da montanha)
	{ 290, 272 },
	{ 330, 235 },
	{ 370, 195 },
	{ 420, 160 },
	{ 480, 125 },
	{ 550, 100 },
	{ 620, 85 },
	{ 700, 74 },
	{ 780, 74 },
	{ 840, 88 },
	{ 900, 118 },
	{ 960, 150 },
	{ 1020, 180 },
	{ 1060, 205 },
	{ 1100, 232 },
	{ 1150, 258 },
	{ 1200, 290 },
	{ 1240, 318 },
	-- costa leste (Favela e Residencial)
	{ 1282, 345 },
	{ 1300, 380 },
	{ 1318, 420 },
	{ 1330, 470 },
	{ 1327, 520 },
	{ 1300, 553 },
	{ 1292, 600 },
	{ 1262, 618 },
	{ 1245, 640 },
	{ 1240, 665 },
	{ 1224, 688 },
	{ 1222, 700 },
	{ 1230, 730 },
	{ 1222, 765 },
	{ 1210, 800 },
	{ 1192, 840 },
	{ 1165, 880 },
	{ 1140, 900 },
	{ 1105, 912 },
	{ 1070, 905 },
	{ 1052, 888 },
	-- baía do sul (entre a cidade e a ilha da praia)
	{ 1040, 865 },
	{ 1020, 835 },
	{ 980, 798 },
	-- enseada pequena entre o distrito comercial (9) e a Igreja (14) (pedido de 21/12)
	{ 956, 780 },
	{ 932, 771 },
	{ 918, 751 },
	{ 913, 713 },
	{ 904, 694 },
	{ 894, 692 },
	{ 885, 708 },
	{ 870, 751 },
	{ 841, 766 },
	{ 800, 765 },
	{ 700, 792 },
	{ 600, 822 },
	{ 510, 858 },
	{ 482, 900 },
	-- sudoeste (praia do píer, Artigos de pesca, Restaurante)
	{ 470, 950 },
	{ 468, 1000 },
	{ 470, 1060 },
	{ 458, 1085 },
	{ 440, 1105 },
	{ 400, 1118 },
	{ 350, 1122 },
	{ 300, 1115 },
	{ 230, 1105 },
	{ 200, 1090 },
	{ 185, 1045 },
	{ 160, 1000 },
	{ 140, 960 },
	{ 128, 940 },
	{ 140, 910 },
	{ 170, 890 },
	{ 220, 875 },
	{ 235, 850 },
	{ 225, 825 },
	{ 190, 800 },
	{ 130, 790 },
	{ 90, 770 },
	{ 70, 740 },
	-- costa oeste (a beira da linha do trem)
	{ 66, 690 },
	{ 66, 645 },
	{ 78, 624 },
	{ 110, 611 },
	{ 140, 603 },
	{ 152, 580 },
	{ 155, 533 },
	{ 158, 480 },
	{ 166, 425 },
	{ 176, 378 },
	{ 198, 340 },
	{ 222, 312 },
	{ 248, 294 },
}

-- Ilha do sul, a do aeroporto (pedido de 24/12), no formato natural dela. Só a ponta leste foi
-- esticada um pouco, para caber a cabeceira da pista (pedido de 25/12).
-- Liga-se à ilha principal pela estrada (ponte a oeste, em y ≈ 1000) e pelo calçadão de
-- madeira (a leste, vindo do Residencial): VOX-25.
Planta.ILHOTAS = {
	{
		{ 545, 960 },
		{ 560, 935 },
		{ 600, 928 },
		{ 640, 925 },
		{ 700, 922 },
		{ 780, 925 },
		{ 800, 915 },
		{ 830, 890 },
		{ 870, 878 },
		{ 920, 880 },
		{ 960, 900 },
		{ 1000, 940 },
		{ 1044, 980 },
		{ 1060, 1006 },
		{ 1066, 1030 },
		{ 1066, 1066 },
		{ 1056, 1080 },
		{ 1010, 1090 },
		{ 960, 1100 },
		{ 900, 1112 },
		{ 800, 1115 },
		{ 700, 1107 },
		{ 600, 1097 },
		{ 560, 1086 },
		{ 549, 1072 },
		{ 547, 1040 },
		{ 540, 1000 },
	},
}

-- Praias (areia que desce devagar até a água, com ondas e surf).
Planta.PRAIAS = {
	-- (as praias passam da costa para dentro do mar: com a costa deformada, a areia vai até
	-- a água; só a borda de cima, com a grama, conta)
	-- praia do sudoeste, do píer
	{ { 100, 990 }, { 300, 995 }, { 480, 990 }, { 505, 990 }, { 505, 1190 }, { 100, 1190 } },
	-- praia do sul da ilha do aeroporto, do lado de fora da cerca da pista
	{ { 575, 1076 }, { 1000, 1076 }, { 1000, 1190 }, { 575, 1190 } },
}

-- Áreas planas na altura da planície, sem montanha, com a costa exatamente como no desenho (onde
-- tocam a água, acabam em pedra). A da pista do aeroporto atravessa a ilha do sul.
Planta.PLANOS = {
	{ { 520, 1013 }, { 1100, 1013 }, { 1100, 1077 }, { 520, 1077 } },
}

-- Montanha em ferradura: a crista passa por estes pontos (px), com a altura do topo em
-- studs. O chão desce da crista até "raio" px de distância. A altura é cortada em
-- terraços (ALTURA.degrau). O topo (base jump) fica perto do 18 do esboço.
Planta.CRISTA = {
	{ 300, 520, 40 }, -- pé oeste, perto das Mansões
	{ 330, 400, 90 },
	{ 420, 280, 140 },
	{ 560, 215, 190 },
	{ 700, 200, 220 }, -- MONTANHA
	{ 830, 215, 240 }, -- topo (18, base jump)
	{ 960, 255, 190 }, -- minas (15) e mineradora (16)
	{ 1080, 320, 130 }, -- Favela
	{ 1180, 420, 70 }, -- pé leste
}
Planta.RAIO = 160 -- px
Planta.CURVA = 1.4 -- >1: encosta mais íngreme perto do topo e suave no pé
Planta.BARRANCO = 0.25 -- parte de cada degrau que é barranco (o resto é plano)
Planta.TERRACOS = true -- false: encosta natural, sem degraus

-- Morros baixos de pedra da praia (VOX-27, pedido do dono em 24/12): divisórias naturais, com
-- falésia onde encostam no mar. Cada linha é a crista: { px, py, altura (studs acima do chão),
-- largura de cada lado (studs) }. A largura para antes das ruas e dos lotes.
Planta.MORROS = {
	-- entre a praia e a zona industrial, do mar até a alça da via expressa
	{
		{ 184, 880, 11, 42 },
		{ 204, 876, 17, 50 },
		{ 224, 872, 20, 52 },
		{ 238, 882, 18, 54 },
		{ 250, 870, 22, 54 },
		{ 266, 865, 21, 56 },
		{ 306, 863, 27, 68 },
		{ 322, 861, 21, 62 },
		{ 338, 862, 17, 56 },
	},
	-- entre a praia e a avenida que vai para a ponte do aeroporto
	{
		{ 406, 1019, 9, 27 },
		{ 415, 1025, 15, 32 },
		{ 426, 1030, 13, 33 },
		{ 441, 1035, 21, 38 },
		{ 456, 1037, 17, 38 },
		{ 462, 1031, 14, 32 },
	},
	{ { 441, 1035, 19, 38 }, { 450, 1048, 16, 38 }, { 457, 1060, 11, 34 } },
}

-- Bairros na montanha (VOX-30): em volta destas linhas o chão deixa os terraços e vira uma
-- ladeira suave. Cada ponto: { px, py, altura, até onde é ladeira pura (studs), em quantos
-- studs ela volta ao relevo natural }.
Planta.BAIRROS = {
	-- Rua das Mansões, do alto (o terreno da maior mansão, depois do fim da rua) até a planície
	{
		{ 452, 324, 50, 105, 80 },
		{ 432, 340, 50, 115, 100 },
		{ 415, 355, 50, 140, 120 },
		{ 385, 385, 44, 170, 140 },
		{ 360, 420, 37.5, 175, 140 },
		{ 350, 450, 33, 175, 140 },
		{ 353, 477, 29, 175, 130 },
		{ 372, 496, 25, 160, 130 },
		{ 400, 500, 21, 135, 100 },
		{ 425, 489, 17, 125, 60 },
		{ 442, 463, 13, 100, 60 },
		{ 457, 430, 10, 95, 60 },
		{ 477, 405, 10, 90, 50 },
		{ 505, 394, 10, 50, 40 },
	},
	-- Estrada da Montanha: a subida e o patamar das Casas da Encosta, do lado do vale
	{
		{ 520, 341, 23, 22, 30 },
		{ 531, 333, 29, 32, 40 },
		{ 543, 326, 35, 42, 55 },
		{ 556, 319, 42, 48, 60 },
		{ 570, 313, 48, 45, 55 },
		{ 584, 310, 52, 40, 52 },
		{ 605, 309, 52, 34, 46 },
		{ 690, 309, 52, 34, 46 },
		{ 728, 308, 52, 36, 44 },
	},
	-- A montanha (VOX-26). O paredão do base jump: um corte reto no lado sul, do alto até o
	-- terceiro terraço
	{ { 818, 259, 92, 28, 22 }, { 818, 282, 82, 30, 24 } },
	-- Estrada das Minas: sobe o lado sul, passa pela garganta e segue pelo lado norte, no
	-- terraço de 130, descendo no fim até a Madeireira
	{
		{ 755, 299, 54, 20, 25 },
		{ 800, 297, 66, 26, 30 },
		{ 850, 297, 82, 26, 32 },
		{ 900, 299, 98, 26, 30 },
		{ 945, 299, 113, 26, 28 },
		{ 985, 296, 127, 26, 28 },
		{ 1015, 291, 137, 28, 28 },
		{ 1030, 277, 142, 28, 28 },
		{ 1033, 262, 143, 32, 30 },
		{ 1029, 246, 142, 28, 32 },
		{ 1008, 233, 135, 28, 32 },
		{ 975, 219, 130, 30, 32 },
		{ 945, 206, 130, 30, 32 },
		{ 915, 193, 130, 30, 32 },
		{ 885, 178, 130, 30, 32 },
		{ 850, 167, 130, 28, 32 },
		{ 815, 163, 126, 28, 32 },
		{ 780, 157, 117.5, 28, 32 },
		{ 745, 147, 106.5, 28, 32 },
		{ 712, 138, 97, 28, 32 },
		{ 680, 134, 90, 30, 32 },
		{ 655, 134, 90, 32, 30 },
		{ 634, 135, 90, 36, 28 },
	},
	-- Estrada do Pico: da garganta, pela crista, até o alto
	{
		{ 1033, 262, 143, 30, 30 },
		{ 1021, 262, 144, 26, 28 },
		{ 1005, 264, 148, 24, 28 },
		{ 978, 269, 157, 24, 28 },
		{ 950, 264, 165.5, 24, 28 },
		{ 920, 250, 175.5, 24, 28 },
		{ 885, 234, 188.5, 24, 28 },
		{ 866, 229, 195, 34, 28 },
		{ 850, 227, 195, 36, 26 },
	},
	-- Os pátios cortados na rocha: Mineradora, Minas e Madeireira
	{ { 954, 231, 130, 42, 12 }, { 981, 244, 130, 38, 12 } },
	{ { 893, 203, 130, 34, 16 }, { 911, 211, 130, 34, 16 } },
	{ { 641, 154, 90, 34, 24 }, { 669, 154, 90, 34, 24 } },
}

-- Deformação da costa: o contorno acima é desenhado à mão e liso; o gerador o deixa
-- irregular com um ruído (baías, pontas e prainhas). amplitude: quanto a costa pode entrar
-- ou sair (studs). oitavas: { comprimento da onda em studs, peso }. semente: troque para
-- outra costa com o mesmo jeito.
Planta.DEFORMACAO = {
	amplitude = 70,
	oitavas = { { 420, 1 }, { 160, 0.6 }, { 55, 0.3 } },
	semente = 7,
	noPlano = 0.2,
}
-- Áreas em que a costa segue o desenho, quase sem deformação (só "noPlano" da amplitude): a
-- enseada entre o distrito comercial e a Igreja e a beira da linha do trem, a oeste.
Planta.SEM_DEFORMAR = {
	{ { 825, 670 }, { 965, 670 }, { 995, 810 }, { 815, 800 } },
	{ { 40, 600 }, { 110, 340 }, { 215, 270 }, { 262, 300 }, { 200, 420 }, { 178, 660 }, { 40, 660 } },
}
-- A borda da areia com a grama nas praias: ondas grandes e suaves (sem o ruído fino).
Planta.DEFORMACAO_PRAIA = {
	amplitude = 45,
	oitavas = { { 300, 1 }, { 120, 0.4 } },
	semente = 11,
}

-- A natureza da montanha (Serra.luau): encosta irregular, lagos em cascata e a trilha deles.
Planta.SERRA = true

-- Rio (opcional): pontos { x px, y px, nível da água em studs, largura em studs }, da
-- nascente até a foz. Vazio: sem rio (o dono faz o rio à mão no Studio; 21/12).
Planta.RIO = {}

return Planta
