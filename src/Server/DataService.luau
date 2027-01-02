--!strict
-- Player profiles: load on join, autosave, flush on shutdown.
--
-- Deliberately small. ProfileService and friends exist mainly to solve session
-- locking across servers, which matters when duping is the threat -- trading
-- games, tradeable inventories. This is one profile per player with no
-- transfers, so retry-on-failure plus autosave covers what actually goes wrong
-- here, and it is a dependency we can read in full.
--
-- The one rule that matters: a profile that FAILED to load is never saved.
-- Writing defaults over a good save because a GetAsync timed out is the worst
-- thing this file could do, and it is the easy mistake to make.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local ShopDefs = require(Shared:WaitForChild("ShopDefs"))

local DataService = {}

local STORE_NAME = "AFC_Profiles_v1"
local AUTOSAVE_INTERVAL = 120
local MAX_ATTEMPTS = 4

local store: DataStore? = nil

-- Everything a profile holds. Missing keys are filled from here on load, so
-- adding a field does not need a migration -- old saves simply gain it.
local DEFAULT = {
	version = 1,

	cash = 0,
	stallTheme = "classic",
	stallIntroduced = false,
	stallOwned = {},
	stallEquipped = {},
	stallName = "",
	debtPaid = 0,

	-- Dish ids the player can be given orders for. Everything else is locked.
	unlocked = {
		burger = true,
		pizza = true,
	},

	-- One shift is one day. Drives the repeat penalty and, later, dailies.
	day = 1,

	-- Dish ids that were on yesterday's menu. Serving one again today costs
	-- hype; resting it a single day clears it, because this is simply
	-- overwritten by whatever menu is run next.
	-- The last Config.MENU_STALE_DAYS menus, newest first. Anything appearing
	-- in here is stale and costs hype if drafted again.
	recentMenus = {},

	-- How many dishes can go on the board at once.
	menuSlots = 3,

	-- Upgrade id -> levels owned.
	upgrades = {
		slots = 0,
		tips = 0,
		shift = 0,
	},

	rebirths = 0,

	-- The last few shift payouts, newest first. The understudy earns a slice of
	-- this average while the player is away, which is what keeps offline pay
	-- tied to skill instead of handing everyone the same rate.
	recentEarnings = {},

	-- Unix seconds when this profile was last written. The gap between that and
	-- the next load is the time the understudy covered.
	lastSeen = 0,

	-- Waiting to be collected. Held rather than credited on sight, so the
	-- collect screen has something to hand over, and so a player who quits
	-- before collecting does not lose it.
	pendingOffline = {
		amount = 0,
		-- `seconds` is what the cell held and paid for; `elapsed` is the real
		-- absence. They part company once the cell fills.
		seconds = 0,
		elapsed = 0,
		capped = false,
		ran = 0,
		served = 0,
		left = 0,
		asked = 0,
	},

	-- Daily tasks. `date` is the UTC stamp the task list belongs to, so a record
	-- from yesterday is spotted and rerolled on the next look rather than
	-- needing anything to clear it at midnight. `tasks` is filled by
	-- DailyDefs.ensureToday; `streak` counts consecutive days with a claim.
	daily = {
		date = "",
		tasks = {},
		claimedToday = 0,
		streak = 0,
	},

	-- Temporary buffs won from the prize pool. `remaining` is seconds and only
	-- counts down while the player is in the game, so a prize is never burned
	-- while they are logged off. `value` on the earnings slot is the fraction
	-- rolled when it was won.
	boosts = {
		earnings = { remaining = 0, value = 0 },
		tips = { remaining = 0 },
	},

	stats = {
		shifts = 0,
		served = 0,
		bestScore = 0,
		bestCombo = 0,
	},

	settings = {
		musicVolume = 0.20,
		sfxVolume = 0.70,
		reactionBubbles = true,
		screenShake = true,
	},
}

type Profile = {
	data: any,
	canSave: boolean,   -- false when the load failed; see the note above
	dirty: boolean,
}

local profiles: { [Player]: Profile } = {}

-- ---------------------------------------------------------------- helpers --

local function deepCopy(value)
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

