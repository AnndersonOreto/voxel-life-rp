--!strict
-- Desempenho do mapa (VOX-24): prepara os prédios e as ruas para o SLIM, a versão leve que o
-- Roblox gera na nuvem e mostra no lugar do modelo quando ele está longe (só forma e cor).
--
--   local Desempenho = require(game.ServerStorage.Ferramentas.Desempenho)
--   Desempenho.aplicarNoMapa()                          -- prédios e ruas que ainda não têm
--   Desempenho.aplicar(workspace.Predios.Centro.banco)  -- um só
--   Desempenho.desfazer(workspace.Predios.Centro.banco) -- volta aos grupos do gerador
--
-- O SLIM junta tudo o que está dentro de um modelo e não aceita peça que muda durante o jogo.
-- Por isso, em cada prédio:
--   1. o que muda (portas, luzes da noite, elevador, pontos…) vai para o modelo "Vivo";
--   2. o resto é dividido em blocos de vizinhos, do tamanho de um quarteirão, com SLIM ligado.
-- Os letreiros também param de ser desenhados na distância em que já não dá para ler.
-- Nenhuma peça é criada, apagada ou movida de lugar: só muda o modelo em que ela está.

local CollectionService = game:GetService("CollectionService")

local Desempenho = {}

Desempenho.VIVO = "Vivo"
Desempenho.BLOCO = "Bloco"
Desempenho.FEITO = "Blocos" -- atributo: quantos blocos o modelo tem
Desempenho.ORIGEM = "Origem" -- atributo: liga o grupo em "Vivo" ao grupo de onde saiu
Desempenho.LADO = 384 -- lado da quadrícula que junta os vizinhos
Desempenho.MAIOR = 384 -- um grupo até este tamanho não é dividido
Desempenho.MENOR = 40 -- menor que isso, de longe nem se nota: fica sem SLIM
Desempenho.PECAS = 6000 -- máximo de peças num bloco

-- Etiquetas do que os scripts mudam durante o jogo.
Desempenho.ETIQUETAS = {
	"BarreiraDoTrilho",
	"Elevador",
	"EstacaoDeTrem",
	"LuzNoturna",
	"LuzSequencial",
	"PainelDaProfissao",
	"PontoDoPredio",
	"PonteLevadica",
	"Porta",
	"VoxelJailCell",
}

export type Contagem = { blocos: number, vivos: number, pecas: number }
type Unidade = { item: Instance, posicao: Vector3, pecas: number }

local vivas: { [string]: boolean } = {}
for _, etiqueta in Desempenho.ETIQUETAS do
	vivas[etiqueta] = true
end

function Desempenho.ehVivo(item: Instance): boolean
	for _, etiqueta in CollectionService:GetTags(item) do
		if vivas[etiqueta] then
			return true
		end
	end
	return item:IsA("SpawnLocation") or item:FindFirstChildWhichIsA("ParticleEmitter") ~= nil
end

local function contar(item: Instance): number
	local n = if item:IsA("BasePart") then 1 else 0
	for _, d in item:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local function novo(nome: string, pai: Instance?): Model
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = pai
	return m
end

-- Tira de `raiz` o que é vivo. Cada grupo de origem continua junto: as duas folhas de uma porta
-- se acham por estarem no mesmo modelo.
local function separarVivos(raiz: Instance): number
	local grupos: { { pai: Instance, itens: { Instance } } } = {}
	local total = 0
	local function procurar(pai: Instance)
		local itens: { Instance } = {}
		for _, item in pai:GetChildren() do
			if Desempenho.ehVivo(item) then
				table.insert(itens, item)
			elseif item:IsA("Model") or item:IsA("Folder") then
				procurar(item)
			end
		end
		if #itens > 0 then
			total += #itens
			table.insert(grupos, { pai = pai, itens = itens })
		end
	end
	procurar(raiz)
	if total == 0 then
		return 0
	end
	local vivo = novo(Desempenho.VIVO)
	for i, g in grupos do
		local destino = vivo
		if g.pai ~= raiz then
			destino = novo(g.pai.Name, vivo)
			destino:SetAttribute(Desempenho.ORIGEM, i)
			g.pai:SetAttribute(Desempenho.ORIGEM, i)
		end
		for _, item in g.itens do
			item.Parent = destino
		end
		local pai: Instance? = g.pai
		while pai and pai ~= raiz and #pai:GetChildren() == 0 do
			local acima = pai.Parent
			pai:Destroy()
			pai = acima
		end
	end
	vivo.Parent = raiz
	return total
end

-- Liga o SLIM, a não ser num grupo pequeno. Devolve quantos ligou.
local function ligar(modelo: Model): number
	local tamanho = modelo:GetExtentsSize()
	if math.max(tamanho.X, tamanho.Y, tamanho.Z) < Desempenho.MENOR then
		return 0
	end
	modelo.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
	return 1
end

