--!strict
-- One shared plot. The frame starts at the plaza centre and faces the window.
-- Keep the middle lane and the two future stall sites at (+/-23, -56) clear.
local Themes = require(game:GetService("ReplicatedStorage").Shared.StallThemes)
local Restaurant = {}

local WHITE = Color3.fromRGB(225, 231, 255)
local STEEL = Color3.fromRGB(81, 92, 130)
local ORANGE = Color3.fromRGB(255, 128, 29)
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

	local counter = block("Counter", Vector3.new(21.8, 4, 3), CFrame.new(0, 2, -55), STEEL, true)
	local facade, label = Themes.build(frame, "classic", index)
	facade.Parent = model
	model:SetAttribute("Theme", "classic")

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