-- Fills anything the save is missing from DEFAULT, recursively. Lets the
-- schema grow without a migration step for every added field.
local function reconcile(saved, template)
	if typeof(saved) ~= "table" then
		return deepCopy(template)
	end
	for key, value in template do
		if saved[key] == nil then
			saved[key] = deepCopy(value)
		elseif typeof(value) == "table" then
			saved[key] = reconcile(saved[key], value)
		end
	end
	return saved
end

-- Cash back for upgrades that no longer exist.
--
-- Word of Mouth was removed after it turned out to sell customer arrivals well
-- past the rate anyone can actually cook at. Players who bought it are refunded
-- at full price rather than quietly losing the cash: this runs once per load,
-- and clearing the owned levels is what stops it paying out twice.
--
-- Declared above loadProfile because that is what calls it.
function DataService.refundRetired(data)
	if typeof(data) ~= "table" or typeof(data.upgrades) ~= "table" then
		return 0
	end

	local refunded = 0
	-- The old second Counter Space level sold a fifth slot beyond the queue cap.
	-- Keep the useful first level and persist the correction alongside the credit.
	if data.upgrades.slots == 2 then
		data.upgrades.slots = 1
		refunded += 5000
	end
	for upgradeId in ShopDefs.RetiredUpgrades do
		local owned = data.upgrades[upgradeId]
		if typeof(owned) == "number" and owned > 0 then
			refunded += ShopDefs.refundValue(upgradeId, owned)
		end
		-- Cleared whether or not it paid out, so a stale key cannot linger and
		-- cannot be refunded a second time on the next load.
		data.upgrades[upgradeId] = nil
	end

	if refunded > 0 then
		data.cash = (data.cash or 0) + refunded
	end
	return refunded
end

local function keyFor(player: Player): string
	return "p_" .. tostring(player.UserId)
end

-- Some DataStore failures are configuration, not weather. Retrying an unticked
-- checkbox just spends nine seconds arriving at the same answer, so these fail
-- on the first try and say what to actually do about it.
local PERMANENT = {
	{
		match = "Studio access to APIs is not allowed",
		fix = "tick File -> Game Settings -> Security -> Enable Studio Access "
			.. "to API Services, then restart the playtest.",
	},
	{
		match = "place has not been published",
		fix = "publish the place to Roblox first; DataStores need a real place id.",
	},
}

local function permanentFix(message: string): string?
	for _, entry in PERMANENT do
		if string.find(message, entry.match, 1, true) then
			return entry.fix
		end
	end
	return nil
end

-- Retries with backoff. DataStore failures are usually transient.
local function attempt(label: string, fn)
	local ok, result
	for tries = 1, MAX_ATTEMPTS do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end

		local fix = permanentFix(tostring(result))
		if fix then
			warn(("[DataService] %s cannot succeed: %s"):format(label, fix))
			return false, result
		end

		task.wait(0.5 * 2 ^ (tries - 1))
	end
	warn(("[DataService] %s failed after %d attempts: %s")
		:format(label, MAX_ATTEMPTS, tostring(result)))
	return false, result
end

-- ------------------------------------------------------------------ load --

function DataService.reconcileProfile(saved: any)
	-- Preserve returning players' chosen theme, including the classic default.
	local existingStall = type(saved) == "table" and saved.stallIntroduced == nil and type(saved.stallTheme) == "string"
	local data = reconcile(saved or {}, DEFAULT)
	if existingStall then data.stallIntroduced = true end
	return data
end

local function temporaryProfile(): Profile
	local data = deepCopy(DEFAULT)
	if RunService:IsStudio() and Config.DEBUG_COMMANDS then data.unlocked.ramen = true end
	return { data = data, canSave = false, dirty = false }
end

local function loadProfile(player: Player): Profile
	if not store then
		-- No DataStore access at all: play with defaults, save nothing.
		return temporaryProfile()
	end

	local ok, saved = attempt("load " .. player.Name, function()
		return (store :: DataStore):GetAsync(keyFor(player))
	end)

	if not ok then
		warn(("[DataService] %s is playing on a temporary profile -- progress "
			.. "will NOT be saved this session, to avoid overwriting their real one.")
			:format(player.Name))
		return temporaryProfile()
	end

	local data = DataService.reconcileProfile(saved)

	-- Marked dirty when it pays out, so the refund is written back even if the
	-- player quits before anything else changes.
	local refunded = DataService.refundRetired(data)
	if refunded > 0 then
		print(("[DataService] refunded %d c to %s for retired upgrades")
			:format(refunded, player.Name))
	end

	return { data = data, canSave = true, dirty = refunded > 0 }
