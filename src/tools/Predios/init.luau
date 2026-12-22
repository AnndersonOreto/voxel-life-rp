--!strict
-- Gerador dos prédios (VOX-29): constrói, em cada lote do mapa (Workspace.Lotes), o prédio
-- dele. Lote com planta própria (Predios.PLANTAS) ganha o prédio com interior; lote do tipo
-- "fachada" ganha um prédio de fachada, sempre o mesmo para o mesmo lote.
--
--   local Predios = require(game.ServerStorage.Ferramentas.Predios)
--   Predios.gerar({ ids = { "banco", "fachada-9" } })   -- só estes lotes
--   Predios.gerar({ ids = { "banco" }, refazer = true }) -- constrói de novo
--
-- Fica em Workspace.Predios/<distrito>/<id>. Prédio que já existe não é tocado (retoques à
-- mão ficam), a não ser com refazer = true. A placa do lote construído fica invisível.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Banco = require(script.Banco)
local Fachada = require(script.Fachada)
local Lotes = require(script.Parent.Lotes)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local Predios = {}

Predios.PASTA = "Predios"

-- Prédios com planta própria: função(modelo, cf do meio do lote no piso da calçada, fundo).
Predios.PLANTAS = {
	banco = Banco.construir,
} :: { [string]: (Model, CFrame, number) -> () }

export type Opcoes = { ids: { string }?, refazer: boolean?, raiz: Instance? }

-- Número fixo a partir do id do lote.
function Predios.semente(id: string): number
	local n = 7
	for i = 1, #id do
		n = (n * 31 + string.byte(id, i)) % 2147483647
	end
	return n
end

-- Altura da calçada na frente do lote (sem calçada por perto: o chão do lote).
local function piso(lote: Lotes.Lote): number
	local ruas = workspace:FindFirstChild("Ruas")
	if ruas then
		local filtro = RaycastParams.new()
		filtro.FilterType = Enum.RaycastFilterType.Include
		filtro.FilterDescendantsInstances = { ruas }
		local de = (lote.cf * CFrame.new(0, 40, -lote.fundo / 2 - 7)).Position
		local r = workspace:Raycast(de, Vector3.new(0, -80, 0), filtro)
		if r and math.abs(r.Position.Y - lote.cf.Position.Y) < 6 then
			return r.Position.Y
		end
	end
	return lote.cf.Position.Y + 0.6
end

-- O ponto (no chão) fica dentro de algum outro lote?
local function ocupado(p: Vector3, lote: Lotes.Lote, lotes: { Lotes.Lote }): boolean
	for _, outro in lotes do
		if outro.id ~= lote.id and not outro.area and Lotes.distancia(outro, p.X, p.Z) <= 0 then
			return true
		end
	end
	return false
end

-- Lado do lote sem vizinho encostado (dá para abrir janelas).
function Predios.livre(lote: Lotes.Lote, lotes: { Lotes.Lote }, dx: number, dz: number): boolean
	for _, t in { -0.35, 0, 0.35 } do
		local p = lote.cf
			* CFrame.new(
				dx * (lote.largura / 2 + 3) + math.abs(dz) * t * lote.largura,
				0,
				dz * (lote.fundo / 2 + 3) + math.abs(dx) * t * lote.fundo
			)
		if ocupado(p.Position, lote, lotes) then
			return false
		end
	end
	return true
end

