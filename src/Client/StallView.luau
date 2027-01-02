--!strict
-- Local models never enter Workspace. Only Confirm sends a theme ID.
local Kit = require(game:GetService("ReplicatedStorage").Shared.StallKit)
local rgb = Color3.fromRGB
local navy, ink, white = rgb(12,23,53), rgb(6,12,32), rgb(239,247,255)
local aqua, edge = rgb(58,239,243), rgb(94,134,202)

local function widget(parent: Instance, class: string, name: string, x: number, y: number,
	w: number, h: number, color: Color3, text: string?): any
	local item: any = Instance.new(class)
	item.Name = name
	item.Position = UDim2.fromScale(x,y)
	item.Size = UDim2.fromScale(w,h)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	if text then
		item.Text = text
		item.Font = Enum.Font.GothamBold
		item.TextScaled = true
		item.TextColor3 = white
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = if name == "Heading" then 38 else 23
		limit.Parent = item
	end
	if class == "TextLabel" then item.BackgroundTransparency = 1 end
	item.Parent = parent
	return item
end

local function round(item: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0,radius)
	corner.Parent = item
end

local function stroke(item: GuiObject)
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Color = edge
	line.Thickness = 2
	line.Parent = item
	return line
end

local function preview(card: GuiObject, id: string, index: number, selection: { [string]: string }?)
	local view: ViewportFrame = widget(card,"ViewportFrame","Preview",0.008,0.016,0.984,0.77,rgb(28,45,89))
	round(view,9)
	view.Ambient = rgb(209,215,238)
	view.LightColor = rgb(255,238,210)
	view.LightDirection = Vector3.new(0.4,-0.7,-0.6)
	-- SurfaceGuis do not draw inside a ViewportFrame. Project the stall number
	-- onto the same fascia when the card changes size.
	local number = widget(view,"TextLabel","Number",0,0,0.24,0.072,ink,string.format("%02d",index))
	number.AnchorPoint = Vector2.new(0.5,0.5)
	number.TextColor3 = if id == "luxury" then rgb(255,206,104) elseif id == "cyber" then aqua else white
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(-11,10,37), Vector3.new(0,9,0))
	camera.Parent = view
	view.CurrentCamera = camera
	local function fit()
		local size = view.AbsoluteSize
		camera.FieldOfView = math.clamp(math.deg(2*math.atan(math.max(10.95,15*size.Y/math.max(1,size.X))/38)),20,100)
		local p = camera.CFrame:PointToObjectSpace(Vector3.new(0,11.2,3.4))
		local scale = size.Y / (-2*p.Z*math.tan(math.rad(camera.FieldOfView/2)))
		number.Position = UDim2.new(0.5,p.X*scale,0.5,-p.Y*scale)
	end
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local model = Kit.build(CFrame.new(0,0,56),index,selection or {theme = id})
	model.Parent = view
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(80,0.2,42)
	floor.Position = Vector3.new(0,-0.1,0)
	floor.Color = rgb(121,143,209)
	floor.Parent = view
	local function orient(angle: number, visitor: boolean)
		local radius = if visitor then 34 else 39
		local height = if visitor then 6 else 13
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle)*radius,height,math.cos(angle)*radius),Vector3.new(0,9,0))
		number.Visible = math.cos(angle) > 0.5
		fit()
	end
	return view, orient, number
end

return { widget = widget, round = round, stroke = stroke, preview = preview }
