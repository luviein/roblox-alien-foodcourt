--!strict
local RS = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local Rules = require(RS.Shared.PizzaRules)
local Defs = require(RS.Shared.DishDefs)
local PizzaView = {}
local Models = require(script.Parent.PizzaModels)
local navy = Color3.fromRGB(20,31,57)
local slate = Color3.fromRGB(53,72,109)
local cyan = Color3.fromRGB(61,231,245)
local green = Color3.fromRGB(71,232,150)
local orange = Color3.fromRGB(255,139,72)
local scale = UDim2.fromScale
local titles = {sauce="1   Spread Sauce", toppings="2   Add Toppings", baking="3   Bake",
	ready="3   Bake", burnt="3   Burnt", slice="4   Slice & Serve", boxed="4   Slice & Serve"}

local function widget(parent, class, name, x,y,w,h, color, caption): any
	local v: any = Instance.new(class)
	v.Name, v.Position, v.Size = name, scale(x,y), scale(w,h)
	v.BackgroundColor3, v.BorderSizePixel = color or navy, 0
	if not color then v.BackgroundTransparency = 1 end
	if caption then
		v.Text, v.TextScaled, v.TextColor3, v.Font = caption,true,Color3.new(1,1,1),Enum.Font.GothamBold
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 21
		limit.Parent = v
	end
	if color then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0,9)
		corner.Parent = v
	end
	v.Parent = parent
	return v
end

-- Every asset slot is optional. Models share a pivot and scale within each view.
local function viewport(parent,x,y,w,h)
	local view = widget(parent,"ViewportFrame","Models",x,y,w,h,nil,nil)
	local camera = Instance.new("Camera")
	camera.Parent = view
	view.CurrentCamera = camera
	view.Ambient = Color3.fromRGB(145,145,157)
	view.LightColor = Color3.fromRGB(205,195,177)
	view.LightDirection = Vector3.new(0.65,-1,0.7)
	local mounted: {[string]:Model} = {}
	local previous = ""
	return function(names: {string}, mode: string, cuts: {number}?)
		local signature = mode..table.concat(names,"/")..(if cuts then table.concat(cuts,",") else "")
		if previous == signature then return end
		previous = signature
		local baked = table.find(names,"BakedPizza") ~= nil
		local folder = RS:FindFirstChild("PizzaAssets")
		local oldCuts = view:FindFirstChild("Slices")
		if oldCuts then oldCuts:Destroy() end
		if cuts then Models.seams(cuts).Parent = view end
		local target = Vector3.zero
		local eye = Vector3.new(0,15,0)
		local up = Vector3.new(0,0,-1)
		camera.FieldOfView = 30
		if mode == "oven" then
			target,eye,up = Vector3.new(0,1,0),Vector3.new(0,4,23),Vector3.yAxis
		elseif mode == "box" then
			target,eye,up = Vector3.new(0,1.2,-1),Vector3.new(0,20,13),Vector3.yAxis
		elseif mode == "side" then
			eye,up = Vector3.new(0,10,6),Vector3.yAxis
			camera.FieldOfView = 40
		end
		camera.CFrame = CFrame.lookAt(eye,target,up)
		for key,model in mounted do
			if not table.find(names,model.Name) or key ~= model.Name..tostring(baked) then
				model:Destroy()
				mounted[key] = nil
			end
		end
		for _,name in names do
			local key = name..tostring(baked)
			if mounted[key] then continue end
			local source = folder and folder:FindFirstChild(name)
			local copy = if source and source:IsA("Model") then source:Clone() else Models.build(name,baked)
			copy.Name = name
			copy:PivotTo(CFrame.identity)
			copy.Parent = view
			mounted[key] = copy
		end
	end
end

