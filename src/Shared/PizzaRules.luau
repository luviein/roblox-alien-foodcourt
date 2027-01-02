--!strict
-- Board points are normalized to a unit square, independent of screen size.
local Pizza = {
	bake = 6, perfect = 1.5, good = 3, burn = 5,
	coverage = 0.85, maxPoints = 160, minSpread = 0.65, minCut = 0.08,
}
local centre = Vector2.new(0.5,0.5)
Pizza.cells = {} :: {Vector2}
Pizza.grid = 15
for y = 1,Pizza.grid do
	for x = 1,Pizza.grid do
		local point = Vector2.new(x-0.5,y-0.5)/Pizza.grid
		if (point-centre).Magnitude < 0.466 then table.insert(Pizza.cells,point) end
	end
end
Pizza.target = math.ceil(#Pizza.cells * Pizza.coverage)

function Pizza.valid(point: any): boolean
	return typeof(point) == "Vector2" and (point-centre).Magnitude <= 0.61
end

function Pizza.paint(mask: {[number]: boolean}, point: Vector2): number
	local added = 0
	for i,cell in Pizza.cells do
		if not mask[i] and (cell-point).Magnitude <= 0.153 then
			mask[i] = true
			added += 1
		end
	end
	return added
end

function Pizza.covered(points: any): boolean
	if type(points) ~= "table" or #points > Pizza.maxPoints then return false end
	local count = 0
	local mask = {}
	for i = 1,#points do
		if not Pizza.valid(points[i]) then return false end
		count += Pizza.paint(mask,points[i])
	end
	return count >= Pizza.target
end

-- A swipe defines a diameter. Allow the finger to travel beyond the rim.
function Pizza.cut(a: any, b: any, cuts: {number}): number?
	if typeof(a) ~= "Vector2" or typeof(b) ~= "Vector2" then return nil end
	local first,last = a-centre,b-centre
	if not (first.Magnitude <= 0.72 and last.Magnitude <= 4 and (b-a).Magnitude >= 0.60) then return nil end
	local direction = (b-a).Unit
	if first:Dot(direction) > -0.30 or last:Dot(direction) < 0.30 then return nil end
	if math.abs(first.X*direction.Y-first.Y*direction.X) > 0.12 then return nil end
	local angle = math.atan2(direction.Y,direction.X) % math.pi
	for _,previous in cuts do
		local gap = math.abs(angle-previous)
		if math.min(gap,math.pi-gap) < math.rad(20) then return nil end
	end
	return angle
end

return Pizza
