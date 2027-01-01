--!strict
-- Both the plaza and the private ViewportFrames use these dimensions.
local Themes = {}
Themes.order = { "classic", "cyber", "solar", "luxury" }
Themes.names = { classic = "Orbital Classic", cyber = "Cyber Neon", solar = "Solar Diner", luxury = "Cosmic Luxury" }

function Themes.valid(id: any): boolean
	return type(id) == "string" and table.find(Themes.order, id) ~= nil
end

function Themes.build(frame: CFrame, id: string, index: number)
	local model = Instance.new("Model")
	model.Name = "Facade"
	local solar, cyber, luxury = id == "solar", id == "cyber", id == "luxury"
	local rgb = Color3.fromRGB
	local GOLD = if luxury then rgb(255,193,81) else rgb(255,198,36)
	local WHITE = if solar then rgb(255,237,197) elseif luxury then rgb(252,238,223) else rgb(225,231,255)
	local INK = if luxury then rgb(17,31,68) elseif cyber or solar then rgb(21,20,38) else rgb(40,46,74)
	local STEEL = if cyber then rgb(56,47,93) elseif luxury then rgb(44,56,90) else rgb(81,92,130)
	local CYAN = if luxury then GOLD elseif solar then WHITE else rgb(65,225,255)
	local ORANGE = if luxury then GOLD elseif cyber then rgb(160,53,235) else rgb(255,128,29)
	local BUN = if luxury then GOLD else rgb(234,139,61)
	local LEAF = if luxury then rgb(225,143,42) else rgb(110,182,52)

	local function block(name: string, size: Vector3, at: CFrame, color: Color3, solid: boolean?, lit: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.CastShadow = solid == true
		p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if luxury and color == GOLD and not lit then p.Material = Enum.Material.Metal end
		if luxury and name == "Worktop" then p.Material = Enum.Material.Marble end
		if name == "Collar" and solar then p.Material = Enum.Material.Metal end
		p.Color = color
		p.Size = size
		p.CFrame = frame * at
		p.Parent = model
		return p
	end

	local function disc(name: string, at: CFrame, diameter: number, height: number, color: Color3, solid: boolean?)
		local p = block(name, Vector3.new(height, diameter, diameter),
			at * CFrame.Angles(0, 0, math.pi / 2), color, solid)
		p.Shape = Enum.PartType.Cylinder
	end

	local function oval(name: string, at: CFrame, size: Vector3, color: Color3)
		local p = block(name, size, at, color)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end

	-- Open sides leave a sightline across the plaza from behind the register.
	block("Back", Vector3.new(21.6, 11.4, 0.6), CFrame.new(0, 5.7, -63), INK, true)
	block("Backsplash", Vector3.new(19.6, 6.6, 0.16), CFrame.new(0, 6, -62.66), STEEL)
	block("Rail", Vector3.new(19.6, 0.1, 0.16), CFrame.new(0, 9.35, -62.55), CYAN, false, true)
	for _, side in { -1, 1 } do
		local x = side * 10.55
		block("Pillar", Vector3.new(0.55, 5.6, 0.55), CFrame.new(x, 6.9, -54.35), INK, true)
		for _, y in { 5.45, 8.4 } do
			for _, face in { -1, 1 } do
				block("PostLight", Vector3.new(0.13, 1.65, 0.04),
					CFrame.new(x, y, -54.35 + face * 0.28), CYAN, false, true)
			end
		end
		block("PostCap", Vector3.new(0.8, 0.32, 0.8), CFrame.new(x, 9.55, -54.35), STEEL)
	end
	block("Roof", Vector3.new(22.4, 1.2, 10.8), CFrame.new(0, 12, -58.4), STEEL, true)
	block("Canopy", Vector3.new(22.4, 1.7, 10.8), CFrame.new(0, 10.55, -58.4), if solar then ORANGE else INK, true)
	block("Soffit", Vector3.new(22.6, 0.18, 10.9), CFrame.new(0, 9.64, -58.4), WHITE)
	block("Awning", Vector3.new(22.8, 0.38, 11.1), CFrame.new(0, 9.9, -58.4), ORANGE)
	for x = -8, 8, 8 do
		block("StripLight", Vector3.new(3.6, 0.08, 0.24), CFrame.new(x, 9.52, -53.65),
			Color3.fromRGB(255, 235, 191), false, true)
	end

	local sign = block("OwnerSign", Vector3.new(19, 2.1, 0.5), CFrame.new(0, 11.2, -52.85), if solar then ORANGE else INK)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(1140, 126)
	surface.LightInfluence = 0
	surface.Parent = sign
	local label = Instance.new("TextLabel")
	label.Name = "Owner"
	label.Size = UDim2.fromScale(0.43, 0.82)
	label.Position = UDim2.fromScale(0.285, 0.09)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = if luxury then GOLD elseif cyber then CYAN else WHITE
	label.Text = string.format("%02d", index)
	label.Parent = surface

	block("Worktop", Vector3.new(22.4, 0.38, 3.5), CFrame.new(0, 4, -55), if cyber then STEEL elseif solar or luxury then WHITE else Color3.fromRGB(176, 191, 220))
	block("PrepMat", Vector3.new(7.5, 0.06, 3.38), CFrame.new(0, 4.22, -55), INK)
	disc("PlateRim", CFrame.new(0, 4.28, -54.7), 3.38, 0.06, CYAN)
	disc("Plate", CFrame.new(0, 4.36, -54.7), 3.16, 0.1, WHITE)
	block("Trim", Vector3.new(20.8, 0.16, 0.15), CFrame.new(0, 0.6, -53.45), CYAN, false, true)
	block("FrontInset", Vector3.new(20.8, 2.5, 0.14), CFrame.new(0, 2.2, -53.48), INK)
	-- Side shelves stay outside the cooking camera and add depth from the plaza.
	for _, side in {-1,1} do
		local x = side * 6.3
		block("Shelf",Vector3.new(5,0.18,1),CFrame.new(x,6.4,-62.1),INK)
		for i = -1,1 do
			local height = 1.1 + i*0.22
			disc("Canister",CFrame.new(x + i,6.5 + height/2,-62.1),0.64,height,if i == 0 then CYAN else WHITE)
			disc("Lid",CFrame.new(x + i,6.55 + height,-62.1),0.68,0.12,ORANGE)
		end
	end
	local register = CFrame.new(6.3, 5, -55) * CFrame.Angles(math.rad(-12), 0, 0)
	block("Register", Vector3.new(2.6, 1.8, 0.6), register, INK)
	block("Display", Vector3.new(2.1, 1.3, 0.1), register * CFrame.new(0, 0, 0.31), CYAN, false, true)
	block("CashierDisplay", Vector3.new(2.28, 1.48, 0.08), register * CFrame.new(0, 0, -0.32), STEEL)
	for row = 1, 3 do
		block("Receipt", Vector3.new(1.1, 0.09, 0.05), register * CFrame.new(0.35, 0.62 - row * 0.3, -0.39), WHITE)
	end
	block("Confirm", Vector3.new(0.48, 0.7, 0.05), register * CFrame.new(-0.67, 0, -0.39), CYAN)
	for i, color in { ORANGE, GOLD, WHITE } do
		local x = -8.1 + i * 0.95
		disc("Sauce", CFrame.new(x, 4.85, -55), 0.74, 1.38, color)
		disc("Label", CFrame.new(x, 4.83, -55), 0.76, 0.4, if i == 3 then CYAN else WHITE)
		disc("Nozzle", CFrame.new(x, 5.7, -55), 0.24, 0.4, color)
	end

	local function beam(name: string, a: Vector3, b: Vector3, width: number, color: Color3, lit: boolean?)
		block(name, Vector3.new(width, width, (b-a).Magnitude + width * 0.35),
			CFrame.lookAt((a+b)/2, b), color, false, lit)
	end
	local v = Vector3.new
	local function trim(y: number, width: number, color: Color3, lit: boolean?)
		block("Fascia", v(22.6, width, 0.22), CFrame.new(0,y,-52.7),color,false,lit)
	end
	local function stripe(x: number, y: number, w: number, h: number, color: Color3)
		block("Panel", v(w,h,0.12), CFrame.new(x,y,-53.34),color)
	end
	local function arch(y: number, radius: number, rise: number, color: Color3)
		local last = v(radius,y,-54)
		for i = 1, 14 do
			local angle = math.pi * i / 14
			local point = v(radius * math.cos(angle), y + rise * math.sin(angle), -54)
			beam("Tube",last,point,0.24,color,true)
			last = point
		end
	end

	if cyber then
		local pink = Color3.fromRGB(255,49,211)
		local lime = Color3.fromRGB(58,255,130)
		for _, side in { -1, 1 } do
			for _, y in { 10.7, 11.55 } do
				beam("Fin",v(5*side,y,-52.45),v(11.4*side,y+0.34,-52.45),0.26,pink,true)
			end
			beam("Fin",v(4.1*side,10.2,-52.4),v(5.2*side,12.2,-52.4),0.17,CYAN,true)
			local color = if side == 1 then CYAN else pink
			local prev = v(side*0.28,1.05,-53.18)
			for _, point in {v(side*2.4,1.05,-53.18),v(side*3.7,2.7,-53.18),
				v(side*8.6,2.7,-53.18),v(side*9.8,1.3,-53.18)} do
				beam("Circuit",prev,point,0.16,color,true)
				prev = point
			end
		end
		arch(16.5,4.7,2.55,GOLD)
		arch(13.8,4.45,-0.82,pink)
		for i = -2,2 do
			local x = i*1.45
			beam("Seed",v(x,18.1-x*x*0.12,-54),v(x+0.16,18.35-x*x*0.12,-54),0.16,GOLD,true)
		end
		for i = 0,11 do
			local x = -4.5 + i*0.75
			local dy = if i%2 == 0 then 0.26 else -0.26
			beam("Lettuce",v(x,15.6+dy,-54),v(x+0.75,15.6-dy,-54),0.22,lime,true)
		end
		for _, y in { 13.8, 14.65, 16.5 } do
			beam("Tube",v(-4.5,y,-54),v(4.5,y,-54),0.23,if y == 16.5 then GOLD else pink,true)
		end
		for _, side in { -1,1 } do
			beam("Tube",v(4.5*side,13.8,-54),v(4.5*side,14.65,-54),0.23,pink,true)
		end
	elseif solar then
		local chrome = Color3.fromRGB(183,201,225)
		for _, side in {-1,1} do
			disc("RoundedFascia",CFrame.new(side*10.2,11.17,-54),2.6,2.16,ORANGE)
			disc("ChromeLip",CFrame.new(side*10.2,12.24,-54),2.72,0.22,chrome)
		end
		for _, y in {10.15,12.24} do trim(y,0.22,chrome) end
		for i = -10,10 do
			local lamp = block("Bulb",v(0.38,0.38,0.38),CFrame.new(i,9.6,-52.82),Color3.fromRGB(255,215,133),false,true)
			lamp.Shape = Enum.PartType.Ball
		end
		stripe(0,2.14,19.84,2.48,WHITE)
		for row = 0,2 do
			for col = 0,23 do
				if (col+row)%2 == 0 then
					block("Check",v(0.827,0.827,0.06),CFrame.new((col-11.5)*0.827,1.313+row*0.827,-53.24),INK)
				end
			end
		end
		for _, side in {-1,1} do
			local x = side*10.55
			disc("Post",CFrame.new(x,6.88,-54.35),1.08,5.5,WHITE)
			for _, y in {4.52,9.24} do disc("Collar",CFrame.new(x,y,-54.35),1.35,0.48,chrome) end
			disc("Corner",CFrame.new(x,2,-53.75),1.52,4,ORANGE)
			disc("CornerCap",CFrame.new(x,3.84,-53.75),1.58,0.3,chrome)
		end
		-- Two patties, flowing cheese and a smooth brioche crown.
		disc("BaseBun",CFrame.new(0,13.1,-56),9.2,1,BUN)
		for layer = 0,1 do
			local y = 14.05 + layer*1.55
			disc("Patty",CFrame.new(0,y,-56),9.5,1.08,Color3.fromRGB(104,47,30))
			disc("Cheddar",CFrame.new(0,y+0.63,-56),9.85,0.38,GOLD)
			for i = -1,1 do
				local x = i*3.15 + layer*0.38
				oval("Melt",CFrame.new(x,y+0.36,-56+math.sqrt(23-x*x)),v(1.2,1.06,0.48),GOLD)
			end
		end
		disc("Sauce",CFrame.new(0,14.94,-56),9.1,0.22,Color3.fromRGB(205,44,29))
		oval("Brioche",CFrame.new(0,16.45,-56),v(9.6,4.5,9.6),BUN)
	else
		for i = -10,10 do stripe(i,2.14,0.08,2.48,STEEL) end
		if luxury then
			for _, y in {10.12,12.42} do trim(y,0.15,GOLD) end
			for _, side in {-1,1} do
				local x = side*10.55
				for _, y in {4.46,9.32} do disc("Collar",CFrame.new(x,y,-54.35),1.16,0.4,GOLD) end
				for i = 0,3 do
					beam("Fan",v(side*4.8,10.45,-52.44),v(side*(6.1+i*1.23),12.04-i*0.42,-52.44),0.105,GOLD)
					beam("Fan",v(0,0.95,-53.16),v(side*(0.4+i*0.97),3.23-i*0.58,-53.16),0.13,GOLD)
				end
			end
			local function orbit(t: number)
				return v(6.8*math.cos(t),15.6+1.3*math.cos(t)+0.52*math.sin(t),-56+6*math.sin(t))
			end
			for i = 1,36 do
				beam("Orbit",orbit((i-1)*math.pi/18),orbit(i*math.pi/18),0.11,GOLD,true)
			end
			for _, t in {0.45,2.7} do oval("Moon",CFrame.new(orbit(t)),v(0.85,0.85,0.85),GOLD) end
		else
			for _, side in {-1,1} do
				beam("SideLight",v(side*6,11,-52.46),v(side*10.4,11,-52.46),0.24,CYAN,true)
			end
		end
		-- The burger silhouette stays readable from the opposite side of the plaza.
		disc("BaseBun", CFrame.new(0, 13.2, -56), 9.8, 1.2, BUN)
		disc("Lettuce", CFrame.new(0, 14, -56), 10.4, 0.5, LEAF)
		disc("Patty", CFrame.new(0, 14.9, -56), 10, 1.35, if luxury then Color3.fromRGB(188,107,30) else Color3.fromRGB(106, 54, 36))
		block("Cheese", Vector3.new(8.9, 0.48, 8.9), CFrame.new(0, 15.7, -56)
			* CFrame.Angles(0, math.rad(34), 0), GOLD)
		oval("Crown", CFrame.new(0, 16.55, -56), Vector3.new(10, 4.5, 10), BUN)
		for x = -3, 3, 1.5 do
			local y = if x == 0 then 18.3 else 17.65
			local z = 5 * math.sqrt(1 - (x / 5)^2 - ((y - 16.55) / 2.25)^2)
			oval("Sesame", CFrame.new(x, y, -56 + z), Vector3.new(0.55, 0.24, 0.33), WHITE)
		end
	end
	return model, label
end

return Themes
