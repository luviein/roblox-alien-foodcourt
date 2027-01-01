--!strict
-- One shared plot. The frame starts at the plaza centre and faces the window.
-- Keep the middle lane and the two future stall sites at (+/-23, -56) clear.
local Restaurant = {}

local WHITE = Color3.fromRGB(225, 231, 255)
local INK = Color3.fromRGB(40, 46, 74)
local STEEL = Color3.fromRGB(81, 92, 130)
local CYAN = Color3.fromRGB(65, 225, 255)
local ORANGE = Color3.fromRGB(255, 128, 29)
local GOLD = Color3.fromRGB(255, 198, 36)
local BUN = Color3.fromRGB(234, 139, 61)
local LEAF = Color3.fromRGB(110, 182, 52)

function Restaurant.build(parent: Model, index: number, frame: CFrame)
	local model = Instance.new("Model")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.Name = string.format("Restaurant%02d", index)

	local function block(name: string, size: Vector3, at: CFrame, color: Color3, solid: boolean?, lit: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.CastShadow = solid == true
		p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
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
	block("Canopy", Vector3.new(22.4, 1.7, 10.8), CFrame.new(0, 10.55, -58.4), INK, true)
	block("Soffit", Vector3.new(22.6, 0.18, 10.9), CFrame.new(0, 9.64, -58.4), WHITE)
	block("Awning", Vector3.new(22.8, 0.38, 11.1), CFrame.new(0, 9.9, -58.4), ORANGE)
	for x = -8, 8, 8 do
		block("StripLight", Vector3.new(3.6, 0.08, 0.24), CFrame.new(x, 9.52, -53.65),
			Color3.fromRGB(255, 235, 191), false, true)
	end

	local sign = block("OwnerSign", Vector3.new(19, 2.1, 0.5), CFrame.new(0, 11.2, -52.85), INK)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(1140, 126)
	surface.LightInfluence = 0
	surface.Parent = sign
	local label = Instance.new("TextLabel")
	label.Name = "Owner"
	label.Size = UDim2.fromScale(0.96, 0.85)
	label.Position = UDim2.fromScale(0.02, 0.075)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = WHITE
	label.Text = string.format("STALL %02d", index)
	label.Parent = surface

	local counter = block("Counter", Vector3.new(21.8, 4, 3), CFrame.new(0, 2, -55), STEEL, true)
	block("Worktop", Vector3.new(22.4, 0.38, 3.5), CFrame.new(0, 4, -55), Color3.fromRGB(176, 191, 220))
	block("PrepMat", Vector3.new(7.5, 0.06, 3.38), CFrame.new(0, 4.22, -55), INK)
	disc("PlateRim", CFrame.new(0, 4.28, -54.7), 3.38, 0.06, CYAN)
	disc("Plate", CFrame.new(0, 4.36, -54.7), 3.16, 0.1, WHITE)
	block("Trim", Vector3.new(20.8, 0.16, 0.15), CFrame.new(0, 0.6, -53.45), CYAN, false, true)
	block("FrontInset", Vector3.new(20.8, 2.5, 0.14), CFrame.new(0, 2.2, -53.48), INK)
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

	-- The burger silhouette stays readable from the opposite side of the plaza.
	disc("BaseBun", CFrame.new(0, 13.2, -56), 9.8, 1.2, BUN)
	disc("Lettuce", CFrame.new(0, 14, -56), 10.4, 0.5, LEAF)
	disc("Patty", CFrame.new(0, 14.9, -56), 10, 1.35, Color3.fromRGB(106, 54, 36))
	block("Cheese", Vector3.new(8.9, 0.48, 8.9), CFrame.new(0, 15.7, -56)
		* CFrame.Angles(0, math.rad(34), 0), GOLD)
	oval("Crown", CFrame.new(0, 16.55, -56), Vector3.new(10, 4.5, 10), BUN)
	for x = -3, 3, 1.5 do
		local y = if x == 0 then 18.3 else 17.65
		local z = 5 * math.sqrt(1 - (x / 5)^2 - ((y - 16.55) / 2.25)^2)
		oval("Sesame", CFrame.new(x, y, -56 + z), Vector3.new(0.55, 0.24, 0.33), WHITE)
	end

	local seats: { CFrame } = {}
	for _, side in { -1, 1 } do
		local tableAt = CFrame.new(side * 15, 0, -37)
		disc("TableBase", tableAt * CFrame.new(0, 1.35, 0), 1.6, 2.7, STEEL, true)
		disc("TableTop", tableAt * CFrame.new(0, 2.9, 0), 6, 0.45, WHITE, true)
		for seat = 1, 4 do
			local stool = tableAt * CFrame.Angles(0, seat * math.pi / 2, 0) * CFrame.new(0, 0, 4.6)
			disc("StoolBase", stool * CFrame.new(0, 0.8, 0), 1.1, 1.6, STEEL, true)
			disc("StoolTop", stool * CFrame.new(0, 1.8, 0), 2.35, 0.55, ORANGE, true)
			local facing = frame * CFrame.lookAt(stool.Position, tableAt.Position)
			if seat == 2 or seat == (if side == 1 then 3 else 1) then
				table.insert(seats, facing)
			elseif seat == 4 then
				local anchor = Instance.new("Attachment")
				anchor.Name = "Diner"
				anchor.CFrame = counter.CFrame:ToObjectSpace(facing)
				anchor:SetAttribute("Offset", index * 7 + side * 4)
				anchor.Parent = counter
				anchor:AddTag("AFC_Diner")
			end
		end

		local planter = CFrame.new(side * 14, 0, -28)
		disc("Planter", planter * CFrame.new(0, 1, 0), 4.5, 2, WHITE, true)
		for i = 1, 5 do
			local at = planter * CFrame.Angles(0, i * math.pi * 2 / 5, 0)
				* CFrame.new(0, 2.9, 1) * CFrame.Angles(math.rad(39), 0, 0)
			oval("Leaf", at, Vector3.new(1.5, 3.7, 0.75),
				if i % 2 == 0 then LEAF else Color3.fromRGB(47, 137, 81))
		end
	end

	model.Parent = parent
	return { model = model, counter = counter, label = label, seats = seats }
end

return Restaurant
