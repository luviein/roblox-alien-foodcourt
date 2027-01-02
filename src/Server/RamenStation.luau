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

function Station.act(kitchen, data, t: number)
	if kitchen.state ~= "Service" or kitchen.chore then return end
	local o = kitchen:activeOrder()
	if not o or not o.ramen or not o.arrived or o.id ~= data.orderId or o.createdAt ~= data.stamp
		or t >= o.expiresAt then return end
	local p,op = o.ramen,data.op
	Station.update(o,t)
	if op == "back" then
		kitchen.activeOrderId = nil
	elseif op == "lift" and (p.stage == "ready" or p.stage == "overcooked") then
		p.noodles = Score.fryGrade(t-o.readyAt,Rules)
		p.stage = "broth"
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
