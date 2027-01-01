--!strict
-- Work directly at the owner's replicated counter. Only food and ticket
-- presentation are private. The room, other players and seating stay live.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Settings = require(script.Parent.Settings)

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Scene = {}

function Scene.build()
	local folder = Instance.new("Folder")
	folder.Name = "AFC_LocalVisuals"
	folder.Parent = workspace
	return { folder = folder, slots = {} }
end

-- A counter faces local +Z, so screen right is its negative X axis.
function Scene.place(scene, counter: CFrame)
	local floor = counter * CFrame.new(0, -2, 0) * CFrame.Angles(0, math.pi, 0)
	scene.frame = floor
	scene.plateTop = floor:PointToWorldSpace(Vector3.new(0, 4.41, -0.3))
	for i = 1, 4 do
		scene.slots[i] = floor * CFrame.new((i - 2.5) * Config.QUEUE_SPACING, 0, -6.5)
	end
	scene.spawnCFrame = floor * CFrame.new(Config.QUEUE_SPAWN_X, 0, -6.5)
	scene.exitCFrame = floor * CFrame.new(-18, 0, -6.5)
	scene.angryExit = floor * CFrame.new(18, 0, -9)
	scene.waitCFrame = floor * CFrame.new(10.1, 0, -6.5)
	local eye = counter * CFrame.new(0, 5.85, -7) * CFrame.Angles(0, math.pi, 0)
	scene.camera = eye * CFrame.Angles(math.rad(-16), 0, 0)
	scene.prepCamera = eye * CFrame.Angles(math.rad(-24), 0, 0)
end

-- Hide just the local chef, including accessories added after respawn.
local hidden: { [BasePart | Decal]: number } = {}
local effects: { [ParticleEmitter | Trail | Beam]: boolean } = {}
local added: RBXScriptConnection? = nil
local respawn: RBXScriptConnection? = nil

local function restore()
	if added then added:Disconnect() end
	for p, alpha in hidden do
		if p.Parent then p.LocalTransparencyModifier = alpha end
	end
	table.clear(hidden)
	for effect, enabled in effects do
		if effect.Parent then effect.Enabled = enabled end
	end
	table.clear(effects)
end

local function hideCharacter(character: Model)
	restore()
	local function hide(obj: Instance)
		if obj:IsA("BasePart") or obj:IsA("Decal") then
			hidden[obj] = obj.LocalTransparencyModifier
			obj.LocalTransparencyModifier = 1
		elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
			effects[obj] = obj.Enabled
			obj.Enabled = false
			if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then obj:Clear() end
		end
	end
	for _, obj in character:GetDescendants() do hide(obj) end
	added = character.DescendantAdded:Connect(hide)
end

-- --------------------------------------------------------------- camera ----

local shakeAmount = 0
local shakeDecay = 1

-- A short kick on the camera. Used sparingly: Perfect serves and fumbles only.
-- Failure gets a dull thud and no shake -- never reward a mistake with spectacle.
function Scene.shake(amount: number, duration: number?)
	if not Settings.values.screenShake then
		return
	end
	shakeAmount = math.max(shakeAmount, amount)
	shakeDecay = 1 / math.max(duration or 0.25, 0.05)
end

function Scene.lockCamera(scene)
	local player = Players.LocalPlayer
	if player.Character then hideCharacter(player.Character) end
	respawn = player.CharacterAdded:Connect(hideCharacter)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 62

	local locked = scene.camera
	local blend = 0
	camera.CFrame = locked

	-- Re-assert every frame: respawning otherwise hands the camera back to
	-- the default controller.
	RunService:BindToRenderStep("AFC_Camera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end

		cam.CameraType = Enum.CameraType.Scriptable
		-- Look out across the plaza until the prep panel needs room below the plate.
		local target = if scene.preparing then 1 else 0
		if blend ~= target then
			blend += (target - blend) * (1 - math.exp(-18 * dt))
			if math.abs(target - blend) < 0.001 then blend = target end
			locked = scene.camera:Lerp(scene.prepCamera, blend)
		end

		if shakeAmount > 0.0001 then
			shakeAmount = math.max(0, shakeAmount - shakeDecay * shakeAmount * dt * 6)
			local offset = Vector3.new(
				(math.random() - 0.5) * shakeAmount,
				(math.random() - 0.5) * shakeAmount,
				0
			)
			cam.CFrame = locked * CFrame.new(offset)
		else
			shakeAmount = 0
			cam.CFrame = locked
		end
	end)
end

function Scene.explore()
	if respawn then respawn:Disconnect() end
	restore()
	shakeAmount = 0
	RunService:UnbindFromRenderStep("AFC_Camera")
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 70
		camera.CameraType = Enum.CameraType.Custom
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then camera.CameraSubject = humanoid end
	end
	Lighting.Ambient = Color3.fromRGB(178, 180, 211)
	Lighting.OutdoorAmbient = Color3.fromRGB(185, 188, 213)
	Lighting.Brightness = 2.4
	Lighting.ClockTime = 13
	Lighting.FogEnd = 520
	Lighting.FogColor = Color3.fromRGB(19, 23, 63)
end

return Scene
