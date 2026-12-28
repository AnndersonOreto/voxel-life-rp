--!strict
-- Os painéis dos expositores da Agência (etiqueta PainelDaProfissao, atributo profissao): escreve
-- nome, nível, salário e descrição no idioma do jogador, com os valores do Config, e a faixa
-- "Em breve" nas profissões que ainda não abriram. O gerador da Agência monta o painel vazio.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Modules.Jobs.Catalog)
local Scene = require(script.Parent.Scene)
local Style = require(ReplicatedStorage.Shared.Style)

local Board = {}

local SOON = "EmBreve"
local SOON_HEIGHT = 0.13

export type Options = {
	text: (key: string, args: { [string]: any }?) -> string,
	level: (id: string) -> number,
	salary: (id: string) -> string,
	isOpen: (id: string) -> boolean?, -- nil: ainda não se sabe
}

local function soonStrip(back: Instance, text: string)
	local strip = back:FindFirstChild(SOON) :: TextLabel?
	if strip == nil then
		local new = Instance.new("TextLabel")
		new.Name = SOON
		new.AnchorPoint = Vector2.new(0, 1)
		new.AutoLocalize = false
		new.BackgroundColor3 = Style.Job.soon
		new.BorderSizePixel = 0
		new.FontFace = Style.FontBold
		new.Position = UDim2.fromScale(0, 1)
		new.Size = UDim2.fromScale(1, SOON_HEIGHT)
		new.TextColor3 = Style.Job.inkDark
		new.TextSize = 36
		new.Parent = back
		strip = new
	end
	(strip :: TextLabel).Text = text
end

function Board.start(options: Options): () -> ()
	local function write(panel: Instance)
		local id = panel:GetAttribute("profissao")
		local job = Catalog.get(id)
		local gui = panel:FindFirstChildOfClass("SurfaceGui")
		local back = gui and gui:FindFirstChildOfClass("Frame")
		if job == nil or back == nil then
			return
		end
		local function set(name: string, text: string): TextLabel?
			local found = back:FindFirstChild(name, true)
			if found and found:IsA("TextLabel") then
				found.Text = text
				return found
			end
			return nil
		end
		local function title(of: TextLabel?, key: string)
			local label = of and of.Parent and of.Parent:FindFirstChild("Rotulo")
			if label and label:IsA("TextLabel") then
				label.Text = options.text(key)
			end
		end
		set("Nome", options.text(`core.job.{job.id}`))
		title(set("Level", tostring(options.level(job.id))), "jobs.board.level")
		title(set("Salario", options.salary(job.id)), "jobs.board.salary")
		if job.extra then
			set("Extra", options.text(`jobs.extra.{job.id}`))
		end
		set("Estudo", options.text("jobs.study"))
		set("Vip", options.text("jobs.vipOnly"))
		local about = set("Descricao", options.text(`jobs.about.{job.id}`))

		-- A faixa ocupa o pé do painel: a descrição cede o lugar.
		local soon = options.isOpen(job.id) == false
		if about then
			local size: number = about:GetAttribute("Altura") or about.Size.Y.Scale
			about:SetAttribute("Altura", size)
			about.Size = UDim2.fromScale(about.Size.X.Scale, if soon then size - SOON_HEIGHT + 0.01 else size)
		end
		if soon then
			soonStrip(back, options.text("jobs.soon"))
		else
			local strip = back:FindFirstChild(SOON)
			if strip then
				strip:Destroy()
			end
		end
	end

	-- Os expositores entram e saem da memória conforme o jogador anda.
	CollectionService:GetInstanceAddedSignal(Scene.TAG):Connect(function(panel)
		task.defer(write, panel)
	end)
	local function all()
		for _, panel in CollectionService:GetTagged(Scene.TAG) do
			write(panel)
		end
	end
	all()
	return all
end

return Board
