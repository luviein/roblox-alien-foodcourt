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

Pizza.axes = {Vector2.new(0,1),Vector2.new(math.sqrt(3)/2,0.5),Vector2.new(math.sqrt(3)/2,-0.5)}
function Pizza.cut(a: any, b: any): number?
	if not Pizza.valid(a) or not Pizza.valid(b) then return nil end
	for i,axis in Pizza.axes do
		local pa,pb = (a-centre):Dot(axis),(b-centre):Dot(axis)
		if pa*pb < 0 and math.min(math.abs(pa),math.abs(pb)) >= 0.30
			and (a-centre-axis*pa).Magnitude < 0.14 and (b-centre-axis*pb).Magnitude < 0.14 then
			return i
		end
	end
	return nil
end

return Pizza
