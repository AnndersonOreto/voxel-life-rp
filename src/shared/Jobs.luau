--!strict
-- As profissões e a cor de cada uma, usada na etiqueta do chat e em cima da cabeça.
-- O nome vem do texto "core.job.<id>" (src/shared/Lang).

local rgb = Color3.fromRGB

local Jobs = {}

-- De quem não tem profissão.
Jobs.NONE = "desempregado"

Jobs.Colors = {
	desempregado = rgb(175, 180, 190), -- cinza
	pescador = rgb(70, 165, 225), -- azul do mar
	lenhador = rgb(178, 118, 66), -- marrom
	fazendeiro = rgb(125, 195, 70), -- verde de plantação
	transportador = rgb(240, 145, 50), -- laranja
	taxista = rgb(245, 220, 70), -- amarelo
	mecanico = rgb(130, 155, 175), -- aço
	minerador = rgb(95, 215, 215), -- diamante
	maquinista = rgb(205, 100, 55), -- ferrugem
	promoter = rgb(195, 95, 235), -- roxo de festa
	medico = rgb(255, 110, 110), -- avermelhado
	jornalista = rgb(225, 205, 160), -- papel de jornal
	advogado = rgb(155, 135, 230), -- lilás
	professor = rgb(80, 190, 150), -- verde de lousa
	aposentado = rgb(205, 205, 175), -- bege
	policial = rgb(75, 125, 255), -- azul
	politico = rgb(215, 170, 70), -- dourado
	contrabandista = rgb(75, 155, 95), -- verde escuro
	assaltante = rgb(220, 75, 45), -- vermelho alaranjado
	assassino = rgb(190, 45, 70), -- vermelho escuro
	piloto = rgb(140, 215, 255), -- azul do céu
} :: { [string]: Color3 }

return Jobs
