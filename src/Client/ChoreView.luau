--!strict
-- Close-up work surfaces. Coordinates are in a 1000 by 500 design space.
local Input = game:GetService("UserInputService")
local Airlock = require(script.Parent.Airlock)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local ChoreDefs = require(Shared.ChoreDefs)

local ChoreView = {}
local rgb = Color3.fromRGB
local ink = rgb(16, 30, 56)
local steel = rgb(63, 95, 130)
local ice = rgb(189, 229, 249)
local white = rgb(248, 254, 255)
local mint = rgb(85, 250, 199)
local gold = rgb(255, 197, 65)
local water = rgb(40, 169, 198)

local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, radius: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Parent = parent
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(radius, 0)
		corner.Parent = f
	end
	return f
end

local function label(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, value: string)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(x, y)
	l.Size = UDim2.fromScale(w, h)
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = value
	l.Parent = parent
	return l
end

local function dot(parent: Instance, x: number, y: number, d: number, color: Color3)
	return box(parent, x, y, d, d, color, 0.5)
end

local function shine(parent: Instance, x: number, y: number, d: number)
	local star = box(parent, x, y, d, d * 2, white)
	star.BackgroundTransparency = 1
	box(star, 0.5, 0.5, 1, 0.18, white, 0.5)
	box(star, 0.5, 0.5, 0.18, 1, white, 0.5)
	star.Rotation = 12
	return star
end

type Patch = { centre: Vector2, stain: Frame, sparkle: Frame, left: number, group: number, size: number }

local function grime(scene: Frame, patches: { Patch }, x: number, y: number, size: number, group: number)
	local stain = box(scene, x, y, size, size * 2, rgb(154, 67, 37), 0.5)
	local sauce = if group == 0 then rgb(128, 151, 38) else rgb(218, 92, 31)
	stain.Rotation = #patches * 73
	dot(stain, 0.47, 0.43, 0.88, sauce)
	dot(stain, 0.86, 0.23, 0.53, sauce)
	dot(stain, 0.04, 0.72, 0.41, sauce)
	dot(stain, 1.22, 0.6, 0.15, sauce)
	dot(stain, 0.23, -0.12, 0.18, sauce)
	box(stain, 0.5, 0.3, 0.38, 0.14, gold, 0.5).Rotation = -25
	dot(stain, 0.65, 0.62, 0.19, rgb(99, 54, 42))
	local sparkle = shine(scene, x, y, 0.043)
	sparkle.Visible = false
	table.insert(patches, {
		centre = Vector2.new(x, y), stain = stain, sparkle = sparkle,
		left = 1, group = group, size = size,
	})
end

local function plateCentre(i: number, plates: number): Vector2
	local x = 0.5 + (i - (plates + 1) / 2) * 0.302
	local y = if plates == 3 then (if i == 2 then 0.58 else 0.46) else 0.5
	return Vector2.new(x, y)
end

local function sink(scene: Frame, patches: { Patch }, plates: number)
	box(scene, 0.5, 0.5, 0.97, 0.94, ice, 0.14)
	box(scene, 0.5, 0.51, 0.95, 0.89, steel, 0.13)
	box(scene, 0.5, 0.53, 0.93, 0.81, water, 0.13)
	for i = 1, 24 do
		local d = 0.015 + (i % 4) * 0.009
		local bubble = box(scene, 0.08 + (i * 37 % 85) / 100, 0.2 + (i * 17 % 66) / 100, d, 2 * d, ice, 0.5)
		dot(bubble, 0.5, 0.55, 0.79, water)
		dot(bubble, 0.32, 0.29, 0.22, white)
	end
	for i = 1, plates do
		local centre = plateCentre(i, plates)
		local x, y = centre.X, centre.Y
		box(scene, x, y + 0.035, 0.29, 0.58, steel, 0.5)
		local plate = box(scene, x, y, 0.29, 0.58, white, 0.5)
		dot(plate, 0.5, 0.5, 0.93, rgb(69, 126, 197))
		dot(plate, 0.5, 0.5, 0.89, white)
		dot(plate, 0.5, 0.5, 0.74, ice)
		dot(plate, 0.5, 0.52, 0.68, rgb(231, 247, 255))
		grime(scene, patches, x - 0.045, y - 0.05, 0.084, i)
		grime(scene, patches, x + 0.048, y - 0.025, 0.062, i)
		grime(scene, patches, x, y + 0.105, 0.055, i)
	end
end

