--!strict
-- Chore workloads.
--
-- `workFor` is the seam the planned power-ups plug into, so it is worth pinning
-- down before anything reduces it: the floor, the rounding, and the fact that
-- flings count whole bags while scrubs do not have to.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChoreDefs = require(Shared.ChoreDefs)

local Runner = require(script.Parent.Runner)
local Kitchen = require(script.Parent.Parent.Kitchen)

return function()
	local t = Runner.new("chores")

	local trash = ChoreDefs.get("trash")
	local toilet = ChoreDefs.get("toilet")

	-- --------------------------------------------------------------- bases --

	t:equal("the airlock is five bags", trash.work, 5)
	t:equal("and is thrown", trash.gesture, ChoreDefs.Gesture.FLING)
	t:equal("the toilet has four work units", toilet.work, 4)
	t:equal("and is scrubbed", toilet.gesture, ChoreDefs.Gesture.SCRUB)

	local everyOneDefined = true
	for _, id in ChoreDefs.Order do
		local def = ChoreDefs.get(id)
		if not def or not def.work or not def.gesture or not def.verb then
			everyOneDefined = false
		end
	end
	t:check("every chore has work, a gesture and a verb", everyOneDefined)

	-- Timers have to leave room for the labour, or a chore is unfinishable
	-- however well it is played.
	local everyOneFinishable = true
	for _, id in ChoreDefs.Order do
		local def = ChoreDefs.get(id)
		if def.gesture == ChoreDefs.Gesture.SCRUB and def.duration <= def.work then
			everyOneFinishable = false
		end
	end
	t:check("scrub timers exceed the scrubbing they ask for", everyOneFinishable)

	-- ----------------------------------------------------------- reductions --

	t:equal("no reduction is the base", ChoreDefs.workFor(trash), trash.work)
	t:equal("nil reduction is the base", ChoreDefs.workFor(trash, nil), trash.work)
	t:equal("a fifth off five bags is four", ChoreDefs.workFor(trash, 0.2), 4)
	t:equal("half off five bags is three", ChoreDefs.workFor(trash, 0.5), 3)

	-- Scrub seconds keep their fraction; bags do not, because half a bag is not
	-- a thing anyone can throw.
	t:near("half off four seconds is two", ChoreDefs.workFor(toilet, 0.5), 2)
	t:near("a quarter off four seconds is three", ChoreDefs.workFor(toilet, 0.25), 3)

	-- ---------------------------------------------------------- the floor ---

	-- A chore reduced to nothing is not a reward, it is a chore that flickers
	-- on screen and vanishes while the player wonders what they missed.
	t:equal("a total reduction still leaves one bag",
		ChoreDefs.workFor(trash, 1), 1)
	t:equal("and one second of scrubbing",
		ChoreDefs.workFor(toilet, 1), 1)
	t:equal("an absurd reduction is clamped, not inverted",
		ChoreDefs.workFor(trash, 99), 1)
	t:equal("a negative reduction does not ADD work",
		ChoreDefs.workFor(trash, -5), trash.work)

	t:equal("an unknown chore still asks for something",
		ChoreDefs.workFor(nil), 1)

	-- Drive the same award path used by the grill, prep counter and fryer.
	local function shift(upgrades: { [string]: number }?)
		local k = Kitchen.new({})
		k:startShift({ menu = { "burger" }, seed = 7, shiftDuration = 60, orderSlots = 3, upgrades = upgrades })
		return k
	end
	local function serve(k, station: string, grade: string?)
		k:award({ id = 1, station = station, baseValue = 10 }, grade or "Good")
	end
	local function open(k, id)
		k:acceptChore(id, k.pendingChores[id])
	end
	local function clear(k)
		k.chore.startedAt -= k.chore.work
		k:clearChore(k.chore.startedAt)
	end

	local mixed = shift(nil)
	serve(mixed, "Prep")
	serve(mixed, "Fryer")
	serve(mixed, "Grill")
	serve(mixed, "Prep", "Fail")
	serve(mixed, "Fryer", "Fail")
	t:equal("two plates and one wrapper cause no chore", mixed.chore, nil)
	serve(mixed, "Prep")
	t:equal("bubble allows cooking", mixed.chore, nil)
	mixed:acceptChore("dishes", 0)
	t:equal("stale bubble rejected", mixed.chore, nil)
	open(mixed, "dishes")
	t:equal("third plated sale", mixed.chore.id, "dishes")
	t:equal("three dirty plates", mixed.chore.work, 3)
	clear(mixed)
	serve(mixed, "Fryer")
	open(mixed, "trash")
	t:equal("second fried sale across washes", mixed.chore.id, "trash")
	clear(mixed)
	serve(mixed, "Fryer")
	open(mixed, "toilet")
	t:equal("six customers of any kind", mixed.chore.id, "toilet")

	local plated = shift(nil)
	for _ = 1, 3 do serve(plated, "Prep") end
	open(plated, "dishes")
	clear(plated)
	for _ = 1, 3 do serve(plated, "Grill") end
	t:check("two simultaneous bubbles", plated.pendingChores.dishes and plated.pendingChores.toilet ~= nil)
	plated.shiftEndsAt = workspace:GetServerTimeNow() - 1
	plated.pendingChores.dishes = plated.shiftEndsAt
	open(plated, "dishes")
	t:equal("late click blocked", plated.chore, nil)
	plated:tick()
	t:equal("miss resets combo", plated.combo, 0)
	t:equal("expired bubble removed", plated.pendingChores.dishes, nil)
	open(plated, "toilet")
	t:equal("other bubble still available", plated.chore.id, "toilet")
	t:equal("last customer still requires cleanup", plated.state, "Service")
	clear(plated)
	plated:tick()
	t:equal("final cleanup ends shift", plated.state, "Results")
	plated:closeResults()
	plated:startShift({ menu = { "burger" }, seed = 7, shiftDuration = 60 })
	t:equal("new shift resets customer count", plated.cleanup.toilet.count, 0)

	local upgraded = shift({ dishesCapacity = 1, dishesEase = 2, trashEase = 1, toiletCapacity = 2 })
	for _ = 1, 3 do serve(upgraded, "Prep") end
	t:equal("extra crockery delays washing", upgraded.chore, nil)
	serve(upgraded, "Prep")
	open(upgraded, "dishes")
	t:equal("dishwasher leaves one plate", upgraded.chore.work, 1)
	clear(upgraded)
	for _ = 1, 2 do serve(upgraded, "Fryer") end
	open(upgraded, "trash")
	t:equal("compactor leaves four bags", upgraded.chore.work, 4)
	clear(upgraded)
	t:equal("toilet capacity independent", upgraded.chore, nil)
	for _ = 1, 2 do serve(upgraded, "Fryer") end
	open(upgraded, "trash")
	local due = upgraded.pendingChores.toilet
	clear(upgraded)
	t:check("remaining timer pauses", upgraded.pendingChores.toilet > due)
	open(upgraded, "toilet")
	t:equal("queued after successful trash run", upgraded.chore.id, "toilet")
	local other = shift({ trashCapacity = 2, toiletEase = 2 })
	t:equal("larger bin", other.cleanup.trash.every, 4)
	t:equal("power brush", other.cleanup.toilet.work, 2)

	local kitchen = Kitchen.new({})
	kitchen:startShift({ menu = { "burger" }, seed = 1, shiftDuration = 60 })
	local now = workspace:GetServerTimeNow()
	local chore = { id = "dishes", startedAt = now, expiresAt = now + 7, work = 3 }
	kitchen.chore = chore
	kitchen:clearChore(now)
	t:equal("reject instant scrub", kitchen.stats.chores, 0)
	chore.startedAt = now - 1.6
	kitchen:clearChore(chore.startedAt)
	t:equal("three dishes require two seconds", kitchen.stats.chores, 0)
	chore.startedAt = now - 2.1
	kitchen:clearChore(now - 20)
	t:equal("reject previous chore", kitchen.stats.chores, 0)
	chore.expiresAt = now - 1
	kitchen:clearChore(chore.startedAt)
	t:equal("expired before next tick", kitchen.chore, chore)
	chore.expiresAt = now + 3
	kitchen:clearChore(chore.startedAt)
	kitchen:clearChore(chore.startedAt)
	t:equal("clear exactly once", kitchen.stats.chores, 1)
	t:equal("clear removes task", kitchen.chore, nil)
	kitchen.chore = { id = "trash", startedAt = now, expiresAt = now + 9, work = 5 }
	kitchen:clearChore(now)
	t:equal("bags are not seconds", kitchen.stats.chores, 2)
	return t
end
