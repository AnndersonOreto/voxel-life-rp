--!strict
-- Peças que todas as partes da Prefeitura usam (VOX-29): cores, intervalos espelhados,
-- janelas azuis, lambris de madeira, pisos, colunas, anéis e setores de círculo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood

local P = {}

P.BRANCO = World.quartzo
P.INTERNA = World.quartzo:Lerp(World.arenito, 0.25)
P.MADEIRA = World.marrom
P.MADEIRA2 = World.abeto
P.OURO = World.latao

function P.em(o: Kit.Obra, x: number, y: number, z: number, graus: number?): Kit.Obra
	return o:em(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0))
end

-- Intervalo espelhado: s = 1 (leste) ou -1 (oeste).
function P.lados(s: number, a: number, b: number): (number, number)
	return math.min(s * a, s * b), math.max(s * a, s * b)
end

function P.cx(
	o: Kit.Obra,
	s: number,
	nome: string,
	a: number,
	b: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	cor: Color3,
	mat: Enum.Material?,
	colide: boolean?
): Part
	local x0, x1 = P.lados(s, a, b)
	return o:caixa(nome, x0, x1, y0, y1, z0, z1, cor, mat, colide)
end

function P.vx(s: number, a: number, b: number, y0: number, y1: number): Kit.Vao
	local x0, x1 = P.lados(s, a, b)
	return { x0, x1, y0, y1 }
end