local function washroom(scene: Frame, patches: { Patch }, stains: number)
	for i = 0, 7 do
		for j = 0, 3 do
			box(scene, (i + 0.5) / 8, (j + 0.5) / 4, 0.121, 0.242, rgb(72, 129, 160), 0.06)
		end
	end
	local tank = box(scene, 0.5, 0.155, 0.49, 0.24, ice, 0.2)
	box(tank, 0.5, 0.42, 1, 0.83, white, 0.2)
	box(tank, 0.84, 0.4, 0.13, 0.24, steel, 0.5)
	box(tank, 0.82, 0.37, 0.082, 0.16, mint, 0.5)
	box(scene, 0.5, 0.59, 0.407, 0.8, steel, 0.5)
	local rim = box(scene, 0.5, 0.55, 0.4, 0.8, white, 0.5)
	dot(rim, 0.5, 0.5, 0.79, steel)
	dot(rim, 0.5, 0.53, 0.74, ice)
	dot(rim, 0.5, 0.55, 0.56, water)
	dot(rim, 0.5, 0.48, 0.29, rgb(23, 104, 152))
	dot(rim, 0.5, 0.46, 0.2, steel)
	for i = 1, stains do
		local angle = i * math.pi * 2 / stains
		grime(scene, patches, 0.5 + 0.122 * math.cos(angle), 0.55 + 0.244 * math.sin(angle), 0.071, 0)
	end
end

