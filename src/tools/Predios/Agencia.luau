--!strict
-- Agência de Empregos (VOX-29): prédio de tijolo e pedra clara em estilo art déco, com
-- relógio no alto, de frente para a praça do spawn.
--
--   Térreo   saguão de pé-direito duplo com recepção, o painel das vagas e 4 terminais; 4 mesas
--            de atendimento; espera; 2 salas de entrevista; carteira de trabalho; aposentadoria;
--            copa e arquivo; saída dos fundos para o estacionamento.
--   2º andar galeria sobre o saguão, sala de cursos, informática, auditório, diretoria, sala das
--            empresas (quem contrata), reuniões e recursos humanos.
--   Fora     jardim com a estátua do Trabalhador, praça dos food trucks (norte), pátio de
--            treinamento coberto, área de descanso e bosque com parquinho (fundos, passando do
--            lote até perto da Rua das Mansões).
--
-- Lote de 164 x 160; o prédio tem 110 x 68. Coordenadas da obra (Kit): z = -80 é a calçada da
-- Rua Oeste da Praça, x = 82 é o lado da Avenida Central (estacionamento e Empresa 4).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.AgenciaPatio)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local TECIDO = Enum.Material.Fabric

local Agencia = {}

Agencia.LARGURA = 164
Agencia.FUNDO = 160
-- o bosque passa do lote (x0, x1, z0, z1)
Agencia.ALEM = { -82, 82, 78, 114 }

local PAREDE = World.tijolo
local PEDRA = World.quartzo
local INTERNA = World.quartzo:Lerp(World.arenito, 0.3)
local MADEIRA = World.abeto
local OURO = World.latao
local MARCA = World.verde

local PISO = 2
local TETO = PISO + 13
local PISO2 = PISO + 14
local TETO2 = PISO2 + 12
local TOPO = TETO2 + 3.6
Agencia.PISO, Agencia.PISO2 = PISO, PISO2

-- { x0, x1, z0, z1 }
local ATRIO = { -13, 13, -28, 2 }
local ESCADA = { 17, 25, -22, 4 }

local function em(o: Kit.Obra, x: number, y: number, z: number, graus: number?): Kit.Obra
	return o:em(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0))
end

-- Placa virada para `graus`: 0 = rua, 180 = fundos, -90 = +x, 90 = -x.
local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, MARCA, World.branco)
end

type Porta = { em: number, nome: string?, largura: number?, vidro: boolean?, inverte: boolean? }