end

-- ------------------------------------------------------------------ save --

function DataService.save(player: Player): boolean
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return false
	end

	-- Stamped on every write, so whatever lands in the DataStore carries the
	-- moment it was written. The gap between this and the next load is exactly
	-- the time the understudy covered -- and because leaving, autosaving and
	-- shutting down all come through here, there is no exit that forgets it.
	--
	-- The presence heartbeat in start() keeps it fresh BETWEEN writes, which is
	-- what covers an exit that never happens at all.
	profile.data.lastSeen = os.time()

	local ok = attempt("save " .. player.Name, function()
		-- UpdateAsync rather than SetAsync: if the same profile were written
		-- from elsewhere, this merges against what is actually there instead
		-- of blindly replacing it.
		(store :: DataStore):UpdateAsync(keyFor(player), function()
			return profile.data
		end)
	end)

	if ok then
		profile.dirty = false
	end
	return ok
end

-- ----------------------------------------------------------------- public --

function DataService.get(player: Player)
	local profile = profiles[player]
	return profile and profile.data or nil
end

-- Mutates the profile and marks it for the next autosave. Everything that
-- changes a profile should go through here so nothing is silently lost.
function DataService.update(player: Player, mutator: (any) -> ())
	local profile = profiles[player]
	if not profile then
		return
	end
	mutator(profile.data)
	profile.dirty = true
end

function DataService.isTemporary(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and not profile.canSave
end

-- ------------------------------------------------------------------ init --

-- Set by whoever needs to know a profile is now available: (player) -> ().
DataService.onLoaded = nil :: ((Player) -> ())?

function DataService.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)

	if ok then
		store = result
	else
		warn("[DataService] no DataStore access. In Studio this means "
			.. "Game Settings > Security > Enable Studio Access to API Services "
			.. "is off, or the place is not published. Progress will not save.")
	end

	local function onPlayerAdded(player: Player)
		profiles[player] = loadProfile(player)

		-- loadProfile YIELDS -- it retries, and a DataStore round trip is not
		-- instant even when it works. Anyone who pushed state to this player
		-- before now sent it without a profile attached, so tell them it has
		-- landed. Without this the client shows a blank shop and a blank draft
		-- until the first shift starts, because an idle server has no other
		-- reason to push.
		if DataService.onLoaded and player.Parent then
			task.spawn(DataService.onLoaded, player)
		end
	end

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)

	Players.PlayerRemoving:Connect(function(player)
		DataService.save(player)
		profiles[player] = nil
	end)

	-- Presence heartbeat.
	--
	-- lastSeen is the stamp the understudy measures an absence from, so it has
	-- to keep up while someone is ONLINE, not only when something happens to
	-- save. Left to saves alone it goes stale during quiet stretches, and a
	-- server that dies without a clean exit then leaves a stamp hours old --
	-- so the player is paid offline earnings for an evening they spent playing.
	--
	-- Marking dirty rather than writing here: the write is still the autosave's
	-- job, so this costs one extra DataStore write per player per autosave
	-- window, not one per minute.
	task.spawn(function()
		while true do
			task.wait(Config.PRESENCE_INTERVAL)
			for _, profile in profiles do
				if profile.canSave then
					profile.data.lastSeen = os.time()
					profile.dirty = true
				end
			end
		end
	end)

	-- Autosave only what has actually changed.
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player, profile in profiles do
				if profile.dirty then
					DataService.save(player)
				end
			end
		end
	end)

	-- Last chance on shutdown. Studio gives roughly 30s; a live server less,
	-- so save in parallel rather than one player after another.
	game:BindToClose(function()
		if RunService:IsStudio() then
			-- Studio shutdown races the DataStore; a brief wait is enough for
			-- the saves below to actually go out.
			task.wait(1)
		end

		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				DataService.save(player)
				pending -= 1
			end)
		end

		local deadline = os.clock() + 20
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

DataService.DEFAULT = DEFAULT

return DataService
