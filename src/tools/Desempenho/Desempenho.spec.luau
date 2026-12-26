--!strict
-- Testes da preparação do mapa para o SLIM (VOX-24).

local Desempenho = require(script.Parent)

local function peca(pai: Instance, x: number, z: number, nome: string?): Part
	local p = Instance.new("Part")
	p.Name = nome or "Peca"
	p.Anchored = true
	p.Size = Vector3.new(4, 4, 4)
	p.Position = Vector3.new(x, 2, z)
	p.Parent = pai
	return p
end

local function grupo(pai: Instance?, nome: string): Model
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = pai
	return m
end

local function porta(pai: Instance, x: number): Model
	local m = grupo(pai, "Porta")
	m:AddTag("Porta")
	peca(m, x, 0, "Folha")
	return m
end

local function slim(raiz: Instance): { Model }
	local lista: { Model } = {}
	for _, d in raiz:GetDescendants() do
		if d:IsA("Model") and d.LevelOfDetail == Enum.ModelLevelOfDetail.SLIM then
			table.insert(lista, d)
		end
	end
	return lista
end

local function contar(raiz: Instance): number
	local n = 0
	for _, d in raiz:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local function dentroDeSlim(item: Instance): number
	local n, pai = 0, item.Parent
	while pai do
		if pai:IsA("Model") and pai.LevelOfDetail == Enum.ModelLevelOfDetail.SLIM then
			n += 1
		end
		pai = pai.Parent
	end
	return n
end

return function(t: any)
	local expect = t.expect

	t.test("desempenho: uma casa vira um bloco só, com as portas fora dele", function()
		local casa = grupo(nil, "casa")
		local sala, quarto = grupo(casa, "Sala"), grupo(casa, "Quarto")
		peca(sala, 10, 10)
		peca(quarto, 80, 10)
		local a, b = porta(sala, 10), porta(sala, 14)
		local c = porta(quarto, 20)
		local r = Desempenho.aplicar(casa)
		expect.equal(r.vivos, 3)
		expect.equal(r.pecas, 5)
		expect.equal(#slim(casa), 1)
		expect.equal(dentroDeSlim(a), 0)
		expect.equal(a.Parent, b.Parent) -- as duas folhas continuam no mesmo modelo
		expect.truthy(a.Parent ~= c.Parent)
		casa:Destroy()
	end)

	t.test("desempenho: o que é grande vira blocos de vizinhos, sem bloco dentro de bloco", function()
		local mata = grupo(nil, "mata")
		local arvores = grupo(mata, "Arvores")
		for i = 0, 9 do
			for k = 0, 9 do
				peca(arvores, i * 60, k * 60)
			end
		end
		Desempenho.aplicar(mata)
		local lista = slim(mata)
		expect.truthy(#lista > 1)
		for _, m in lista do
			expect.equal(dentroDeSlim(m), 0)
			local tamanho = m:GetExtentsSize()
			expect.truthy(math.max(tamanho.X, tamanho.Z) <= Desempenho.MAIOR + Desempenho.LADO)
		end
		expect.equal(contar(mata), 100)
		for _, d in mata:GetDescendants() do
			if d:IsA("BasePart") then
				expect.equal(dentroDeSlim(d), 1)
			end
		end
		mata:Destroy()
	end)

	t.test("desempenho: um bloco não passa do máximo de peças", function()
		local antes = Desempenho.PECAS
		Desempenho.PECAS = 10
		local m = grupo(nil, "cheio")
		for i = 1, 35 do
			peca(m, 10 + i % 5 * 8, 10 + i % 7 * 8)
		end
		local ok, erro = pcall(function()
			Desempenho.aplicar(m)
			for _, b in slim(m) do
				expect.truthy(contar(b) <= 10)
			end
			expect.equal(contar(m), 35)
		end)
		Desempenho.PECAS = antes
		m:Destroy()
		if not ok then
			error(erro, 0)
		end
	end)

	t.test("desempenho: aplicar de novo não muda nada, e desfazer volta aos grupos", function()
		local casa = grupo(nil, "casa")
		local sala = grupo(casa, "Sala")
		local p = peca(sala, 0, 0)
		local a = porta(sala, 4)
		peca(casa, 500, 0, "Sala") -- mesmo nome que o grupo
		local outra = grupo(casa, "Sala")
		peca(outra, 600, 0)
		local b = porta(outra, 604)
		peca(casa, 300, 0, "Muro")
		peca(casa, 310, 0, "Muro")
		Desempenho.aplicar(casa)
		local pai = p.Parent
		expect.equal(Desempenho.aplicar(casa).blocos, 0)
		expect.equal(p.Parent, pai)
		Desempenho.desfazer(casa)
		expect.equal(#slim(casa), 0)
		expect.equal(p.Parent, sala)
		expect.equal(a.Parent, sala)
		expect.equal(b.Parent, outra)
		expect.equal(casa:FindFirstChild(Desempenho.VIVO), nil)
		expect.equal(#casa:GetChildren(), 5)
		casa:Destroy()
	end)

	t.test("desempenho: letreiro grande aparece de longe, plaquinha só de perto", function()
		local loja = grupo(nil, "loja")
		local function letreiro(altura: number, limite: number): SurfaceGui
			local p = peca(loja, 0, 0, "Letreiro")
			p.Size = Vector3.new(20, altura, 0.2)
			local gui = Instance.new("SurfaceGui")
			gui.MaxDistance = limite
			gui.Parent = p
			return gui
		end
		local placa, fachada, fixo = letreiro(0.5, 0), letreiro(6, 0), letreiro(6, 160)
		Desempenho.aplicar(loja)
		expect.equal(placa.MaxDistance, 100)
		expect.equal(fachada.MaxDistance, 420)
		expect.equal(fixo.MaxDistance, 160)
		loja:Destroy()
	end)

	t.test("desempenho: no mapa, tudo o que os scripts mudam está fora dos blocos", function()
		local CollectionService = game:GetService("CollectionService")
		for _, etiqueta in Desempenho.ETIQUETAS do
			for _, item in CollectionService:GetTagged(etiqueta) do
				if item:IsDescendantOf(workspace) and dentroDeSlim(item) > 0 then
					error(`{item:GetFullName()} ({etiqueta}) está dentro de um bloco`, 0)
				end
			end
		end
	end)

	t.test("desempenho: no mapa, todo prédio e toda rua estão preparados", function()
		local function conferir(alvos: { Instance })
			for _, alvo in alvos do
				if alvo:GetAttribute(Desempenho.FEITO) == nil then
					error(`{alvo:GetFullName()} sem blocos: rode Desempenho.aplicarNoMapa()`, 0)
				end
			end
		end
		local predios, ruas = workspace:FindFirstChild("Predios"), workspace:FindFirstChild("Ruas")
		for _, distrito in if predios then predios:GetChildren() else {} do
			conferir(distrito:GetChildren())
		end
		conferir(if ruas then ruas:GetChildren() else {})
	end)
end
