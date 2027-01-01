--!strict
-- The airlock is drawn in a 1000 x 600 coordinate system. All parts, including
-- the moving bag, are native GUI objects and need no published image assets.
local TweenService = game:GetService("TweenService")
local Airlock = {}
local rgb = Color3.fromRGB
local cyan = rgb(105, 250, 248)
local ice = rgb(201, 236, 255)
local violet = rgb(178, 127, 255)
local ink = rgb(12, 18, 36)
local steel = rgb(109, 133, 175)
local white = rgb(239, 248, 255)
local centre = Vector2.new(0.245, 0.645)
local hatch = Vector2.new(0.755, 0.64)

local function rect(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, radius: number?, angle: number?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.Rotation = angle or 0
	f.BackgroundColor3 = color
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local function gradient(f: Frame, a: Color3, b: Color3, angle: number)
	f.BackgroundColor3 = white
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(a, b)
	grad.Rotation = angle
	grad.Parent = f
end

local function outline(f: Frame, color: Color3, width: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = width
	s.Parent = f
	return s
end

local function glow(f: Frame, color: Color3, blur: number)
	local g = Instance.new("UIShadow")
	g.BlurRadius = UDim.new(0, blur)
	g.Spread = UDim2.fromOffset(2, 2)
	g.Color = color
	g.Transparency = 0.25
	g.Parent = f
	return g
end

local function text(parent: Instance, x: number, y: number, w: number, h: number, size: number, color: Color3, value: string)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.TextColor3 = color
	t.Text = value
	t.Font = Enum.Font.GothamMedium
	t.TextSize = size
	t.Parent = parent
	return t
end

local function tween(target: Instance, duration: number, props: { [string]: any })
	local motion = TweenService:Create(target, TweenInfo.new(duration, Enum.EasingStyle.Quad), props)
	motion:Play()
	return motion
end

local function chevron(parent: Instance, x: number, y: number)
	for _, dir in { -1, 1 } do
		glow(rect(parent, x, y + 7 * dir, 27, 7, cyan, 3, -dir * 45), cyan, 13)
	end
end

-- Keep one texture across all bags and shifts. Studio can use this bundled
-- sprite without an upload. Published places may disable editable images.
local texture: EditableImage? = nil
local function loadTexture(): EditableImage?
	local sprite = require(script.Parent.TrashBagPixels)
	local encoding = game:GetService("EncodingService")
	local size = Vector2.new(sprite.size, sprite.size)
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = size })
	if not image then return nil end
	local compressed = encoding:Base64Decode(buffer.fromstring(sprite.rgba))
	local pixels = encoding:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return image
end

local function drawBag(root: Frame)
	local bag = rect(root, 245, 387, 266, 246, ink)
	bag.Name = "Bag"
	bag.BackgroundTransparency = 1
	if not texture then
		local ok, image = pcall(loadTexture)
		if ok then texture = image end
	end
	if texture then
		local sprite = Instance.new("ImageLabel")
		sprite.Name = "TiedSack"
		sprite.BackgroundTransparency = 1
		sprite.Size = UDim2.fromScale(1, 1)
		sprite.ImageContent = Content.fromObject(texture)
		sprite.Parent = bag
		return bag
	end

	-- Keep the task playable if the device runs out of image memory.
	local body = rect(bag, 133, 146, 222, 176, ink, 72)
	gradient(body, rgb(79, 82, 133), rgb(10, 14, 26), 65)
	outline(body, steel, 2)
	gradient(rect(bag, 133, 43, 66, 53, ink, 12, -12), steel, ink, 36)
	gradient(rect(bag, 133, 67, 68, 14, ink, 7, 6), steel, ink, 82)
	local tag = rect(bag, 182, 158, 54, 35, rgb(206, 208, 220), 4, -8)
	for i, x in { 8, 13, 17, 23, 30, 34, 40, 46 } do
		rect(tag, x, 17, if i % 3 == 0 then 5 else 2, 21, ink)
	end
	return bag
end

