--!strict
-- O que aparece no mundo enquanto a staff move pontos (VOX-127): a marca de cada ponto (luz no chão
-- e nome), as setas e o anel do ponto escolhido, e a linha até o lugar original. Só no cliente e
-- sempre na frente das paredes, para achar o ponto de qualquer lado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GizmoMath = require(ReplicatedStorage.Shared.Core.GizmoMath)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Style = require(ReplicatedStorage.Shared.Style)

local Gizmo = {}

local C = Style.Editor
local LAYERS = 10
local MARK_RADIUS, MARK_HEIGHT = 2, 4.5
local RING, RING_STEPS = 4.2, 40
local ARROW = 5.5
local GRIPS_RING = 16
local LIFT = 0.06 -- acima do chão
local AXES = {
	{ name = "x", axis = Vector3.xAxis, color = C.x },
	{ name = "y", axis = Vector3.yAxis, color = C.y },
	{ name = "z", axis = Vector3.zAxis, color = C.z },
}

export type Look = {
	floor: Vector3, -- no chão, embaixo do ponto
	yaw: number,
	color: Color3,
	name: string,
	detail: string?, -- segunda linha, só no escolhido
	selected: boolean,
	alert: boolean, -- lugar ruim, ou vai ser apagado
}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local item: any = Instance.new(className)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

