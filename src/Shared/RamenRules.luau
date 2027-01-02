--!strict
local Rules = {
	boil = 5, perfect = 1.6, good = 3, overcook = 5,
	pour = 2.4, low = 0.53, high = 0.78,
}

function Rules.inPot(p): boolean
	return p.stage=="boiling" or p.stage=="ready" or p.stage=="overcooked"
end

-- Keep the existing queue order when several baskets started together.
function Rules.nextBasket(orders,t: number)
	local first = nil
	for _,o in orders do
		if o.arrived and o.ramen and Rules.inPot(o.ramen) and t >= o.readyAt and t < o.expiresAt
			and (not first or o.readyAt < first.readyAt) then first = o end
	end
	return first
end

function Rules.brothGrade(fill: number): string
	if fill >= Rules.low and fill <= Rules.high then return "Perfect" end
	if fill >= Rules.low-0.14 and fill <= Rules.high+0.14 then return "Good" end
	return "Sloppy"
end

return Rules
