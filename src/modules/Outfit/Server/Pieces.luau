--!strict
-- As peças de um uniforme: blocos presos às partes do corpo (colete, jaleco, cinto, chapéu).
-- O Roblox desenha cada braço, cada perna e o tronco numa cor só, por isso a mão, a manga
-- curta, o quadril e o sapato também são peças.
-- As medidas são para o corpo padrão e acompanham o tamanho real de cada parte, então servem
-- também em cabeças de outro formato. A frente do personagem é -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)
local Uniforms = require(ReplicatedStorage.Modules.Outfit.Uniforms)

local Pieces = {}

Pieces.FOLDER = "Uniforme"

-- Tamanho de cada parte no corpo padrão.
local STANDARD: { [string]: Vector3 } = {
	Head = Vector3.new(1.2, 1.2, 1.2),
	UpperTorso = Vector3.new(2, 1.6, 1),
	LowerTorso = Vector3.new(2, 0.4, 1),
}
for _, side in { "Left", "Right" } do
	STANDARD[`{side}UpperArm`] = Vector3.new(1, 1.17, 1)
	STANDARD[`{side}Hand`] = Vector3.new(1, 0.3, 1)
	STANDARD[`{side}Foot`] = Vector3.new(1, 0.3, 1)
end

export type Piece = { limb: string, name: string, size: Vector3, at: Vector3, color: Color3 }

