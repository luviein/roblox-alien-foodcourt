--!strict
-- Live lobby actors. The server replicates a queue marker and seat assignment,
-- never a per-frame pose. All observers sample the same server-time route.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local DishDefs = require(game:GetService("ReplicatedStorage").Shared.DishDefs)
local Animator = require(script.Parent.NpcAnimator)

local Dining = {}
local actors: { [Instance]: any } = {}
local localId = Players.LocalPlayer.UserId
local makeBody: any
local v = Vector3.new
local cf = CFrame.new
local UP = Vector3.yAxis

local function mealPiece(model: Model, size: Vector3, at: CFrame, color: Color3, round: boolean)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = at
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	if round then Instance.new("CylinderMesh",p) end
	p.Parent = model
end

local function mealFor(body, dishId: string)
	local food = Instance.new("Model")
	food.Name = "Meal"
	local dish = DishDefs.get(dishId) or DishDefs.get("burger")
	if dish.station == "Fryer" then
		mealPiece(food, v(0.97,0.64,0.62), cf(), Color3.fromRGB(244,70,54), false)
		for i = -2,2 do
			mealPiece(food,v(0.13,0.63,0.15),cf(i*0.17,0.39,0)*CFrame.Angles(0,0,-i*0.12),Color3.fromRGB(255,194,40),false)
		end
	else
		local y = 0
		for _, item in dish.components do
			local ingredient = DishDefs.ingredient(item.id)
			local visual = ingredient and ingredient.visual
			if not visual then continue end
			local size = visual.size * 0.41
			mealPiece(food,size,cf(0,y+size.Y/2,0),ingredient.color,visual.shape ~= "block")
			y += visual.rise * 0.41
		end
	end
	food.Parent = body.model
	return food
end

local function remove(marker: Instance)
	local actor = actors[marker]
	if actor and actor.body then actor.body.model:Destroy() end
	actors[marker] = nil
end

local function watch(marker: Instance)
	if not marker:IsA("Attachment") or actors[marker] then return end
	local offset = marker:GetAttribute("Offset")
	actors[marker] = {
		ambient = offset, mine = marker:GetAttribute("Owner") == localId,
		born = marker:GetAttribute("Born"), order = marker:GetAttribute("Order"),
		dish = marker:GetAttribute("Dish") or "burger", elapsed = 0,
	}
end

