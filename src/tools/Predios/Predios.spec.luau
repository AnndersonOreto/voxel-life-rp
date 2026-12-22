--!strict
-- Testes dos prédios (VOX-29): cabem no lote, saem sempre iguais e dá para entrar.

local Fachada = require(script.Parent.Fachada)
local Kit = require(script.Parent.Kit)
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

	local function contar(modelo: Model): { [string]: number }
		local pontos: { [string]: number } = {}
		for _, p in modelo:GetDescendants() do
			local tipo = p:GetAttribute("tipo")
			if tipo then
				pontos[tipo] = (pontos[tipo] or 0) + 1
			end
		end
		return pontos
	end

	-- Caixa do tamanho de um personagem, com folga, em cada lugar por onde é preciso passar.
	local function livreEm(modelo: Model, cf: CFrame, lugares: { [string]: Vector3 })
		for nome, onde in lugares do
			local quem = bloqueio(modelo, cf, onde, Vector3.new(2.4, 5.2, 2.4))
			if quem then
				error(`{nome}: bloqueado por {quem}`)
			end
		end
	end

	t.test("recortar: parede com vãos cobre só o que sobra", function()
		local area = 0
		local vaos = { { 2, 4, 0, 5 }, { 6, 8, 3, 6 } }
		for _, r in Kit.recortar(0, 10, 0, 8, vaos) do
			area += (r[2] - r[1]) * (r[4] - r[3])
			for _, v in vaos do
				local dentro = r[1] < v[2] - 0.01 and r[2] > v[1] + 0.01 and r[3] < v[4] - 0.01 and r[4] > v[3] + 0.01
				expect.falsy(dentro)
			end
		end
		expect.truthy(math.abs(area - (80 - 10 - 6)) < 0.01)
	end)

	t.test("banco: dá para chegar aos caixas, atrás deles, ao 2º andar e ao cofre no subsolo", function()
		local alvo = lote("banco", "servico", 0, 131, 112)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		local t1, t2, sub = 4.2 + 3, 19.2 + 3, -15 + 3
		livreEm(modelo, alvo.cf, {
			caminho = Vector3.new(0, 3, -45),
			entrada = Vector3.new(0, t1, -11.5),
			caixas = Vector3.new(0, t1, 19),
			atm1 = Vector3.new(-47.4, t1, -7.6),
			atm2 = Vector3.new(-47.4, t1, -2.4),
			funcionariosE = Vector3.new(-26, t1, 22.5),
			funcionariosD = Vector3.new(26, t1, 22.5),
			atrasDosCaixas = Vector3.new(0, t1, 29),
			hallDosFundos = Vector3.new(-42, t1, 22.5),
			portaDosFundos = Vector3.new(-42, t1, 47.5),
			hallParaCaixas = Vector3.new(-30.5, t1, 29),
			copa = Vector3.new(30.5, t1, 29),
			tesouraria = Vector3.new(-17, t1, 38.4),
			portaDoCofre = Vector3.new(26.6, t1, 38.4),
			topoDaEscada = Vector3.new(48, t2, 24.5),
			galeria = Vector3.new(-19.4, t2, 5),
			gerencia = Vector3.new(-22.5, t2, 5),
			reunioes = Vector3.new(-22.5, t2, 24.8),
			contabilidade = Vector3.new(-22.5, t2, 37),
			investimentos = Vector3.new(22.5, t2, 5),
			credito = Vector3.new(-4, t2, 28.2),
			passagemDoCredito = Vector3.new(-6, t2, 34),
			diretoria = Vector3.new(29, t2, 28.2),
			corredorDoSubsolo = Vector3.new(-14, sub, 43),
			grade = Vector3.new(-22.75, sub, 38.4),
			seguranca = Vector3.new(0, sub, 30),
			portaRedonda = Vector3.new(7, sub, 21.5),
			cofre = Vector3.new(7, sub, 5),
			particulares = Vector3.new(-22.75, sub, 21.5),
		})
		local pontos = contar(modelo)
		expect.equal(pontos.caixa, 5)
		expect.equal(pontos.atm, 2)
		expect.equal(pontos.informacoes, 1)
		expect.equal(pontos.gerencia, 1)
		expect.equal(pontos.investimentos, 1)
		expect.equal(pontos.cofre, 1)
		-- o cofre fica mesmo debaixo da terra
		for _, p in modelo:GetDescendants() do
			if p:GetAttribute("tipo") == "cofre" and p:IsA("BasePart") then
				expect.truthy(p.Position.Y < alvo.cf.Position.Y - 8)
			end
		end
		modelo:Destroy()
	end)

	t.test("estacionamento: 13 vagas livres, com entrada", function()
		local alvo = lote("banco-estacionamento", "estacionamento", 0, 80, 54)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		expect.equal(contar(modelo).vaga, 13)
		local cf = alvo.cf
		expect.equal(bloqueio(modelo, cf, Vector3.new(0, 4, -28), Vector3.new(14, 6, 6)), nil)
		for _, p in modelo:GetDescendants() do
			if p:GetAttribute("tipo") == "vaga" and p:IsA("BasePart") then
				local rel = cf:PointToObjectSpace(p.Position)
				expect.equal(bloqueio(modelo, cf, Vector3.new(rel.X, 4, rel.Z), Vector3.new(8, 6, 14)), nil)
			end
		end
		modelo:Destroy()
	end)

	t.test("empresa: loja, estoque e escritório são entráveis", function()
		local alvo = lote("empresa-3", "empresa", 0, 45, 45)
		local modelo = Predios.montar(alvo, { alvo }, 10) :: Model
		livreEm(modelo, alvo.cf, {
			porta = Vector3.new(0, 3.3, -22),
			loja = Vector3.new(0, 3.3, -8),
			estoque = Vector3.new(-3, 3.3, 8.5),
			carga = Vector3.new(-17.5, 3.3, 22),
			pertoDaEscada = Vector3.new(-11.9, 3.3, 18.5),
			escritorio = Vector3.new(17.5, 16.4, 18.5),
		})
		modelo:Destroy()
	end)

	t.test("lote sem planta não é construído", function()
		local alvo = lote("prefeitura", "servico", 0, 100, 70)
		expect.equal(Predios.montar(alvo, { alvo }, 10), nil)
	end)
end
