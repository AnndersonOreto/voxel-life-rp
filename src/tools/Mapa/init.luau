--!strict
-- Mapa feito à mão (VOX-115): trava do gerador, cópia de segurança e envio da DEV para a
-- oficial. Depois dos retoques à mão, o mapa de verdade é o que está salvo no lugar Cidade
-- da DEV, e não o gerador da ilha.
--
-- No Studio, no lugar Cidade, SEM dar Play, na barra de comandos:
--   local Mapa = require(game.ServerStorage.Ferramentas.Mapa)
--   Mapa.marcarRetocado()            -- trava o gerador: Ilha.gerar() passa a recusar
--   Mapa.exportar()                  -- cria a cópia em ServerStorage e a seleciona;
--                                    -- botão direito nela → Save to File… (.rbxm)
--   Mapa.limpar()                    -- tira as cópias de ServerStorage (não salve o lugar com elas)
--   Mapa.importar()                  -- no outro lugar, depois de Insert from File: mostra o que
--   Mapa.importar({ confirmar = true }) -- vai trocar e, confirmado, troca o mapa pelo da cópia
--
-- A cópia leva o terreno inteiro (TerrainRegion), as cores do terreno e da água, os tufos
-- de grama e tudo o que está no Workspace (construções, vegetação, Marcadores, spawn),
-- menos a câmera e os personagens. Guia em src/tools/README.md.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Mapa = {}

Mapa.ATRIBUTO = "MapaRetocado" -- atributo do Workspace que trava o gerador
Mapa.PREFIXO = "MapaCopia_" -- nome das cópias em ServerStorage
Mapa.IGNORAR = { Terrain = true, Camera = true } -- classes do Workspace que não vão na cópia

-- Onde a ferramenta trabalha. Os testes trocam por imitações.
export type Alvo = {
	workspace: Instance,
	terrain: any,
	storage: Instance,
	placeId: number,
}

export type Aparencia = {
	cores: { [string]: string },
	agua: { cor: string, transparencia: number, reflexo: number, ondas: number, velocidade: number },
	decoracao: boolean,
}

local function alvoPadrao(alvo: Alvo?): Alvo
	if alvo then
		return alvo
	end
	return {
		workspace = workspace,
		terrain = workspace.Terrain,
		storage = game:GetService("ServerStorage"),
		placeId = game.PlaceId,
	}
end

-- Coisas do Workspace que vão na cópia (e que a importação troca).
local function entraNaCopia(filho: Instance): boolean
	if Mapa.IGNORAR[filho.ClassName] then
		return false
	end
	if filho:IsA("Model") and Players:GetPlayerFromCharacter(filho) then
		return false
	end
	return true
end

-- Trava ----------------------------------------------------------------------------------

function Mapa.retocado(ws: Instance?): boolean
	return (ws or workspace):GetAttribute(Mapa.ATRIBUTO) == true
end

-- Marca o mapa como retocado à mão (trava o gerador). Mapa.marcarRetocado(false) destrava.
function Mapa.marcarRetocado(ligar: boolean?, ws: Instance?)
	local w = ws or workspace
	if ligar == false then
		w:SetAttribute(Mapa.ATRIBUTO, nil)
		w:SetAttribute(Mapa.ATRIBUTO .. "Em", nil)
		print("[Mapa] trava tirada: Ilha.gerar() pode apagar o terreno de novo. Salve o lugar.")
		return
	end
	w:SetAttribute(Mapa.ATRIBUTO, true)
	w:SetAttribute(Mapa.ATRIBUTO .. "Em", os.date("!%Y-%m-%d"))
	print("[Mapa] mapa marcado como retocado à mão: Ilha.gerar() vai recusar. Salve o lugar.")
end

-- Aparência do terreno (fica fora do TerrainRegion) --------------------------------------