-- Lista de peças do uniforme (sem criar nada). `skin` é a cor da pele.
function Pieces.list(uniform: Uniforms.Uniform, skin: Color3): { Piece }
	local world = Style.World :: { [string]: Color3 }
	local list: { Piece } = {}
	-- Caixa de um canto ao outro, relativa ao centro da parte do corpo.
	local function box(limb: string, name: string, color: Color3, x0, x1, y0, y1, z0, z1)
		table.insert(list, {
			limb = limb,
			name = name,
			color = color,
			size = Vector3.new(x1 - x0, y1 - y0, z1 - z0),
			at = Vector3.new(x0 + x1, y0 + y1, z0 + z1) / 2,
		})
	end

	for _, side in { "Left", "Right" } do
		local hand = if uniform.gloves then world[uniform.gloves] else skin
		box(`{side}Hand`, "Mao", hand, -0.52, 0.52, -0.17, 0.15, -0.52, 0.52)
		box(`{side}Foot`, "Sapato", world[uniform.shoes], -0.52, 0.52, -0.15, 0.2, -0.6, 0.53)
		if uniform.shortSleeves then
			box(`{side}UpperArm`, "Manga", world[uniform.shirt], -0.53, 0.53, -0.3, 0.6, -0.53, 0.53)
		end
	end
	if uniform.pants ~= uniform.shirt then
		box("LowerTorso", "Quadril", world[uniform.pants], -1.01, 1.01, -0.2, 0.2, -0.51, 0.51)
	end
	if uniform.belt then
		local color = world[uniform.belt]
		box("LowerTorso", "Cinto", color, -1.05, 1.05, -0.06, 0.2, -0.56, 0.56)
		box("LowerTorso", "Fivela", world.latao, -0.17, 0.17, -0.08, 0.22, -0.61, -0.55)
		for _, x in { -0.72, 0.62 } do
			box("LowerTorso", "Bolso", color:Lerp(world.cinza, 0.5), x - 0.16, x + 0.16, -0.24, 0.16, -0.68, -0.55)
		end
	end
	if uniform.vest then
		local color = world[uniform.vest]
		local pocket = color:Lerp(world.cinza, 0.7)
		box("UpperTorso", "Colete", color, -1.05, 1.05, -0.74, 0.62, -0.6, 0.6)
		for _, x in { -0.66, 0.66 } do
			box("UpperTorso", "Alca", color, x - 0.2, x + 0.2, 0.6, 0.86, -0.6, 0.6)
			box("UpperTorso", "Bolso", pocket, x - 0.26, x + 0.26, -0.62, -0.14, -0.7, -0.6)
		end
		box("UpperTorso", "Bolso", pocket, -0.26, 0.26, -0.62, -0.14, -0.7, -0.6)
	end
	if uniform.coat then
		local color = world[uniform.coat]
		-- aberto na frente; a barra desce até a coxa
		box("UpperTorso", "Jaleco", color, -1.04, 1.04, -0.82, 0.82, 0.5, 0.6)
		box("LowerTorso", "Jaleco", color, -1.08, 1.08, -1.1, 0.24, 0.52, 0.62)
		for _, s in { -1, 1 } do
			local a, b = math.min(s * 0.36, s * 1.04), math.max(s * 0.36, s * 1.04)
			box("UpperTorso", "Jaleco", color, a, b, -0.82, 0.82, -0.6, -0.5)
			box("LowerTorso", "Jaleco", color, a, b, -1.1, 0.24, -0.62, -0.52)
			local c, d = math.min(s * 1.02, s * 1.1), math.max(s * 1.02, s * 1.1)
			box("LowerTorso", "Jaleco", color, c, d, -1.1, 0.2, -0.62, 0.62)
			-- gola
			local e, f = math.min(s * 0.3, s * 0.52), math.max(s * 0.3, s * 0.52)
			box("UpperTorso", "Gola", color:Lerp(world.cinzaClaro, 0.25), e, f, 0.3, 0.84, -0.65, -0.58)
		end
		box("LowerTorso", "Bolso", color:Lerp(world.cinzaClaro, 0.25), 0.46, 0.94, -0.62, -0.16, -0.67, -0.6)
	end
	if uniform.tie then
		box("UpperTorso", "Gravata", world[uniform.tie], -0.13, 0.13, -0.6, 0.76, -0.58, -0.5)
	end
	if uniform.stethoscope then
		local rubber = world.cinza
		for _, x in { -0.27, 0.27 } do
			box("UpperTorso", "Estetoscopio", rubber, x - 0.05, x + 0.05, 0.05, 0.86, -0.7, -0.6)
		end
		box("UpperTorso", "Estetoscopio", rubber, -0.32, 0.32, 0.76, 0.86, -0.66, 0.6)
		box("UpperTorso", "Estetoscopio", rubber, -0.32, 0.32, -0.02, 0.08, -0.7, -0.6)
		box("UpperTorso", "Estetoscopio", rubber, -0.05, 0.05, -0.3, 0, -0.7, -0.6)
		box("UpperTorso", "Estetoscopio", world.cinzaClaro, -0.14, 0.14, -0.5, -0.24, -0.72, -0.58)
	end
	local front = if uniform.vest then -0.68 else -0.58
	if uniform.badge then
		box("UpperTorso", "Distintivo", world.latao, -0.78, -0.42, 0.14, 0.52, front, front + 0.1)
	end
	if uniform.radio then
		box("UpperTorso", "Radio", world.cinza, 0.48, 0.78, 0.06, 0.52, front - 0.04, front + 0.1)
		box("UpperTorso", "Radio", world.cinza, 0.68, 0.76, 0.5, 0.82, front, front + 0.08)
	end

	local hat = uniform.hat
	if hat then
		local color = world[uniform.hatColor or "preto"]
		if hat == "quepe" then
			box("Head", "Chapeu", color, -0.68, 0.68, 0.36, 0.68, -0.68, 0.68)
			box("Head", "Chapeu", color, -0.84, 0.84, 0.68, 0.96, -0.84, 0.84)
			box("Head", "Aba", world.preto, -0.6, 0.6, 0.34, 0.44, -1.06, -0.66)
			box("Head", "Emblema", world.latao, -0.16, 0.16, 0.58, 0.9, -0.9, -0.82)
		elseif hat == "bone" then
			box("Head", "Chapeu", color, -0.7, 0.7, 0.32, 0.82, -0.7, 0.7)
			box("Head", "Aba", color, -0.56, 0.56, 0.32, 0.44, -1.22, -0.7)
		else
			box("Head", "Chapeu", color, -0.74, 0.74, 0.36, 0.96, -0.74, 0.74)
			box("Head", "Chapeu", color, -0.2, 0.2, 0.96, 1.08, -0.6, 0.6)
			box("Head", "Aba", color, -0.7, 0.7, 0.36, 0.48, -1.1, -0.74)
		end
	end
	return list
end

-- Tira as peças do uniforme do personagem.
function Pieces.clear(character: Instance)
	local folder = character:FindFirstChild(Pieces.FOLDER)
	if folder then
		folder:Destroy()
	end
end

-- Prende as peças do uniforme no personagem (e tira as de antes).
function Pieces.attach(character: Instance, uniform: Uniforms.Uniform, skin: Color3)
	Pieces.clear(character)
	local folder = Instance.new("Model")
	folder.Name = Pieces.FOLDER
	for _, piece in Pieces.list(uniform, skin) do
		local limb = character:FindFirstChild(piece.limb)
		if limb and limb:IsA("BasePart") then
			local scale = limb.Size / STANDARD[piece.limb]
			local part = Instance.new("Part")
			part.Name = piece.name
			part.Material = Style.Material.built
			part.Color = piece.color
			part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.Massless = true
			part.Size = piece.size * scale
			local offset = CFrame.new(piece.at * scale)
			part.CFrame = limb.CFrame * offset
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = limb, part
			weld.C0 = offset
			weld.Parent = part
			part.Parent = folder
		end
	end
	folder.Parent = character
end

return Pieces
