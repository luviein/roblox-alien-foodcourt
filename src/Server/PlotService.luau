--!strict
-- The plaza is shared. A plot is a session assignment, never a saved unlock.
local Plaza = require(script.Parent.Plaza)
local Restaurant = require(script.Parent.Restaurant)

local Themes = require(game:GetService("ReplicatedStorage").Shared.StallThemes)
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(Shared.StallKit)
local Catalog = require(Shared.StallCatalog)
type Style = { items: { [string]: string }, name: string }
local preferences: { [Player]: Style } = {}
local PlotService = {}
local plots: { [number]: {
	model: Model, counter: BasePart, label: TextLabel, seats: { CFrame },
	queue: { [number]: Attachment }, busy: { [number]: number },
} } = {}
local assigned: { [Player]: number } = {}
local cooking: { [Player]: boolean } = {}
local connections: { [Player]: RBXScriptConnection } = {}
local waiting: { Player } = {}

function PlotService.build()
	local world = Plaza.build()
	for i = 1, 5 do
		local plot = Restaurant.build(world, i, Plaza.plotFrame(i))
		plot.label.Text = string.format("%02d  •  AVAILABLE", i)
		plot.counter:SetAttribute("PlotIndex", i)
		plot.counter:AddTag("AFC_Counter")
		plots[i] = { model = plot.model, counter = plot.counter, label = plot.label,
			seats = plot.seats, queue = {}, busy = {} }
	end
end

