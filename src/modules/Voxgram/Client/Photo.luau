--!strict
-- Uma publicação desenhada: a foto, com o mesmo pedaço da tela que estava no visor, ou a cena com o
-- personagem, para quem não enviou (ou não pode ver) uma imagem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Voxgram.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Photo = {}

local WALL = Style.Phone.wallpaper :: { [string]: any }
-- Os prédios do fundo da cena: { x, largura, altura }, em partes da foto.
local TOWERS = {
	{ 0, 0.13, 0.42 },
	{ 0.14, 0.1, 0.6 },
	{ 0.25, 0.15, 0.34 },
	{ 0.41, 0.12, 0.5 },
	{ 0.62, 0.12, 0.38 },
	{ 0.75, 0.13, 0.64 },
	{ 0.89, 0.11, 0.46 },
}

local function scene(kit: any, parent: Frame, userId: number, period: string?)
	local colors = WALL[period or "dia"] or WALL.dia
	parent.BackgroundColor3 = Color3.new(1, 1, 1)
	kit.make("UIGradient", {
		Color = ColorSequence.new(colors.sky[1], colors.sky[3]),
		Rotation = 90,
	}, parent)
	local function block(x: number, y: number, w: number, h: number, color: Color3)
		kit.box({
			BackgroundColor3 = color,
			BackgroundTransparency = 0,
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
		}, parent)
	end
	block(0.66, 0.1, 0.13, 0.16, colors.sun)
	for index, tower in TOWERS do
		block(tower[1], 0.84 - tower[3], tower[2], tower[3], colors.buildings[(index - 1) % #colors.buildings + 1])
	end
	block(0, 0.82, 1, 0.18, colors.ground)
	kit.make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Image = `rbxthumb://type=Avatar&id={math.max(1, userId)}&w=352&h=352`,
		Name = "Personagem",
		Position = UDim2.fromScale(0.5, 1),
		ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromScale(1, 0.92),
		ZIndex = 2,
	}, parent)
end

-- post: { userId, period, view, asset ou capture (a que acabou de ser tirada) }.
function Photo.draw(kit: any, parent: Instance, width: number, height: number, post: any): Frame
	local frame: Frame = kit.box({
		BackgroundColor3 = Style.Phone.track,
		BackgroundTransparency = 0,
		ClipsDescendants = true,
		Name = "Imagem",
		Size = UDim2.fromOffset(width, height),
	}, parent)
	if Rules.onlyText(post) and post.capture == nil then -- um quadradinho com o começo do texto
		frame.BackgroundColor3 = Style.Phone.page
		kit.text(frame, post.caption or "", 11, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(8, 7),
			Size = UDim2.new(1, -16, 1, -14),
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		return frame
	end
	local view: Rules.View? = post.view
	if view == nil or (post.asset == nil and post.capture == nil) then
		scene(kit, frame, post.userId, post.period)
		return frame
	end
	-- A tela inteira, no tamanho em que o visor cobre a moldura.
	local tall = height / view.h
	local image: ImageLabel = kit.make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Name = "Foto",
		Position = UDim2.new(0.5, 0, 0, -view.y * tall),
		ScaleType = Enum.ScaleType.Stretch,
		Size = UDim2.fromOffset(tall * view.r, tall),
	}, frame)
	if post.capture then
		image.ImageContent = Content.fromObject(post.capture)
	else
		image.Image = `rbxassetid://{post.asset}`
	end
	return frame
end

return Photo
