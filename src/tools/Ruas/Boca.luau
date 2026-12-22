--!strict
-- Boca do túnel de trem (VOX-25, fase 2): paredão de pedra do tamanho da rocha em volta
-- do túnel, com o vão em arco chanfrado, aduelas e pedra de fecho em arenito, cornija,
-- rodapé e dois muros de ala inclinados que seguram a encosta.
--
-- Coordenadas locais: `l` para o lado (a partir do eixo do trilho), `y` acima do perfil do
-- trilho e `d` para fora do túnel, a partir da boca do revestimento.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pecas = require(script.Parent.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Boca = {}

Boca.CHANFRO = 4 -- cantos de cima do vão (o "arco")
Boca.ESPESSURA = 3
Boca.ALA = 20 -- comprimento dos muros de ala
Boca.ALA_ANGULO = math.rad(30)
Boca.FUNDO = -16 -- tudo desce até aqui (abaixo do perfil), para nunca ficar acima do chão

local CORES = {
	pedra = World.pedra,
	friso = World.arenito,
}

export type Medidas = {
	vao: number, -- largura do vão (por dentro do revestimento)
	altura: number, -- altura do vão
	largura: number, -- largura do paredão (a da rocha em volta do túnel)
	topo: number, -- altura do paredão (a da rocha)
}

-- p: ponto do eixo do trilho na boca (Y = perfil); fora: direção para fora do túnel;
-- n: normal horizontal do trilho.
function Boca.construir(pai: Instance, p: Vector3, fora: Vector3, n: Vector3, m: Medidas): Model
	local up = Vector3.yAxis
	local eixoX = up:Cross(fora).Unit -- X × Y = fora
	local base = CFrame.fromMatrix(Vector3.zero, eixoX, up, fora)
	local function ponto(l: number, y: number, d: number): Vector3
		return p + n * l + up * y + fora * d
	end
	local boca = Instance.new("Model")
	boca.Name = "Boca do Túnel"
	local function caixa(
		nome: string,
		l0: number,
		l1: number,
		y0: number,
		y1: number,
		d0: number,
		d1: number,
		cor: Color3
	)
		local centro = ponto((l0 + l1) / 2, (y0 + y1) / 2, (d0 + d1) / 2)
		return Pecas.nova(
			boca,
			nome,
			Vector3.new(math.abs(l1 - l0), math.abs(y1 - y0), math.abs(d1 - d0)),
			base + centro,
			cor,
			Mat.built,
			true
		)
	end
	local L2, H, c = m.vao / 2, m.altura, Boca.CHANFRO
	local W2, T = m.largura / 2, m.topo
	local e = Boca.ESPESSURA
	local d0, d1 = -1, e - 1
	-- paredão: dois pilares e a parte de cima do vão
	local F = Boca.FUNDO
	caixa("Paredao", -W2, -L2, F, T, d0, d1, CORES.pedra)
	caixa("Paredao", L2, W2, F, T, d0, d1, CORES.pedra)
	caixa("Paredao", -L2, L2, H, T, d0, d1, CORES.pedra)
	-- cantos de cima do vão (chanfros): o ângulo reto fica no canto, em cima e para fora
	for _, s in { 1, -1 } do
		local centro = ponto(s * (L2 - c / 2), H - c / 2, (d0 + d1) / 2)
		local vY = -up
		local vZ = n * s
		Pecas.cunha(
			boca,
			"Chanfro",
			Vector3.new(e, c, c),
			CFrame.fromMatrix(centro, vY:Cross(vZ), vY, vZ),
			CORES.pedra,
			Mat.built,
			true
		)
	end
	-- aduelas: a moldura do vão, saliente
	local f, saliencia = 1.5, 0.6
	local df0, df1 = d1 - 0.2, d1 + saliencia
	for _, s in { 1, -1 } do
		caixa("Aduela", s * L2, s * (L2 + f), F, H - c, df0, df1, CORES.friso)
		local a = ponto(s * (L2 + f * 0.7), H - c, (df0 + df1) / 2)
		local b = ponto(s * (L2 - c), H + f * 0.7, (df0 + df1) / 2)
		Pecas.viga(boca, "Aduela", a, b, f, df1 - df0, CORES.friso, Mat.built, true, fora)
	end
	caixa("Aduela", -(L2 - c), L2 - c, H, H + f, df0, df1, CORES.friso)
	caixa("Fecho", -1.4, 1.4, H - 0.6, H + 2.8, df0, df1 + 0.4, CORES.friso)
	-- cornija e rodapé
	caixa("Cornija", -W2 - 0.8, W2 + 0.8, T, T + 1.2, d0 - 0.5, d1 + 0.8, CORES.friso)
	caixa("Cornija", -W2, W2, T - 1.6, T, d1, d1 + 0.4, CORES.friso)
	caixa("Rodape", -W2 - 0.4, -L2 - 1.2, F, 1, d0, d1 + 0.5, CORES.friso)
	caixa("Rodape", L2 + 1.2, W2 + 0.4, F, 1, d0, d1 + 0.5, CORES.friso)
	-- muros de ala: saem das pontas do paredão para fora e para os lados, descendo
	local ala, baixo = Boca.ALA, 6
	for _, s in { 1, -1 } do
		local inicio = ponto(s * (W2 - 1.25), F, d1 - 1.25)
		local w = (fora * math.cos(Boca.ALA_ANGULO) + n * s * math.sin(Boca.ALA_ANGULO)).Unit
		local vX = up:Cross(w).Unit
		local meioBaixo = inicio + w * (ala / 2) + up * ((baixo - F) / 2)
		Pecas.nova(
			boca,
			"Ala",
			Vector3.new(2.5, baixo - F, ala),
			CFrame.fromMatrix(meioBaixo, vX, up, w),
			CORES.pedra,
			Mat.built,
			true
		)
		-- parte de cima, em rampa: alta junto do paredão (atrás = -w)
		local alto = T - baixo
		local meioAlto = inicio + w * (ala / 2) + up * (baixo - F + alto / 2)
		local vZ = -w
		Pecas.cunha(
			boca,
			"Ala",
			Vector3.new(2.5, alto, ala),
			CFrame.fromMatrix(meioAlto, up:Cross(vZ), up, vZ),
			CORES.pedra,
			Mat.built,
			true
		)
		-- cabeça do muro no fim da ala
		local fim = inicio + w * ala
		Pecas.nova(
			boca,
			"Pilarete",
			Vector3.new(3.2, baixo + 1 - F, 3.2),
			CFrame.fromMatrix(fim + up * ((baixo + 1 - F) / 2), vX, up, w),
			CORES.friso,
			Mat.built,
			true
		)
	end
	boca:SetAttribute("Tunel", true)
	boca.Parent = pai
	return boca
end

return Boca
