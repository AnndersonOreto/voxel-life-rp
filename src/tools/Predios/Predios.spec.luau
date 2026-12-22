--!strict
-- Testes dos prédios (VOX-29): cabem no lote, saem sempre iguais e dá para entrar.

local Fachada = require(script.Parent.Fachada)
local Lotes = require(script.Parent.Parent.Lotes)
local Predios = require(script.Parent)

local function lote(id: string, tipo: string, x: number, largura: number, fundo: number): Lotes.Lote
	return {
		id = id,
		nome = id,
		tipo = tipo,
		distrito = "Teste",
		historia = "VOX-29",
		area = false,
		agua = false,
		cf = CFrame.new(x, 10, 0),
		largura = largura,
		fundo = fundo,
	} :: any
end

-- Maior distância, em x e z, de qualquer canto de peça ao meio do prédio.
local function alcance(modelo: Model, cf: CFrame): (number, number, number)
	local mx, frente, tras = 0, 0, 0
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Calcamento" then
			for _, a in { -0.5, 0.5 } do
				for _, b in { -0.5, 0.5 } do
					for _, c in { -0.5, 0.5 } do
						local v = cf:PointToObjectSpace(p.CFrame * (p.Size * Vector3.new(a, b, c)))
						mx = math.max(mx, math.abs(v.X))
						frente = math.max(frente, -v.Z)
						tras = math.max(tras, v.Z)
					end
				end
			end
		end
	end
	return mx, frente, tras
end

-- Alguma peça que colide encosta na caixa (centro e tamanho em coordenadas da obra)?
local function bloqueio(modelo: Model, cf: CFrame, centro: Vector3, tamanho: Vector3): string?
	for _, p in modelo:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			for i = 0, 4 do
				for j = 0, 4 do
					for k = 0, 4 do
						local d = Vector3.new(i / 4 - 0.5, j / 4 - 0.5, k / 4 - 0.5) * tamanho
						local rel = p.CFrame:PointToObjectSpace(cf * (centro + d))
						local meia = p.Size / 2
						if math.abs(rel.X) < meia.X and math.abs(rel.Y) < meia.Y and math.abs(rel.Z) < meia.Z then
							return p.Name
						end
					end
				end
			end
		end
	end
	return nil
end

return function(t)
	local expect = t.expect

	t.test("fachada: cabe no lote e o toldo não passa da calçada", function()
		for semente = 1, 25 do
			local w, d = 24 + (semente * 7) % 60, 30 + (semente * 13) % 110
			local modelo = Instance.new("Model")
			local cf = CFrame.new(50, 5, 30) * CFrame.Angles(0, semente, 0)
			Fachada.construir(
				modelo,
				cf,
				{ largura = w, fundo = d, semente = semente, esquerda = true, direita = true }
			)
			local mx, frente, tras = alcance(modelo, cf)
			modelo:Destroy()
			expect.truthy(mx <= w / 2 + 1.5)
			expect.truthy(frente <= d / 2 + 5)
			expect.truthy(tras <= d / 2 + 0.5)
		end
	end)

	t.test("fachada: o mesmo lote sai sempre igual, e lotes diferentes variam", function()
		local alvo = lote("fachada-1", "fachada", 0, 44, 60)
		local a = Predios.montar(alvo, { alvo }, 10) :: Model
		local b = Predios.montar(alvo, { alvo }, 10) :: Model
		local pa, pb = a:GetDescendants(), b:GetDescendants()
		expect.equal(#pa, #pb)
		for i, p in pa do
			local q = pb[i]
			if p:IsA("BasePart") and q:IsA("BasePart") then
				expect.equal(p.Color, q.Color)
				expect.equal(p.Size, q.Size)
			end
		end
		local andares: { [any]: boolean } = {}
		local n = 0
		for i = 1, 20 do
			local outro = lote(`fachada-{i}`, "fachada", 0, 44, 60)
			local m = Predios.montar(outro, { outro }, 10) :: Model
			local k = m:GetAttribute("Andares")
			if not andares[k] then
				andares[k] = true
				n += 1
			end
			m:Destroy()
		end
		expect.truthy(n >= 3)
		a:Destroy()
		b:Destroy()
	end)

	t.test("lado com vizinho encostado não ganha janelas; lado livre ganha", function()
		local meio = lote("a", "fachada", 0, 40, 60)
		local vizinho = lote("b", "fachada", 40, 40, 60)
		expect.falsy(Predios.livre(meio, { meio, vizinho }, 1, 0))
		expect.truthy(Predios.livre(meio, { meio, vizinho }, -1, 0))
		expect.truthy(Predios.livre(meio, { meio, vizinho }, 0, 1))
	end)

	t.test("banco: cabe no lote, dá para entrar, chegar aos caixas, à gerência e ao cofre", function()
		local alvo = lote("banco", "servico", 0, 55, 75)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local cf = alvo.cf
		local mx, frente, tras = alcance(modelo, cf)
		expect.truthy(mx <= 55 / 2 + 1.5)
		expect.truthy(frente <= 75 / 2 + 1)
		expect.truthy(tras <= 75 / 2 + 0.5)
		-- caixas do tamanho de um personagem com folga, no caminho de cada sala
		local pessoa = Vector3.new(3, 5.5, 2)
		for nome, onde in
			{
				entrada = Vector3.new(0, 5.4, -27.5),
				tapete = Vector3.new(0, 5.4, -8),
				gerencia = Vector3.new(20.2, 5.4, -7.2),
				cofre = Vector3.new(-8, 5.4, 9.7),
				corredor = Vector3.new(16, 5.4, 7.2),
				arquivo = Vector3.new(13.4, 5.4, 9.7),
			}
		do
			local quem = bloqueio(modelo, cf, onde, pessoa)
			if quem then
				error(`{nome}: bloqueado por {quem}`)
			end
		end
		local pontos: { [string]: number } = {}
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if tipo then
				pontos[tipo] = (pontos[tipo] or 0) + 1
			end
		end
		expect.equal(pontos.caixa, 4)
		expect.equal(pontos.gerencia, 1)
		expect.equal(pontos.cofre, 1)
		modelo:Destroy()
	end)

	t.test("lote sem planta não é construído", function()
		local alvo = lote("prefeitura", "servico", 0, 100, 70)
		expect.equal(Predios.montar(alvo, { alvo }, 10), nil)
	end)
end
