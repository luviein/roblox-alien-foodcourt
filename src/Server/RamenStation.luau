--!strict
local Rules = require(game:GetService("ReplicatedStorage").Shared.RamenRules)
local Score = require(script.Parent.ScoreService)
local Station = {}

function Station.start(order, t: number)
	if order.ramen.stage ~= "raw" then return end
	order.ramen.stage = "boiling"
	order.readyAt = t + Rules.boil
	order.burnAt = order.readyAt + Rules.overcook
end

local function finishPour(p, t: number)
	local fill = math.clamp((t-p.pouring)/Rules.pour,0,1)
	p.pouring = nil
	if fill < 0.1 then return end -- Ignore accidental taps.
	p.fill = fill
	p.broth = Rules.brothGrade(fill)
	p.stage = "toppings"
end

function Station.update(order, t: number)
	local p = order.ramen
	if p.stage == "boiling" and t >= order.readyAt then p.stage = "ready" end
	if p.stage == "ready" and t >= order.burnAt then p.stage = "overcooked" end
	if p.pouring and t >= p.pouring+Rules.pour then finishPour(p,t) end
end

local function lift(o,t: number)
	o.ramen.noodles = Score.fryGrade(t-o.readyAt,Rules)
	o.ramen.stage = "broth"
end

-- A batch request is anchored to a live ticket, even when several key presses
-- arrive before the client receives the next snapshot.
local function batch(kitchen,data,t: number)
	local anchor = kitchen:findOrder(data.orderId)
	if not anchor or not anchor.ramen or not anchor.arrived or anchor.createdAt~=data.stamp
		or t>=anchor.expiresAt then return end
	local active = kitchen:activeOrder()
	if data.op=="boilAll" then
		if anchor.ramen.stage~="raw" then return end
		for _,order in kitchen.orders do
			if order.ramen and order.arrived and t<order.expiresAt then Station.start(order,t) end
		end
		if not active then kitchen:selectOrder(anchor.id) end
		return
	end
	if active and (not active.ramen or not (Rules.inPot(active.ramen)
		or (active.ramen.stage=="broth" and not active.ramen.pouring))) then return end
	local nextOrder = Rules.nextBasket(kitchen.orders,t)
	if not nextOrder then return end
	lift(nextOrder,t)
	-- Keep the first lifted bowl open while subsequent baskets drain.
	if not active or Rules.inPot(active.ramen) then kitchen:selectOrder(nextOrder.id) end
end

function Station.act(kitchen, data, t: number)
	if kitchen.state ~= "Service" or kitchen.chore then return end
	if data.op=="boilAll" or data.op=="liftNext" then
		if type(data.orderId)=="number" then batch(kitchen,data,t) end
		return
	end
	local o = kitchen:activeOrder()
	if not o or not o.ramen or not o.arrived or o.id ~= data.orderId or o.createdAt ~= data.stamp
		or t >= o.expiresAt then return end
	local p,op = o.ramen,data.op
	Station.update(o,t)
	if op == "back" then
		kitchen.activeOrderId = nil
	elseif op == "lift" and (p.stage == "ready" or p.stage == "overcooked") then
		lift(o,t)
	elseif p.stage == "broth" then
		if op == "pour" and not p.pouring then p.pouring = t
		elseif op == "stop" and p.pouring then finishPour(p,t) end
	elseif op == "add" and p.stage == "toppings" then
		local key = data.key
		if type(key) ~= "string" or p.added[key] or not table.find(o.keys,key) then return end
		p.added[key] = true
		p.count += 1
		if p.count == #o.keys then p.stage = "serve" end
	elseif op == "serve" and p.stage == "serve" then
		kitchen:award(o,Score.worst(Score.grade(o,t,true),Score.worst(p.noodles,p.broth)))
	end
end

return Station
