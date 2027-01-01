--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Airlock = require(script.Parent.Airlock)
local loadSprite = require(script.Parent.LoadSprite)
local atlas = require(script.Parent.ChoreIconPixels)
local Bubbles = {}
local rgb = Color3.fromRGB
local navy, ice, white = rgb(15, 20, 48), rgb(156, 193, 235), rgb(238, 248, 255)
local cyan, amber, red = rgb(80, 246, 255), rgb(255, 195, 57), rgb(255, 67, 99)
local dim = rgb(52, 64, 99)
local segments = 40

local function place(f: GuiObject, parent: Instance, x: number, y: number, w: number, h: number, color: Color3)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	f.Parent = parent
end

local function shape(parent: Instance, x: number, y: number, w: number, h: number, color: Color3)
	local f = Instance.new("Frame")
	place(f, parent, x, y, w, h, color)
	return f
end

local function icon(parent: Instance, id: string, texture: EditableImage?)
	local art = shape(parent, 0.5, 0.41, 0.62, 0.58, navy)
	art.BackgroundTransparency = 1
	if id == "trash" then
		Airlock.bagIcon(art)
	elseif texture then
		local sprite = Instance.new("ImageLabel")
		sprite.Name = "ChoreIcon"
		sprite.BackgroundTransparency = 1
		sprite.Size = UDim2.fromScale(1, 1)
		sprite.ScaleType = Enum.ScaleType.Fit
		sprite.ImageContent = Content.fromObject(texture)
		sprite.ImageRectSize = Vector2.new(atlas.size, atlas.size)
		sprite.ImageRectOffset = Vector2.new(if id == "dishes" then 0 else atlas.size, 0)
		sprite.Parent = art
	-- Retain the drawn icons on devices without editable image support.
	elseif id == "dishes" then
		for i = 2, 0, -1 do
			local y = 0.32 + i * 0.17
			shape(art, 0.45, y + 0.09, 0.86, 0.38, ice)
			shape(art, 0.45, y, 0.9, 0.4, white)
		end
		shape(art, 0.45, 0.32, 0.65, 0.23, ice)
		shape(art, 0.36, 0.31, 0.22, 0.12, rgb(164, 78, 38))
		shape(art, 0.78, 0.72, 0.46, 0.28, amber).Rotation = -28
	else
		shape(art, 0.32, 0.26, 0.48, 0.48, ice)
		shape(art, 0.32, 0.13, 0.55, 0.14, white)
		shape(art, 0.42, 0.8, 0.47, 0.33, ice)
		shape(art, 0.53, 0.61, 0.79, 0.45, ice)
		shape(art, 0.53, 0.52, 0.84, 0.31, white)
		shape(art, 0.53, 0.52, 0.59, 0.14, rgb(139, 208, 75))
	end
end

function Bubbles.build(root: Instance, accept: (string, number) -> ())
	local rail = Instance.new("Frame")
	rail.Name = "ChoreBubbles"
	rail.BackgroundTransparency = 1
	rail.AnchorPoint = Vector2.new(1, 0.5)
	rail.Position = UDim2.fromScale(0.98, 0.45)
	rail.Size = UDim2.fromScale(0.14, 0.46)
	rail.ZIndex = 12
	rail.Parent = root
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(92, 300)
	limit.Parent = rail
	local buttons = {}
	local ok, texture = pcall(loadSprite, atlas, 2)
	for _, id in { "dishes", "trash", "toilet" } do
		local button = Instance.new("TextButton")
		button.Name = id
		button.Text = ""
		button.Visible = false
		place(button, rail, 0.5, 0.5, 1, 0.29, navy)
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.Parent = button
		local ring = {}
		for i = 1, segments do
			local angle = (i - 0.5) * 360 / segments
			local theta = math.rad(angle)
			local piece = shape(button, 0.5 + 0.48 * math.sin(theta), 0.5 - 0.48 * math.cos(theta), 0.089, 0.055, dim)
			piece.Rotation = angle
			ring[i] = piece
		end
		icon(button, id, if ok then texture else nil)
		local timer = Instance.new("TextLabel")
		timer.Name = "Timer"
		place(timer, button, 0.5, 0.81, 0.61, 0.28, navy)
		timer.Font = Enum.Font.GothamBold
		timer.TextScaled = true
		timer.TextColor3 = white
		local deadline = 0
		button.Activated:Connect(function()
			if button.Visible and deadline > workspace:GetServerTimeNow() then accept(id, deadline) end
		end)
		local last, seconds = -1, -1
		table.insert(buttons, function(pending, clock: number, slot: number)
			local due = pending and pending[id]
			if not due then
				if button.Visible then button.Visible = false end
				return false
			end
			deadline = due
			local y = 0.16 + slot * 0.34
			if button.Position.Y.Scale ~= y and math.abs(button.Position.Y.Scale - y) > 0.001 then
				button.Position = UDim2.fromScale(0.5, y)
			end
			if not button.Visible then button.Visible = true end
			local left = math.max(0, deadline - clock)
			local ticks = math.ceil(left * segments / Config.CHORE_RESPONSE_SECONDS)
			local color = if left <= 2 then red elseif left <= 5 then amber else cyan
			if seconds ~= math.ceil(left) then
				seconds = math.ceil(left)
				timer.Text = tostring(seconds) .. "s"
				timer.TextColor3 = color
			end
			if ticks ~= last then
				last = ticks
				for i, piece in ring do piece.BackgroundColor3 = if i <= ticks then color else dim end
			end
			button.BackgroundColor3 = if left <= 2 then navy:Lerp(red, 0.18 + 0.12 * math.sin(clock * 12)) else navy
			return true
		end)
	end
	return function(pending, clock: number)
		local slot = 0
		for _, update in buttons do
			if update(pending, clock, slot) then slot += 1 end
		end
	end
end

return Bubbles
