--!strict
-- Testes da Favela (VOX-28): vielas subíveis e ligadas, casas fora da pista e sem se encavalar,
-- todas as casas e a base da facção alcançadas a pé, e carro passando nas ruas.

local Workspace = game:GetService("Workspace")

local Andar = require(script.Parent.Andar)
local Base = require(script.Parent.FavelaBase)
local Casa = require(script.Parent.FavelaCasa)
local Favela = require(script.Parent.Favela)
local Mapa = require(script.Parent.FavelaMapa)

-- A Favela está em coordenadas do mundo: usa a que está no mapa ou, sem ela, monta uma.
local function comFavela(faz: () -> ())
	local pasta = Workspace:FindFirstChild("Predios")
	local montadas: { Model } = {}
	for id, construir in { favela = Favela.construir, ["base-da-faccao"] = Base.construir } do
		if not (pasta and pasta:FindFirstChild(id, true)) then
			local m = Instance.new("Model")
			construir(m, CFrame.identity)
			m.Parent = Workspace
			table.insert(montadas, m)
		end
	end
	local ok, erro = pcall(faz)
	for _, m in montadas do
		m:Destroy()
	end
	if not ok then
		error(erro, 0)
	end
end

return function(t)
	local expect = t.expect

	t.test("favela: ruas de carro com até 23% de subida, mais estreitas que as da cidade", function()
		for _, via in Mapa.vias() do
			expect.truthy(via.largura <= 15)
			if via.tipo ~= "rua" then
				continue
			end
			for i = 2, #via.am do
				local a, b = via.am[i - 1], via.am[i]
				local sobe = math.abs(b.y - a.y) / (b.s - a.s)
				if sobe > 0.23 then
					error(`{via.nome}: {math.round(sobe * 100)}% em {math.round(a.x)}, {math.round(a.z)}`)
				end
			end
		end
	end)

	t.test("favela: casas fora das vielas, sem se encavalar e com a porta na altura da rua", function()
		local casas = Mapa.casas()
		expect.truthy(#casas >= 80)
		for _, c in casas do
			local cf = Mapa.cf(c)
			for _, q in { { -0.5, -0.5 }, { 0, -0.5 }, { 0.5, -0.5 }, { 0.5, 0.5 }, { 0, 0.5 }, { -0.5, 0.5 } } do
				local p = cf * Vector3.new(q[1] * c.largura, 0, q[2] * c.fundo)
				if (Mapa.beira(p.X, p.Z)) < 0 then
					error(`casa {c.n} em cima da viela`)
				end
				for _, outra in casas do
					local lx, lz = Mapa.naCasa(outra, p.X, p.Z)
					if
						outra.n ~= c.n
						and math.abs(lx) < outra.largura / 2 - 0.1
						and math.abs(lz) < outra.fundo / 2 - 0.1
					then
						error(`casa {c.n} dentro da casa {outra.n}`)
					end
				end
			end
			expect.truthy(math.abs(Casa.soleira(c, Casa.porta(c))) < 3)
		end
	end)

	t.test("favela: a pé, do começo da rua a todas as vielas, ao farol e à sala do Chefe", function()
		comFavela(function()
			local alvos = Base.lugares()
			for nome, p in Favela.lugares() do
				if not string.find(nome, "^casa_") then
					alvos[nome] = p
				end
			end
			local perdidos =
				Andar.perdidos(CFrame.identity, Vector3.new(752, 12.7, -464), alvos, { 745, 1250, -880, -400 })
			expect.equal(table.concat(perdidos, ", "), "")
		end)
	end)

	t.test("favela: dá para entrar em todas as casas e subir até o último andar", function()
		comFavela(function()
			local ruins: { string } = {}
			for _, c in Mapa.casas() do
				local x = Casa.porta(c)
				local alvos = {}
				for i = 1, c.andares do
					alvos[`{c.n}/{i}`] = Vector3.new(0, (i - 1) * Casa.ALTO, 0)
				end
				local w, d = c.largura / 2, c.fundo / 2
				local inicio = Vector3.new(x, Casa.soleira(c, x), -d - 4)
				for _, nome in Andar.perdidos(Mapa.cf(c), inicio, alvos, { -w - 1, w + 1, -d - 6, d + 1 }) do
					table.insert(ruins, nome)
				end
			end
			expect.equal(table.concat(ruins, ", "), "")
		end)
	end)

	t.test("favela: a pista das ruas não tem degrau que segure um carro", function()
		comFavela(function()
			local raio = RaycastParams.new()
			raio.RespectCanCollide = true
			for _, via in Mapa.vias() do
				if via.tipo ~= "rua" then
					continue
				end
				for _, lado in { -3, 0, 3 } do
					local antes: number? = nil
					for i = 1, #via.am - 1 do
						local a, b = via.am[i], via.am[i + 1]
						for k = 0, 2 do
							local x = a.x + (b.x - a.x) * k / 3 + a.hz * lado
							local z = a.z + (b.z - a.z) * k / 3 - a.hx * lado
							local bate = Workspace:Raycast(Vector3.new(x, a.y + 5, z), Vector3.new(0, -12, 0), raio)
							local y = if bate then bate.Position.Y else -99
							if antes and math.abs(y - antes) > 0.8 then
								error(`{via.nome}: degrau de {y - antes} em {math.round(x)}, {math.round(z)}`)
							end
							antes = y
						end
					end
				end
			end
		end)
	end)

	t.test("favela: nada fica no ar: muros, calçadinhas e pisos descem até a terra", function()
		local pasta = Workspace:FindFirstChild("Predios")
		local favela = pasta and pasta:FindFirstChild("favela", true)
		if not favela then
			return -- sem a Favela no mapa, o terreno não é o dela
		end
		local raio = RaycastParams.new()
		raio.FilterType = Enum.RaycastFilterType.Include
		raio.FilterDescendantsInstances = { Workspace.Terrain }
		local nomes = { Canto = true, Calcadinha = true, Embasamento = true, Muro = true, Pilar = true }
		local ruins: { string } = {}
		for _, p in favela:GetDescendants() do
			if not (p:IsA("BasePart") and nomes[p.Name]) then
				continue
			end
			local m = p.Size / 2
			for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
				local w = p.CFrame * Vector3.new(q[1] * m.X, -m.Y, q[2] * m.Z)
				local bate = Workspace:Raycast(Vector3.new(w.X, 200, w.Z), Vector3.new(0, -260, 0), raio)
				if not bate or w.Y > bate.Position.Y + 0.1 then
					table.insert(ruins, `{p.Name} em {math.round(w.X)}, {math.round(w.Y)}, {math.round(w.Z)}`)
					break
				end
			end
		end
		expect.equal(table.concat(ruins, "; "), "")
	end)

	t.test("favela: as ruas têm passagem para carro", function()
		comFavela(function()
			local filtro = OverlapParams.new()
			filtro.RespectCanCollide = true
			for _, via in Mapa.vias() do
				if via.tipo ~= "rua" then
					continue
				end
				for i = 2, #via.am - 2 do
					local a, b = via.am[i], via.am[i + 1]
					local de, ate = Vector3.new(a.x, a.y, a.z), Vector3.new(b.x, b.y, b.z)
					local cf = CFrame.lookAt(de, ate) * CFrame.new(0, 3.9, 0)
					for _, p in Workspace:GetPartBoundsInBox(cf, Vector3.new(7, 5, 3), filtro) do
						if not p:IsA("Terrain") and not p:FindFirstAncestor("Vielas") then
							error(`{via.nome}: {p:GetFullName()} no caminho do carro, em {de}`)
						end
					end
				end
			end
		end)
	end)
end