function ChoreView.build(parent: Instance, onClear: (number) -> ())
	local shade = Instance.new("TextButton")
	shade.Name = "Chore"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = ink
	shade.BackgroundTransparency = 0.28
	shade.Size = UDim2.fromScale(1, 1)
	shade.Visible = false
	shade.ZIndex = 16
	shade.Parent = parent
	local panel = box(shade, 0.5, 0.5, 0.96, 0.87, ink, 0.05)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.56
	aspect.Parent = panel
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(936, 600)
	limit.Parent = panel
	local title = label(panel, 0.39, 0.079, 0.71, 0.075, white, "")
	title.TextXAlignment = Enum.TextXAlignment.Left
	local count = label(panel, 0.86, 0.079, 0.2, 0.065, mint, "")
	count.TextXAlignment = Enum.TextXAlignment.Right
	local track = box(panel, 0.5, 0.153, 0.93, 0.018, steel, 0.5)
	local fill = box(track, 0, 0.5, 1, 1, gold, 0.5)
	fill.AnchorPoint = Vector2.new(0, 0.5)
	local board = Instance.new("TextButton")
	board.Name = "WorkSurface"
	board.Text = ""
	board.AutoButtonColor = false
	board.BackgroundColor3 = rgb(28, 53, 87)
	board.BorderSizePixel = 0
	board.Position = UDim2.fromScale(0.035, 0.19)
	board.Size = UDim2.fromScale(0.93, 0.725)
	board.ClipsDescendants = true
	board.Parent = panel
	local prompt = label(panel, 0.5, 0.956, 0.9, 0.048, ice, "")
	local patches: { Patch } = {}
	local tool: Frame? = nil
	local disposal: typeof(Airlock.build(board, 5))? = nil
	local completedUntil = 0
	local pointer: InputObject? = nil
	local last = Vector2.zero
	local lastTime = 0
	local stamp: number? = nil
	local id = ""
	local need, did = 1, 0
	local done = false

	local function stop()
		pointer = nil
		if disposal then
			disposal.holding(false)
		elseif tool then
			tool.Visible = false
		end
	end

	local function progress()
		done = did >= need - 0.00001
		count.Text = if done then "DONE" elseif id == "trash" then ("%d / %d"):format(did, need)
			else ("%d%%"):format(math.floor(100 * did / need))
		if done and stamp then
			stop()
			if disposal then completedUntil = os.clock() + 0.52 end
			onClear(stamp)
		end
	end

	local function render(chore)
		if not chore then
			if not stamp then return end
			stop()
			stamp = nil
			local remaining = completedUntil - os.clock()
			if remaining > 0 then
				shade.Active = false
				task.delay(remaining, function()
					if not stamp then shade.Visible = false end
				end)
			else
				shade.Visible = false
			end
			return
		end
		shade.Active = true
		shade.Visible = true
		if stamp == chore.startedAt then return end
		completedUntil = 0
		stamp = chore.startedAt
		id = chore.id
		local def = ChoreDefs.get(id)
		title.Text = string.upper(def.name)
		prompt.Text = def.verb
		need, did = chore.work or ChoreDefs.workFor(def), 0
		board:ClearAllChildren()
		table.clear(patches)
		local trash = id == "trash"
		disposal = nil
		aspect.AspectRatio = if trash then 1000 / 600 else 1.56
		limit.MaxSize = if trash then Vector2.new(1000, 600) else Vector2.new(936, 600)
		board.ClipsDescendants = not trash
		board.BackgroundTransparency = if trash then 1 else 0
		board.Position = if trash then UDim2.fromScale(0, 0) else UDim2.fromScale(0.035, 0.19)
		board.Size = if trash then UDim2.fromScale(1, 1) else UDim2.fromScale(0.93, 0.725)
		title.Visible, count.Visible, prompt.Visible = not trash, not trash, not trash
		track.ZIndex = 2
		track.Position = UDim2.fromScale(0.5, if trash then 0.993 else 0.153)
		track.Size = if trash then UDim2.fromScale(0.88, 0.006) else UDim2.fromScale(0.93, 0.018)
		fill.BackgroundColor3 = if trash then ice else gold
		if trash then
			local scene = Airlock.build(board, need)
			disposal = scene
			tool = scene.bag
		else
			if id == "dishes" then
				sink(board, patches, math.round(need))
			else
				washroom(board, patches, math.round(need) + 2)
			end
			local brush = box(board, 0, 0, 0.118, 0.145, gold, 0.22)
			brush.Rotation = -20
			if id == "dishes" then
				box(brush, 0.5, 0.85, 1, 0.3, mint, 0.3)
				for i = 1, 3 do dot(brush, 0.23 * i, 0.35, 0.14, rgb(215, 132, 27)) end
				for i = 1, 6 do
					local foam = box(brush, i / 7, 1, 0.19, 0.31 + (i % 3) * 0.12, white, 0.5)
					foam.BackgroundTransparency = 0.2
				end
			else
				brush.BackgroundColor3 = white
				box(brush, 0.5, -0.65, 0.19, 1.7, mint, 0.5)
				for i = 1, 5 do box(brush, i / 6, 0.9, 0.12, 0.72, ice, 0.5) end
			end
			tool = brush
		end
		progress()
		stop()
	end

	local function point(input: InputObject): Vector2
		local pos = Vector2.new(input.Position.X, input.Position.Y) - board.AbsolutePosition
		return pos / board.AbsoluteSize
	end

	local function distance(a: Vector2, b: Vector2): number
		return ((a - b) * Vector2.new(1, 0.5)).Magnitude
	end

	local function scrub(at: Vector2, seconds: number)
		local nearest: Patch? = nil
		local best = math.huge
		for _, patch in patches do
			if patch.left <= 0 then continue end
			local group = patch.group
			local centre = if group == 0 then Vector2.new(0.5, 0.55)
				else plateCentre(group, math.round(need))
			if distance(at, centre) > (if group == 0 then 0.21 else 0.15) then continue end
			local d = distance(at, patch.centre)
			if d < best and d < 0.115 then
				nearest, best = patch, d
			end
		end
		if not nearest then return end
		local amount = math.min(nearest.left, seconds * #patches / (need * Config.SCRUB_SECONDS_PER_UNIT[id]))
		nearest.left -= amount
		did += amount * need / #patches
		nearest.stain.Visible = nearest.left > 0
		nearest.sparkle.Visible = nearest.left <= 0
		local d = nearest.size * math.sqrt(nearest.left)
		nearest.stain.Size = UDim2.fromScale(d, 2 * d)
		progress()
	end

	board.InputBegan:Connect(function(input)
		if pointer or done or not stamp then return end
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local at = point(input)
		if disposal then
			if not disposal.canGrab(at) then return end
			disposal.holding(true)
		end
		pointer = input
		last, lastTime = at, os.clock()
		if tool and id ~= "trash" then
			tool.Position = UDim2.fromScale(at.X, at.Y)
			tool.Visible = true
		end
	end)

	Input.InputChanged:Connect(function(input)
		if not pointer or not tool or done then return end
		if pointer.UserInputType == Enum.UserInputType.Touch then
			if input ~= pointer then return end
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local at = point(input)
		if disposal then
			tool.Position = UDim2.fromScale(math.clamp(at.X, 0.12, 0.88), math.clamp(at.Y, 0.2, 0.8))
			if disposal.inHatch(at) then
				did += 1
				disposal.deposit(did)
				stop()
				progress()
			end
			return
		end
		tool.Position = UDim2.fromScale(at.X, at.Y)
		local now = os.clock()
		if distance(last, at) * board.AbsoluteSize.X < 1 then return end
		scrub(at, math.min(now - lastTime, 0.08))
		last, lastTime = at, now
	end)
	Input.InputEnded:Connect(function(input)
		if input == pointer then stop() end
	end)
	Input.WindowFocusReleased:Connect(stop)
	return { frame = shade, panel = panel, track = track, fill = fill, render = render }
end

return ChoreView