local function drawHatch(root: Frame)
	local shell = rect(root, 755, 384, 402, 299, ink, 55)
	gradient(shell, rgb(130, 132, 166), rgb(36, 40, 65), 66)
	local rim = outline(shell, steel, 3)
	local light = glow(shell, cyan, 24)
	light.Enabled = false
	local gasket = rect(shell, 201, 150, 332, 256, ink, 55)
	outline(gasket, rgb(42, 43, 72), 9)
	for _, side in { -1, 1 } do
		local rail = rect(shell, 201 + side * 181, 150, 39, 147, ink, 4)
		gradient(rail, rgb(137, 139, 172), rgb(49, 54, 80), 16)
		for _, y in { 108, 118 } do glow(rect(rail, 19, y, 24, 4, cyan, 2), cyan, 8) end
		for _, edge in { -1, 1 } do
			local arm = rect(shell, 201 + side * 147, 150 + edge * 102, 91, 45, ink, 9, side * edge * -45)
			gradient(arm, rgb(170, 171, 198), rgb(65, 66, 101), 68)
			rect(arm, 20, 22, 6, 6, steel, 3)
			rect(arm, 72, 22, 6, 6, steel, 3)
		end
	end
	local window = rect(shell, 201, 151, 246, 184, ink, 36)
	gradient(window, rgb(9, 13, 38), rgb(49, 39, 92), 65)
	local seal = outline(window, violet, 4)
	local aura = glow(window, violet, 18)
	local beacon = rect(shell, 201, 17, 107, 8, rgb(226, 195, 255), 4)
	glow(beacon, violet, 17)
	for i = 1, 19 do
		rect(window, 20 + i * 71 % 203, 14 + i * 43 % 146, 2, 2, ice, 1).BackgroundTransparency = 0.42
	end
	local planet = rect(window, 123, 88, 90, 90, violet, 45)
	gradient(planet, rgb(116, 83, 184), rgb(17, 13, 47), 53)
	glow(planet, rgb(98, 57, 162), 21)
	-- The far half of the orbit passes behind the planet.
	local function orbitPoint(i: number): Vector2
		local angle = math.pi * i / 16
		local x, y = 81 * math.cos(angle), 12 * math.sin(angle)
		return Vector2.new(45 + 0.9 * x + 0.44 * y, 45 - 0.44 * x + 0.9 * y)
	end
	for i = -16, 15 do
		local a, b = orbitPoint(i), orbitPoint(i + 1)
		local mid = (a + b) / 2
		if i >= 0 or (mid - Vector2.new(45, 45)).Magnitude >= 44 then
			local diff = b - a
			rect(planet, mid.X, mid.Y, diff.Magnitude + 2, 5,
				if i < 0 then rgb(90, 72, 159) else rgb(158, 114, 247), 2, math.deg(math.atan2(diff.Y, diff.X)))
		end
	end
	local sign = rect(shell, 201, 260, 212, 56, ink, 12)
	gradient(sign, rgb(72, 74, 111), rgb(35, 39, 61), 90)
	text(sign, 0, 1, 212, 28, 17, ice, "A I R L O C K")
	for i = 1, 7 do rect(sign, 26 + 20 * i, 40, 12, 15, steel, 1, 34) end
	local tick = rect(window, 123, 90, 100, 90, ink)
	tick.BackgroundTransparency = 1
	tick.Visible = false
	glow(rect(tick, 28, 57, 46, 12, cyan, 6, 44), cyan, 16)
	glow(rect(tick, 65, 45, 82, 12, cyan, 6, -46), cyan, 16)

	local function highlight(active: boolean)
		rim.Color = if active then cyan else steel
		light.Enabled = active
		seal.Color = if active then cyan else violet
		aura.Color = seal.Color
		beacon.BackgroundColor3 = if active then cyan else rgb(226, 195, 255)
	end

	local function process(final: boolean)
		planet.Visible = false
		for i = 1, 4 do
			local ring = rect(window, 123, 30 + i * 25, 202 - i * 12, 31, ink, 16)
			ring.BackgroundTransparency = 1
			local stroke = outline(ring, violet, 4)
			tween(ring, 0.25, { Size = UDim2.fromOffset(8, 3), Position = UDim2.fromOffset(123, 90) })
			tween(stroke, 0.28, { Transparency = 1 }).Completed:Once(function() ring:Destroy() end)
		end
		if final then
			highlight(true)
			tick.Visible = true
		end
	end
	return highlight, process, planet
end