-- Vidro azul das fachadas.
function P.azulado(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
	local p = o:vidro(x0, x1, y0, y1, z0, z1)
	p.Color = World.azulClaro
	p.Transparency = 0.45
end

-- Janela azul num vão, com caixilho branco no meio.
function P.janela(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	P.azulado(f, -m, m, v[3], v[4], -0.12, 0.12)
	f:enfeite("Caixilho", -0.12, 0.12, v[3], v[4], -0.25, 0.25, P.BRANCO)
end

-- Parede com janelas (vidro azul) e passagens (só o vão).
function P.paredeCom(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	esp: number,
	janelas: { Kit.Vao },
	passagens: { Kit.Vao }?
)
	local vaos = table.clone(janelas)
	for _, p in passagens or {} do
		table.insert(vaos, p)
	end
	o:parede(eixo, pos, a0, a1, y0, y1, esp, P.BRANCO, vaos)
	for _, j in janelas do
		P.janela(o, eixo, pos, j)
	end
end

-- Painel de madeira antiga na parede, com réguas. `lado`: 1 = na face de +pos.
function P.lambri(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	lado: number,
	a0: number,
	a1: number,
	y: number,
	altura: number,
	vaos: { Kit.Vao }?
)
	for _, r in Kit.recortar(a0, a1, y, y + altura, vaos or {}) do
		local f = o:naParede(eixo, pos, (r[1] + r[2]) / 2)
		local m = (r[2] - r[1]) / 2
		local z0, z1 = P.lados(lado, 0, 0.2)
		f:enfeite("Lambri", -m, m, r[3], r[4], z0, z1, P.MADEIRA, LENHO)
		if r[4] > y + altura - 0.01 then
			z0, z1 = P.lados(lado, 0, 0.35)
			f:enfeite("Friso", -m, m, r[4], r[4] + 0.3, z0, z1, P.OURO)
		end
	end
end

function P.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	P.em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, P.MADEIRA, World.branco)
end

function P.piso(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, y: number, cor: Color3, mat: Enum.Material)
	local p = o:enfeite("Piso", x0, x1, y, y + 0.06, z0, z1, cor, mat)
	if mat == MARMORE then
		-- a textura do mármore é cinza: meio transparente sobre o branco, o piso fica claro
		p.Transparency = 0.5
	end
end

-- Coluna de ponta fina em cima e embaixo, larga perto da base (como as do Alvorada).
function P.coluna(o: Kit.Obra, x: number, z: number, y0: number, y1: number, meia: number)
	local ym = y0 + (y1 - y0) * 0.36
	o:frontao(x - meia, x + meia, ym, y1 + 0.6, z - 0.7, z + 0.7, P.BRANCO)
	o:em(CFrame.new(x, ym, z) * CFrame.Angles(0, 0, math.pi))
		:frontao(-meia, meia, 0, ym - y0 + 0.3, -0.7, 0.7, P.BRANCO)
end

-- Casca de revolução em facetas, pelo perfil { raio, altura } (cúpula e cuia).
function P.casca(o: Kit.Obra, perfil: { { number } }, n: number, esp: number, cor: Color3)
	local function p(i: number, k: number): Vector3
		local a = (k + 0.5) * 2 * math.pi / n
		local r = perfil[i][1]
		return o.cf:PointToWorldSpace(Vector3.new(math.cos(a) * r, perfil[i][2], math.sin(a) * r))
	end
	for i = 1, #perfil - 1 do
		for k = 0, n - 1 do
			local a, b, c, d = p(i, k), p(i, k + 1), p(i + 1, k + 1), p(i + 1, k)
			Pecas.triangulo(o.pai, "Casca", a, b, c, esp, cor, Mat.built)
			if perfil[i + 1][1] > 0.05 then
				Pecas.triangulo(o.pai, "Casca", a, c, d, esp, cor, Mat.built)
			end
		end
	end
end

-- Furo redondo (em retângulos) de raio r em volta de (x, z).
function P.furoRedondo(x: number, z: number, r: number): { Kit.Vao }
	local furos: { Kit.Vao } = {}
	for _, g in { 8, 16, 24, 32, 40, 48, 56, 64, 72, 82 } do
		local a, b = math.cos(math.rad(g)) * r, math.sin(math.rad(g)) * r
		table.insert(furos, { x - a, x + a, z - b, z + b })
	end
	return furos
end

function P.aro(o: Kit.Obra, raio: number, y: number, altura: number, n: number, cor: Color3)
	for i = 1, n do
		local a, b = (i - 0.5) * 2 * math.pi / n, (i + 0.5) * 2 * math.pi / n
		o:barra(
			"Aro",
			Vector3.new(math.cos(a) * raio, y, math.sin(a) * raio),
			Vector3.new(math.cos(b) * raio, y, math.sin(b) * raio),
			0.5,
			altura,
			cor
		)
	end
end

-- Anel deitado (várias barras) em volta de (0, 0): forro, frisos e fitas de luz.
function P.anel(
	o: Kit.Obra,
	raio: number,
	y: number,
	altura: number,
	largura: number,
	n: number,
	cor: Color3,
	mat: Enum.Material?
)
	local meia = raio * math.tan(math.pi / n) + 0.02
	for i = 1, n do
		local f = o:em(CFrame.Angles(0, i * 2 * math.pi / n, 0))
		f:enfeite("Anel", -meia, meia, y, y + altura, -raio - largura / 2, -raio + largura / 2, cor, mat)
	end
end

-- Pedaço de coroa em volta do foco (0, `foco`), no ângulo `a` (0 = para -Z, o fundo da
-- plateia), com `da` de abertura, entre os raios r0 e r1.
function P.setor(
	o: Kit.Obra,
	nome: string,
	foco: number,
	a: number,
	da: number,
	r0: number,
	r1: number,
	y0: number,
	y1: number,
	cor: Color3,
	mat: Enum.Material?,
	colide: boolean?
): Part
	local f = o:em(CFrame.new(0, 0, foco) * CFrame.Angles(0, a, 0))
	local meia = r1 * math.tan(da / 2) + 0.02
	return f:caixa(nome, -meia, meia, y0, y1, -r1, -r0, cor, mat, colide)
end

-- Elipse deitada, com o topo em y.
function P.elipse(o: Kit.Obra, rx: number, rz: number, y: number, n: number, cor: Color3, mat: Enum.Material)
	local function ponto(i: number): Vector3
		local a = i * 2 * math.pi / n
		return o.cf:PointToWorldSpace(Vector3.new(math.sin(a) * rx, y, math.cos(a) * rz))
	end
	local m = Instance.new("Model")
	m.Name = "Elipse"
	for i = 1, n do
		Pecas.triangulo(
			m,
			"Elipse",
			o.cf:PointToWorldSpace(Vector3.new(0, y, 0)),
			ponto(i),
			ponto(i + 1),
			0.06,
			cor,
			mat
		)
	end
	for _, p in m:GetChildren() do
		local peca = p :: BasePart
		peca.CanCollide = false
		peca.CanQuery = false
		peca.CastShadow = false
	end
	m.Parent = o.pai
end

return P
