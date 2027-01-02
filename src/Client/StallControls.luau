--!strict
-- On the editor's 1144 x 554 design canvas, the parent UIScale handles resizing.
local Controls = {}
local white = Color3.fromRGB(232,242,255)
local function bar(parent: Instance, x: number, y: number, w: number, h: number, angle: number?, color: Color3?)
	local f = Instance.new("Frame")
	f.Name = "Stroke"
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5,0.5)
	f.Position = UDim2.fromOffset(x,y)
	f.Size = UDim2.fromOffset(w,h)
	f.Rotation = angle or 0
	f.BackgroundColor3 = color or white
	f.Parent = parent
	return f
end

local function dot(parent: Instance, x: number, y: number, d: number, color: Color3)
	local f = bar(parent,x,y,d,d,0,color)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5,0)
	corner.Parent = f
end

function Controls.header(panel: Frame, badge: Frame, balance: Frame)
	local cyan = Color3.fromRGB(77,198,223)
	for i = 0,2 do
		for j = 0,15 do
			bar(panel,365+i*18+j,35-j,11,1.1,0,cyan)
		end
	end
	bar(panel,1064,38,1,29,0,Color3.fromRGB(64,92,136))
	-- Shop outline, awning and door.
	bar(badge,25,8,26,2)
	bar(badge,11,13,2,11,23)
	bar(badge,39,13,2,11,-23)
	for i = 0,3 do
		local x = 13+i*8
		bar(badge,x,21,5,2)
		bar(badge,x-3,19,2,4,-35)
		bar(badge,x+3,19,2,4,35)
		if i < 3 then bar(badge,x+4,13,2,10) end
	end
	for _, x in {13,37} do bar(badge,x,29,2,14) end
	bar(badge,25,36,28,2)
	bar(badge,25,32,6,9)
	dot(balance,19,16,22,Color3.fromRGB(243,161,19))
	dot(balance,19,16,18,Color3.fromRGB(255,240,138))
	dot(balance,19,16,14,Color3.fromRGB(255,184,18))
	bar(balance,19,16,7,7,45,Color3.fromRGB(255,238,121))
end

function Controls.reset(parent: GuiObject)
	for _, side in {-1,1} do
		for i = 0,8 do
			local angle = math.rad(20 + i*15)
			bar(parent,27 + side*7*math.cos(angle),18 + side*7*math.sin(angle),3,2.5,math.deg(angle))
		end
		local x,y = 27 - side*6,18 + side*4
		bar(parent,x,y,6,2)
		bar(parent,x - side*2,y - side*2,2,6)
	end
end

function Controls.eye(parent: GuiObject)
	for _, side in {-1,1} do
		for _, y in {-1,1} do bar(parent,22+side*5,14+y*3,11,2,side*y*-32) end
	end
	dot(parent,22,14,6,white)
end

function Controls.expand(parent: GuiObject, inward: boolean)
	parent:ClearAllChildren()
	for _, x in {-1,1} do
		for _, y in {-1,1} do
			local a = if inward then 2 else 6
			local b = 4
			bar(parent,18+x*a,14+y*b,2,6)
			bar(parent,18+x*b,14+y*a,6,2)
		end
	end
end

function Controls.arrow(parent: GuiObject, side: number)
	for _, y in {-1,1} do bar(parent,18,14+y*2.6,10,3,side*y*-45) end
end

function Controls.pencil(parent: GuiObject)
	bar(parent,501,23,12,5,-45)
	bar(parent,501,23,9,1,-45,Color3.fromRGB(39,56,88))
	bar(parent,507,17,3,5,-45)
	bar(parent,495,29,3,3)
end
return Controls