local function position(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root or player.Character ~= character or not connections[player] then
		return
	end
	local index = assigned[player]
	local frame = Plaza.plotFrame(index or 1)
	local atCounter = cooking[player] == true
	local z = if atCounter then -59 else (if index then -25 else -16)
	character:PivotTo(frame * CFrame.new(0, if atCounter then 3 else 4, z)
		* CFrame.Angles(0, if atCounter then math.pi else 0, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = atCounter
end

-- CharacterAdded can run before Roblox has placed the rig at its spawn.
-- Wait for placement so the default spawn cannot override the plot position.
local function spawnAtPlot(player: Player, character: Model)
	local deadline = os.clock() + 10
	repeat
		task.wait()
		if player.Character ~= character or os.clock() > deadline then return end
	until character:IsDescendantOf(workspace)
	position(player, character)
end

local function dress(index: number, style: Style?, owner: string)
	local plot = plots[index]
	local items = if style then style.items else { theme = "classic" }
	local name = if style and style.name ~= "" then style.name else owner
	local key = ""
	for _, group in Catalog.groups do key ..= (items[group.id] or "") .. "/" end
	if plot.model:GetAttribute("Loadout") ~= key then
		local facade, label = Kit.build(Plaza.plotFrame(index), index, items)
		local old = plot.model:FindFirstChild("Facade")
		plot.label = label
		if old then old:Destroy() end
		facade.Parent = plot.model
		plot.model:SetAttribute("Theme", items.theme)
		plot.model:SetAttribute("Loadout", key)
	end
	plot.label.Text = string.format("%02d  •  %s", index, name)
end

function PlotService.restoreTheme(player: Player, id: any, equipped: any?, name: string?)
	local items: { [string]: string } = {theme = "classic"}
	for group, value in equipped or {} do
		local item = Catalog.items[value]
		if item and item.group == group and Kit.available(value) then items[group] = value end
	end
	if Themes.valid(id) then items.theme = id end
	local style = {items = items, name = name or ""}
	preferences[player] = style
	local index = assigned[player]
	if index then dress(index, style, player.DisplayName) end
end

function PlotService.canCustomize(player: Player): boolean
	local index = assigned[player]
	return index ~= nil and not cooking[player] and plots[index].model:GetAttribute("OwnerUserId") == player.UserId
end

function PlotService.chooseTheme(player: Player, id: any): boolean
	if not Themes.valid(id) or not PlotService.canCustomize(player) then return false end
	PlotService.restoreTheme(player, id)
	return true
end

local function claim(player: Player, index: number)
	assigned[player] = index
	dress(index, preferences[player], player.DisplayName)
	local plot = plots[index]
	plot.model:SetAttribute("OwnerUserId", player.UserId)
	player:SetAttribute("PlotIndex", index)
	if player.Character then
		task.spawn(spawnAtPlot, player, player.Character)
	end
end

function PlotService.join(player: Player)
	connections[player] = player.CharacterAdded:Connect(function(character)
		spawnAtPlot(player, character)
	end)
	for i, plot in plots do
		if plot.model:GetAttribute("OwnerUserId") == nil then
			claim(player, i)
			return
		end
	end
	-- A place configured for more than five players can still admit visitors.
	table.insert(waiting, player)
	if player.Character then
		task.spawn(spawnAtPlot, player, player.Character)
	end
end

function PlotService.remove(player: Player)
	preferences[player] = nil
	if connections[player] then
		connections[player]:Disconnect()
		connections[player] = nil
	end
	cooking[player] = nil
	local index = assigned[player]
	if not index then
		local slot = table.find(waiting, player)
		if slot then table.remove(waiting, slot) end
		return
	end
	assigned[player] = nil
	local plot = plots[index]
	for _, guest in plot.queue do guest:Destroy() end
	table.clear(plot.queue)
	plot.model:SetAttribute("OwnerUserId", nil)
	plot.label.Text = string.format("%02d  •  AVAILABLE", index)
	local nextPlayer = table.remove(waiting, 1)
	if nextPlayer then claim(nextPlayer, index) else dress(index, nil, "AVAILABLE") end
end

-- Replicate only lifecycle changes. Clients animate from the counter to the
-- reserved stool on the server clock, without streaming poses or ticket data.
function PlotService.syncGuests(player: Player, snapshot)
	local index = assigned[player]
	if not index then return end
	local plot = plots[index]
	for _, event in snapshot.events do
		if event.type == "graded" or event.type == "expired" then
			local guest = plot.queue[event.orderId]
			if not guest then continue end
			plot.queue[event.orderId] = nil
			if event.type == "graded" and event.grade ~= "Fail" then
				local now = snapshot.serverTime
				local nearest, best = nil, math.huge
				for i, seat in plot.seats do
					local distance = (seat.Position - guest.WorldPosition).Magnitude
					if (plot.busy[i] or 0) <= now and distance < best then
						nearest, best = i, distance
					end
				end
				if nearest then
					plot.busy[nearest] = now + 15
					guest:SetAttribute("Seat", plot.seats[nearest])
					guest:SetAttribute("Served", now)
					event.dining = true
					game:GetService("Debris"):AddItem(guest, 15)
					continue
				end
			end
			guest:Destroy()
		elseif event.type == "shiftEnded" or event.type == "shiftStarted" then
			for _, guest in plot.queue do guest:Destroy() end
			table.clear(plot.queue)
		end
	end
	for slot, order in snapshot.orders do
		local guest = plot.queue[order.id]
		if guest and guest:GetAttribute("Slot") == slot then continue end
		if not guest then
			guest = Instance.new("Attachment")
			guest.Name = "Guest"
			guest:SetAttribute("Owner", player.UserId)
			guest:SetAttribute("Born", order.createdAt)
			guest:SetAttribute("Order", order.id)
			guest:SetAttribute("Dish", order.dishId)
			plot.queue[order.id] = guest
		end
		guest.Position = Vector3.new((2.5 - slot) * 4.55, -2, 6.5)
		guest:SetAttribute("Slot", slot)
		if not guest.Parent then
			guest.Parent = plot.counter
			guest:AddTag("AFC_Guest")
		end
	end
end

function PlotService.atCounter(player: Player): boolean
	return cooking[player] == true
end

function PlotService.enter(player: Player): boolean
	local index = assigned[player]
	local character = player.Character
	if not index or not character or cooking[player] then return false end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return false end
	local offset = Plaza.plotFrame(index):PointToObjectSpace(root.Position)
	if offset.Z < -55 or (root.Position - plots[index].counter.Position).Magnitude > 11 then
		return false
	end
	cooking[player] = true
	position(player, character)
	return true
end

function PlotService.leave(player: Player)
	cooking[player] = nil
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		character:PivotTo(Plaza.plotFrame(assigned[player]) * CFrame.new(0, 4, -48))
		root.Anchored = false
	end
end

return PlotService
