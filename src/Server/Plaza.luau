--!strict
-- Shared walkable station. Each plot looks down its own -Z axis from the hub.
local Plaza = {}

local HUB = CFrame.new(0, 100, 0)
local WHITE = Color3.fromRGB(229, 230, 255)
local CYAN = Color3.fromRGB(53, 227, 255)
local INK = Color3.fromRGB(42, 44, 77)
local NEON = Enum.Material.Neon
local UP = CFrame.Angles(0, 0, math.pi / 2)

Plaza.colors = {
	Color3.fromRGB(255, 193, 53),
	CYAN,
	Color3.fromRGB(255, 93, 109),
	Color3.fromRGB(198, 111, 255),
	Color3.fromRGB(129, 229, 77),
}

local STEP = 2 * math.pi / #Plaza.colors

function Plaza.plotFrame(index: number): CFrame
	return HUB * CFrame.Angles(0, -(index - 1) * STEP, 0)
end

local function part(model: Model, name: string, cf: CFrame, size: Vector3, color: Color3,
	solid: boolean?, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = p.CanCollide
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = shape or Enum.PartType.Block
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = model
	return p
end

local function disc(model: Model, name: string, y: number, diameter: number, height: number,
	color: Color3, solid: boolean?, material: Enum.Material?)
	part(model, name, HUB * CFrame.new(0, y, 0) * UP, Vector3.new(height, diameter, diameter),
		color, solid, material, Enum.PartType.Cylinder)
end

local function fountain(model: Model)
	disc(model, "Concourse", -0.07, 41, 0.18, WHITE)
	disc(model, "Promenade", -0.05, 40, 0.18, Color3.fromRGB(114, 117, 160))
	disc(model, "Basin", 0.7, 18, 1.4, WHITE, true)
	disc(model, "Rim", 0.5, 18.1, 0.18, CYAN, false, NEON)
	disc(model, "Pool", 1.4, 16, 0.15, Color3.fromRGB(43, 167, 251), false, NEON)
	local planet = HUB * CFrame.new(0, 6.3, 0)
	part(model, "Sun", planet, Vector3.one * 8.6, Color3.fromRGB(255, 145, 37), true, nil, Enum.PartType.Ball)
	local tilt = planet * CFrame.Angles(0.25, 0, 0.32)
	part(model, "Orbit", tilt * UP, Vector3.new(0.22, 15, 15), CYAN, false, NEON, Enum.PartType.Cylinder)
	part(model, "OrbitInset", tilt * UP, Vector3.new(0.26, 14.3, 14.3), Color3.fromRGB(50, 128, 233),
		false, nil, Enum.PartType.Cylinder).Transparency = 0.35
end

local function entrance(model: Model, index: number, color: Color3)
	local plot = Plaza.plotFrame(index)
	for _, sign in { -1, 1 } do
		local edge = plot * CFrame.Angles(0, sign * STEP / 2, 0)
		part(model, "Boundary", edge * CFrame.new(sign * 0.6, 0, -49.5), Vector3.new(0.8, 0.1, 59), color)
		part(model, "Lane", plot * CFrame.new(sign * 6, 0, -36), Vector3.new(0.24, 0.08, 18), color)
	end
	-- The Back face is rotated up, with the top of the number pointing at its stall.
	local cf = plot * CFrame.new(0, 0.05, -23.5) * CFrame.Angles(-math.pi / 2, 0, 0)
	part(model, "Border", cf, Vector3.new(12.5, 7.5, 0.08), color)
	local badge = part(model, "Entrance", cf * CFrame.new(0, 0, 0.045), Vector3.new(11.6, 6.6, 0.08), INK)
	local board = Instance.new("SurfaceGui")
	board.Face = Enum.NormalId.Back
	board.CanvasSize = Vector2.new(580, 330)
	board.LightInfluence = 0
	board.Parent = badge
	local number = Instance.new("TextLabel")
	number.BackgroundTransparency = 1
	number.Size = UDim2.fromScale(1, 1)
	number.Font = Enum.Font.GothamBlack
	number.TextScaled = true
	number.TextColor3 = WHITE
	number.Text = string.format("%02d", index)
	number.Parent = board
end

local function observatory(model: Model)
	local rng = Random.new(734)
	local segments = #Plaza.colors * 3
	local arc = math.pi * 2 / segments
	local width = 160 * math.tan(arc / 2)
	for i = 1, segments do
		local frame = HUB * CFrame.Angles(0, i * arc, 0)
		local wall = frame * CFrame.new(0, 0, -80)
		part(model, "Glass", wall * CFrame.new(0, 17, 0), Vector3.new(width + 0.2, 34, 0.5),
			Color3.fromRGB(98, 114, 238), true).Transparency = 0.9
		part(model, "Sill", wall * CFrame.new(0, 1.3, 0), Vector3.new(width + 0.8, 2.6, 2), WHITE, true)
		part(model, "Rail", wall * CFrame.new(0, 6, 0), Vector3.new(width, 0.36, 1), WHITE)
		local rib = wall * CFrame.new(width / 2, 0, 0) * CFrame.Angles(0, -arc / 2, 0)
		part(model, "Pillar", rib * CFrame.new(0, 13, 0), Vector3.new(2, 26, 3), WHITE, true)
		part(model, "Strip", rib * CFrame.new(0, 14, 1.55), Vector3.new(0.8, 7, 0.2), CYAN, false, NEON)
		part(model, "Arch", rib * CFrame.new(0, 30, 5) * CFrame.Angles(0.84, 0, 0), Vector3.new(2, 15, 3), WHITE)
		part(model, "Canopy", wall * CFrame.new(0, 34, 10), Vector3.new(width, 2, 6), WHITE)
		part(model, "Lamp", wall * CFrame.new(0, 32.95, 10), Vector3.new(17, 0.16, 1),
			Color3.fromRGB(255, 189, 98), false, NEON)
		-- Distant scenery sits outside the collision wall, giving parallax on walks.
		part(model, "Space", frame * CFrame.new(0, 19, -130), Vector3.new(56, 116, 1),
			Color3.fromRGB(13, 18, 58))
		for _ = 1, 7 do
			local cf = frame * CFrame.new(rng:NextNumber(-24, 24), rng:NextNumber(-5, 51), -126)
			part(model, "Star", cf, Vector3.one * rng:NextNumber(0.17, 0.57), WHITE, false, NEON, Enum.PartType.Ball)
		end
	end
	local globe = HUB * CFrame.new(22, 4, -104)
	part(model, "Ocean", globe, Vector3.one * 43, Color3.fromRGB(52, 119, 229), false, nil, Enum.PartType.Ball)
	part(model, "Atmosphere", globe, Vector3.one * 44, CYAN, false, NEON, Enum.PartType.Ball).Transparency = 0.81
end

function Plaza.build(): Model
	local model = Instance.new("Model")
	model.Name = "OrbitalPlaza"
	disc(model, "Deck", -1, 166, 2, Color3.fromRGB(134, 139, 180), true)
	disc(model, "Ceiling", 36, 166, 1, INK)
	disc(model, "HubLight", 35.4, 32, 0.24, CYAN, false, NEON)
	disc(model, "HubInset", 35.2, 31, 0.3, WHITE)
	fountain(model)
	for index, color in Plaza.colors do
		entrance(model, index, color)
	end
	observatory(model)
	model.Parent = workspace
	return model
end

return Plaza
