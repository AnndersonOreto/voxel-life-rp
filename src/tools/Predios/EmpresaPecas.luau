--!strict
-- Peças das empresas (VOX-31): porta-paletes, empilhadeira, esteira e as máquinas de cada
-- ramo. Origem no piso, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric
local em = P.em

local ACO = World.cinzaClaro:Lerp(World.quartzo, 0.3)
local ESCURO = World.preto:Lerp(World.cinza, 0.45)
local PAPELAO = World.carvalho:Lerp(World.arenito, 0.2)
local VIDRO = World.azulClaro:Lerp(World.quartzo, 0.5)

local Q = {}
Q.PAPELAO = PAPELAO

-- Cilindro deitado: eixo "x" ou "z".
function Q.deitado(
	o: Kit.Obra,
	nome: string,
	eixo: string,
	d: number,
	comprimento: number,
	x: number,
	y: number,
	z: number,
	cor: Color3,
	colide: boolean?
): Part
	local giro = if eixo == "z" then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
	return Pecas.cilindro(
		o.pai,
		nome,
		d,
		comprimento,
		o.cf * CFrame.new(x, y, z) * giro,
		cor,
		Mat.built,
		colide == true
	)
end
local deitado = Q.deitado

-- Carga em cima de um palete (3,8 x 3,8). `tipo`: caixa, filme, tambor ou saco.
function Q.carga(o: Kit.Obra, tipo: string, alto: number, tom: number)
	o:caixa("Palete", -1.9, 1.9, 0, 0.45, -1.9, 1.9, World.abeto, LENHO)
	local y = 0.45
	if tipo == "tambor" then
		local cor = if tom % 2 == 0 then World.azul else World.verde
		for _, x in { -0.93, 0.93 } do
			for _, z in { -0.93, 0.93 } do
				o:coluna("Tambor", x, z, y, y + math.min(alto, 2.7), 1.75, cor)
			end
		end
	elseif tipo == "saco" then
		for i = 0, math.floor(alto / 0.8) - 1 do
			local r = if i % 2 == 0 then 0 else 0.15
			o:caixa(
				"Saco",
				-1.8 + r,
				1.8 - r,
				y + i * 0.8,
				y + i * 0.8 + 0.74,
				-1.7 + r,
				1.7 - r,
				World.arenito,
				TECIDO
			)
		end
	elseif tipo == "filme" then
		o:caixa("Carga", -1.75, 1.75, y, y + alto, -1.75, 1.75, World.quartzo:Lerp(World.azulClaro, 0.12))
		o:enfeite("Etiqueta", -0.6, 0.6, y + alto * 0.4, y + alto * 0.4 + 0.9, -1.8, -1.75, World.branco)
	else
		local cor = PAPELAO:Lerp(World.marrom, (tom % 3) * 0.12)
		local meio = if tom % 2 == 0 then y + alto / 2 else y + alto
		o:caixa("Papelao", -1.8, 1.8, y, meio, -1.8, 1.8, cor)
		if meio < y + alto then
			o:caixa("Papelao", -1.8, 0.3, meio, y + alto, -1.8, 1.8, cor:Lerp(World.arenito, 0.25))
		end
		o:enfeite("Fita", -0.2, 0.2, y, meio, -1.84, -1.8, World.arenito)
	end
end

