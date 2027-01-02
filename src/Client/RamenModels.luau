--!strict
local Models = {}
local cf,rot,v = CFrame.new,CFrame.Angles,Vector3.new
local tau = math.pi*2

local function piece(m: Model, color: string, dims: Vector3, pose: CFrame, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow = true,false,false,false,false
	p.Material = Enum.Material.SmoothPlastic
	p.Color,p.Size,p.CFrame = Color3.fromHex(color),dims,pose
	p.Shape = shape or Enum.PartType.Block
	p.Parent = m
	return p
end

local function disc(m: Model, color: string, d: number, h: number, pose: CFrame)
	return piece(m,color,v(h,d,d),pose*rot(0,0,math.pi/2),Enum.PartType.Cylinder)
end

local function garnish(m: Model,id: string)
	if id=="pork_slice" then
		for i=1,3 do
			local f = cf(-1.4,1.10+i*0.09,1.6-i*0.7)*rot(-0.27,0,0)
			for j,c in {"873E22","E49461","FFD1A1","D77743","FFD1A1","BB5A37"} do
				disc(m,c,1.75-j*0.26,0.08,f*cf(0,j*0.022,0))
			end
		end
	elseif id=="egg" then
		for i=1,2 do
			local f = cf(0.3+i*0.65,1.28,2.25-i*0.82)*rot(0,-0.65,0)*rot(-0.3,0,0)
			piece(m,"FFF4D9",v(1.27,0.6,1.65),f,Enum.PartType.Ball)
			piece(m,"FF8B11",v(0.87,0.34,0.91),f*cf(0,0.25,0.1),Enum.PartType.Ball)
		end
	elseif id=="nori" then
		for i=-1,1 do
			local f = cf(i*0.92,1.56,-1.91)*rot(-0.4,0,-i*0.28)
			piece(m,"234038",v(1.04,2,0.09),f,nil)
			for j=-1,1 do piece(m,"395343",v(0.05,1.82,0.03),f*cf(j*0.26,0,0.05),nil) end
		end
	elseif id=="corn" or id=="scallion" then
		local corn = id=="corn"
		for i=1,19 do
			local f = (if corn then cf(1.23,1.27,-0.94) else cf(-0.17,1.44,0.64))
				*rot(0,i*2.4,0)*cf(0,-i*0.006,math.sqrt(i)*0.152)
			disc(m,if corn then "FFD329" else "69B933",0.32,0.2,f)
			if not corn then disc(m,"215C29",0.16,0.04,f*cf(0,0.1,0)) end
		end
	elseif id=="narutomaki" then
		local f = cf(0,1.3,-0.68)*rot(-0.15,0,0)
		disc(m,"FFF2E3",1.18,0.17,f)
		for i=1,22 do
			piece(m,"FF7292",v(0.2,0.06,0.12),f*rot(0,i*0.45,0)*cf(0,0.09,i*0.02),nil)
		end
	end
end

function Models.build(pot: boolean, tray: boolean)
	local m = Instance.new("Model")
	m.Name = if pot then "NoodlePot" else "RamenBowl"
	disc(m,if pot then "52637C" else "CA442C",4,0.32,cf(0,-1.28,0))
	for i=1,6 do
		disc(m,if pot then "8191A5" elseif i==5 then "E74829" else "FFECD7",
			if pot then 5.8 else 3.9+i*0.34,0.32,cf(0,-1.23+i*0.28,0))
	end
	disc(m,if pot then "DCE6EB" else "FFF8E7",6.1,0.18,cf(0,0.61,0))
	-- Cylinders have solid caps, so the food surface must sit above the rim.
	disc(m,"B97951",5.65,0.04,cf(0,0.71,0))
	if not pot then
		-- Build an open lip so broth and noodles sit inside the bowl.
		for i=1,36 do
			local pose = rot(0,i*tau/36,0)*cf(0,0.88,2.91)
			piece(m,"FFF4E3",v(0.52,0.43,0.29),pose,nil)
		end
	end
	local liquid = disc(m,if pot then "68B3D2" else "CB5219",5.56,0.05,cf(0,0.77,0))
	if pot then
		disc(m,"AABACE",4.8,0.21,cf(0,0.73,0))
		disc(m,"408FAF",4.49,0.14,cf(0,0.79,0))
		local f = rot(0,0.5,0)*cf(2.84,1,0)*rot(0,0,0.38)
		piece(m,"D4DDEA",v(2.6,0.18,0.25),f,nil)
		piece(m,"FFAE27",v(1.66,0.55,0.58),f*cf(1.2,0,0),nil)
		for i=1,15 do
			local a = i*tau/15
			piece(m,"C7F7FA",v(0.18,0.17,0.18),rot(0,a,0)*cf(2.57,0.71+i%3*0.11,0),Enum.PartType.Ball)
		end
	end
	-- Two interleaved strands. Join consecutive samples end-to-end with
	-- overlap at the bends so the broth never reveals disconnected pieces.
	for strand=0,1 do
		local previous: Vector3? = nil
		for i=0,104 do
			local u = i/104
			local a = tau*4.35*u+strand*math.pi
			local r = 0.26+1.72*u+0.22*math.sin(a*3.7+strand)+0.14*math.sin(a*6.2)
			local point = v(math.sin(a)*r+0.21*math.cos(a*1.58),
				(if pot then 1.05 else 1.01)+0.11*math.sin(a*2.35+strand),
				math.cos(a)*r+0.22*math.sin(a*1.31))
			if previous then
				local length = (point-previous).Magnitude
				local pose = CFrame.lookAt((previous+point)*0.5,point)*rot(0,math.pi/2,0)
				piece(m,if strand==0 then "FFCC4D" else "FFE290",v(length+0.097,0.19,0.19),pose,Enum.PartType.Cylinder)
			end
			previous = point
		end
	end
	if tray then
		piece(m,"A43125",v(7.3,0.24,7.3),cf(0,-1.62,0),nil)
		piece(m,"372331",v(7.02,0.11,7.02),cf(0,-1.46,0),nil)
		for i=1,2 do piece(m,"D6964B",v(5.42,0.12,0.13),cf(0,-1.32,2.74+i*0.23),nil) end
	end
	return m,liquid
end

function Models.ladle()
	local m = Instance.new("Model")
	local f = cf(1.15,2.66,-0.32)*rot(0,0,0.48)
	disc(m,"ABB9CF",1.85,0.5,f)
	disc(m,"EF7624",1.66,0.075,f*cf(0,0.26,0))
	piece(m,"D8E4F1",v(2.65,0.15,0.31),f*cf(1.94,0.17,0),nil)
	disc(m,"F48125",0.28,1.55,cf(0.32,1.65,-0.32))
	return m
end

Models.garnish = garnish
return Models
