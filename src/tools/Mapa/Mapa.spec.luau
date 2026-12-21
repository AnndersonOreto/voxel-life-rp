--!strict
-- Testes da ferramenta do mapa feito à mão (VOX-115): trava, aparência, exportar e importar.
-- Usam um Workspace e um terreno de imitação; o terreno de verdade só é lido (um pedaço
-- pequeno, para ter um TerrainRegion real).

local Mapa = require(script.Parent)

-- Terreno de imitação: guarda o que mudou e copia um pedaço pequeno do terreno real.
local function terrenoFalso(parent: Instance): any
	local cores = {}
	local t = {
		Parent = parent,
		MaxExtents = Region3int16.new(Vector3int16.new(-8, -8, -8), Vector3int16.new(8, 8, 8)),
		WaterColor = Color3.fromRGB(63, 118, 228),
		WaterTransparency = 0.6,
		WaterReflectance = 0.4,
		WaterWaveSize = 0.15,
		WaterWaveSpeed = 8,
		Decoration = true,
		limpo = false,
		colado = nil :: any,
	}
	function t.GetMaterialColor(_self: any, material: Enum.Material): Color3
		if material == Enum.Material.Air then
			error("não é material de terreno")
		end
		return cores[material] or Color3.fromRGB(10, 20, 30)
	end
	function t.SetMaterialColor(_self: any, material: Enum.Material, cor: Color3)
		cores[material] = cor
	end
	function t.CopyRegion(_self: any, regiao: Region3int16): TerrainRegion
		return workspace.Terrain:CopyRegion(regiao)
	end
	function t.Clear(self: any)
		self.limpo = true
	end
	function t.PasteRegion(self: any, regiao: TerrainRegion, canto: Vector3int16, vazios: boolean)
		self.colado = { regiao = regiao, canto = canto, vazios = vazios }
	end
	return t
end

local function alvoFalso(): (Mapa.Alvo, Folder)
	local ws = Instance.new("Folder")
	ws.Name = "WorkspaceFalso"
	local storage = Instance.new("Folder")
	storage.Name = "ServerStorageFalso"
	local alvo: Mapa.Alvo = { workspace = ws, terrain = terrenoFalso(ws), storage = storage, placeId = 123 }
	return alvo, storage
end

