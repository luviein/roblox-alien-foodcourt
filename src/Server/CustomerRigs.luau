--!strict
-- Pre-builds a pool of R15 customer rigs at server start and parks them in
-- ReplicatedStorage for clients to clone.
--
-- Why the server, and why a pool:
--   * CreateHumanoidModelFromDescription makes web requests to load clothing,
--     hair and faces. Doing that once at startup is reliable; doing it per
--     customer mid-rush would stall the queue.
--   * Clients clone from the pool instantly, so a customer can walk in the
--     same frame their ticket appears.
--
-- If asset pools in AvatarPool are empty (or the web calls fail), the rigs are
-- still built -- just plain-bodied. The client falls back to the procedural
-- alien if the pool ends up empty entirely, so this can never hard-fail.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AvatarPool = require(Shared.AvatarPool)

local CatalogSource = require(script.Parent.CatalogSource)

local CustomerRigs = {}

local FOLDER_NAME = "CustomerRigs"

local function randomIn(rng: Random, range: { number }): number
	return rng:NextNumber(range[1], range[2])
end

-- HumanoidDescription accessory fields take a comma-separated string of ids.
local function accessoryString(id: number?): string
	return if id then tostring(id) else ""
end

-- `pools` comes from CatalogSource: hand-picked ids where you supplied them,
-- live catalog results where you did not, and every id already verified.
local function buildDescription(rng: Random, pools): HumanoidDescription
	local description = Instance.new("HumanoidDescription")

	local shirt = AvatarPool.pick(pools.Shirts, rng)
	local pants = AvatarPool.pick(pools.Pants, rng)
	local face = AvatarPool.pick(pools.Faces, rng)

	if shirt then
		description.Shirt = shirt
	end
	if pants then
		description.Pants = pants
	end
	if face then
		description.Face = face
	end

	description.HairAccessory = accessoryString(AvatarPool.pick(pools.Hair, rng))
	description.HatAccessory = accessoryString(AvatarPool.pick(pools.Hats, rng))
	description.FaceAccessory = accessoryString(AvatarPool.pick(pools.FaceAccessories, rng))

	-- Body colour needs no assets, so this carries the variety on its own.
	local tones = AvatarPool.tones()
	local tone = tones[rng:NextInteger(1, #tones)]
	local limbTone = tone:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.15))

	description.HeadColor = tone
	description.TorsoColor = limbTone
	description.LeftArmColor = tone
	description.RightArmColor = tone
	description.LeftLegColor = limbTone
	description.RightLegColor = limbTone

	local scale = AvatarPool.Scale
	description.HeightScale = randomIn(rng, scale.height)
	description.WidthScale = randomIn(rng, scale.width)
	description.HeadScale = randomIn(rng, scale.head)
	description.DepthScale = randomIn(rng, scale.depth)
	description.ProportionScale = randomIn(rng, scale.proportion)
	description.BodyTypeScale = randomIn(rng, scale.bodyType)

	return description
end

-- Makes a freshly created rig safe to clone around: nothing collides, nothing
-- is queryable, no name/health bars, and the root is anchored so the client can
-- drive it with PivotTo while animations play on the joints.
local function prepareRig(model: Model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.NameDisplayDistance = 0
		humanoid.HealthDisplayDistance = 0
		humanoid.BreakJointsOnDeath = false

		-- Critical for procedural posing: while this is on, the Humanoid
		-- recomputes every Motor6D C0 from attachment positions each frame,
		-- silently overwriting anything NpcAnimator writes. Body scaling from
		-- the HumanoidDescription has already been baked in by this point, so
		-- turning it off costs nothing.
		humanoid.AutomaticScalingEnabled = false
	end

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.Massless = true
			descendant.Anchored = descendant.Name == "HumanoidRootPart"
		end
	end
end

function CustomerRigs.build()
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME

	-- Progress attributes, read by the client's loading screen. Set before the
	-- folder is parented so a client can never observe it without them.
	folder:SetAttribute("Total", AvatarPool.POOL_SIZE)
	folder:SetAttribute("Built", 0)
	folder:SetAttribute("Ready", false)

	folder.Parent = ReplicatedStorage

	-- Yields on web calls, so never block server startup on it.
	task.spawn(function()
		-- Resolve and verify the asset pools first; both steps make web calls.
		local pools = CatalogSource.resolve()

		-- Publish the reaction faces as attributes so the client can swap a
		-- customer's face when their order lands. Attributes replicate, and
		-- the client reads them lazily, so it does not matter that this
		-- resolves well after the first client has already connected.
		folder:SetAttribute("HappyFace", pools.HappyFaces[1])
		folder:SetAttribute("AngryFace", pools.AngryFaces[1])

		local rng = Random.new()
		local built = 0
		local finished = 0

		-- All rigs at once. Each CreateHumanoidModelFromDescription is a web
		-- round trip, so building them one after another meant the wait was the
		-- sum of every call rather than the slowest one.
		for index = 1, AvatarPool.POOL_SIZE do
			local description = buildDescription(rng, pools)

			task.spawn(function()
				local ok, result = pcall(function()
					return Players:CreateHumanoidModelFromDescription(
						description,
						Enum.HumanoidRigType.R15
					)
				end)

				if ok and result then
					local model = result :: Model
					model.Name = "Customer" .. index
					prepareRig(model)
					model.Parent = folder
					built += 1
				else
					warn(("[AlienFoodCourt] rig %d failed to build: %s"):format(index, tostring(result)))
				end

				finished += 1
				folder:SetAttribute("Built", built)

				-- Open the doors as soon as there is enough variety to start.
				-- Four customers are on screen at once; the rest of the pool
				-- lands during the first minute of the shift and nobody sees
				-- the difference.
				if built >= AvatarPool.MIN_READY then
					folder:SetAttribute("Ready", true)
				end
			end)
		end

		while finished < AvatarPool.POOL_SIZE do
			task.wait()
		end

		-- Always flip Ready, even with zero rigs -- the client must not sit on
		-- a loading screen forever because the pool failed.
		folder:SetAttribute("Ready", true)
		folder:SetAttribute("Complete", true)

		if built == 0 then
			warn("[AlienFoodCourt] no customer rigs built -- client will fall back to procedural aliens")
		else
			print(("[AlienFoodCourt] built %d/%d customer rigs"):format(built, AvatarPool.POOL_SIZE))
		end
	end)
end

return CustomerRigs