-- Junta as unidades vizinhas em blocos, dentro de `pai`.
local function agrupar(pai: Instance, unidades: { Unidade }): number
	local lado = Desempenho.LADO
	local celulas: { [Vector3]: { { itens: { Instance }, pecas: number } } } = {}
	local ordem: { Vector3 } = {}
	for _, u in unidades do
		local chave = Vector3.new(math.floor(u.posicao.X / lado), 0, math.floor(u.posicao.Z / lado))
		local lista = celulas[chave]
		if not lista then
			lista = { { itens = {}, pecas = 0 } }
			celulas[chave] = lista
			table.insert(ordem, chave)
		end
		local ultimo = lista[#lista]
		if ultimo.pecas > 0 and ultimo.pecas + u.pecas > Desempenho.PECAS then
			ultimo = { itens = {}, pecas = 0 }
			table.insert(lista, ultimo)
		end
		table.insert(ultimo.itens, u.item)
		ultimo.pecas += u.pecas
	end
	local n = 0
	for _, chave in ordem do
		for _, b in celulas[chave] do
			local unico = b.itens[1]
			if #b.itens == 1 and unico:IsA("Model") then
				n += ligar(unico) -- um grupo sozinho já é o bloco, e fica com o nome dele
				continue
			end
			local bloco = novo(`{Desempenho.BLOCO} {n + 1}`)
			for _, item in b.itens do
				item.Parent = bloco
			end
			n += ligar(bloco)
			bloco.Parent = pai
		end
	end
	return n
end

local function repartir(pai: Instance): number
	local unidades: { Unidade } = {}
	local blocos = 0
	for _, item in pai:GetChildren() do
		if item.Name == Desempenho.VIVO then
			continue
		elseif item:IsA("BasePart") then
			table.insert(unidades, { item = item, posicao = item.Position, pecas = 1 })
		elseif item:IsA("Model") then
			local pecas = contar(item)
			local cf, tamanho = item:GetBoundingBox()
			local cabe = math.max(tamanho.X, tamanho.Z) <= Desempenho.MAIOR and pecas <= Desempenho.PECAS
			if pecas > 0 and cabe then
				table.insert(unidades, { item = item, posicao = cf.Position, pecas = pecas })
			else
				blocos += repartir(item)
			end
		elseif item:IsA("Folder") then
			blocos += repartir(item)
		end
	end
	return blocos + agrupar(pai, unidades)
end

-- Até onde um letreiro aparece: 70 vezes a altura dele. Quem já tem um limite fica como está.
function Desempenho.limitarLetreiros(raiz: Instance): number
	local n = 0
	for _, gui in raiz:GetDescendants() do
		local peca = gui.Parent
		if gui:IsA("SurfaceGui") and gui.MaxDistance == 0 and peca and peca:IsA("BasePart") then
			local t = { peca.Size.X, peca.Size.Y, peca.Size.Z }
			table.sort(t)
			gui.MaxDistance = math.clamp(t[2] * 70, 100, 900)
			n += 1
		end
	end
	return n
end

-- Prepara um prédio (ou a pasta de uma rua). Quem já foi preparado não é tocado.
function Desempenho.aplicar(raiz: Instance): Contagem
	if raiz:GetAttribute(Desempenho.FEITO) ~= nil then
		return { blocos = 0, vivos = 0, pecas = 0 }
	end
	for _, d in raiz:GetDescendants() do
		if d:IsA("Model") and d.LevelOfDetail ~= Enum.ModelLevelOfDetail.Automatic then
			d.LevelOfDetail = Enum.ModelLevelOfDetail.Automatic
		end
	end
	local pecas = contar(raiz)
	Desempenho.limitarLetreiros(raiz)
	local vivos = separarVivos(raiz)
	local blocos = repartir(raiz)
	raiz:SetAttribute(Desempenho.FEITO, blocos)
	return { blocos = blocos, vivos = vivos, pecas = pecas }
end

-- Volta aos grupos do gerador (para retocar à mão ou mudar o tamanho dos blocos).
function Desempenho.desfazer(raiz: Instance)
	for _, d in raiz:GetDescendants() do
		if not d:IsA("Model") then
			continue
		end
		d.LevelOfDetail = Enum.ModelLevelOfDetail.Automatic
		if d.Name:match(`^{Desempenho.BLOCO} %d+$`) then
			for _, item in d:GetChildren() do
				item.Parent = d.Parent
			end
			d:Destroy()
		end
	end
	local vivo = raiz:FindFirstChild(Desempenho.VIVO)
	if vivo then
		vivo.Parent = nil
		-- pelo número, não pelo nome: há muitos grupos com o mesmo nome
		local origens: { [number]: Instance } = {}
		for _, d in raiz:GetDescendants() do
			local id = d:GetAttribute(Desempenho.ORIGEM)
			if id then
				origens[id] = d
				d:SetAttribute(Desempenho.ORIGEM, nil)
			end
		end
		for _, item in vivo:GetChildren() do
			local grupo = origens[item:GetAttribute(Desempenho.ORIGEM) or 0]
			item:SetAttribute(Desempenho.ORIGEM, nil)
			if grupo == nil then
				item.Parent = raiz -- estava solto no prédio, ou o grupo só tinha itens vivos
				continue
			end
			for _, solto in item:GetChildren() do
				solto.Parent = grupo
			end
		end
		vivo:Destroy()
	end
	raiz:SetAttribute(Desempenho.FEITO, nil)
end

-- Todos os prédios e ruas do mapa.
function Desempenho.aplicarNoMapa(): Contagem
	local alvos: { Instance } = {}
	local predios = workspace:FindFirstChild("Predios")
	for _, distrito in if predios then predios:GetChildren() else {} do
		table.move(distrito:GetChildren(), 1, #distrito:GetChildren(), #alvos + 1, alvos)
	end
	local ruas = workspace:FindFirstChild("Ruas")
	if ruas then
		table.move(ruas:GetChildren(), 1, #ruas:GetChildren(), #alvos + 1, alvos)
	end
	local soma: Contagem = { blocos = 0, vivos = 0, pecas = 0 }
	for _, alvo in alvos do
		local c = Desempenho.aplicar(alvo)
		soma.blocos += c.blocos
		soma.vivos += c.vivos
		soma.pecas += c.pecas
		if c.pecas > 0 then
			task.wait()
		end
	end
	print(string.format("[Desempenho] %d peças em %d blocos; %d itens vivos", soma.pecas, soma.blocos, soma.vivos))
	return soma
end

return Desempenho