function Airlock.build(board: GuiButton, total: number)
	local canvas = rect(board, 0, 0, 1, 1, ink)
	canvas.AnchorPoint = Vector2.zero
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	local root = rect(canvas, 0, 0, 1000, 600, ink, 26)
	root.Name = "TrashDisposal"
	root.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function resize()
		scale.Scale = math.max(0.01, math.min(canvas.AbsoluteSize.X / 1000, canvas.AbsoluteSize.Y / 600))
	end
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	gradient(root, rgb(31, 45, 73), rgb(9, 13, 27), 65)
	outline(root, steel, 2)
	glow(root, rgb(60, 73, 149), 38)
	local head = rect(root, 500, 94, 994, 181, ink, 24)
	gradient(head, rgb(23, 32, 54), rgb(11, 15, 31), 90)
	text(head, 56, 6, 336, 31, 14, rgb(148, 179, 212), "A L I E N   F O O D   C O U R T")
	local bin = rect(head, 115, 84, 38, 43, ink, 4)
	bin.BackgroundTransparency = 1
	outline(bin, ice, 4)
	for i = 1, 3 do rect(bin, i * 9.5, 22, 3, 26, ice, 1) end
	rect(bin, 19, -4, 55, 5, ice, 2)
	rect(bin, 19, -10, 21, 6, ice, 2)
	local heading = text(head, 174, 40, 570, 53, 36, white, "T R A S H   D I S P O S A L")
	heading.TextXAlignment = Enum.TextXAlignment.Left
	text(head, 176, 93, 520, 28, 18, ice, "A I R L O C K   T H E   T R A S H").TextXAlignment = Enum.TextXAlignment.Left
	for i = 1, 3 do
		rect(head, 771 + i * 34, 75, 21, 29, cyan, 2, 44).BackgroundTransparency = i * 0.13
	end
	rect(root, 430, 157, 640, 4, steel, 2)
	local bar = rect(root, 110, 157, 14, 8, cyan, 4)
	bar.AnchorPoint = Vector2.new(0, 0.5)
	glow(bar, cyan, 13)
	local nodes = {}
	for i = 1, total do
		local node = rect(root, 110 + 640 * i / total, 157, 22, 22, ink, 11)
		nodes[i] = outline(node, if i == 1 then cyan else steel, 3)
	end
	local count = text(root, 793, 134, 115, 45, 30, ice, ("0 / %d"):format(total))
	rect(root, 500, 191, 920, 2, steel).BackgroundTransparency = 0.45
	for i = 1, 3 do chevron(root, 393 + i * 33, 384) end
	local pad = rect(root, 245, 494, 245, 32, ink, 16)
	outline(pad, cyan, 3)
	glow(pad, cyan, 24)
	local highlight, process, planet = drawHatch(root)
	local footer = rect(root, 500, 562, 622, 49, ink, 18)
	outline(footer, steel, 2)
	local hint = text(footer, 0, 0, 622, 49, 19, ice, "DRAG EACH BAG INTO THE AIRLOCK")
	for _, x in { 112, 888 } do glow(rect(root, x, 562, 73, 4, violet, 2), violet, 12) end
	local bag = drawBag(root)
	local busy = false
	local function holding(active: boolean)
		if busy then return end
		highlight(active)
		if not active then bag.Position = UDim2.fromScale(centre.X, centre.Y) end
		hint.Text = if active then "MOVE THE BAG INTO THE LIT HATCH" else "DRAG EACH BAG INTO THE AIRLOCK"
	end
	local function deposit(n: number)
		busy = true
		local final = n == total
		local node = nodes[n].Parent :: Frame
		node.BackgroundColor3 = cyan
		if nodes[n + 1] then nodes[n + 1].Color = cyan end
		glow(node, cyan, 14)
		tween(bar, 0.14, { Size = UDim2.fromOffset(640 * n / total, 8) })
		count.Text = ("%d / %d"):format(n, total)
		hint.Text = if final then "ALL BAGS DISPOSED" else "AIRLOCK CYCLING"
		highlight(false)
		local shrink = Instance.new("UIScale")
		shrink.Parent = bag
		tween(bag, 0.15, { Position = UDim2.fromScale(hatch.X, hatch.Y), Rotation = 82 })
		tween(shrink, 0.16, { Scale = 0.02 })
		process(final)
		task.delay(0.27, function()
			if not root.Parent or final then return end
			bag.Rotation = 0
			bag.Position = UDim2.fromScale(centre.X, centre.Y)
			shrink:Destroy()
			busy = false
			planet.Visible = true
			holding(false)
		end)
	end
	return {
		bag = bag, holding = holding, deposit = deposit,
		canGrab = function(at: Vector2)
			return not busy and math.abs(at.X - centre.X) <= 0.13 and math.abs(at.Y - centre.Y) <= 0.21
		end,
		inHatch = function(at: Vector2)
			return math.abs(at.X - hatch.X) <= 0.15 and math.abs(at.Y - hatch.Y) <= 0.18
		end,
	}
end

function Airlock.bagIcon(parent: Frame)
	local bag = drawBag(parent)
	bag.Position = UDim2.fromScale(0.5, 0.5)
	bag.Size = UDim2.fromScale(1, 1)
end

return Airlock