-- Porta-paletes com as costas em z = 0 (4,4 de fundo): montantes azuis, longarinas laranja.
function Q.portaPaletes(o: Kit.Obra, largura: number, niveis: number, passo: number, tipos: { string }, semente: number)
	local m = largura / 2
	local n = math.max(1, math.floor(largura / 8.8 + 0.5))
	local w = largura / n
	local alto = (niveis - 1) * passo + 3
	for i = 0, n do
		local x = -m + i * w
		for _, z in { -4.2, -0.2 } do
			o:caixa("Montante", x - 0.18, x + 0.18, 0, alto, z - 0.18, z + 0.18, World.azul)
		end
		o:barra("Trava", Vector3.new(x, 0.6, -4.2), Vector3.new(x, alto - 0.6, -0.2), 0.12, 0.12, World.azul)
	end
	local s = Random.new(semente)
	for k = 0, niveis - 1 do
		local y = k * passo
		if k > 0 then
			for _, z in { -4.2, -0.2 } do
				o:enfeite("Longarina", -m, m, y - 0.5, y, z - 0.14, z + 0.14, World.laranja)
			end
			o:caixa("Prateleira", -m, m, y - 0.12, y, -4.1, -0.3, ACO)
		end
		for i = 0, n - 1 do
			for j = 0, 1 do
				if s:NextNumber() < 0.86 then
					local tipo = tipos[s:NextInteger(1, #tipos)]
					local x = -m + i * w + w * (0.27 + j * 0.46)
					Q.carga(em(o, x, y, -2.2), tipo, s:NextNumber(2, 3.3), s:NextInteger(0, 5))
				end
			end
		end
	end
end

-- Empilhadeira com um palete nos garfos.
function Q.empilhadeira(o: Kit.Obra, cor: Color3)
	o:caixa("Chassi", -1.7, 1.7, 0.6, 2.4, -1.4, 3, cor)
	o:caixa("Contrapeso", -1.7, 1.7, 2.4, 3.6, 1.8, 3.2, ESCURO)
	o:caixa("Banco", -0.9, 0.9, 2.4, 2.9, 0.2, 1.7, World.preto)
	o:caixa("Encosto", -0.9, 0.9, 2.9, 4.7, 1.5, 1.8, World.preto)
	o:caixa("Painel", -1.2, 1.2, 2.4, 3.6, -1.4, -0.9, ESCURO)
	o:barra("Volante", Vector3.new(0, 3.6, -1), Vector3.new(0, 4.2, -0.5), 0.2, 0.2, World.preto)
	for _, x in { -1.5, 1.5 } do
		for _, z in { -1.2, 2.6 } do
			o:enfeite("Gaiola", x - 0.12, x + 0.12, 2.4, 6.8, z - 0.12, z + 0.12, ESCURO)
		end
		o:caixa("Torre", x * 0.72 - 0.2, x * 0.72 + 0.2, 0.3, 8.2, -2, -1.6, World.cinza)
		o:caixa("Garfo", x * 0.6 - 0.25, x * 0.6 + 0.25, 0.3, 0.5, -5.6, -2, World.cinza)
		for _, z in { -0.6, 2.2 } do
			deitado(o, "Roda", "x", 1.7, 0.7, x, 0.85, z, World.preto)
		end
	end
	o:enfeite("Teto", -1.7, 1.7, 6.8, 7, -1.4, 2.8, ESCURO)
	o:enfeite("Farol", -0.3, 0.3, 7, 7.4, 1.8, 2.4, World.laranja, Mat.light)
	Q.carga(em(o, 0, 0.5, -4), "caixa", 2.6, 1)
end

-- Carrinho hidráulico de palete.
function Q.paleteira(o: Kit.Obra)
	for _, x in { -0.7, 0.7 } do
		o:caixa("Garfo", x - 0.35, x + 0.35, 0.2, 0.5, -4, 0, World.vermelho)
	end
	o:caixa("Bomba", -0.9, 0.9, 0.3, 1.6, 0, 0.9, World.vermelho)
	o:barra("Cabo", Vector3.new(0, 1.6, 0.5), Vector3.new(0, 4.2, 1.6), 0.18, 0.18, World.preto)
	o:enfeite("Punho", -0.7, 0.7, 4.1, 4.35, 1.5, 1.75, World.preto)
end

-- Esteira ao longo de x, com o tampo em y.
function Q.esteira(o: Kit.Obra, comprimento: number, y: number)
	local m = comprimento / 2
	o:caixa("Esteira", -m, m, y - 0.5, y, -1.5, 1.5, World.preto)
	for _, z in { -1.7, 1.5 } do
		o:enfeite("Guia", -m, m, y - 0.7, y + 0.3, z, z + 0.2, ACO)
	end
	local n = math.max(2, math.floor(comprimento / 6))
	for i = 0, n do
		local x = -m + 0.5 + (comprimento - 1) * i / n
		o:caixa("Pe", x - 0.2, x + 0.2, 0, y - 0.5, -1.4, 1.4, World.cinza)
	end
end

-- Máquina genérica: corpo com painel, luzes e listra; quem opera fica em -Z.
function Q.maquina(o: Kit.Obra, largura: number, alto: number, fundo: number, cor: Color3)
	local m, f = largura / 2, fundo / 2
	o:caixa("Pe", -m + 0.2, m - 0.2, 0, 0.6, -f + 0.2, f - 0.2, ESCURO)
	o:caixa("Maquina", -m, m, 0.6, alto, -f, f, cor)
	o:enfeite("Faixa", -m - 0.04, m + 0.04, alto - 0.9, alto - 0.5, -f - 0.04, f + 0.04, World.quartzo)
	o:enfeite("Painel", -m + 0.4, -m + 2, 2.8, 4.4, -f - 0.15, -f, ESCURO)
	o:enfeite("Tela", -m + 0.6, -m + 1.8, 3.6, 4.2, -f - 0.2, -f - 0.15, World.ciano, Mat.light)
	for i, luz in { World.lima, World.vermelho } do
		o:enfeite("Botao", -m + 0.2 + i * 0.6, -m + 0.5 + i * 0.6, 3, 3.3, -f - 0.22, -f - 0.15, luz)
	end
	o:enfeite("Grade", m - 2, m - 0.4, 1.2, 2.6, -f - 0.1, -f, ESCURO)
end

-- Bancada de trabalho com ferramentas na parede de trás (z = 0).
function Q.bancada(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Bancada", -m, m, 2.9, 3.3, -3, 0, World.abeto, LENHO)
	for _, x in { -m + 0.3, m - 0.3 } do
		o:caixa("Pe", x - 0.25, x + 0.25, 0, 2.9, -2.8, -0.2, World.cinza)
	end
	o:caixa("Gaveteiro", -m + 1, -m + 3, 0.4, 2.8, -2.6, -0.2, cor)
	o:enfeite("Painel", -m + 0.4, m - 0.4, 4.6, 8, -0.2, 0, World.cinza)
	for i = 0, math.floor(largura / 1.4) - 1 do
		local x = -m + 1.1 + i * 1.3
		local h = 1 + (i * 3 % 4) * 0.4
		if x < m - 0.6 then
			o:enfeite(
				"Ferramenta",
				x - 0.15,
				x + 0.15,
				7.4 - h,
				7.4,
				-0.4,
				-0.2,
				if i % 3 == 0 then World.vermelho else ACO
			)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Água

function Q.galao(o: Kit.Obra)
	local g = o:coluna("Galao", 0, 0, 0, 2, 1.5, VIDRO, false)
	g.Material = Mat.glass
	g.Transparency = 0.25
	o:coluna("Tampa", 0, 0, 2, 2.4, 0.6, World.azul, false)
end

-- Estante de galões de água (3 andares), com as costas em z = 0.
function Q.estanteDeGaloes(o: Kit.Obra, largura: number)
	local m = largura / 2
	for _, x in { -m, m - 0.3 } do
		o:caixa("Estante", x, x + 0.3, 0, 9, -2, 0, World.azul)
	end
	local n = math.floor((largura - 0.8) / 1.8)
	for k = 0, 2 do
		o:caixa("Prateleira", -m, m, 0.3 + k * 2.9, 0.5 + k * 2.9, -2, 0, ACO)
		for i = 0, n - 1 do
			if (i + k * 2) % 7 ~= 5 then
				Q.galao(em(o, -m + 1.2 + i * 1.8, 0.5 + k * 2.9, -1))
			end
		end
	end
end

-- Tanque de aço em pé, com pés, tampa e registro.
function Q.tanque(o: Kit.Obra, d: number, alto: number, cor: Color3)
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		local x, z = math.cos(a) * d * 0.36, math.sin(a) * d * 0.36
		o:caixa("Pe", x - 0.2, x + 0.2, 0, 1.4, z - 0.2, z + 0.2, World.cinza)
	end
	o:coluna("Tanque", 0, 0, 1.4, alto, d, cor)
	o:coluna("Aro", 0, 0, alto * 0.35, alto * 0.35 + 0.3, d + 0.2, World.cinza, false)
	o:coluna("Aro", 0, 0, alto * 0.75, alto * 0.75 + 0.3, d + 0.2, World.cinza, false)
	o:coluna("Tampa", 0, 0, alto, alto + 0.6, d * 0.6, World.cinza, false)
	o:enfeite("Visor", -0.3, 0.3, alto * 0.42, alto * 0.7, -d / 2 - 0.1, -d / 2 + 0.2, World.azulClaro)
	deitado(o, "Registro", "z", 0.5, 1.2, 0, 2.4, -d / 2 - 0.3, World.vermelho)
end

---------------------------------------------------------------------------------------------
-- Vidraçaria

-- Cavalete em A com chapas de vidro dos dois lados (ao longo de x).
function Q.cavalete(o: Kit.Obra, largura: number, cores: { Color3 })
	local m = largura / 2
	o:caixa("Base", -m, m, 0.2, 0.6, -2, 2, World.abeto, LENHO)
	for _, x in { -m + 0.6, m - 0.6 } do
		for _, s in { -1, 1 } do
			o:barra("Cavalete", Vector3.new(x, 0.6, s * 1.1), Vector3.new(x, 7.6, s * 0.1), 0.3, 0.3, World.abeto)
		end
	end
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			local w, h = largura - 0.8 - i * 0.9, 6.6 - i * 0.9
			local p = Pecas.nova(
				o.pai,
				"Chapa",
				Vector3.new(w, h, 0.12),
				o.cf
					* CFrame.new(0, 0.6, s * (1.35 + i * 0.25))
					* CFrame.Angles(math.rad(-s * 8), 0, 0)
					* CFrame.new(0, h / 2, 0),
				cores[(i + (if s > 0 then 1 else 0)) % #cores + 1],
				Mat.glass,
				i == 2
			)
			p.Transparency = 0.45
		end
	end
end

-- Mesa de corte: tampo de feltro, régua e uma chapa em cima.
function Q.mesaDeCorte(o: Kit.Obra, lx: number, lz: number, tampo: Color3)
	local a, b = lx / 2, lz / 2
	for _, x in { -a + 0.5, a - 0.5 } do
		for _, z in { -b + 0.5, b - 0.5 } do
			o:caixa("Pe", x - 0.25, x + 0.25, 0, 2.7, z - 0.25, z + 0.25, World.cinza)
		end
	end
	o:caixa("Mesa", -a, a, 2.7, 3.1, -b, b, World.abeto, LENHO)
	o:enfeite("Tampo", -a + 0.15, a - 0.15, 3.1, 3.16, -b + 0.15, b - 0.15, tampo, TECIDO)
	o:caixa("Ponte", -a * 0.3, -a * 0.3 + 0.6, 3.16, 4, -b - 0.2, b + 0.2, World.amarelo)
end

-- Ponte rolante: trilho no alto ao longo de x, com talha e ventosas.
function Q.talha(o: Kit.Obra, meia: number, y: number, x: number, desce: number, cor: Color3)
	o:enfeite("Viga", -meia, meia, y - 1, y, -0.4, 0.4, World.amarelo)
	o:enfeite("Talha", x - 1, x + 1, y - 2, y - 1, -0.8, 0.8, ESCURO)
	o:enfeite("Cabo", x - 0.08, x + 0.08, desce, y - 2, -0.08, 0.08, World.preto)
	o:enfeite("Travessa", x - 2.2, x + 2.2, desce - 0.3, desce, -0.2, 0.2, cor)
	for _, k in { -1.8, 0, 1.8 } do
		o:coluna("Ventosa", x + k, 0, desce - 0.8, desce - 0.3, 0.9, World.preto, false)
	end
end

---------------------------------------------------------------------------------------------
-- Estofaria

-- Suporte de rolos de tecido encostado na parede (z = 0).
function Q.rolosDeTecido(o: Kit.Obra, largura: number, cores: { Color3 })
	local m = largura / 2
	for _, x in { -m, m - 0.3 } do
		o:caixa("Suporte", x, x + 0.3, 0, 9.4, -2, 0, World.abeto, LENHO)
	end
	for k = 0, 5 do
		local y = 1.1 + k * 1.5
		for i, z in { -1.4, -0.5 } do
			if (k + i) % 5 ~= 4 then
				deitado(o, "Rolo", "x", 0.85, largura - 0.8, 0, y, z, cores[(k * 2 + i) % #cores + 1])
			end
		end
	end
	o:caixa("Suporte", -m, m, 0, 0.5, -2, 0, World.abeto, LENHO)
end

-- Máquina de costura industrial, com a mesa e o banco de quem costura (em +Z).
function Q.costura(o: Kit.Obra, tecido: Color3)
	o:caixa("Mesa", -2.4, 2.4, 2.6, 2.9, -1.3, 1.3, World.betula)
	for _, x in { -2, 2 } do
		o:caixa("Pe", x - 0.15, x + 0.15, 0, 2.6, -1, 1, World.cinza)
	end
	o:enfeite("Maquina", -0.4, 1.8, 2.9, 3.3, -0.7, 0.1, ACO)
	o:enfeite("Maquina", 1.1, 1.8, 3.3, 4.6, -0.7, 0.1, ACO)
	o:enfeite("Maquina", -0.4, 1.8, 4.4, 5, -0.7, 0.1, ACO)
	o:enfeite("Agulha", -0.2, 0, 3.4, 4.4, -0.4, -0.2, World.cinza)
	deitado(o, "Volante", "x", 1, 0.25, 1.95, 4.6, -0.3, World.preto)
	o:enfeite("Tecido", -2.2, 0.2, 2.9, 3, -1.2, 1.5, tecido, TECIDO)
	o:enfeite("Tecido", -2.1, 0.1, 1.2, 2.95, 1.35, 1.5, tecido, TECIDO)
	o:coluna("Linha", 0.9, -1, 2.9, 3.6, 0.35, World.vermelho, false)
	o:coluna("Banco", 0, 3, 1.5, 1.9, 1.7, World.abeto)
	o:coluna("Banco", 0, 3, 0, 1.5, 0.4, World.cinza)
end

-- Sofá em obra: a estrutura de madeira à mostra ou meio estofado.
function Q.sofaEmObra(o: Kit.Obra, estofado: boolean, cor: Color3)
	local m = 3.4
	for _, x in { -m, 0, m } do
		o:caixa("Estrutura", x - 0.2, x + 0.2, 0, 3.6, 1.1, 1.5, World.betula, LENHO)
		o:caixa("Estrutura", x - 0.2, x + 0.2, 0, 1.3, -1.5, -1.1, World.betula, LENHO)
		o:enfeite("Estrutura", x - 0.2, x + 0.2, 1, 1.3, -1.1, 1.1, World.betula, LENHO)
	end
	o:enfeite("Estrutura", -m, m, 3.3, 3.6, 1.1, 1.5, World.betula, LENHO)
	o:enfeite("Estrutura", -m, m, 1, 1.3, -1.5, -1.2, World.betula, LENHO)
	for _, x in { -m, m } do
		o:enfeite("Estrutura", x - 0.2, x + 0.2, 2.4, 2.7, -1.5, 1.1, World.betula, LENHO)
	end
	o:caixa("Espuma", -m + 0.3, 0, 1.3, 2, -1.4, 1, World.amarelo:Lerp(World.quartzo, 0.45), TECIDO)
	if estofado then
		o:caixa("Almofada", 0, m - 0.3, 1.3, 2.1, -1.45, 1, cor, TECIDO)
		o:caixa("Almofada", 0, m - 0.3, 2.1, 3.8, 0.7, 1.45, cor, TECIDO)
	end
end

-- Pilha de espuma em placas.
function Q.espumas(o: Kit.Obra, n: number)
	local cores = { World.amarelo, World.rosa, World.quartzo, World.azulClaro }
	for i = 0, n - 1 do
		local r = (i * 7 % 3) * 0.2
		o:caixa(
			"Espuma",
			-3 + r,
			3 - r * 0.5,
			i * 0.75,
			i * 0.75 + 0.72,
			-2 + r * 0.5,
			2 - r,
			cores[i % 4 + 1]:Lerp(World.quartzo, 0.3),
			TECIDO
		)
	end
end

---------------------------------------------------------------------------------------------
-- Gelo

function Q.gelo(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
	local p = o:caixa("Gelo", x0, x1, y0, y1, z0, z1, VIDRO, Enum.Material.Ice)
	p.Transparency = 0.2
end

-- Palete com blocos de gelo (camadas de 4).
function Q.paleteDeGelo(o: Kit.Obra, camadas: number)
	o:caixa("Palete", -2, 2, 0, 0.45, -2, 2, World.azul)
	for k = 0, camadas - 1 do
		for _, x in { -1.9, 0.05 } do
			for _, z in { -1.9, 0.05 } do
				local y = 0.45 + k * 1.55
				Q.gelo(o, x, x + 1.85, y, y + 1.5, z, z + 1.85)
			end
		end
	end
end

-- Compressor de amônia: motor, dois cilindros deitados e manômetros.
function Q.compressor(o: Kit.Obra)
	o:caixa("Base", -3.4, 3.4, 0, 0.7, -2, 2, World.cinza)
	deitado(o, "Vaso", "x", 2.8, 6, 0, 2.3, 0.4, World.azul, true)
	deitado(o, "Tampa", "x", 2.2, 6.5, 0, 2.3, 0.4, World.cinza)
	o:caixa("Motor", -2.6, -0.4, 3.7, 5.6, -0.6, 1.4, World.laranja)
	o:caixa("Motor", 0.2, 2.4, 3.7, 5.2, -0.4, 1.2, ESCURO)
	for i = 0, 2 do
		local x = -1.6 + i * 1.6
		deitado(o, "Manometro", "z", 0.8, 0.2, x, 3.2, -1.25, World.branco)
		o:enfeite("Ponteiro", x - 0.04, x + 0.04, 3.2, 3.5, -1.4, -1.34, World.vermelho)
	end
end

---------------------------------------------------------------------------------------------
-- Lavanderia e gráfica

-- Lavadora industrial de porta redonda. `secadora`: porta maior e corpo mais alto.
function Q.lavadora(o: Kit.Obra, secadora: boolean)
	local alto = if secadora then 6.4 else 4.6
	local d = if secadora then 3 else 2.4
	local y = if secadora then 3.4 else 2.3
	o:caixa("Maquina", -1.9, 1.9, 0, alto, -1.6, 1.6, if secadora then World.quartzo else ACO)
	deitado(o, "Aro", "z", d, 0.3, 0, y, -1.65, World.cinza)
	local v = deitado(o, "Porta", "z", d - 0.6, 0.36, 0, y, -1.7, World.vidroEscuro)
	v.Material = Mat.glass
	o:enfeite("Painel", -1.7, 1.7, alto - 0.75, alto - 0.2, -1.7, -1.6, ESCURO)
	o:enfeite("Tela", -1.4, -0.4, alto - 0.6, alto - 0.35, -1.76, -1.7, World.ciano, Mat.light)
	o:enfeite("Botao", 1, 1.3, alto - 0.62, alto - 0.32, -1.78, -1.7, World.lima)
end

-- Carrinho de roupa cheio.
function Q.carrinhoDeRoupa(o: Kit.Obra, cor: Color3)
	o:caixa("Carrinho", -1.5, 1.5, 0.7, 2.9, -2.1, 2.1, World.azul)
	for i = 0, 3 do
		local x, z = -0.8 + (i % 2) * 1.6, -1.1 + math.floor(i / 2) * 2.1
		o:enfeite(
			"Roupa",
			x - 0.7,
			x + 0.7,
			2.8,
			3.3 + i % 3 * 0.2,
			z - 0.9,
			z + 0.9,
			if i % 2 == 0 then World.quartzo else cor,
			TECIDO
		)
	end
	for _, x in { -1.2, 1.2 } do
		for _, z in { -1.7, 1.7 } do
			deitado(o, "Roda", "x", 0.7, 0.3, x, 0.35, z, World.preto)
		end
	end
end

-- Arara com roupas lavadas em capas (ao longo de x).
function Q.arara(o: Kit.Obra, comprimento: number, semente: number)
	local m = comprimento / 2
	for _, x in { -m, m } do
		o:caixa("Arara", x - 0.12, x + 0.12, 0, 6.6, -0.12, 0.12, World.cinza)
		o:enfeite("Arara", x - 0.12, x + 0.12, 0, 0.25, -1.2, 1.2, World.cinza)
	end
	o:enfeite("Arara", -m, m, 6.5, 6.7, -0.1, 0.1, World.cinza)
	local cores =
		{ World.quartzo, World.azul, World.preto, World.vermelho, World.arenito, World.verde, World.cinzaClaro }
	for i = 0, math.floor((comprimento - 1) / 0.75) - 1 do
		local x = -m + 0.7 + i * 0.75
		local h = 3 + ((i + semente) * 5 % 4) * 0.35
		o:enfeite("Roupa", x - 0.2, x + 0.2, 6.3 - h, 6.3, -1.1, 1.1, cores[(i * 3 + semente) % #cores + 1], TECIDO)
	end
end

-- Impressora offset de 4 cores (15 de comprimento, em x).
function Q.offset(o: Kit.Obra)
	o:caixa("Base", -7.5, 7.5, 0, 0.6, -2, 2, ESCURO)
	for i, cor in { World.ciano, World.magenta, World.amarelo, World.preto } do
		local x = -7 + i * 2.7
		o:caixa("Torre", x - 1.1, x + 1.1, 0.6, 5.4, -1.9, 1.9, ACO)
		o:enfeite("Cor", x - 0.7, x + 0.7, 3.6, 4.8, -2, -1.9, cor)
		deitado(o, "Rolo", "z", 1.1, 3.6, x + 1.35, 4, 0, World.cinza)
	end
	o:caixa("Entrada", -7.4, -5.6, 0.6, 3.4, -1.7, 1.7, World.quartzo)
	o:caixa("Saida", 5.4, 7.4, 0.6, 2.6, -1.7, 1.7, World.quartzo)
	for i = 0, 2 do
		o:enfeite(
			"Folha",
			5.5,
			7.3,
			2.6 + i * 0.12,
			2.7 + i * 0.12,
			-1.5 + i * 0.1,
			1.5,
			({ World.ciano, World.quartzo, World.amarelo })[i + 1]
		)
	end
end

-- Cartazes impressos numa parede (em z = 0), sem texto.
function Q.cartazes(o: Kit.Obra, n: number)
	local cores = { World.azul, World.vermelho, World.amarelo, World.verde, World.roxo, World.laranja }
	for i = 0, n - 1 do
		local x = (i - (n - 1) / 2) * 3.4
		local a, b = cores[i % 6 + 1], cores[(i + 2) % 6 + 1]
		o:enfeite("Cartaz", x - 1.4, x + 1.4, 4, 8, -0.1, 0, a)
		o:enfeite("Cartaz", x - 1, x + 1, 5.6, 7.6, -0.16, -0.1, World.quartzo)
		o:enfeite("Cartaz", x - 0.8, x + (i % 3) * 0.4, 6, 7.2, -0.2, -0.16, b)
		o:enfeite("Cartaz", x - 1, x + 0.6, 4.6, 4.9, -0.16, -0.1, World.quartzo)
	end
end

return Q