function PizzaView.build(root, send, blocked)
	local panel = widget(root,"Frame","Pizza",0.12,0.37,0.74,0.61,navy,nil)
	panel.ZIndex, panel.Visible, panel.Active = 12,false,true
	local title = widget(panel,"TextLabel","Step",0.24,0.015,0.52,0.1,nil,"")
	title.TextColor3 = cyan
	local back = widget(panel,"TextButton","Back",0.82,0.02,0.16,0.1,slate,"Back  [X]")
	local ticket = widget(panel,"TextLabel","Recipe",0.02,0.16,0.21,0.51,nil,"")
	local patience = widget(panel,"Frame","Patience",0.02,0.69,0.21,0.022,green,nil)
	local board = widget(panel,"Frame","Board",0.5,0.51,0.47,0.76,slate,nil)
	board.AnchorPoint = Vector2.new(0.5,0.5)
	Instance.new("UIAspectRatioConstraint",board)
	board.UICorner.CornerRadius = UDim.new(0.5,0)
	board.Active = true
	board.BackgroundTransparency = 1
	local mount = viewport(board,0,0,1,1)
	local side = viewport(panel,0.76,0.16,0.22,0.39)
	local hint = widget(panel,"TextLabel","Hint",0.03,0.905,0.94,0.075,nil,"")
	local status = widget(panel,"TextLabel","Status",0.755,0.54,0.235,0.12,nil,"")
	local meter = widget(panel,"Frame","Progress",0.76,0.68,0.22,0.032,cyan,nil)
	local button = widget(panel,"TextButton","Action",0.76,0.74,0.22,0.14,green,"")
	button.TextColor3 = navy
	local cells,lines,choices = {},{},{}
	for i,v in Rules.cells do
		local dot = widget(board,"Frame","Coverage",v.X,v.Y,0.108,0.108,Color3.fromRGB(207+i%4*4,55+i%3*3,30),nil)
		dot.AnchorPoint = Vector2.new(0.5,0.5)
		dot.UICorner.CornerRadius = UDim.new(0.5,0)
		dot.Position = scale(0.5+(v.X-0.5)*0.77,0.5+(v.Y-0.5)*0.77)
		dot.Visible = false
		cells[i] = dot
	end
	for i=1,3 do
		local line = widget(board,"Frame","Cut",0.5,0.5,0.90,0.012,cyan,nil)
		line.AnchorPoint = Vector2.new(0.5,0.5)
		line.BackgroundColor3 = Color3.fromRGB(92,42,21)
		lines[i] = line
	end
	local preview = widget(board,"Frame","CutPreview",0.5,0.5,0.90,0.012,cyan,nil)
	preview.AnchorPoint, preview.Visible = Vector2.new(0.5,0.5),false
	local cursor = widget(board,"Frame","Pointer",0.5,0.5,0.06,0.06,green,nil)
	cursor.AnchorPoint, cursor.Visible = Vector2.new(0.5,0.5),false
	local current: any = nil
	local pointer: InputObject? = nil
	local center = Vector2.new(0.5,0.5)
	local points,mask = {},{}
	local count, retry, nextUpdate = 0,0,0
	local action = ""
	local function act(op, fields: any?)
		if not current or blocked() or op == "" then return end
		local data = fields or {}
		data.action,data.op,data.orderId,data.stamp = "pizza",op,current.id,current.createdAt
		send(data)
	end
	back.Activated:Connect(function() act("back",nil) end)
	button.Activated:Connect(function() act(action,nil) end)
	local function add(key)
		if not current or current.pizza.stage ~= "toppings" then return end
		if table.find(current.keys,key) then act("add",{key=key})
		else hint.Text = "Check the ticket • That topping wasn't requested" end
	end
	local components = Defs.get("pizza").components
	for i,item in components do
		local key = item.key
		local b = widget(panel,"TextButton",key,0.75+((i-1)%2)*0.12,0.17+math.floor((i-1)/2)*0.16,
			0.113,0.14,slate,key.."\n"..Defs.ingredientName(item.id))
		b.Activated:Connect(function() add(key) end)
		choices[key] = b
	end

	local function position(input)
		return (Vector2.new(input.Position.X,input.Position.Y)-board.AbsolutePosition)/board.AbsoluteSize
	end
	local function aim(v: Vector2, commit: boolean)
		local offset = v-center
		preview.Visible = false
		if offset.Magnitude > 0.5 or blocked() then return end
		local radius = if offset.Magnitude < 0.01 then Vector2.new(0,0.5) else offset.Unit*0.5
		local a,b = center-radius,center+radius
		local angle = Rules.cut(a,b,current.pizza.cuts)
		if not angle then
			if commit then hint.Text = "Choose a different angle" end
			return
		end
		if commit then
			act("cut",{from=a,to=b})
		else
			preview.Rotation = math.deg(angle)
			preview.Visible = true
		end
	end
	local function sample(v)
		v = center+(v-center)/0.77
		if not Rules.valid(v) then return end
		cursor.Position,cursor.Visible = scale(0.5+(v.X-0.5)*0.77,0.5+(v.Y-0.5)*0.77),true
		if current.pizza.stage ~= "sauce" or count >= Rules.target then return end
		local n = Rules.paint(mask,v)
		if n == 0 then return end
		table.insert(points,v)
		count += n
		for i in mask do cells[i].Visible = true end
		local fraction = math.min(1,count/Rules.target)
		meter.Size = scale(0.22*fraction,0.032)
		status.Text = math.floor(fraction*100).."%"
	end
	board.InputBegan:Connect(function(input)
		if pointer or not current or blocked() then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if current.pizza.stage == "slice" then
			aim(position(input),true)
		elseif current.pizza.stage == "sauce" then
			pointer = input
			sample(position(input))
		end
	end)
	Input.InputChanged:Connect(function(input)
		if current and current.pizza.stage == "slice" and input.UserInputType == Enum.UserInputType.MouseMovement then
			aim(position(input),false)
		end
		if pointer and (pointer == input or (pointer.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement)) then sample(position(input)) end
	end)
	Input.InputEnded:Connect(function(input)
		if not pointer or (pointer ~= input and input.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
		pointer,cursor.Visible = nil,false
	end)

	local bubbles = {}
	local ovens = {}
	local function render(s)
		local active = nil
		table.clear(ovens)
		if s.atCounter and s.state == "Service" and not s.chore then
			for _,o in s.orders do
				if not o.pizza then continue end
				if s.activeOrderId == o.id then active = o
				elseif table.find({"baking","ready","burnt"},o.pizza.stage) then table.insert(ovens,o) end
			end
		end
		for i in ovens do
			if bubbles[i] then continue end
			local b = widget(root,"TextButton","OvenTimer",0.008,0.47+(i-1)*0.11,0.105,0.1,slate,"")
			b.ZIndex = 13
			b.Activated:Connect(function()
				if ovens[i] and not blocked() then send({action="selectOrder",orderId=ovens[i].id}) end
			end)
			bubbles[i] = b
		end
		for i,b in bubbles do b.Visible = ovens[i] ~= nil end
		panel.Visible = active ~= nil
		if not active or not current or active.createdAt ~= current.createdAt or active.id ~= current.id
			or active.pizza.stage ~= current.pizza.stage then
			pointer,cursor.Visible,preview.Visible = nil,false,false
			points,mask,count,retry = {},{},0,0
			for _,dot in cells do dot.Visible = false end
			status.Text,meter.Size,meter.BackgroundColor3 = "0%",scale(0,0.032),cyan
		end
		current = active
		if blocked() then preview.Visible = false end
		if not active then
			mount({},"board",nil)
			side({},"side",nil)
			return
		end
		local p = active.pizza
		local stage = p.stage
		local oven = stage == "baking" or stage == "ready" or stage == "burnt"
		title.Text = titles[stage]
		local rows = {"Pizza  #"..active.id,""}
		local models = if oven then {"Oven",if stage == "baking" then "Dough" else "BakedPizza"} elseif stage == "boxed" then {"Box","BakedPizza"}
			elseif stage == "slice" then {"Board","BakedPizza"} else {"Board","Dough"}
		if stage ~= "sauce" then table.insert(models,"Sauce") end
		for i,key in active.keys do
			local id = active.required[i]
			table.insert(rows,(if p.added[key] then "✓ " else key.."  ")..Defs.ingredientName(id))
			if p.added[key] then table.insert(models,id) end
		end
		ticket.Text = table.concat(rows,"\n")
		mount(models,if oven then "oven" elseif stage == "boxed" then "box" else "board",if stage == "boxed" then p.cuts else nil)
		side(if stage == "sauce" then {"SauceBowl"} elseif stage == "slice" then {"Cutter"} else {},"side",nil)
		for i,line in lines do
			line.Visible = stage == "slice" and p.cuts[i] ~= nil
			if line.Visible then line.Rotation = math.deg(p.cuts[i]) end
		end
		for key,b in choices do
			b.Visible = stage == "toppings"
			b.BackgroundColor3 = if p.added[key] then green else slate
			b.TextColor3 = if p.added[key] then navy else Color3.new(1,1,1)
		end
		status.Visible,meter.Visible = oven or stage == "sauce", oven or stage == "sauce"
		action = ""
		if stage == "sauce" then hint.Text = "Drag across the board to cover 85% with sauce"
		elseif stage == "toppings" then
			hint.Text = "Add the toppings listed on the ticket"
			if p.count == #active.keys then action = "bake" end
		elseif stage == "baking" then hint.Text = "Baking • Go back to work on another order"
		elseif stage == "ready" then action,hint.Text = "take","Take it out before it burns!"
		elseif stage == "burnt" then action,hint.Text = "discard","Burnt • Discard this order"
		elseif stage == "slice" then hint.Text = "Hover to aim • Click or tap to cut   •   "..p.slices.." / 3"
		else action,hint.Text = "serve","Boxed • Ready to serve" end
		button.Visible = action ~= ""
		button.Text = ({bake="Bake",take="Take out",discard="Discard",serve="Serve"})[action] or ""
	end

	local function update()
		if not current and #ovens == 0 then return end
		local now = workspace:GetServerTimeNow()
		if now < nextUpdate then return end
		nextUpdate = now+0.05
		for i,o in ovens do
			local b = bubbles[i]
			local left = o.readyAt-now
			b.BackgroundColor3 = if left>0 then slate elseif now<o.burnAt then green else orange
			b.TextColor3 = if left>0 then Color3.new(1,1,1) else navy
			b.Text = "Pizza #"..o.id.."\n"..(if left>0 then string.format("%.1fs",left)
				elseif now<o.burnAt then string.format("Ready %.1fs",o.burnAt-now) else "Burnt")
		end
		if not current then return end
		local o,p = current,current.pizza
		patience.Size = scale(0.21*math.clamp((o.expiresAt-now)/(o.expiresAt-o.createdAt),0,1),0.022)
		if p.stage == "sauce" and count >= Rules.target and now >= retry and now >= p.started+Rules.minSpread then
			act("spread",{points=points})
			retry = now+0.8
		elseif meter.Visible and p.stage ~= "sauce" then
			local late = now-o.readyAt
			meter.BackgroundColor3 = if late<0 then cyan elseif late<=Rules.perfect then green else orange
			meter.Size = scale(0.22*math.clamp(if late<0 then 1+late/Rules.bake else 1-late/Rules.burn,0,1),0.032)
			status.Text = if late<0 then string.format("%.1fs",-late) elseif late>=Rules.burn then "Burnt"
				else string.format("%s  %.1fs",if late<=Rules.perfect then "Perfect" elseif late<=Rules.good then "Good" else "Late",Rules.burn-late)
		end
	end
	local function key(code,ingredient)
		if not current then return false end
		if code == Enum.KeyCode.Space then act(action,nil)
		elseif code == Enum.KeyCode.X then act("back",nil)
		elseif ingredient then add(ingredient)
		else return false end
		return true
	end
	return {render=render,update=update,key=key}
end

return PizzaView
