--!strict
local Pizza = require(game:GetService("ReplicatedStorage").Shared.PizzaRules)
local Score = require(script.Parent.ScoreService)
local Station = {}

function Station.update(kitchen, order, t: number)
	local p = order.pizza
	if p.stage ~= "baking" and p.stage ~= "ready" then return end
	if t >= order.burnAt then
		p.stage = "burnt"
		kitchen:emit({type="cookBurnt",orderId=order.id,dishId="pizza"})
	elseif t >= order.readyAt and p.stage == "baking" then
		p.stage = "ready"
		kitchen:emit({type="cookReady",orderId=order.id,dishId="pizza"})
	end
end

-- Space with free hands collects the pizza closest to burning.
function Station.collectReady(kitchen,t: number)
	if kitchen.state ~= "Service" or kitchen.chore or kitchen.activeOrderId then return end
	local first = nil
	for _,o in kitchen.orders do
		if o.pizza and o.arrived and t < o.expiresAt then
			Station.update(kitchen,o,t)
			if o.pizza.stage=="ready" and (not first or o.burnAt < first.burnAt) then first=o end
		end
	end
	if first then
		kitchen:selectOrder(first.id)
		Station.act(kitchen,{op="take",orderId=first.id,stamp=first.createdAt},t)
	end
end

function Station.act(kitchen, payload, t: number)
	if kitchen.state ~= "Service" or kitchen.chore then return end
	local order = kitchen:activeOrder()
	if not order or not order.pizza or order.id ~= payload.orderId or order.createdAt ~= payload.stamp
		or not order.arrived or t >= order.expiresAt then return end
	local p = order.pizza
	local op = payload.op
	Station.update(kitchen,order,t)
	if op == "back" then
		kitchen.activeOrderId = nil
	elseif p.stage == "sauce" and op == "spread" then
		if not p.started or t-p.started < Pizza.minSpread or not Pizza.covered(payload.points) then return end
		p.stage = "toppings"
	elseif p.stage == "toppings" and op == "add" then
		local key = payload.key
		if type(key) ~= "string" or p.added[key] or not table.find(order.keys,key) then return end
		p.added[key] = true
		p.count += 1
	elseif p.stage == "toppings" and op == "bake" and p.count == #order.keys then
		p.stage = "baking"
		order.readyAt = t + Pizza.bake
		order.burnAt = order.readyAt + Pizza.burn
		kitchen.activeOrderId = nil
		kitchen:emit({type="cookStarted",orderId=order.id,dishId="pizza",readyAt=order.readyAt,burnAt=order.burnAt})
	elseif p.stage == "ready" and op == "take" then
		p.grade = Score.fryGrade(t-order.readyAt,Pizza)
		p.stage = "slice"
		p.lastCut = t
	elseif p.stage == "slice" and op == "cut" then
		local angle = Pizza.cut(payload.from,payload.to,p.cuts)
		if not angle or t-p.lastCut < Pizza.minCut then return end
		table.insert(p.cuts,angle)
		p.lastCut = t
		p.slices += 1
		if p.slices == 3 then p.stage = "boxed" end
	elseif p.stage == "boxed" and op == "serve" then
		kitchen:award(order,Score.worst(p.grade,Score.grade(order,t,true)))
	elseif p.stage == "burnt" and op == "discard" then
		kitchen:award(order,"Fail")
	end
end

return Station