-- Cores dos materiais, água e tufos de grama. (Se um dia usarmos Terrain:SetMaterialSlot,
-- os slots também precisam entrar aqui.)
function Mapa.lerAparencia(terrain: any): Aparencia
	local cores = {}
	for _, material in Enum.Material:GetEnumItems() do
		local ok, cor = pcall(terrain.GetMaterialColor, terrain, material)
		if ok and typeof(cor) == "Color3" then
			cores[material.Name] = cor:ToHex()
		end
	end
	return {
		cores = cores,
		agua = {
			cor = terrain.WaterColor:ToHex(),
			transparencia = terrain.WaterTransparency,
			reflexo = terrain.WaterReflectance,
			ondas = terrain.WaterWaveSize,
			velocidade = terrain.WaterWaveSpeed,
		},
		decoracao = terrain.Decoration,
	}
end

function Mapa.aplicarAparencia(terrain: any, ap: Aparencia)
	for nome, hex in ap.cores do
		local material = (Enum.Material :: any)[nome]
		if material then
			pcall(terrain.SetMaterialColor, terrain, material, Color3.fromHex(hex))
		end
	end
	terrain.WaterColor = Color3.fromHex(ap.agua.cor)
	terrain.WaterTransparency = ap.agua.transparencia
	terrain.WaterReflectance = ap.agua.reflexo
	terrain.WaterWaveSize = ap.agua.ondas
	terrain.WaterWaveSpeed = ap.agua.velocidade
	terrain.Decoration = ap.decoracao
end

-- Exportar -------------------------------------------------------------------------------

-- Cria a cópia do mapa em ServerStorage e a seleciona. Devolve o modelo.
function Mapa.exportar(alvo: Alvo?): Model
	local a = alvoPadrao(alvo)
	local inicio = os.clock()
	local data = os.date("!%Y-%m-%d_%H%M")
	local modelo = Instance.new("Model")
	modelo.Name = Mapa.PREFIXO .. data

	local extensao = a.terrain.MaxExtents
	local regiao = a.terrain:CopyRegion(extensao)
	regiao.Name = "Terreno"
	regiao.Parent = modelo

	local pasta = Instance.new("Folder")
	pasta.Name = "Workspace"
	pasta.Parent = modelo
	local copiados, pulados = 0, {}
	for _, filho in a.workspace:GetChildren() do
		if not entraNaCopia(filho) then
			continue
		end
		if filho.Archivable then
			filho:Clone().Parent = pasta
			copiados += 1
		else
			table.insert(pulados, filho.Name)
		end
	end

	local canto = extensao.Min
	modelo:SetAttribute("Origem", a.placeId)
	modelo:SetAttribute("Data", data)
	modelo:SetAttribute("Canto", Vector3.new(canto.X, canto.Y, canto.Z))
	-- Texto longo vai num StringValue (atributos de texto têm limite de 50 caracteres).
	local aparencia = Instance.new("StringValue")
	aparencia.Name = "Aparencia"
	aparencia.Value = HttpService:JSONEncode(Mapa.lerAparencia(a.terrain))
	aparencia.Parent = modelo
	modelo:SetAttribute("Retocado", Mapa.retocado(a.workspace))
	modelo.Parent = a.storage

	pcall(function()
		game:GetService("Selection"):Set({ modelo })
	end)
	print(
		string.format(
			"[Mapa] cópia %s criada em %s (%d objetos do Workspace, %.1fs).",
			modelo.Name,
			a.storage.Name,
			copiados,
			os.clock() - inicio
		)
	)
	if #pulados > 0 then
		warn("[Mapa] ficaram de fora (Archivable desligado): " .. table.concat(pulados, ", "))
	end
	print("[Mapa] Agora: botão direito na cópia → Save to File… e salve na pasta de cópias do mapa.")
	print("[Mapa] Depois: Mapa.limpar() para tirar a cópia daqui (não salve o lugar com ela).")
	return modelo
end