function Gizmo.new(onPick: (id: string) -> ())
	local folder = make("Folder", { Name = "EdicaoDePontos" }, workspace)
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelPontosNomes",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local self = {}

	local function anchor(): Part
		return make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Size = Vector3.one * 0.2,
			Transparency = 1,
		}, folder)
	end

	-- Um tubo em pé: parede fina de `top` studs, ou um aro no chão quando é grosso.
	local function tube(
		parent: BasePart,
		radius: number,
		thick: number,
		tall: number,
		color: Color3,
		clear: number
	): any
		return make("CylinderHandleAdornment", {
			Adornee = parent,
			AlwaysOnTop = true,
			CFrame = CFrame.new(0, tall / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0),
			Color3 = color,
			Height = tall,
			InnerRadius = radius - thick,
			Radius = radius,
			Transparency = clear,
			ZIndex = 1,
		}, parent)
	end

	-- As marcas -----------------------------------------------------------------------------
	type Mark = { part: Part, look: Look, paint: { any }, tag: BillboardGui, redraw: (Look) -> () }
	local marks: { [string]: Mark } = {}

	local function newMark(id: string): Mark
		local part = anchor()
		local paint = {}
		for layer = 1, LAYERS do
			local wall = tube(part, MARK_RADIUS, 0.01, MARK_HEIGHT * layer / LAYERS, C.light, 0.93)
			table.insert(paint, wall)
		end
		table.insert(paint, tube(part, MARK_RADIUS, 0.16, 0.05, C.light, 0.05))

		local tag: BillboardGui = make("BillboardGui", {
			Active = true,
			Adornee = part,
			AlwaysOnTop = true,
			LightInfluence = 0,
			Size = UDim2.fromOffset(420, 46),
			SizeOffset = Vector2.new(0, 0.5),
			StudsOffsetWorldSpace = Vector3.new(0, MARK_HEIGHT + 0.6, 0),
		}, gui)
		local box: TextButton = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1),
			AutoButtonColor = false,
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = C.panel,
			Position = UDim2.new(0.5, 0, 1, -2),
			Text = "",
		}, tag)
		Style.corner(box, UDim.new(0, 5))
		local stroke = Style.stroke(box, C.light, 1.25)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, box)
		make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 11) }, box)
		local square: Frame = make("Frame", { LayoutOrder = 1 }, box)
		Style.corner(square, UDim.new(0, 4))
		local texts: Frame = make("Frame", {
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
		}, box)
		local function line(y: number, height: number, props: { [string]: any }): TextLabel
			props.AutomaticSize = Enum.AutomaticSize.X
			props.BackgroundTransparency = 1
			props.Position = UDim2.fromOffset(0, y)
			props.Size = UDim2.fromOffset(0, height)
			props.TextXAlignment = Enum.TextXAlignment.Left
			return make("TextLabel", props, texts)
		end
		local name = line(0, 18, { FontFace = Style.FontBold, TextColor3 = Style.Colors.text })
		local detail = line(19, 14, { FontFace = Style.Font, TextColor3 = Style.Colors.info, TextSize = 12 })
		local icon: any = nil
		local shownIcon = ""

		local function redraw(look: Look)
			local color = if look.alert then C.bad else look.color
			for _, item in paint do
				item.Color3 = color
			end
			local big = look.selected
			box.Size = UDim2.fromOffset(0, if big then 42 else 28)
			box.BackgroundTransparency = if big then 0.06 else 0.2
			stroke.Color = if big or look.alert then color else C.light
			stroke.Transparency = if big or look.alert then 0 else 0.5
			stroke.Thickness = if big then 2 else 1.25
			square.BackgroundColor3 = color
			local side = if big then 28 else 18
			square.Size = UDim2.fromOffset(side, side)
			local wanted = if look.alert then "alerta" else "pino"
			if icon == nil or shownIcon ~= wanted then
				if icon then
					icon:Destroy()
				end
				local holder = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.72, 0.72),
				}, square)
				Icons.draw(holder, wanted, C.ink, color)
				icon, shownIcon = holder, wanted
			end
			name.Text = look.name
			name.TextSize = if big then 15 else 13
			detail.Visible = big and look.detail ~= nil
			detail.Text = look.detail or ""
			texts.Size = UDim2.fromOffset(0, if detail.Visible then 34 else 18)
			tag.StudsOffsetWorldSpace = Vector3.new(0, MARK_HEIGHT + (if big then 3 else 0.6), 0)
		end
		box.Activated:Connect(function()
			onPick(id)
		end)
		return { part = part, look = nil :: any, paint = paint, tag = tag, redraw = redraw }
	end

	-- Mostra (ou muda) a marca de um ponto. look nil: tira.
	function self.mark(id: string, look: Look?)
		local mark = marks[id]
		if look == nil then
			if mark then
				marks[id] = nil
				mark.part:Destroy()
				mark.tag:Destroy()
			end
			return
		end
		if mark == nil then
			mark = newMark(id)
			marks[id] = mark
		end
		mark.part.Position = look.floor + Vector3.yAxis * LIFT
		local old = mark.look
		mark.look = look
		if
			old == nil
			or old.color ~= look.color
			or old.name ~= look.name
			or old.detail ~= look.detail
			or old.selected ~= look.selected
			or old.alert ~= look.alert
		then
			mark.redraw(look)
		end
	end

	-- O ponto escolhido ---------------------------------------------------------------------
	local center = anchor()
	local size = 1
	local arrows: { [string]: { any } } = {}
	for _, spec in AXES do
		local list = {}
		for pass = 1, 2 do
			local color = if pass == 1 then C.dark else spec.color
			local clear = if pass == 1 then 0.4 else 0
			table.insert(list, {
				shaft = make("CylinderHandleAdornment", {
					Adornee = center,
					AlwaysOnTop = true,
					Color3 = color,
					Transparency = clear,
					ZIndex = 2 + pass,
				}, center),
				tip = make("ConeHandleAdornment", {
					Adornee = center,
					AlwaysOnTop = true,
					Color3 = color,
					Transparency = clear,
					ZIndex = 2 + pass,
				}, center),
				grow = if pass == 1 then 0.07 else 0,
			})
		end
		arrows[spec.name] = list
	end
	local ring = tube(center, RING, 0.16, 0.06, C.ring, 0)
	ring.ZIndex = 2
	local ball = make("SphereHandleAdornment", {
		Adornee = center,
		AlwaysOnTop = true,
		Color3 = C.ring,
		Radius = 0.4,
		ZIndex = 5,
	}, center)

	local trail = make("WireframeHandleAdornment", {
		Adornee = workspace.Terrain,
		AlwaysOnTop = true,
		Color3 = C.light,
		Thickness = 3,
		ZIndex = 1,
	}, folder)
	local middle = anchor()
	local far: BillboardGui = make("BillboardGui", {
		Adornee = middle,
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(160, 28),
	}, gui)
	local farText: TextLabel = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0.1,
		FontFace = Style.FontBold,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 26),
		TextColor3 = Style.Colors.text,
		TextSize = 13,
	}, far)
	Style.corner(farText, UDim.new(0, 5))
	make("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, farText)

	local chosen: { floor: Vector3, yaw: number, arrows: boolean, ring: boolean }? = nil

	-- As setas mantêm o tamanho na tela: crescem com a distância da câmera.
	function self.step()
		local now = chosen
		local camera = workspace.CurrentCamera
		if now == nil or camera == nil then
			return
		end
		size = math.clamp((camera.CFrame.Position - now.floor).Magnitude / 26, 0.5, 5)
		for _, spec in AXES do
			local shown = now.arrows
			local turn =
				CFrame.lookAt(Vector3.zero, spec.axis, if spec.name == "y" then Vector3.xAxis else Vector3.yAxis)
			for _, piece in arrows[spec.name] do
				local long = ARROW * size
				piece.shaft.Visible, piece.tip.Visible = shown, shown
				piece.shaft.Radius = (0.14 + piece.grow) * size
				piece.shaft.Height = long
				piece.shaft.CFrame = turn * CFrame.new(0, 0, -long / 2)
				piece.tip.Radius = (0.42 + piece.grow * 1.6) * size
				piece.tip.Height = (1.15 + piece.grow * 3) * size
				piece.tip.CFrame = turn * CFrame.new(0, 0, -long + piece.grow * size)
			end
		end
		ring.Visible, ball.Visible = now.ring, now.ring
		ring.Radius = RING * size
		ring.InnerRadius = (RING - 0.16) * size
		ball.Radius = 0.4 * size
		ball.CFrame = CFrame.Angles(0, math.rad(now.yaw), 0) * CFrame.new(0, 0, -RING * size)
	end

	-- O ponto escolhido (nil: nenhum). from: onde ele estava no mapa, se saiu de lá.
	function self.choose(
		look: { floor: Vector3, yaw: number, arrows: boolean, ring: boolean }?,
		from: Vector3?,
		distance: string?
	)
		chosen = look
		trail:Clear()
		far.Enabled = false
		if look == nil then
			ring.Visible, ball.Visible = false, false
			for _, list in arrows do
				for _, piece in list do
					piece.shaft.Visible, piece.tip.Visible = false, false
				end
			end
			return
		end
		center.Position = look.floor + Vector3.yAxis * (LIFT + 0.02)
		self.step()
		if from then
			-- O lugar original: um círculo tracejado e a linha até ele.
			local base = from + Vector3.yAxis * 0.1
			for index = 0, 15 do
				local a, b = index / 16 * 2 * math.pi, (index + 0.55) / 16 * 2 * math.pi
				trail:AddLine(
					base + Vector3.new(math.cos(a), 0, math.sin(a)) * MARK_RADIUS,
					base + Vector3.new(math.cos(b), 0, math.sin(b)) * MARK_RADIUS
				)
			end
			local line = look.floor - base
			local count = math.clamp(math.floor(line.Magnitude / 1.4), 1, 160)
			for index = 0, count - 1 do
				trail:AddLine(base + line * (index / count), base + line * ((index + 0.55) / count))
			end
			middle.Position = base + line / 2
			far.Enabled = distance ~= nil and line.Magnitude > 6
			farText.Text = distance or ""
		end
	end

	-- Botões invisíveis em cima do que dá para puxar, só no toque.
	local grips: { TextButton } = {}
	local onGrip: ((InputObject) -> ())? = nil
	function self.onGrip(listener: (InputObject) -> ())
		onGrip = listener
	end

	-- slack: a mesma folga do hit. nil esconde todos.
	function self.grips(slack: number?)
		local now = chosen
		local camera = workspace.CurrentCamera
		local spots: { Vector3 } = {}
		if slack and now and camera then
			if now.arrows then
				for _, spec in AXES do
					for step = 1, 4 do
						table.insert(spots, now.floor + spec.axis * (ARROW + 1.1) * size * step / 4)
					end
				end
				for step = 0, 2 do
					table.insert(spots, now.floor + Vector3.yAxis * MARK_HEIGHT * 0.35 * step)
				end
			end
			if now.ring then
				for index = 1, GRIPS_RING do
					local angle = index / GRIPS_RING * 2 * math.pi
					table.insert(spots, now.floor + Vector3.new(math.cos(angle), 0, math.sin(angle)) * RING * size)
				end
			end
		end
		local used = 0
		for _, spot in spots do
			local point = camera:WorldToScreenPoint(spot)
			if point.Z > 0 then
				used += 1
				local grip = grips[used]
				if grip == nil then
					grip = make("TextButton", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1,
						Name = "Pegar",
						Selectable = false,
						Size = UDim2.fromOffset((slack :: number) * 2, (slack :: number) * 2),
						Text = "",
						ZIndex = 0,
					}, gui)
					grip.InputBegan:Connect(function(input)
						if onGrip then
							onGrip(input)
						end
					end)
					grips[used] = grip
				end
				grip.Position = UDim2.fromOffset(point.X, point.Y)
				grip.Visible = true
			end
		end
		for index = used + 1, #grips do
			grips[index].Visible = false
		end
	end

	-- O que está embaixo do cursor: "x", "y", "z", "girar", "livre" (o próprio ponto) ou o id de
	-- outro ponto. slack: folga em pixels (maior no toque).
	function self.hit(cursor: Vector2, slack: number): (string?, string?)
		local camera = workspace.CurrentCamera
		if camera == nil then
			return nil, nil
		end
		local function onScreen(position: Vector3): Vector2?
			local point = camera:WorldToViewportPoint(position)
			return if point.Z > 0 then Vector2.new(point.X, point.Y) else nil
		end
		local now = chosen
		if now then
			if now.arrows then
				local best, bestGap = nil, slack
				for _, spec in AXES do
					-- O começo da seta fica para o arrasto livre.
					local a = onScreen(now.floor + spec.axis * ARROW * size * 0.32)
					local b = onScreen(now.floor + spec.axis * (ARROW + 1.1) * size)
					local gap = if a and b then GizmoMath.toSegment(cursor, a, b) else math.huge
					if gap < bestGap then
						best, bestGap = spec.name, gap
					end
				end
				if best then
					return best, nil
				end
			end
			if now.ring then
				local last: Vector2? = nil
				for index = 0, RING_STEPS do
					local angle = index / RING_STEPS * 2 * math.pi
					local spot = Vector3.new(math.cos(angle), 0, math.sin(angle)) * RING * size
					local point = onScreen(now.floor + spot)
					if point and last and GizmoMath.toSegment(cursor, last, point) < slack * 0.8 then
						return "girar", nil
					end
					last = point
				end
			end
		end
		local found, foundGap = nil, math.huge
		for id, mark in marks do
			local base = mark.look.floor
			local low, high = onScreen(base), onScreen(base + Vector3.yAxis * MARK_HEIGHT * 0.7)
			local edge = onScreen(base + camera.CFrame.RightVector * MARK_RADIUS)
			if low and high and edge then
				local gap = GizmoMath.toSegment(cursor, low, high) - math.max((edge - low).Magnitude, slack)
				if gap < 0 and (gap < foundGap or mark.look.selected) then
					found, foundGap = id, if mark.look.selected then -math.huge else gap
				end
			end
		end
		if found and marks[found].look.selected then
			return "livre", nil
		end
		return nil, found
	end

	function self.destroy()
		folder:Destroy()
		gui:Destroy()
	end

	self.choose(nil)
	return self
end

return Gizmo
