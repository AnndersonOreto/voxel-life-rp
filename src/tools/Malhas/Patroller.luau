--!strict
-- Vord Patroller: SUV da polícia. A malha vem de um modelo pronto, reduzido de 281 mil para
-- ~15 mil triângulos (pasta Dados, fora do git). Cada cor é uma peça e pode ser trocada.

local EncodingService = game:GetService("EncodingService")

local Malha = require(script.Parent.Malha)

local Patroller = {}

Patroller.ESCALA = 3.95
Patroller.RODA = Vector3.new(0.753, 0.35, 0) -- centro da roda, em metros
Patroller.EIXOS = { -1.3915, 1.295 }

local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Patroller.TINTAS = {
	pintura = { cor = rgb(17, 18, 21), material = M.SmoothPlastic, brilho = 0.02 },
	portas = { cor = rgb(232, 233, 232), material = M.SmoothPlastic, brilho = 0.02 },
	teto = { cor = rgb(232, 233, 232), material = M.SmoothPlastic, brilho = 0.02 },
	preto = { cor = rgb(30, 31, 34), material = M.SmoothPlastic },
	interior = { cor = rgb(52, 52, 57), material = M.SmoothPlastic },
	vidro = { cor = rgb(20, 26, 34), material = M.SmoothPlastic, transparencia = 0.35, brilho = 0.1 },
	lente = { cor = rgb(214, 226, 238), material = M.SmoothPlastic, transparencia = 0.75, brilho = 0.1 },
	cromo = { cor = rgb(190, 195, 202), material = M.SmoothPlastic, brilho = 0.2 },
	luz = { cor = rgb(255, 250, 236), material = M.Neon },
	lanterna = { cor = rgb(176, 18, 22), material = M.SmoothPlastic, brilho = 0.06 },
	pisca = { cor = rgb(235, 140, 30), material = M.SmoothPlastic },
	sireneV = { cor = rgb(255, 30, 36), material = M.Neon },
	sireneA = { cor = rgb(30, 80, 255), material = M.Neon },
	roda_aro = { cor = rgb(200, 203, 208), material = M.SmoothPlastic, brilho = 0.12 },
	roda_preto = { cor = rgb(44, 45, 49), material = M.SmoothPlastic },
	roda_pneu = { cor = rgb(24, 24, 26), material = M.SmoothPlastic },
} :: { [string]: Malha.Tinta }

type Dado = { nome: string, v: string, f: string }

local function ler(d: Dado): ({ Vector3 }, { { number } })
	local bv = EncodingService:Base64Decode(buffer.fromstring(d.v))
	local bf = EncodingService:Base64Decode(buffer.fromstring(d.f))
	local vertices, faces = {}, {}
	for i = 0, buffer.len(bv) - 6, 6 do
		table.insert(
			vertices,
			Vector3.new(buffer.readi16(bv, i), buffer.readi16(bv, i + 2), buffer.readi16(bv, i + 4)) / 10000
		)
	end
	for i = 0, buffer.len(bf) - 6, 6 do
		table.insert(faces, { buffer.readu16(bf, i) + 1, buffer.readu16(bf, i + 2) + 1, buffer.readu16(bf, i + 4) + 1 })
	end
	return vertices, faces
end

-- "cores" troca a cor de qualquer peça: { pintura = Color3, portas = Color3, teto = Color3... }
function Patroller.montar(cf: CFrame, cores: { [string]: Color3 }?): (Model, number)
	local e = Patroller.ESCALA
	local letreiros = Malha.nova()
	for _, s in { -1, 1 } do
		local function placa(texto: string, y: number, largura: number, altura: number)
			table.insert(letreiros.letreiros, {
				cf = CFrame.lookAlong(Vector3.new(s * 0.893, y, -0.36), Vector3.new(s, 0, 0)),
				tamanho = Vector2.new(largura, altura),
				texto = texto,
				cor = rgb(20, 22, 30),
			})
		end
		placa("POLICE", 0.76, 0.8, 0.18)
		placa("VOXEL LIFE CITY", 0.62, 0.78, 0.06)
	end
	local modelo = Malha.montar(letreiros, Patroller.TINTAS, e, cf)
	modelo.Name = "VordPatroller"

	local rodas = {}
	for i, z in Patroller.EIXOS do
		for _, s in { -1, 1 } do
			local r = Instance.new("Model")
			r.Name = (if i == 1 then "RodaFrente" else "RodaTras") .. (if s < 0 then "Esquerda" else "Direita")
			r.Parent = modelo
			local centro = CFrame.new(Vector3.new(s * Patroller.RODA.X, Patroller.RODA.Y, z) * e)
			table.insert(rodas, { modelo = r, cf = cf * centro * CFrame.Angles(0, if s < 0 then 0 else math.pi, 0) })
		end
	end

	local dados = script.Parent:FindFirstChild("Dados")
	assert(dados, "falta a pasta Dados com a malha do Patroller")
	local total = 0
	for _, arquivo in dados:GetChildren() do
		if not arquivo:IsA("ModuleScript") or not arquivo.Name:match("^Patroller%d") then
			continue
		end
		for _, d in (require :: any)(arquivo) :: { Dado } do
			local vertices, faces = ler(d)
			local t = table.clone(Patroller.TINTAS[d.nome])
			t.cor = cores and cores[d.nome] or t.cor
			if d.nome:sub(1, 5) == "roda_" then
				-- uma malha só, repetida nas 4 rodas
				local eixo = Vector3.new(-Patroller.RODA.X, Patroller.RODA.Y, Patroller.EIXOS[1])
				for i, v in vertices do
					vertices[i] = v - eixo
				end
				local molde = Malha.parte(d.nome, vertices, faces, t, e, CFrame.identity)
				for _, r in rodas do
					local copia = molde:Clone()
					copia.CFrame = r.cf * molde.CFrame
					copia.Parent = r.modelo
				end
				total += #faces * #rodas
			else
				Malha.parte(d.nome, vertices, faces, t, e, cf).Parent = modelo
				total += #faces
			end
		end
	end
	return modelo, total
end

return Patroller