-- Parede interna com portas (o meio de cada uma em `em`); a placa fica do lado do corredor.
local function divisoria(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y: number,
	portas: { Porta }?,
	corredor: number?
)
	local teto = if y == PISO then TETO else TETO2
	local vaos: { Kit.Vao } = {}
	for _, p in portas or {} do
		local m = (p.largura or 4.4) / 2
		local v = { p.em - m, p.em + m, y, y + 8.5 }
		table.insert(vaos, v)
		o:portaNoVao(eixo, pos, v, if p.vidro then MARCA else MADEIRA, OURO, p.vidro, p.inverte)
		if p.nome then
			local lado = corredor or -1
			local largura = math.clamp(#p.nome * 0.55, 4, 12)
			if eixo == "x" then
				placa(o, p.nome, p.em, y + 10, pos + lado * 0.5, if lado < 0 then 0 else 180, largura)
			else
				placa(o, p.nome, pos + lado * 0.5, y + 10, p.em, if lado < 0 then 90 else -90, largura)
			end
		end
	end
	o:parede(eixo, pos, a0, a1, y, teto, 1, INTERNA, vaos)
end

---------------------------------------------------------------------------------------------
-- Casca do prédio

local function janelas(o: Kit.Obra, eixo: string, pos: number, y: number, meios: { number }, lista: { Kit.Vao })
	for _, a in meios do
		local v = { a - 2.5, a + 2.5, y + 2.8, y + 9.4 }
		table.insert(lista, v)
		o:janela(eixo, pos, v, PEDRA, PEDRA)
	end
end

local function casca(o: Kit.Obra)
	o:caixa("Base", -55, 55, -2, PISO, -40, 28, World.cinza)
	for _, z in { -40.25, 28.25 } do
		o:enfeite("Rodape", -55.4, 55.4, 0, PISO + 1.4, z - 0.25, z + 0.25, World.cinzaClaro)
	end
	for _, s in { -1, 1 } do
		o:enfeite("Rodape", s * 55.25 - 0.25, s * 55.25 + 0.25, 0, PISO + 1.4, -40, 28, World.cinzaClaro)
	end

	-- frente: portal de vidro de dois andares no meio
	local portal = { -12, 12, PISO, PISO2 + 9.4 }
	local frente = { portal }
	janelas(o, "x", -39.5, PISO, { -48, -40, -32, -21, 21, 32, 40, 48 }, frente)
	janelas(o, "x", -39.5, PISO2, { -48, -40, -32, -21, 21, 32, 40, 48 }, frente)
	o:parede("x", -39.5, -55, 55, PISO, TETO2 + 1, 1, PAREDE, frente, INTERNA)
	-- fundos
	local saida = { -20, -14, PISO, PISO + 8.6 }
	local atras = { saida }
	janelas(o, "x", 27.5, PISO, { -46, -31, -4, 5, 14, 29, 38, 47 }, atras)
	janelas(o, "x", 27.5, PISO2, { -47, -36, -20, -9, 6, 18, 34, 46 }, atras)
	o:parede("x", 27.5, -55, 55, PISO, TETO2 + 1, 1, INTERNA, atras, PAREDE)
	-- lados
	for _, s in { -1, 1 } do
		local lista: { Kit.Vao } = {}
		janelas(o, "z", s * 54.5, PISO, { -33, -23, if s < 0 then -13 else -17, -3, 21 }, lista)
		janelas(o, "z", s * 54.5, PISO2, { -33, -25, -11, -3, 5.5, 19 }, lista)
		local a, b = PAREDE, INTERNA
		if s > 0 then
			a, b = b, a
		end
		o:parede("z", s * 54.5, -39, 27, PISO, TETO2 + 1, 1, a, lista, b)
	end

	-- portal: folhas de vidro, montantes de latão e as pilastras de pedra
	local porta = { -4, 4, PISO, PISO + 9 }
	for _, x in { -12, -8, 8 } do
		o:vidro(x, x + 4, PISO + 0.8, portal[4], -39.6, -39.4)
	end
	o:vidro(-4, 4, porta[4] + 0.6, portal[4], -39.6, -39.4)
	o:vidro(-8, -4, PISO + 0.8, porta[4] + 0.6, -39.6, -39.4)
	o:vidro(4, 8, PISO + 0.8, porta[4] + 0.6, -39.6, -39.4)
	o:vidro(-8, -4, porta[4] + 0.6, portal[4], -39.6, -39.4)
	o:vidro(4, 8, porta[4] + 0.6, portal[4], -39.6, -39.4)
	for _, x in { -12, -8, -4, 4, 8, 12 } do
		o:enfeite("Montante", x - 0.2, x + 0.2, PISO, portal[4], -39.9, -39.1, OURO)
	end
	o:enfeite("Montante", 0 - 0.2, 0.2, porta[4], portal[4], -39.9, -39.1, OURO)
	for _, y in { porta[4], TETO - 0.4, PISO2 + 0.4 } do
		o:enfeite("Montante", -12, 12, y, y + 0.6, -39.9, -39.1, OURO)
	end
	o:enfeite("Soleira", -12, -4, PISO, PISO + 0.8, -39.9, -39.1, OURO)
	o:enfeite("Soleira", 4, 12, PISO, PISO + 0.8, -39.9, -39.1, OURO)
	o:portaNoVao("x", -39.5, porta, MARCA, OURO, true)

	-- corpo central de pedra, em degraus para cima, com o relógio
	for _, s in { -1, 1 } do
		o:caixa("Pilastra", s * 14.5 - 2.5, s * 14.5 + 2.5, 0, TOPO + 6, -41.6, -40, PEDRA)
		o:caixa("Pilastra", s * 14.5 - 1.5, s * 14.5 + 1.5, 0, TOPO + 7.4, -42.2, -41.6, PEDRA)
		o:enfeite("Friso", s * 14.5 - 0.3, s * 14.5 + 0.3, PISO + 3, TOPO + 5, -42.4, -42.2, OURO)
		for _, x in { 26.5, 53.8 } do
			o:enfeite("Pilastra", s * x - 1.2, s * x + 1.2, PISO, TOPO + 1, -40.6, -40, PEDRA)
			o:enfeite("Pilastra", s * x - 1.2, s * x + 1.2, PISO, TOPO + 1, 28, 28.6, PEDRA)
		end
		for _, z in { -38.8, -7.4, 12.6, 26.8 } do
			o:enfeite("Pilastra", s * 55.3 - 0.3, s * 55.3 + 0.3, PISO, TOPO + 1, z - 1.2, z + 1.2, PEDRA)
		end
		o:caixa(
			"Platibanda",
			math.min(s * 17, s * 28),
			math.max(s * 17, s * 28),
			TETO2 + 1,
			TOPO + 3,
			-40.4,
			-39,
			PAREDE
		)
		o:enfeite(
			"Cimalha",
			math.min(s * 17, s * 28.4),
			math.max(s * 17, s * 28.4),
			TOPO + 3,
			TOPO + 3.8,
			-40.8,
			-38.6,
			PEDRA
		)
	end
	o:caixa("Frontao", -12, 12, portal[4], TOPO + 5, -40.8, -39, PEDRA)
	o:caixa("Frontao", -9, 9, TOPO + 5, TOPO + 7.4, -40.8, -39, PEDRA)
	o:caixa("Frontao", -5.5, 5.5, TOPO + 7.4, TOPO + 9.4, -40.8, -39, PEDRA)
	o:letreiro("AGÊNCIA DE EMPREGOS", 0, TETO2 + 0.6, -40.8, 23, 2.4, MARCA, World.branco)
	local yr = TOPO + 4
	o:disco("Relogio", 0, yr, -41, 7.4, 0.5, OURO)
	o:disco("Relogio", 0, yr, -41.2, 6.6, 0.5, World.branco)
	for i = 0, 11 do
		local a = i * math.pi / 6
		local f = o:em(CFrame.new(0, yr, -41.5) * CFrame.Angles(0, 0, a))
		f:enfeite("Marca", -0.12, 0.12, 2.3, if i % 3 == 0 then 3 else 2.8, -0.05, 0.05, World.preto)
	end
	local h = o:em(CFrame.new(0, yr, -41.55) * CFrame.Angles(0, 0, math.rad(60)))
	h:enfeite("Ponteiro", -0.2, 0.2, -0.3, 1.7, -0.05, 0.05, World.preto)
	o:enfeite("Ponteiro", -0.14, 0.14, yr - 0.4, yr + 2.5, -41.6, -41.5, World.preto)
	o:disco("Ponteiro", 0, yr, -41.65, 0.7, 0.1, OURO)

	-- faixas de pedra em volta e platibanda
	for _, f in { { TETO - 0.2, 1.2 }, { TETO2, 0.9 } } do
		local y, a = f[1], f[2]
		for _, s in { -1, 1 } do
			o:enfeite("Friso", math.min(s * 17, s * 55.4), math.max(s * 17, s * 55.4), y, y + a, -40.4, -40, PEDRA)
			o:enfeite("Friso", s * 55.2 - 0.2, s * 55.2 + 0.2, y, y + a, -40, 28, PEDRA)
		end
		o:enfeite("Friso", -55.4, 55.4, y, y + a, 28, 28.4, PEDRA)
	end
	o:parede("x", -39.5, -55, -28, TETO2 + 1, TOPO, 1, PAREDE)
	o:parede("x", -39.5, 28, 55, TETO2 + 1, TOPO, 1, PAREDE)
	o:parede("x", 27.5, -55, 55, TETO2 + 1, TOPO, 1, PAREDE)
	for _, s in { -1, 1 } do
		o:parede("z", s * 54.5, -39, 27, TETO2 + 1, TOPO, 1, PAREDE)
		o:enfeite("Cimalha", s * 54.5 - 0.9, s * 54.5 + 0.9, TOPO, TOPO + 0.7, -40.4, 28.4, PEDRA)
		o:enfeite(
			"Cimalha",
			math.min(s * 28, s * 53.6),
			math.max(s * 28, s * 53.6),
			TOPO,
			TOPO + 0.7,
			-40.4,
			-38.6,
			PEDRA
		)
	end
	o:enfeite("Cimalha", -53.6, 53.6, TOPO, TOPO + 0.7, 26.6, 28.4, PEDRA)

	-- laje do 2º andar, telhado com claraboia sobre o átrio e as máquinas
	o:laje("Laje", -54, 54, -39, 27, TETO, PISO2, INTERNA, { ATRIO, ESCADA })
	local luz = { -9, 9, -24, -2 }
	o:laje("Telhado", -54, 54, -39, 27, TETO2, TETO2 + 1, INTERNA, { luz })
	o:laje("Manta", -54, 54, -39, 27, TETO2 + 1, TETO2 + 1.2, World.cinza, { luz })
	o:vidro(luz[1], luz[2], TETO2 + 0.6, TETO2 + 0.9, luz[3], luz[4])
	for i = 0, 3 do
		local x = luz[1] + i * 6
		o:enfeite("Caixilho", x - 0.2, x + 0.2, TETO2 + 0.3, TETO2 + 1.5, luz[3], luz[4], PEDRA)
	end
	for i = 0, 4 do
		local z = luz[3] + i * 5.5
		o:enfeite("Caixilho", luz[1], luz[2], TETO2 + 0.3, TETO2 + 1.5, z - 0.2, z + 0.2, PEDRA)
	end
	for _, x in { -36, 36 } do
		for _, z in { -14, 10 } do
			o:caixa("ArCondicionado", x - 3.5, x + 3.5, TETO2 + 1.2, TETO2 + 4, z - 2.4, z + 2.4, World.cinzaClaro)
			o:coluna("Ventilador", x, z, TETO2 + 4, TETO2 + 4.2, 3.6, World.cinza, false)
		end
	end

	-- escadaria da frente, marquise dos fundos
	o:caixa("Patamar", -17, 17, -1, PISO, -45, -40, PEDRA)
	o:lance(-12, 12, -51, -45, 0, PISO, -1, PEDRA)
	for _, s in { -1, 1 } do
		o:caixa("Muro", s * 14.5 - 2.5, s * 14.5 + 2.5, -1, PISO + 1, -51, -42.4, PEDRA)
		Moveis.canteiro(em(o, s * 14.5, PISO + 1, -47.5), 4, 5.6, { World.amarelo, World.branco, World.laranja })
	end
	o:caixa("Patamar", -22, -12, -1, PISO, 28, 31, PEDRA)
	o:lance(-22, -12, 35, 31, 0, PISO, -1, PEDRA)
	o:portaNoVao("x", 27.5, saida, MARCA, OURO, true)
	o:caixa("Marquise", -22.5, -11.5, PISO + 10, PISO + 10.8, 28, 33, PEDRA)
	placa(o, "AGÊNCIA DE EMPREGOS", -17, PISO + 12, 28.1, 180, 12)
end

---------------------------------------------------------------------------------------------
-- Térreo

-- Vagas que aparecem no painel (só decoração até o motor de profissões, VOX-47).
Agencia.VAGAS = {
	"Transportador",
	"Lenhador",
	"Fazendeiro",
	"Mecânico",
	"Médico",
	"Policial",
	"Professor",
	"Advogado",
	"Jornalista",
	"Político",
}

local function painelDeVagas(o: Kit.Obra)
	local y = PISO
	o:enfeite("Moldura", -14, 14, y + 6.2, y + 19.4, 1.6, 2, OURO)
	o:caixa("Painel", -13.6, 13.6, y + 6.6, y + 19, 1.4, 1.8, World.preto, nil, false)
	o:letreiro("VAGAS NA CIDADE", 0, y + 17.6, 1.4, 25, 2, MARCA, World.branco)
	for i, nome in Agencia.VAGAS do
		-- quem está no saguão olha para +Z: a primeira coluna fica à esquerda dele (+x)
		local x = if i <= 5 then 6.6 else -6.6
		local yy = y + 15.4 - ((i - 1) % 5) * 1.9
		o:letreiro(nome, x + 1.4, yy, 1.4, 9.4, 1.5, World.cinza, World.amarelo)
		o:enfeite("Vaga", x - 5.8, x - 4, yy - 0.5, yy + 0.5, 1.1, 1.4, World.lima, Style.Material.light)
	end
end

local function terminal(o: Kit.Obra)
	o:caixa("Terminal", -1.3, 1.3, 0, 0.4, -1, 1, World.cinza)
	o:caixa("Terminal", -0.9, 0.9, 0.4, 3.4, -0.5, 0.5, MARCA)
	local t = o:em(CFrame.new(0, 4.5, -0.1) * CFrame.Angles(math.rad(-18), 0, 0))
	t:caixa("Terminal", -1.4, 1.4, -1.2, 1.2, -0.25, 0.25, World.branco)
	t:enfeite("Tela", -1.15, 1.15, -0.9, 0.95, -0.32, -0.24, World.azulClaro, Style.Material.light)
end

local function saguao(o: Kit.Obra)
	local y = PISO
	o:enfeite("Piso", -26, 26, y, y + 0.03, -39, 6, World.branco)
	P.piso(o, -26, 26, -39, 6, y, World.branco, MARMORE)
	for _, f in
		{
			{ -16, 16, -33, -32 },
			{ -16, 16, -1.6, -0.6 },
			{ -16, -15, -32, -1.6 },
			{ 15, 16, -32, -1.6 },
		}
	do
		o:enfeite("Faixa", f[1], f[2], y, y + 0.08, f[3], f[4], MARCA, MARMORE)
	end
	o:coluna("Medalhao", 0, -28, y, y + 0.1, 7.4, OURO, false)
	o:coluna("Medalhao", 0, -28, y, y + 0.12, 6.8, MARCA, false)
	o:coluna("Medalhao", 0, -28, y, y + 0.14, 4.6, PEDRA, false)

	-- colunas do átrio, com capitel em degraus
	for _, x in { -15, 15 } do
		for _, z in { -30, -13, 3.4 } do
			o:caixa("BaseDaColuna", x - 1.2, x + 1.2, y, y + 1, z - 1.2, z + 1.2, World.cinza, MARMORE)
			o:caixa("Coluna", x - 0.9, x + 0.9, y + 1, TETO, z - 0.9, z + 0.9, PEDRA)
			o:enfeite("Capitel", x - 1.2, x + 1.2, TETO - 1.6, TETO - 0.8, z - 1.2, z + 1.2, OURO)
			o:enfeite("Capitel", x - 1.6, x + 1.6, TETO - 0.8, TETO, z - 1.6, z + 1.6, PEDRA)
		end
	end
	local a = ATRIO
	for _, b in
		{
			{ a[1], a[2], a[3], a[3] + 0.15 },
			{ a[1], a[2], a[4] - 0.15, a[4] },
			{ a[1], a[1] + 0.15, a[3], a[4] },
			{ a[2] - 0.15, a[2], a[3], a[4] },
		}
	do
		o:enfeite("Borda", b[1], b[2], TETO - 0.3, PISO2, b[3], b[4], OURO)
	end
	Moveis.lustre(em(o, 0, 0, -16), TETO + 4, TETO2, 9, 42)

	-- recepção: balcão curvo em três partes, aberto para os fundos
	o:caixa("Balcao", -5, 5, y, y + 3.3, -20, -18.6, MADEIRA)
	o:caixa("Tampo", -5.3, 5.3, y + 3.3, y + 3.7, -20.4, -18.3, PEDRA, MARMORE)
	for _, s in { -1, 1 } do
		local l = em(o, s * 6.4, y, -17.4, s * -45)
		l:caixa("Balcao", -2.4, 2.4, 0, 3.3, -0.7, 0.7, MADEIRA)
		l:caixa("Tampo", -2.6, 2.6, 3.3, 3.69, -1.05, 1, PEDRA, MARMORE)
	end
	for _, yy in { 0.4, 2.7 } do
		o:enfeite("Filete", -5, 5, y + yy, y + yy + 0.2, -20.08, -20, OURO)
	end
	o:letreiro("Recepção", 0, y + 1.7, -20, 6, 1.4, MARCA, World.branco)
	for _, x in { -2.6, 2.6 } do
		o:enfeite("Tela", x - 1, x + 1, y + 4.1, y + 5.4, -19.4, -19.2, World.preto)
		o:enfeite("Tela", x - 0.15, x + 0.15, y + 3.7, y + 4.2, -19.4, -19.2, World.cinza)
		Moveis.cadeira(em(o, x, y, -16.4), MARCA)
	end
	o:ponto("recepcao", 0, y + 3, -23, 180)

	-- fundo do saguão: painel das vagas em cima, terminais embaixo
	divisoria(o, "x", 6.5, -26, 26, y, { { em = -20, nome = "Carteira e aposentadoria", largura = 6 } })
	o:caixa("Apoio", -14, 14, y, y + 6.2, 1.8, 6, MADEIRA)
	o:enfeite("Filete", -14, 14, y + 5.8, y + 6.2, 1.7, 1.8, OURO)
	painelDeVagas(o)
	for _, x in { -10.5, -3.5, 3.5, 10.5 } do
		terminal(em(o, x, y, -0.4))
		o:ponto("vagas", x, y + 3, -4, 180)
	end

	-- escada para o 2º andar
	local e = ESCADA
	o:lance(e[1], e[2], e[3], e[4], y, PISO2, y, PEDRA, MARCA)
	for _, x in { e[1] + 0.2, e[2] - 0.2 } do
		o:barra(
			"Corrimao",
			Vector3.new(x, y + 4.2, e[3] - 0.6),
			Vector3.new(x, PISO2 + 3.6, e[4] - 1),
			0.35,
			0.35,
			OURO
		)
		for i = 0, 5 do
			local z = e[3] + i * 5
			local alto = y + (z - e[3] + 1.8) * 14 / 26
			o:enfeite("Balaustre", x - 0.15, x + 0.15, alto - 0.6, alto + 3.2, z - 0.15, z + 0.15, OURO)
		end
	end
	em(o, 21, 0, -26):letreiro("Cursos e auditório ▲", 0, y + 11, 0, 9, 1.5, MARCA, World.branco)
	for _, x in { 17.4, 24.6 } do
		o:enfeite("Tirante", x - 0.1, x + 0.1, y + 11.7, TETO, -26.3, -26.1, OURO)
	end
	for _, p in { { -23.6, -37 }, { 23.6, -37 }, { -13.4, -37 }, { 13.4, -37 }, { -24, 3.6 } } do
		Moveis.planta(em(o, p[1], y, p[2]), 7)
	end
	for _, x in { -20, 20 } do
		o:luminaria(x, TETO, -30, 5, 3, 26, 0.3)
	end
	o:luminaria(-20, TETO, -8, 5, 3, 26, 0.3)
	o:luminaria(0, TETO, -34, 7, 3, 24, 0.3)
end

local function atendimento(o: Kit.Obra)
	local y = PISO
	o:enfeite("Piso", -54, -26, y, y + 0.05, -39, 6, World.carvalho, TABUA)
	placa(o, "Atendimento", -26, TETO - 1.6, -17, -90, 12)
	o:enfeite("Viga", -27, -26, TETO - 2.6, TETO, -39, 6, PEDRA)
	divisoria(o, "x", 6.5, -54, -26, y)
	for i, z in { -34, -23.5, -13, -2.5 } do
		local m = em(o, -46, y, z, -90)
		Moveis.escrivaninha(m, 7, MADEIRA)
		Moveis.cadeira(em(o, -49.4, y, z, -90), MARCA)
		for _, d in { -1.7, 1.7 } do
			Moveis.cadeira(em(o, -41.6, y, z + d, 90), World.cinza)
		end
		if i < 4 then
			o:caixa("Biombo", -53.6, -39.6, y, y + 5.4, z + 5, z + 5.4, INTERNA)
			o:enfeite("Biombo", -53.6, -39.4, y + 5.4, y + 5.7, z + 4.9, z + 5.5, OURO)
		end
		-- placa pendurada, virada para o saguão
		em(o, -43, 0, z, -90):letreiro(`Mesa {i}`, 0, y + 9.6, 0, 5, 1.4, MARCA, World.branco)
		o:enfeite("Tirante", -42.9, -42.7, y + 10.3, TETO, z - 0.1, z + 0.1, OURO)
		o:ponto("agencia", -38.4, y + 3, z, 90)
	end
	-- fila de cadeiras de espera junto ao saguão
	for _, z in { -28.5, -18.5, -8.5 } do
		o:luminaria(-46, TETO, z, 3, 5, 24, 0.35)
		o:luminaria(-33, TETO, z, 3, 5, 24, 0.3)
	end
	Moveis.planta(em(o, -29, y, 4), 6.5)
end

local function espera(o: Kit.Obra)
	local y = PISO
	o:enfeite("Piso", 26, 54, y, y + 0.05, -39, 6, World.carvalho, TABUA)
	o:enfeite("Viga", 26, 27, TETO - 2.6, TETO, -39, 6, PEDRA)
	placa(o, "Espera e entrevistas", 26, TETO - 1.6, -30, 90, 12)
	Moveis.tapete(em(o, 41, y, -26), 20, 18, MARCA)
	for _, x in { 36, 46 } do
		Moveis.sofa(em(o, x, y, -33.4, 180), 8, World.cinza)
		Moveis.sofa(em(o, x, y, -19.4, 0), 8, World.cinza)
	end
	Moveis.mesaDeCentro(em(o, 41, y, -26.4), 7, 3)
	Moveis.tv(em(o, 53.9, y, -28, 90), 7.4, 8)
	o:caixa("Bebedouro", 51.4, 53.6, y, y + 3.6, -14.4, -12.6, World.branco)
	o:coluna("Bebedouro", 52.5, -13.5, y + 3.6, y + 5.6, 1.5, World.azulClaro, false)
	for _, p in { { 28.6, -37 }, { 52, -37 } } do
		Moveis.planta(em(o, p[1], y, p[2]), 7)
	end
	-- salas de entrevista, com a frente de vidro
	local portas = { { 29, 33, y, y + 8.5 }, { 42.4, 46.4, y, y + 8.5 } }
	local vidros = { { 34.6, 38.4, y + 2.6, y + 8.5 }, { 48, 52.4, y + 2.6, y + 8.5 } }
	local vaos = {}
	for i, v in portas do
		table.insert(vaos, v)
		table.insert(vaos, vidros[i])
		o:portaNoVao("x", -10.5, v, MADEIRA, OURO)
		o:vidro(vidros[i][1], vidros[i][2], vidros[i][3], vidros[i][4], -10.6, -10.4)
		placa(o, `Entrevista {i}`, (v[1] + v[2]) / 2, y + 10, -11, 0, 6)
		local x = if i == 1 then 33.4 else 47.2
		o:caixa("Mesa", x - 3, x + 3, y + 2.7, y + 3.1, -3.8, -0.8, MADEIRA)
		o:enfeite("Pe", x - 0.5, x + 0.5, y, y + 2.7, -2.8, -1.8, OURO)
		o:enfeite("Papel", x - 0.7, x + 0.7, y + 3.1, y + 3.16, -2.8, -1.6, World.branco)
		Moveis.cadeira(em(o, x, y, 0.7), World.preto)
		Moveis.cadeira(em(o, x, y, -5.4, 180), MARCA)
		Moveis.quadro(em(o, x, y, 6), 7, 6, 4, i)
		o:luminaria(x, TETO, -2, 4, 3, 20, 0.35)
		o:ponto("entrevista", x, y + 3, -7.8, 180)
	end
	o:parede("x", -10.5, 26, 54, y, TETO, 1, INTERNA, vaos)
	o:parede("z", 25.5, -11, 6, y, TETO, 1, INTERNA)
	o:parede("z", 40.2, -10, 6, y, TETO, 0.8, INTERNA)
	divisoria(o, "x", 6.5, 26, 54, y)
	for _, x in { 33, 47 } do
		o:luminaria(x, TETO, -26, 5, 3, 26, 0.35)
	end
end

local function fundosDoTerreo(o: Kit.Obra)
	local y = PISO
	-- corredor do público e o hall da saída
	o:enfeite("Piso", -54, 54, y, y + 0.05, 7, 13, World.carvalho, TABUA)
	o:enfeite("Piso", -23, -11, y, y + 0.05, 13, 27, World.carvalho, TABUA)
	o:enfeite("Passadeira", -20.4, -13.6, y, y + 0.12, 7.4, 26, MARCA, TECIDO)
	divisoria(o, "x", 13.5, -54, -23, y, {
		{ em = -46, nome = "Copa" },
		{ em = -30, nome = "Arquivo" },
	})
	divisoria(o, "x", 13.5, -11, 54, y, {
		{ em = 4.5, nome = "Carteira de trabalho", largura = 6, vidro = true },
		{ em = 37.5, nome = "Aposentadoria", largura = 6, vidro = true },
	})
	for _, x in { -38.5, -23.5, -10.5, 20.5 } do
		divisoria(o, "z", x, 14, 27, y)
	end
	placa(o, "Estacionamento ▲", -17, y + 10.4, 26.9, 0, 9)
	Moveis.sofa(em(o, -12.8, y, 20, 90), 7, World.cinza)
	Moveis.planta(em(o, -21.6, y, 25.4), 6)
	Moveis.quadro(em(o, 0, y, 7, 180), 7, 8, 4.6, 2)
	Moveis.quadro(em(o, 24, y, 7, 180), 7, 8, 4.6, 3)
	Moveis.quadro(em(o, -40, y, 7, 180), 7, 8, 4.6, 0)
	for _, x in { -44, -17, 8, 30, 48 } do
		o:luminaria(x, TETO, 10, 5, 3, 24, 0.35)
	end
	o:luminaria(-17, TETO, 21, 4, 4, 22, 0.35)

	-- copa: bancada, geladeira e mesa
	o:enfeite("Piso", -54, -39, y, y + 0.05, 14, 27, World.cinzaClaro, MARMORE)
	o:caixa("Bancada", -53.6, -51.2, y, y + 3.2, 17, 26.6, MADEIRA)
	o:caixa("Tampo", -53.8, -51, y + 3.2, y + 3.5, 17, 26.8, PEDRA, MARMORE)
	o:enfeite("Cafeteira", -53, -51.8, y + 3.5, y + 5, 20, 21.2, World.preto)
	o:enfeite("Pia", -53, -51.6, y + 3.45, y + 3.55, 22.6, 24.8, World.pedra)
	o:caixa("Geladeira", -42, -39.2, y, y + 7, 24, 26.8, World.branco)
	o:coluna("Mesa", -45.6, 21.6, y + 2.6, y + 3, 4.2, World.carvalho)
	o:coluna("Pe", -45.6, 21.6, y, y + 2.6, 0.6, World.cinza)
	Moveis.cadeira(em(o, -48.8, y, 21.6, -90), World.laranja)
	Moveis.cadeira(em(o, -42.6, y, 21.6, 90), World.laranja)
	o:luminaria(-46, TETO, 20, 4, 3, 22, 0.35)

	-- arquivo dos candidatos
	o:enfeite("Piso", -38, -24, y, y + 0.05, 14, 27, World.cinzaClaro, MARMORE)
	Moveis.arquivo(em(o, -32.8, y, 25.6), 4)
	Moveis.estante(em(o, -37, y, 19.4, -90), 9, 9, MADEIRA)
	o:luminaria(-31, TETO, 20, 4, 3, 22, 0.35)

	-- carteira de trabalho: balcão, foto e fila
	o:enfeite("Piso", -10, 20, y, y + 0.05, 14, 27, World.carvalho, TABUA)
	o:caixa("Balcao", -10, 6, y, y + 3.3, 20.4, 21.8, MADEIRA)
	o:caixa("Tampo", -10, 6.4, y + 3.3, y + 3.7, 20, 22, PEDRA, MARMORE)
	for i, x in { -6, 1.4 } do
		o:enfeite("Tela", x - 1, x + 1, y + 4.1, y + 5.4, 21.4, 21.6, World.preto)
		Moveis.cadeira(em(o, x, y, 24), MARCA)
		o:ponto("carteira", x, y + 3, 17.8, 180)
		em(o, x, 0, 21.4):letreiro(`Guichê {i}`, 0, y + 8.4, 0, 5, 1.3, MARCA, World.branco)
		o:enfeite("Tirante", x - 0.1, x + 0.1, y + 9, TETO, 21.1, 21.3, OURO)
	end
	-- cabine de foto
	o:enfeite("Fundo", 19.7, 20, y + 1.4, y + 8, 18, 26, World.azulClaro)
	o:coluna("Banqueta", 17.6, 22, y + 1.8, y + 2.2, 1.7, World.preto)
	o:coluna("Banqueta", 17.6, 22, y, y + 1.8, 0.4, World.cinza)
	o:enfeite("Tripe", 11.8, 12, y, y + 4.4, 21.9, 22.1, World.preto)
	o:enfeite("Camera", 11.4, 12.8, y + 4.4, y + 5.4, 21.4, 22.6, World.cinza)
	placa(o, "Foto", 20, y + 9.2, 22, 90, 4)
	o:ponto("foto", 17.6, y + 3, 22, 90)
	for _, x in { -3, 12 } do
		o:luminaria(x, TETO, 18, 5, 3, 24, 0.35)
	end

	-- aposentadoria: sala mais calma, com poltronas
	o:enfeite("Piso", 21, 54, y, y + 0.05, 14, 27, World.carvalho, TABUA)
	Moveis.tapete(em(o, 29, y, 21), 11, 9, World.marrom)
	Moveis.sofa(em(o, 29, y, 25), 8, World.marrom)
	Moveis.mesaDeCentro(em(o, 29, y, 21), 4.4, 2.4)
	Moveis.escrivaninha(em(o, 47, y, 21.4), 8, MADEIRA)
	Moveis.cadeira(em(o, 47, y, 24.4), MARCA)
	for _, d in { -1.8, 1.8 } do
		Moveis.cadeira(em(o, 47 + d, y, 18, 180), World.marrom)
	end
	Moveis.estante(em(o, 53, y, 20, 90), 9, 9, MADEIRA)
	Moveis.planta(em(o, 22.8, y, 25.2), 7)
	o:ponto("aposentadoria", 42, y + 3, 18, 180)
	for _, x in { 29, 46 } do
		o:luminaria(x, TETO, 20, 5, 3, 24, 0.35)
	end
end

---------------------------------------------------------------------------------------------
-- 2º andar

local function lousa(o: Kit.Obra, y: number, largura: number)
	local m = largura / 2
	o:enfeite("Lousa", -m - 0.3, m + 0.3, y - 2.6, y + 2.6, -0.2, 0, MADEIRA)
	o:enfeite("Lousa", -m, m, y - 2.3, y + 2.3, -0.3, -0.1, World.verde:Lerp(World.preto, 0.45))
	for i, w in { 0.7, 0.5, 0.6 } do
		o:enfeite("Giz", m * (0.9 - w * 1.4), m * 0.9, y + 1.6 - i * 0.9, y + 1.7 - i * 0.9, -0.34, -0.3, World.branco)
	end
end

local function carteira(o: Kit.Obra, computador: boolean)
	o:caixa("Carteira", -1.8, 1.8, 2.6, 2.9, -1.1, 1.1, World.carvalho)
	for _, x in { -1.6, 1.4 } do
		o:enfeite("Pe", x, x + 0.2, 0, 2.6, -0.9, 0.9, World.cinza)
	end
	if computador then
		o:enfeite("Tela", -1.1, 1.1, 3.4, 4.8, -0.6, -0.4, World.preto)
		o:enfeite("Tela", -0.9, 0.9, 3.55, 4.65, -0.42, -0.36, World.azulClaro, Style.Material.light)
		o:enfeite("Tela", -0.15, 0.15, 2.9, 3.5, -0.6, -0.4, World.cinza)
	else
		o:enfeite("Caderno", -0.7, 0.5, 2.9, 2.98, -0.6, 0.5, World.branco)
	end
	Moveis.cadeira(o:em(CFrame.new(0, 0, 2)), if computador then World.preto else World.verde)
end

local function galeria(o: Kit.Obra)
	local y = PISO2
	o:laje("Piso", -26, 26, -39, 9, y, y + 0.05, World.carvalho, { ATRIO, ESCADA }, TABUA)
	o:enfeite("Piso", -54, -26, y, y + 0.05, 2, 9, World.carvalho, TABUA)
	o:enfeite("Piso", 26, 54, y, y + 0.05, 2, 9, World.carvalho, TABUA)
	local a, e = ATRIO, ESCADA
	o:guarda("x", a[3] - 0.2, a[1], a[2], y, OURO)
	o:guarda("x", a[4] + 0.2, a[1], a[2], y, OURO)
	o:guarda("z", a[1] - 0.2, a[3], a[4], y, OURO)
	o:guarda("z", a[2] + 0.2, a[3], a[4], y, OURO)
	o:guarda("x", e[3] - 0.2, e[1], e[2], y, OURO)
	o:guarda("z", e[1] - 0.2, e[3], e[4], y, OURO)
	-- paredes das alas e do corredor dos fundos
	divisoria(o, "z", -26.5, -39, 2, y, {
		{ em = -23, nome = "Sala de cursos", inverte = true },
		{ em = -7, nome = "Informática", inverte = true },
	}, 1)
	divisoria(o, "z", 26.5, -39, 2, y, { { em = -32, nome = "Auditório", largura = 6 } })
	divisoria(o, "x", 1.5, -54, -26, y)
	divisoria(o, "x", 1.5, 26, 54, y)
	divisoria(o, "x", 9.5, -54, 54, y, {
		{ em = -32, nome = "Diretoria" },
		{ em = -14, nome = "Sala das empresas" },
		{ em = 12, nome = "Reuniões" },
		{ em = 34, nome = "Recursos humanos" },
	})
	Moveis.sofa(em(o, 0, y, -37, 180), 9, MARCA)
	Moveis.planta(em(o, -8, y, -37), 7)
	Moveis.planta(em(o, 8, y, -37), 7)
	Moveis.sofa(em(o, -24, y, -14.6, -90), 7, World.cinza)
	Moveis.planta(em(o, -52, y, 7.4), 6.5)
	Moveis.planta(em(o, 52, y, 7.4), 6.5)
	Moveis.quadro(em(o, -40, y, 9), 7, 7, 4.4, 1)
	Moveis.quadro(em(o, 45, y, 9), 7, 7, 4.4, 2)
	for _, x in { -44, -20, 6, 22, 44 } do
		o:luminaria(x, TETO2, 6, 5, 3, 24, 0.16)
	end
	for _, x in { -20, 20 } do
		o:luminaria(x, TETO2, -32, 5, 3, 24, 0.16)
	end
end

local function salas(o: Kit.Obra)
	local y = PISO2
	-- sala de cursos: lousa na parede da rua lateral, 12 carteiras
	o:enfeite("Piso", -54, -27, y, y + 0.05, -39, 1, World.carvalho, TABUA)
	divisoria(o, "x", -16.5, -54, -27, y)
	lousa(em(o, -42, y, -17), 6.4, 16)
	Moveis.escrivaninha(em(o, -47, y, -22), 7, MADEIRA)
	for i = 0, 3 do
		for k = 0, 1 do
			carteira(em(o, -50 + i * 5.4, y, -28.6 - k * 5.2, 180), false)
		end
	end
	o:ponto("curso", -40, y + 3, -21.6, 0)
	for _, x in { -46, -34 } do
		o:luminaria(x, TETO2, -28, 5, 3, 24, 0.16)
		o:luminaria(x, TETO2, -8, 5, 3, 24, 0.16)
	end
	-- informática: duas fileiras de computadores
	for i = 0, 3 do
		for k = 0, 1 do
			carteira(em(o, -51 + i * 5, y, -12 + k * 7.4), true)
		end
	end
	Moveis.tv(em(o, -42, y, -16, 180), 7, 9)
	o:ponto("informatica", -41, y + 3, -8.4, 0)

	-- auditório: palco no fundo leste, plateia em 5 fileiras
	o:enfeite("Piso", 27, 54, y, y + 0.05, -39, 1, World.cinza, TECIDO)
	o:caixa("Palco", 28, 53.8, y, y + 1.6, -7, 1, MADEIRA)
	o:lance(48.6, 53, -10, -7, y, y + 1.6, y, MADEIRA)
	o:enfeite("Cortina", 27.2, 30.4, y + 1.6, TETO2, -0.4, 0.8, World.vermelho, TECIDO)
	o:enfeite("Cortina", 50.6, 53.8, y + 1.6, TETO2, -0.4, 0.8, World.vermelho, TECIDO)
	o:enfeite("Cortina", 27.2, 53.8, TETO2 - 1.8, TETO2, -1, -0.2, World.vermelho, TECIDO)
	o:enfeite("Projecao", 32, 49, y + 3.4, y + 9.4, 0.5, 0.9, World.branco)
	o:letreiro("O seu próximo emprego começa aqui", 40.5, y + 6.4, 0.5, 16, 3, World.branco, MARCA)
	o:caixa("Pulpito", 33, 35.4, y + 1.6, y + 5.2, -5.4, -4, MADEIRA)
	o:caixa("Pulpito", 32.8, 35.6, y + 5.2, y + 5.5, -5.8, -3.8, OURO)
	o:ponto("palestra", 34.2, y + 4.6, -2.6, 0)
	for f = 0, 4 do
		local z = -13 - f * 4
		for _, x in { 29.4, 32, 34.6, 37.2, 43.8, 46.4, 49, 51.6 } do
			-- olham para o palco (+Z)
			Moveis.cadeira(em(o, x, y, z, 180), World.vermelho)
		end
	end
	for _, z in { -32, -20, -8 } do
		o:luminaria(34, TETO2, z, 5, 3, 24, 0.16)
		o:luminaria(47, TETO2, z, 5, 3, 24, 0.16)
	end

	-- fundos: diretoria, sala das empresas, reuniões e recursos humanos
	o:enfeite("Piso", -54, 54, y, y + 0.05, 10, 27, World.carvalho, TABUA)
	for _, x in { -27.5, -1.5, 25.5 } do
		divisoria(o, "z", x, 10, 27, y)
	end
	Moveis.tapete(em(o, -43, y, 18.6), 15, 11, MARCA)
	Moveis.escrivaninha(em(o, -44, y, 20.4), 9, MADEIRA)
	Moveis.cadeira(em(o, -44, y, 23.6), World.preto)
	for _, d in { -2, 2 } do
		Moveis.cadeira(em(o, -44 + d, y, 16.4, 180), World.marrom)
	end
	Moveis.estante(em(o, -53, y, 13.6, -90), 6.4, 9.4, MADEIRA)
	Moveis.sofa(em(o, -29.8, y, 20, 90), 8, World.marrom)
	Moveis.planta(em(o, -29.4, y, 25.6), 7)
	o:ponto("diretoria", -44, y + 3, 14, 180)

	Moveis.mesaDeReuniao(em(o, -14.6, y, 20.4), 14, 4.4, MADEIRA, World.preto)
	Moveis.tv(em(o, -26.9, y, 20, -90), 7, 6)
	o:ponto("empresas", -14, y + 3, 14.2, 180)
	Moveis.mesaDeReuniao(em(o, 12, y, 20.4), 15, 4.8, MADEIRA, MARCA)
	Moveis.planta(em(o, 0.4, y, 25.4), 7)
	Moveis.planta(em(o, 23.6, y, 25.4), 7)

	for _, x in { 32, 42 } do
		Moveis.escrivaninha(em(o, x, y, 20.4), 7.4, MADEIRA)
		Moveis.cadeira(em(o, x, y, 23.4), World.preto)
		Moveis.cadeira(em(o, x, y, 17.2, 180), MARCA)
	end
	Moveis.arquivo(em(o, 52.6, y, 20.6, 90), 4)
	o:ponto("recursos_humanos", 37, y + 3, 14, 180)
	for _, x in { -41, -14, 12, 39 } do
		o:luminaria(x, TETO2, 18.6, 6, 3, 26, 0.16)
	end
end

function Agencia.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Fachada"))
	local terreo = o:grupo("Terreo")
	saguao(terreo)
	atendimento(terreo)
	espera(terreo)
	fundosDoTerreo(terreo)
	local andar = o:grupo("Andar2")
	galeria(andar)
	salas(andar)
	Patio.construir(o:grupo("Patio"))
end

return Agencia