function Dining.init(factory)
	makeBody = factory
	for _, tag in { "AFC_Diner", "AFC_Guest" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
		for _, marker in CollectionService:GetTagged(tag) do watch(marker) end
	end
end

-- Transfer the actual customer after their reaction, leaving the ticket behind.
function Dining.take(entry): boolean
	for _, a in actors do
		if a.mine and a.order == entry.orderId and a.born == entry.createdAt then
			if a.body then a.body.model:Destroy() end
			a.body = entry.body
			a.body.highlight.FillTransparency = 1
			a.origin = entry.position
			entry.reaction.gui:Destroy()
			entry.bill.gui:Destroy()
			return true
		end
	end
	return false
end

local function walk(body, from: Vector3, to: Vector3, fraction: number, dt: number)
	local pos = from:Lerp(to, math.clamp(fraction, 0, 1))
	local lift = if body.rig then Animator.walk(body.rig, dt) else 0
	body.root.CFrame = CFrame.lookAlong(pos + UP * (body.yOffset + lift), to - from)
end

local function eat(a, seat: CFrame, seconds: number, duration: number)
	local body = a.body
	local sit = math.clamp(math.min(seconds,duration-seconds) / 0.44, 0, 1)
	local cycle = math.max(0,seconds-0.45) * 2.5
	local bite = (0.5 - math.cos(cycle)*0.5) * sit
	if body.rig then Animator.dine(body.rig, sit, bite, math.sin(cycle*4)) end
	local h = if body.kind == "alien" then 2.36 - body.model.LeftUpperLeg.Size.Y else 2.62
	body.root.CFrame = seat + UP * (body.yOffset + (h-body.yOffset)*sit)
	if not a.meal then a.meal = mealFor(body, a.dish) end
	local start = seat:PointToWorldSpace(v(0,3.47,-1.88))
	local mouth = body.adornee.Position + seat.LookVector * 0.83 - UP * 0.32
	a.meal:PivotTo(seat.Rotation + start:Lerp(mouth,bite) + UP * (0.22*math.sin(bite*math.pi)))
end

local function moveDiner(a, marker: Attachment, now: number, dt: number)
	local counter = marker.Parent :: BasePart
	local seat: CFrame? = marker:GetAttribute("Seat")
	local served = marker:GetAttribute("Served")
	local elapsed = 0
	if a.ambient then
		seat = marker.WorldCFrame
		elapsed = (now + a.ambient) % 19
		-- Swap appearances at the aisle between visits, never while seated.
		local visit = math.floor((now + a.ambient) / 19)
		if a.visit ~= visit then
			if a.body then a.body.model:Destroy() end
			a.body, a.meal, a.visit = nil, nil, visit
		end
	elseif served and seat then
		elapsed = now - served - 0.75
		if a.mine and not a.body and elapsed < 0.35 then return end
	elseif a.mine then
		return
	end
	if not a.body then
		if a.retryAt and now < a.retryAt then return end
		local seed = if a.ambient then a.ambient + a.visit * 3 else nil
		a.body = makeBody(seed, a.order or 1, a.born or 0)
		if not a.body then
			a.retryAt = now + 0.5
			return
		end
	end
	local body = a.body
	if not seat or elapsed < 0 then
		local goal = marker.WorldPosition
		local position = a.last or counter.CFrame:PointToWorldSpace(v(-18,-2,6.5))
		local distance = (goal-position).Magnitude
		if distance > 0.1 then
			walk(body,position,goal,dt*9/distance,dt)
			a.last = position:Lerp(goal,math.min(1,dt*9/distance))
		else
			local bob = if body.rig then Animator.idle(body.rig,now,0) else 0
			body.root.CFrame = counter.CFrame.Rotation + goal + UP*(body.yOffset+bob)
			a.last = goal
		end
		return
	end

	local frame = counter.CFrame
	local side = math.sign(frame:PointToObjectSpace(seat.Position).X)
	local aisle = frame:PointToWorldSpace(v(side*6,-2,34))
	local corner = frame:PointToWorldSpace(v(side*7,-2,if a.ambient then 23 else 12))
	local origin = if a.ambient then aisle else (a.origin or marker.WorldPosition)
	local arrival = if a.ambient then 3.9 else 2.4
	local departure = if a.ambient then 15.1 else 10.25
	if elapsed < arrival then
		if a.ambient and elapsed < 1.9 then
			walk(body,aisle,corner,elapsed/1.9,dt)
		elseif a.ambient then
			walk(body,corner,seat.Position,(elapsed-1.9)/2,dt)
		else
			walk(body,origin,seat.Position,elapsed/arrival,dt)
		end
	elseif elapsed < departure then
		eat(a,seat,elapsed-arrival,departure-arrival)
	else
		if a.meal then a.meal:Destroy() a.meal = nil end
		local t = elapsed - departure
		local turn = if a.ambient then 2 else 1.35
		if t < turn then
			walk(body,seat.Position,corner,t/turn,dt)
		else
			walk(body,corner,aisle,(t-turn)/(if a.ambient then 1.9 else 2.65),dt)
		end
	end
end

function Dining.update(dt: number)
	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	if not camera then return end
	for marker, a in actors do
		if not marker.Parent then continue end
		a.elapsed += dt
		local anchor = marker :: Attachment
		if a.elapsed < 1/15 and (camera.CFrame.Position-anchor.WorldPosition).Magnitude > 55 then continue end
		moveDiner(a,anchor,now,a.elapsed)
		a.elapsed = 0
	end
end

return Dining