-- Cópias em ServerStorage, da mais nova para a mais velha.
function Mapa.copias(storage: Instance?): { Model }
	local lista: { Model } = {}
	for _, filho in (storage or game:GetService("ServerStorage")):GetChildren() do
		if filho:IsA("Model") and string.sub(filho.Name, 1, #Mapa.PREFIXO) == Mapa.PREFIXO then
			table.insert(lista, filho)
		end
	end
	table.sort(lista, function(x, y)
		return x.Name > y.Name
	end)
	return lista
end

-- Tira as cópias de ServerStorage. Devolve quantas tirou.
function Mapa.limpar(storage: Instance?): number
	local lista = Mapa.copias(storage)
	for _, modelo in lista do
		modelo:Destroy()
	end
	print(string.format("[Mapa] %d cópia(s) tirada(s) de ServerStorage.", #lista))
	return #lista
end

-- Importar -------------------------------------------------------------------------------

export type OpcoesImportar = {
	confirmar: boolean?, -- sem isso, só mostra o que vai fazer
	modelo: Model?, -- a cópia; o padrão é a mais nova em ServerStorage
	manter: boolean?, -- não apaga a cópia de ServerStorage depois de importar
	alvo: Alvo?,
}

-- Troca o terreno e o Workspace do lugar pelos da cópia. Devolve true se trocou.
function Mapa.importar(opcoes: OpcoesImportar?): boolean
	local opts = opcoes or {}
	local a = alvoPadrao(opts.alvo)
	local modelo = opts.modelo or Mapa.copias(a.storage)[1]
	if not modelo then
		error("[Mapa] nenhuma cópia em ServerStorage. Use Insert from File… com o arquivo .rbxm primeiro.", 0)
	end
	local regiao = modelo:FindFirstChild("Terreno")
	local pasta = modelo:FindFirstChild("Workspace")
	local canto = modelo:GetAttribute("Canto")
	local aparencia = modelo:FindFirstChild("Aparencia")
	if
		not (regiao and regiao:IsA("TerrainRegion"))
		or not (pasta and pasta:IsA("Folder"))
		or typeof(canto) ~= "Vector3"
		or not (aparencia and aparencia:IsA("StringValue"))
	then
		error("[Mapa] " .. modelo.Name .. " não é uma cópia de mapa válida (feita com Mapa.exportar).", 0)
	end

	local atuais = {}
	for _, filho in a.workspace:GetChildren() do
		if entraNaCopia(filho) then
			table.insert(atuais, filho)
		end
	end
	local novos = pasta:GetChildren()
	if not opts.confirmar then
		print(
			string.format(
				"[Mapa] Vai APAGAR o terreno e %d objeto(s) do Workspace deste lugar (%d) e colocar os da cópia %s (lugar %s, com %d objeto(s)).",
				#atuais,
				a.placeId,
				modelo.Name,
				tostring(modelo:GetAttribute("Origem")),
				#novos
			)
		)
		print(
			"[Mapa] Salve o lugar antes (para voltar pelo histórico de versões). Depois: Mapa.importar({ confirmar = true })"
		)
		return false
	end

	local inicio = os.clock()
	a.terrain:Clear()
	a.terrain:PasteRegion(regiao, Vector3int16.new(canto.X, canto.Y, canto.Z), true)
	Mapa.aplicarAparencia(a.terrain, HttpService:JSONDecode((aparencia :: StringValue).Value))
	for _, filho in atuais do
		filho:Destroy()
	end
	for _, filho in novos do
		filho:Clone().Parent = a.workspace
	end
	if modelo:GetAttribute("Retocado") == true then
		Mapa.marcarRetocado(true, a.workspace)
	end
	if not opts.manter then
		modelo:Destroy()
	end
	print(
		string.format(
			"[Mapa] mapa importado da cópia %s em %.1fs (%d objetos). Confira e salve o lugar.",
			tostring(modelo:GetAttribute("Data")),
			os.clock() - inicio,
			#novos
		)
	)
	return true
end

return Mapa
