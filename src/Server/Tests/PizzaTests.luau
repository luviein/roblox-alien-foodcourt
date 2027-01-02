--!strict
local Runner = require(script.Parent.Runner)
local Kitchen = require(script.Parent.Parent.Kitchen)
local Rules = require(game:GetService("ReplicatedStorage").Shared.PizzaRules)

return function()
	local t = Runner.new("pizza")
	local k = Kitchen.new({})
	k:startShift({menu={"pizza"}, seed=7, shiftDuration=90, orderSlots=3})
	k:spawnOrder()
	local o = k.orders[1]
	local p = o.pizza
	t:equal("base pizza patience",math.round(o.expiresAt-o.createdAt),30)
	local function act(op, fields: any?)
		local data = fields or {}
		data.op,data.orderId,data.stamp = op,o.id,o.createdAt
		k:pizzaAction(data)
	end
	k:selectSlot(1)
	t:equal("walking",k.activeOrderId,nil)
	o.createdAt = workspace:GetServerTimeNow()-1
	o.arrived = true
	k:selectSlot(1)
	k:addIngredient("Q")
	k:serve()
	t:equal("no regular serve",#k.orders,1)
	t:equal("no regular prep",#k.build,0)
	act("spread",{points=Rules.cells})
	t:equal("instant spread",p.stage,"sauce")
	p.started -= 1
	act("spread",{points={Vector2.new(0/0,0)}})
	act("spread",{points={Vector2.new(0.5,0.5)}})
	t:equal("partial or invalid",p.stage,"sauce")
	act("spread",{points=Rules.cells})
	act("add",{key="Z"})
	act("add",{key="Q"})
	act("add",{key="Q"})
	act("bake",nil)
	t:equal("distinct requested toppings",p.count,1)
	t:equal("missing topping",p.stage,"toppings")
	for _,key in o.keys do act("add",{key=key}) end
	act("bake",nil)
	t:equal("three-second bake",math.round(o.readyAt-workspace:GetServerTimeNow()),3)
	t:equal("hands free",k.activeOrderId,nil)
	k:spawnOrder()
	local other = k.orders[2]
	other.arrived = true
	k:selectSlot(2)
	t:equal("second order independent",other.pizza.stage,"sauce")
	k:selectSlot(1)
	act("take",nil)
	t:equal("cannot collect raw",p.stage,"baking")
	act("back",nil)
	k:serve()
	t:equal("space ignores raw pizza",k.activeOrderId,nil)
	o.readyAt = workspace:GetServerTimeNow()-0.1
	k:selectSlot(2)
	k:serve()
	t:equal("space preserves other work",k.activeOrderId,other.id)
	k:pizzaAction({op="back",orderId=other.id,stamp=other.createdAt})
	k:serve()
	t:equal("space collects ready pizza",k.activeOrderId,o.id)
	act("serve",nil)
	t:equal("must slice",p.stage,"slice")
	local centre = Vector2.new(0.5,0.5)
	t:equal("short swipe",Rules.cut(centre,Vector2.new(1,0.5),{}),nil)
	t:equal("missed centre",Rules.cut(Vector2.new(0,0.7),Vector2.new(1,0.7),{}),nil)
	t:equal("release past edge",Rules.cut(Vector2.new(0,0.5),Vector2.new(1.3,0.5),{}),0)
	t:equal("reverse duplicate",Rules.cut(Vector2.new(1,0.5),Vector2.new(0,0.5),{0}),nil)
	t:equal("near duplicate",Rules.cut(Vector2.new(0,0.45),Vector2.new(1,0.55),{0}),nil)
	for i,degrees in {12,72,132} do
		local angle = math.rad(degrees)
		local axis = Vector2.new(math.cos(angle),math.sin(angle))
		for _=1,2 do
			p.lastCut -= 1
			act("cut",{from=centre-axis*0.45,to=centre+axis*0.45})
		end
		t:equal("distinct cut "..i,p.slices,i)
	end
	act("serve",nil)
	act("serve",nil)
	t:equal("box",k.cleanup.trash.count,1)
	t:equal("no plate",k.cleanup.dishes.count,0)
	t:equal("one customer",k.cleanup.toilet.count,1)
	o = other
	k:selectSlot(1)
	o.pizza.stage = "baking"
	o.burnAt = workspace:GetServerTimeNow()-1
	act("take",nil)
	t:equal("late take",o.pizza.stage,"burnt")
	act("discard",nil)
	t:equal("discard",#k.orders,0)
	t:equal("no customer for discard",k.cleanup.toilet.count,1)
	return t
end
