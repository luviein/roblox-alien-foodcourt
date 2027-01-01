--!strict
-- Isolate module state and keep all test geometry outside the DataModel.
local Runner = require(script.Parent.Runner)
local server = script.Parent.Parent
local Kitchen = require(server.Kitchen)

local function exercise(t: any, folder: Folder)
	local world = Instance.new("Model")
	world.Parent = folder
	local plazaModule = server.Plaza:Clone()
	plazaModule.Parent = folder
	local plaza = require(plazaModule)
	plaza.build = function()
		return world
	end
	server.Restaurant:Clone().Parent = folder
	local serviceModule = server.PlotService:Clone()
	serviceModule.Parent = folder
	local plots = require(serviceModule)
	plots.build()

	local players: { any } = {}
	for i = 1, 8 do
		local added = Instance.new("BindableEvent")
		added.Parent = folder
		local player: any = {
			UserId = i,
			DisplayName = "Chef" .. i,
			CharacterAdded = added.Event,
			SetAttribute = function(self: any, key: string, value: number)
				self[key] = value
			end,
		}
		players[i] = player
		plots.join(player)
		t:equal("assignment " .. i, player.PlotIndex, if i <= 5 then i else nil)

		-- Supply a rig after joining so no asynchronous spawn runs.
		local rig = Instance.new("Model")
		rig.Parent = folder
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Parent = rig
		rig.PrimaryPart = root
		Instance.new("Humanoid").Parent = rig
		player.Character = rig
	end

	local function approach(i: number, index: number)
		players[i].Character:PivotTo(plaza.plotFrame(index) * CFrame.new(0, 4, -49))
	end
	local a, b = players[1], players[2]
	local stall = (world :: any).Restaurant01
	local original = stall.Counter
	t:check("visitor cannot change a stall", not plots.chooseTheme(players[6], "solar"))
	t:check("reject invalid theme", not plots.chooseTheme(a, "forged"))
	t:check("reject malformed theme", not plots.chooseTheme(a, {}))
	for _, id in { "solar", "luxury", "classic", "cyber" } do
		t:check("confirm " .. id, plots.chooseTheme(a, id))
		t:equal("replicate " .. id, stall:GetAttribute("Theme"), id)
		t:equal("preserve counter " .. id, stall.Counter, original)
	end
	t:equal("other theme isolated", (world :: any).Restaurant02:GetAttribute("Theme"), "classic")
	plots.restoreTheme(players[6], "solar")
	approach(1, 2)
	t:check("reject another stall", not plots.enter(a))
	approach(6, 1)
	t:check("reject visitor", not plots.enter(players[6]))
	approach(1, 1)
	approach(2, 2)
	t:check("first owner enters", plots.enter(a))
	t:check("second owner enters", plots.enter(b))
	t:check("cannot change at counter", not plots.chooseTheme(a, "classic"))
	t:check("reject duplicate entry", not plots.enter(a))

	local counter = (world :: any).Restaurant01.Counter
	local reservations = {}
	local now = workspace:GetServerTimeNow()
	for id = 1, 5 do
		local ticket = { id = id, createdAt = now + id, dishId = "burger" }
		plots.syncGuests(a, { orders = { ticket }, events = {}, serverTime = now })
		local marker
		for _, child in counter:GetChildren() do
			if child:GetAttribute("Order") == id then marker = child end
		end
		assert(marker)
		local sold = { type = "graded", grade = "Good", orderId = id }
		plots.syncGuests(a, { orders = {}, events = { sold }, serverTime = now })
		local seat = marker:GetAttribute("Seat")
		if id <= 4 then
			t:check("distinct dining seat " .. id, seat ~= nil and not reservations[seat])
			reservations[seat] = true
		else
			t:equal("full tables release guest", marker.Parent, nil)
		end
	end
	plots.syncGuests(b, { orders = { { id = 8, createdAt = now, dishId = "fries" } }, events = {} })
	plots.syncGuests(b, { orders = {}, events = { { type = "expired", orderId = 8 } } })
	t:equal("walkout does not reserve a stool", (world :: any).Restaurant02.Counter:FindFirstChild("Guest"), nil)

	local first, second = Kitchen.new({ a }), Kitchen.new({ b })
	for _, kitchen in { first, second } do
		kitchen:startShift({ menu = { "burger" }, seed = 42, shiftDuration = 60, orderPatience = 30 })
		kitchen:spawnOrder()
	end
	first:selectSlot(1)
	t:equal("cannot hotkey a walking guest", first.activeOrderId, nil)
	first:selectOrder(1)
	t:equal("cannot click a walking guest", first.activeOrderId, nil)
	first.orders[1].createdAt = workspace:GetServerTimeNow() - 0.1
	first:tick()
	first:selectOrder(1)
	t:equal("arrived guest accepts order selection", first.activeOrderId, 1)
	first:removeOrder(1)
	first:drainEvents()
	t:equal("first ticket removed", #first.orders, 0)
	t:equal("second ticket remains", #second.orders, 1)
	t:equal("second events remain", #second:drainEvents(), 2)

	plots.remove(players[7])
	plots.remove(a)
	t:check("departure clears cooking", not plots.atCounter(a))
	t:equal("promoted visitor gets own theme", stall:GetAttribute("Theme"), "solar")
	t:equal("oldest visitor promoted", players[6].PlotIndex, 1)
	t:equal("owner replicated attribute", (world :: any).Restaurant01:GetAttribute("OwnerUserId"), 6)
	t:check("new owner enters", plots.enter(players[6]))
	t:check("second owner still cooking", plots.atCounter(b) and b.Character.HumanoidRootPart.Anchored)
	plots.leave(b)
	t:check("release character", not b.Character.HumanoidRootPart.Anchored)
	plots.remove(b)
	t:equal("skip disconnected visitor", players[8].PlotIndex, 2)
	plots.remove(players[8])
	t:equal("empty stall released", (world :: any).Restaurant02:GetAttribute("OwnerUserId"), nil)
end

return function()
	local t = Runner.new("multiplayer")
	local folder = Instance.new("Folder")
	local ok, err = pcall(exercise, t, folder)
	folder:Destroy()
	if not ok then error(err) end
	return t
end