-- Troca a grama debaixo do prédio por concreto (só o material, o chão não muda de altura):
-- senão os tufos furam o piso.
local function tirarGrama(lote: Lotes.Lote, y: number)
	local cf = CFrame.new(0, y - lote.cf.Position.Y - 1, 0) * lote.cf
	local tamanho = Vector3.new(lote.largura + 8, 16, lote.fundo + 8)
	local meio = cf.Position
	local meia = (cf - meio):VectorToWorldSpace(tamanho / 2)
	local outra = (cf - meio):VectorToWorldSpace(Vector3.new(-tamanho.X, tamanho.Y, tamanho.Z) / 2)
	local ext = Vector3.new(
		math.max(math.abs(meia.X), math.abs(outra.X)),
		tamanho.Y / 2,
		math.max(math.abs(meia.Z), math.abs(outra.Z))
	)
	local regiao = Region3.new(meio - ext, meio + ext):ExpandToGrid(4)
	local materiais, cheio = workspace.Terrain:ReadVoxels(regiao, 4)
	local canto = regiao.CFrame.Position - regiao.Size / 2
	local n = materiais.Size
	for i = 1, n.X do
		for k = 1, n.Y do
			local linha = materiais[i][k]
			for m = 1, n.Z do
				if linha[m] == Enum.Material.Grass or linha[m] == Enum.Material.LeafyGrass then
					local rel = cf:PointToObjectSpace(canto + Vector3.new(i - 0.5, k - 0.5, m - 0.5) * 4)
					if math.abs(rel.X) <= tamanho.X / 2 and math.abs(rel.Z) <= tamanho.Z / 2 then
						linha[m] = Enum.Material.Concrete
					end
				end
			end
		end
	end
	workspace.Terrain:WriteVoxels(regiao, 4, materiais, cheio)
end

local function filha(pai: Instance, nome: string): Instance
	local f = pai:FindFirstChild(nome)
	if not f then
		f = Instance.new("Folder")
		f.Name = nome
		f.Parent = pai
	end
	return f :: Instance
end

-- Monta o prédio de um lote (sem pôr no lugar). nil = lote sem planta.
function Predios.montar(lote: Lotes.Lote, lotes: { Lotes.Lote }, y: number): Model?
	local planta = Predios.PLANTAS[lote.id]
	if not planta and lote.tipo ~= "fachada" then
		return nil
	end
	local modelo = Instance.new("Model")
	modelo.Name = lote.id
	modelo:SetAttribute("Lote", lote.id)
	modelo:SetAttribute("Nome", lote.nome)
	local pos = lote.cf.Position
	local cf = CFrame.new(0, y - pos.Y, 0) * lote.cf
	if planta then
		planta(modelo, cf, lote.fundo)
	else
		Fachada.construir(modelo, cf, {
			largura = lote.largura,
			fundo = lote.fundo,
			semente = Predios.semente(lote.id),
			esquerda = Predios.livre(lote, lotes, -1, 0),
			direita = Predios.livre(lote, lotes, 1, 0),
			fundos = Predios.livre(lote, lotes, 0, 1),
		})
	end
	-- calçamento até a calçada da rua, para não sobrar grama entre os prédios
	local chao = Instance.new("Part")
	chao.Name = "Calcamento"
	chao.Anchored = true
	chao.Size = Vector3.new(lote.largura + 5, 3, lote.fundo + 6)
	-- alturas um pouco diferentes: placas vizinhas não piscam uma na outra
	chao.CFrame = cf * CFrame.new(0, -1.55 - (Predios.semente(lote.id) % 7) * 0.01, -1)
	chao.Color = Style.World.cinzaClaro
	chao.Material = Style.Material.sidewalk
	chao.TopSurface = Enum.SurfaceType.Smooth
	chao.Parent = modelo
	return modelo
end

function Predios.gerar(opcoes: Opcoes?): number
	local opts = opcoes or {}
	local lotes = Lotes.ler()
	local raiz = opts.raiz or filha(workspace, Predios.PASTA)
	local quais: { [string]: boolean }? = nil
	if opts.ids then
		local t: { [string]: boolean } = {}
		for _, id in opts.ids do
			t[id] = true
		end
		quais = t
	end
	local feitos, mantidos, pecas = 0, 0, 0
	for _, lote in lotes do
		if quais and not quais[lote.id] then
			continue
		end
		local pasta = filha(raiz, lote.distrito)
		local velho = pasta:FindFirstChild(lote.id)
		if velho and not opts.refazer then
			mantidos += 1
			continue
		end
		local y = piso(lote)
		local modelo = Predios.montar(lote, lotes, y)
		if not modelo then
			continue
		end
		if velho then
			velho:Destroy()
		end
		modelo.Parent = pasta
		tirarGrama(lote, y)
		feitos += 1
		pecas += #modelo:GetDescendants()
		Lotes.esconder(lote.id, true)
		if feitos % 5 == 0 then
			task.wait()
		end
	end
	print(string.format("[Predios] %d construídos (%d objetos), %d mantidos", feitos, pecas, mantidos))
	return feitos
end

return Predios