local function peca(nome: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Parent = parent
	return p
end

return function(t)
	local expect = t.expect

	t.test("trava: marcar, conferir e tirar", function()
		local ws = Instance.new("Folder")
		expect.falsy(Mapa.retocado(ws))
		Mapa.marcarRetocado(true, ws)
		expect.truthy(Mapa.retocado(ws))
		expect.truthy(ws:GetAttribute(Mapa.ATRIBUTO .. "Em") ~= nil)
		Mapa.marcarRetocado(false, ws)
		expect.falsy(Mapa.retocado(ws))
		expect.equal(ws:GetAttribute(Mapa.ATRIBUTO .. "Em"), nil)
	end)

	t.test("o gerador da ilha recusa um mapa retocado", function()
		local Ilha = require(script.Parent.Parent.Ilha)
		local ws = Instance.new("Folder")
		Mapa.marcarRetocado(true, ws)
		local ok, erro = pcall(Ilha.gerar, { terrain = { Parent = ws } :: any })
		expect.falsy(ok)
		expect.truthy(string.find(tostring(erro), "retocado", 1, true) ~= nil)
		expect.truthy(string.find(tostring(erro), "forcar", 1, true) ~= nil)
	end)

	t.test("aparência: lê e aplica cores, água e tufos", function()
		local alvo = alvoFalso()
		local origem = alvo.terrain
		origem:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(121, 192, 90))
		local ap = Mapa.lerAparencia(origem)
		expect.equal(ap.cores.Grass, "79c05a")
		expect.equal(ap.cores.Air, nil)
		expect.equal(ap.agua.ondas, 0.15)

		local destino = terrenoFalso(Instance.new("Folder"))
		destino.Decoration = false
		destino.WaterWaveSize = 1
		Mapa.aplicarAparencia(destino, ap)
		expect.equal(destino:GetMaterialColor(Enum.Material.Grass), Color3.fromHex("79c05a"))
		expect.equal(destino.WaterWaveSize, 0.15)
		expect.truthy(destino.Decoration)
	end)

	t.test("exportar: terreno, Workspace sem câmera e atributos", function()
		local alvo, storage = alvoFalso()
		peca("Predio", alvo.workspace)
		local marcadores = Instance.new("Folder")
		marcadores.Name = "Marcadores"
		marcadores.Parent = alvo.workspace
		Instance.new("Camera").Parent = alvo.workspace
		local temporaria = peca("Temporaria", alvo.workspace)
		temporaria.Archivable = false
		Mapa.marcarRetocado(true, alvo.workspace)

		local modelo = Mapa.exportar(alvo)
		expect.equal(modelo.Parent, storage)
		expect.equal(string.sub(modelo.Name, 1, #Mapa.PREFIXO), Mapa.PREFIXO)
		local regiao = modelo:FindFirstChild("Terreno")
		expect.truthy(regiao and regiao:IsA("TerrainRegion"))
		local pasta = modelo:FindFirstChild("Workspace") :: Folder
		expect.truthy(pasta:FindFirstChild("Predio") ~= nil)
		expect.truthy(pasta:FindFirstChild("Marcadores") ~= nil)
		expect.equal(pasta:FindFirstChildWhichIsA("Camera"), nil)
		expect.equal(pasta:FindFirstChild("Temporaria"), nil)
		expect.equal(modelo:GetAttribute("Origem"), 123)
		expect.equal(modelo:GetAttribute("Canto"), Vector3.new(-8, -8, -8))
		expect.truthy(modelo:GetAttribute("Retocado"))
		local aparencia = modelo:FindFirstChild("Aparencia")
		expect.truthy(aparencia and aparencia:IsA("StringValue") and #aparencia.Value > 50)
		expect.deepEqual(Mapa.copias(storage), { modelo })
	end)

	t.test("importar: sem confirmar, não mexe em nada", function()
		local origem = alvoFalso()
		peca("Novo", origem.workspace)
		local modelo = Mapa.exportar(origem)

		local destino, storage = alvoFalso()
		peca("Antigo", destino.workspace)
		modelo.Parent = storage
		expect.falsy(Mapa.importar({ alvo = destino }))
		expect.falsy(destino.terrain.limpo)
		expect.truthy(destino.workspace:FindFirstChild("Antigo") ~= nil)
		expect.equal(modelo.Parent, storage)
	end)

	t.test("importar: troca terreno, aparência e Workspace e apaga a cópia", function()
		local origem = alvoFalso()
		peca("Novo", origem.workspace)
		origem.terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(125, 125, 125))
		Mapa.marcarRetocado(true, origem.workspace)
		local modelo = Mapa.exportar(origem)

		local destino, storage = alvoFalso()
		peca("Antigo", destino.workspace)
		local camera = Instance.new("Camera")
		camera.Parent = destino.workspace
		modelo.Parent = storage

		expect.truthy(Mapa.importar({ alvo = destino, confirmar = true }))
		expect.truthy(destino.terrain.limpo)
		local colado = destino.terrain.colado
		expect.truthy(colado ~= nil)
		expect.truthy(colado.regiao:IsA("TerrainRegion"))
		expect.equal(colado.canto, Vector3int16.new(-8, -8, -8))
		expect.truthy(colado.vazios)
		expect.equal(destino.terrain:GetMaterialColor(Enum.Material.Rock), Color3.fromRGB(125, 125, 125))
		expect.equal(destino.workspace:FindFirstChild("Antigo"), nil)
		expect.truthy(destino.workspace:FindFirstChild("Novo") ~= nil)
		expect.equal(camera.Parent, destino.workspace) -- a câmera fica
		expect.truthy(Mapa.retocado(destino.workspace))
		expect.equal(modelo.Parent, nil)
		expect.equal(#Mapa.copias(storage), 0)
	end)

	t.test("importar: recusa sem cópia ou com cópia inválida", function()
		local destino, storage = alvoFalso()
		local ok = pcall(Mapa.importar, { alvo = destino, confirmar = true })
		expect.falsy(ok)
		local falso = Instance.new("Model")
		falso.Name = Mapa.PREFIXO .. "falso"
		falso.Parent = storage
		local ok2, erro = pcall(Mapa.importar, { alvo = destino, confirmar = true })
		expect.falsy(ok2)
		expect.truthy(string.find(tostring(erro), "não é uma cópia", 1, true) ~= nil)
		expect.falsy(destino.terrain.limpo)
	end)

	t.test("limpar: tira só as cópias", function()
		local storage = Instance.new("Folder")
		local a = Instance.new("Model")
		a.Name = Mapa.PREFIXO .. "2026-12-20_1000"
		a.Parent = storage
		local b = Instance.new("Model")
		b.Name = Mapa.PREFIXO .. "2026-12-21_1000"
		b.Parent = storage
		local outro = Instance.new("Folder")
		outro.Name = "Tests"
		outro.Parent = storage
		expect.deepEqual(Mapa.copias(storage), { b, a }) -- a mais nova primeiro
		expect.equal(Mapa.limpar(storage), 2)
		expect.equal(outro.Parent, storage)
	end)
end
