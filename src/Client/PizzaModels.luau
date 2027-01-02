--!strict
-- Client-only layers. Each model shares the board origin and can be replaced independently.
local Models = {}
local cf, rot, size = CFrame.new, CFrame.Angles, Vector3.new
local tau = 2*math.pi
local steel, dark, cyan = "667390","202941","43F5FF"
local cream, white, red = "FFE5AB","FFF6E6","CF3820"

local function part(m: Model, color: string, dims: Vector3, pose: CFrame, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow = true,false,false,false,false
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Color,p.Size,p.CFrame = Color3.fromHex(color),dims,pose
	p.Parent = m
	return p
end

local function disk(m: Model, color: string, d: number, h: number, pose: CFrame)
	return part(m,color,size(h,d,d),pose*rot(0,0,math.pi/2),Enum.PartType.Cylinder)
end

local function base(m: Model, baked: boolean)
	disk(m,"AA5424",6.92,0.20,cf(0,0.12,0))
	disk(m,if baked then "E78C32" else "EFB871",7,0.23,cf(0,0.25,0))
	disk(m,if baked then "FFB54E" else "FFDA94",6.91,0.14,cf(0,0.36,0))
	disk(m,cream,6.55,0.06,cf(0,0.41,0))
	local rng = Random.new(12)
	for i=1,36 do
		local f = rot(0,tau*i/36,0)*cf(0,0.422,rng:NextNumber(3.12,3.38))
		part(m,if baked then "C77227" else "E7AC62",size(rng:NextNumber(0.07,0.25),0.036,0.08),f,Enum.PartType.Ball)
	end
end

local function topping(m: Model, name: string, f: CFrame, baked: boolean)
	if name == "pepperoni" then
		disk(m,"98251B",0.94,0.09,f)
		disk(m,"E34729",0.87,0.035,f*cf(0,0.06,0))
		for i=1,4 do
			disk(m,if i%2==0 then "FF8252" else "C5351E",0.125,0.02,f*rot(0,i*2.4,0)*cf(i*0.076,0.08,0))
		end
	elseif name == "olives" then
		for i=1,8 do
			part(m,"342633",size(0.17,0.105,0.11),f*rot(0,tau*i/8,0)*cf(0,0,0.18),nil)
		end
	elseif name == "mushroom" then
		part(m,"B77950",size(0.29,0.17,0.55),f*cf(0,0.06,0.13),nil)
		part(m,"A86844",size(0.82,0.14,0.48),f*cf(0,0.02,-0.11),Enum.PartType.Ball)
		part(m,"E7C192",size(0.81,0.16,0.45),f*cf(0,0.05,-0.18),Enum.PartType.Ball)
	elseif name == "mozzarella" then
		if baked then
			part(m,if f.Position.Y > 0.58 then "F09832" else "FFD177",size(0.72,0.058,0.48),f,Enum.PartType.Ball)
		else
			part(m,"FFE793",size(0.56,0.06,0.135),f,nil)
		end
	elseif name == "ham" or name == "pineapple" then
		local ham = name == "ham"
		part(m,if ham then "D86A61" else "F49A13",size(0.45,0.16,0.36),f,nil)
		part(m,if ham then "FFA7A0" else "FFE453",size(0.41,0.04,0.32),f*cf(0,0.09,0),nil)
	end
end

-- Each ingredient has its own interleaved positions so adding it never shifts another.
local slots = {pepperoni=0,mushroom=1,pineapple=2,olives=3,ham=4}
local function scatter(m: Model, name: string, baked: boolean)
	if name == "mozzarella" then
		if baked then disk(m,"FFB634",5.79,0.05,cf(0,0.52,0)) end
		for i=1,104 do
			local f = rot(0,i*2.4,0)*cf(0,0.555+i%5*0.009,2.72*math.sqrt(i/104))*rot(0,i*1.17,0)
			topping(m,name,f,baked)
		end
	elseif slots[name] then
		local slot = slots[name]
		for ring,n in {2,3,5} do
			local radius = ({0.78,1.72,2.54})[ring]
			for i=1,n do
				local a = tau*(i+slot/5)/n+ring*0.51
				topping(m,name,rot(0,a,0)*cf(0,0.69+slot*0.025,radius)*rot(0,i*2,0),baked)
			end
		end
	end
end

local function oven(m: Model)
	part(m,dark,size(9,5.4,0.4),cf(0,1,-3.9),nil)
	part(m,steel,size(9.5,1.3,8.1),cf(0,-0.75,0),nil)
	part(m,steel,size(9.5,0.8,8.1),cf(0,3.3,0),nil)
	part(m,dark,size(9,0.24,7.9),cf(0,3.8,0),nil)
	part(m,"FF7622",size(8,0.18,0.18),cf(0,2.77,4.05),nil)
	part(m,"FFBA3B",size(7.9,2.6,0.18),cf(0,1.25,-3.6),nil)
	for _,s in {-1,1} do
		part(m,dark,size(0.86,3.2,8),cf(4.3*s,1.4,0),nil)
		part(m,cyan,size(0.14,1.55,0.12),cf(4.3*s,1.4,4.04),nil)
		part(m,"FF8735",size(0.14,2.7,7.4),cf(3.82*s,1.4,0),nil)
	end
	for i=1,3 do
		part(m,"FFDF64",size(1.65,0.14,0.15),cf((i-2)*2.25,2.74,4.11),nil)
	end
	for i=-5,5 do part(m,dark,size(0.22,0.38,0.1),cf(i*0.39,-0.8,4.08),nil) end
end

local function box(m: Model)
	part(m,white,size(7.65,0.18,7.65),cf(0,-0.10,0),nil)
	for i=1,4 do
		local f = rot(0,i*tau/4,0)*cf(0,0.32,3.78)
		part(m,white,size(7.64,0.77,0.11),f,nil)
		part(m,"EF5824",size(6.25,0.67,0.13),f,nil)
	end
	local hinge = cf(0,0.68,-3.8)
	local lid = hinge*rot(1.42,0,0)*cf(0,0,-3.77)
	local first = #m:GetChildren()+1
	part(m,white,size(7.62,0.14,7.56),lid,nil)
	disk(m,"F15B29",3.3,0.06,lid*cf(0,0.09,0))
	disk(m,white,2.7,0.06,lid*cf(0,0.14,0))
	part(m,"F15B29",size(4.4,0.12,0.35),lid*cf(0,0.18,0)*rot(0,0.45,0),nil)
	-- Rotate the decorated lid as one piece about the back seam.
	local panels = {}
	for i,piece in m:GetChildren() do
		if i >= first and piece:IsA("Part") then panels[piece] = lid:ToObjectSpace(piece.CFrame) end
	end
	task.defer(function()
		local t = 0
		while m.Parent and t < 1 do
			t = math.min(1,t+game:GetService("RunService").RenderStepped:Wait()/0.38)
			if not m.Parent then break end
			local pose = hinge*rot(1.42+1.65*(1-t)^3,0,0)*cf(0,0,-3.77)
			for piece,offset in panels do piece.CFrame = pose*offset end
		end
	end)
end

function Models.seams(cuts: {number}): Model
	local m = Instance.new("Model")
	m.Name = "Slices"
	for _,angle in cuts do
		part(m,"763716",size(6.91,0.025,0.06),cf(0,0.92,0)*rot(0,-angle,0),nil)
	end
	return m
end

function Models.build(name: string, baked: boolean): Model
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = CFrame.identity
	if name == "Dough" or name == "BakedPizza" then base(m,baked)
	elseif name == "Sauce" then disk(m,red,6.14,0.065,cf(0,0.47,0))
	elseif name == "Board" then
		disk(m,dark,7.76,0.42,cf(0,-0.28,0))
		disk(m,steel,7.62,0.12,cf(0,-0.04,0))
		for i=1,4 do
			part(m,cyan,size(1.2,0.06,0.1),rot(0,(i+0.5)*tau/4,0)*cf(0,0.04,3.65),nil)
		end
	elseif name == "Oven" then oven(m)
	elseif name == "Box" then box(m)
	elseif name == "SauceBowl" then
		disk(m,"BAC5E1",4.2,1.3,cf(0,-0.3,0))
		disk(m,white,4.6,0.44,cf(0,0.38,0))
		disk(m,red,4.06,0.12,cf(0,0.6,0))
		disk(m,"EF512B",3.05,0.05,cf(-0.12,0.68,0.07))
	elseif name == "Cutter" then
		local pivot = rot(0,0.7,0)
		local wheel = pivot*cf(-1.25,0,0)
		disk(m,steel,3.45,0.25,wheel)
		disk(m,"DDE8FF",3.18,0.19,wheel*cf(0,0.13,0))
		part(m,dark,size(3,0.32,0.41),pivot*cf(0,0.31,0),nil)
		disk(m,white,0.44,0.25,wheel*cf(0,0.46,0))
		part(m,"FFAF21",size(2.75,0.8,0.83),pivot*cf(1.98,0.3,0),nil)
	else scatter(m,name,baked) end
	return m
end

return Models
