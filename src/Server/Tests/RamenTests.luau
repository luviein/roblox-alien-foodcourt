--!strict
local Runner = require(script.Parent.Runner)
local Kitchen = require(script.Parent.Parent.Kitchen)
local Station = require(script.Parent.Parent.RamenStation)
local Rules = require(game:GetService("ReplicatedStorage").Shared.RamenRules)

return function()
	local t = Runner.new("ramen")
	local k = Kitchen.new({})
	k:startShift({menu={"ramen"},seed=42,shiftDuration=90,orderSlots=3})
	k:spawnOrder()
	local o = k.orders[1]
	local p = o.ramen
	local function act(op,key: string?)
		k:ramenAction({orderId=o.id,stamp=o.createdAt,op=op,key=key})
	end
	t:equal("patience",math.round(o.expiresAt-o.createdAt),30)
	k:selectSlot(1)
	t:equal("waiting for arrival",p.stage,"raw")
	o.arrived = true
	o.createdAt = workspace:GetServerTimeNow()
	k:selectSlot(1)
	t:equal("five seconds",math.round(o.readyAt-o.createdAt),5)
	local ready = o.readyAt
	k:addIngredient("Q")
	k:serve()
	act("lift",nil)
	t:equal("early lift",p.stage,"boiling")
	t:equal("no shortcut",#k.orders,1)
	act("back",nil)
	Station.update(o,ready+0.1)
	t:equal("background cook",p.stage,"ready")
	k:selectSlot(1)
	t:equal("no timer restart",o.readyAt,ready)
	o.readyAt = workspace:GetServerTimeNow()-0.1
	act("lift",nil)
	t:equal("lift grade",p.noodles,"Perfect")
	act("stop",nil)
	t:equal("no fake release",p.stage,"broth")
	k:ramenAction({op="pour",stamp=o.createdAt-1,orderId=o.id})
	t:equal("stale ticket",p.pouring,nil)
	act("pour",nil)
	local start = p.pouring
	act("pour",nil)
	t:equal("hold cannot restart",p.pouring,start)
	p.pouring -= 1.5
	act("stop",nil)
	t:equal("broth grade",p.broth,"Perfect")
	act("add","Z")
	act("add","Q")
	act("add","Q")
	act("serve",nil)
	t:equal("requested toppings only",p.count,1)
	t:equal("incomplete recipe",p.stage,"toppings")
	for _,key in o.keys do act("add",key) end
	t:equal("finished",p.stage,"serve")
	act("serve",nil)
	act("serve",nil)
	t:equal("one bowl",k.cleanup.dishes.count,1)
	t:equal("no box",k.cleanup.trash.count,0)
	t:equal("one customer",k.cleanup.toilet.count,1)
	t:equal("one serving",k.stats.served,1)
	t:equal("base value",o.baseValue,160)
	t:equal("underfilled",Rules.brothGrade(0.2),"Sloppy")
	local other = {ramen={stage="broth",pouring=10}}
	Station.update(other,13)
	t:equal("overflow",other.ramen.broth,"Sloppy")
	t:equal("auto stop",other.ramen.stage,"toppings")
	local batch = Kitchen.new({})
	batch:startShift({menu={"ramen"},seed=9,shiftDuration=90,orderSlots=4})
	for i=1,4 do
		batch:spawnOrder()
		batch.orders[i].arrived = i<4
	end
	local a,b,c,walking = table.unpack(batch.orders)
	local function press(op)
		batch:ramenAction({op=op,orderId=a.id,stamp=a.createdAt})
	end
	press("boilAll")
	t:equal("starts three",c.ramen.stage,"boiling")
	t:equal("simultaneous",a.readyAt,b.readyAt)
	t:equal("skip walking",walking.ramen.stage,"raw")
	press("liftNext")
	t:equal("no early pickup",a.ramen.stage,"boiling")
	local now = workspace:GetServerTimeNow()
	a.readyAt,b.readyAt,c.readyAt = now-0.5,now-1,now-0.5
	press("liftNext")
	t:equal("oldest first",b.ramen.stage,"broth")
	t:equal("one per press",a.ramen.stage,"boiling")
	press("liftNext")
	t:equal("ties use queue order",a.ramen.stage,"broth")
	press("liftNext")
	press("liftNext")
	t:equal("third lifted",c.ramen.stage,"broth")
	t:equal("first bowl stays open",batch.activeOrderId,b.id)
	t:equal("no auto pour",b.ramen.pouring,nil)
	return t
end
