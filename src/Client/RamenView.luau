--!strict
local RS = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local Rules = require(RS.Shared.RamenRules)
local Defs = require(RS.Shared.DishDefs)
local widget = require(script.Parent.StationUI).widget
local Models = require(script.Parent.RamenModels)
local View = {}
local navy = Color3.fromRGB(20,31,57)
local slate = Color3.fromRGB(53,72,109)
local cyan = Color3.fromRGB(61,231,245)
local green = Color3.fromRGB(71,232,150)
local orange = Color3.fromRGB(255,152,62)
local scale = UDim2.fromScale

function View.build(root,send,blocked)
	local panel = widget(root,"Frame","Ramen",0.12,0.37,0.74,0.61,navy,nil)
	panel.ZIndex,panel.Active,panel.Visible = 12,true,false
	local title = widget(panel,"TextLabel","Step",0.24,0.015,0.52,0.1,nil,"")
	title.TextColor3 = cyan
	local back = widget(panel,"TextButton","Back",0.82,0.02,0.16,0.1,slate,"Back  [X]")
	local ticket = widget(panel,"TextLabel","Recipe",0.02,0.16,0.21,0.51,nil,"")
	local patience = widget(panel,"Frame","Patience",0.02,0.69,0.21,0.022,green,nil)
	local hint = widget(panel,"TextLabel","Hint",0.03,0.9,0.94,0.08,nil,"")
	local status = widget(panel,"TextLabel","Timing",0.75,0.16,0.235,0.13,nil,"")
	local action = widget(panel,"TextButton","Action",0.75,0.69,0.23,0.16,cyan,"Lift")
	local pour = widget(panel,"TextButton","Pour",0.82,0.38,0.16,0.25,cyan,"Hold to Pour")
	pour.TextColor3,action.TextColor3 = navy,navy
	local clock = widget(panel,"Frame","Boil",0.75,0.43,0.23,0.067,orange,nil)
	local span = Rules.boil+Rules.overcook
	widget(clock,"Frame","Perfect",Rules.boil/span,0,Rules.perfect/span,1,green,nil)
	local hand = widget(clock,"Frame","Hand",0,-0.23,0.025,1.46,Color3.new(1,1,1),nil)
	local gauge = widget(panel,"Frame","Fill",0.75,0.31,0.05,0.53,slate,nil)
	widget(gauge,"Frame","Target",0,1-Rules.high,1,Rules.high-Rules.low,green,nil)
	local level = widget(gauge,"Frame","Broth",0.22,1,0.56,0,orange,nil)
	level.AnchorPoint = Vector2.new(0,1)
	local mark = widget(gauge,"Frame","Mark",-0.1,1,1.2,0.023,Color3.new(1,1,1),nil)
	local view = widget(panel,"ViewportFrame","Meal",0.485,0.515,0.48,0.78,nil,nil)
	view.AnchorPoint = Vector2.new(0.5,0.5)
	Instance.new("UIAspectRatioConstraint",view)
	local cam = Instance.new("Camera",view)
	cam.FieldOfView = 36
	cam.CFrame = CFrame.lookAt(Vector3.new(0,9,10),Vector3.zero)
	view.CurrentCamera = cam
	view.Ambient,view.LightColor = Color3.fromRGB(152,149,154),Color3.fromRGB(226,216,200)
	view.LightDirection = Vector3.new(0.65,-1,0.5)
	local batch = widget(root,"TextButton","BoilAll",0.008,0.36,0.105,0.09,cyan,"Boil All [B]")
	batch.ZIndex,batch.Visible,batch.TextColor3 = 13,false,navy
	local raw: any = nil
	local orders = {}
	local free = false
	local current: any = nil
	local held: InputObject? = nil
	local started = 0
	local meal: Model? = nil
	local liquid: Part? = nil
	local ladle = Models.ladle()
	local lastMode = ""
	local lastCount = -1
	local choices = {}
	local function act(op,key: string?)
		if current and (not blocked() or op=="stop") then
			send({action="ramen",op=op,orderId=current.id,stamp=current.createdAt,key=key})
		end
	end
	local function release()
		if not held then return end
		held = nil
		act("stop",nil)
	end
	local function hold(input)
		if held or blocked() or not current or current.ramen.stage~="broth" then return end
		held,started = input,workspace:GetServerTimeNow()
		act("pour",nil)
	end
	pour.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then hold(input) end
	end)
	Input.InputEnded:Connect(function(input)
		if held and (input==held or (input.UserInputType==held.UserInputType
			and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.KeyCode==Enum.KeyCode.Space))) then release() end
	end)
	Input.WindowFocusReleased:Connect(release)
	local function boilAll()
		if raw and not blocked() then
			send({action="ramen",op="boilAll",orderId=raw.id,stamp=raw.createdAt})
		end
	end
	batch.Activated:Connect(boilAll)
	local function readyBasket()
		if held or blocked() or (not free and not current) then return nil end
		if current then
			local p = current.ramen
			if not Rules.inPot(p) and (p.stage~="broth" or p.pouring) then return nil end
		end
		return Rules.nextBasket(orders,workspace:GetServerTimeNow())
	end
	local function liftNext()
		local o = readyBasket()
		if not o then return false end
		send({action="ramen",op="liftNext",orderId=o.id,stamp=o.createdAt})
		return true
	end
	local function primary()
		if liftNext() then return end
		if current then act(if current.ramen.stage=="serve" then "serve" else "lift",nil) end
	end
	action.Activated:Connect(primary)
	back.Activated:Connect(function() release() act("back",nil) end)
	local function add(key)
		if not current or current.ramen.stage~="toppings" then return end
		if table.find(current.keys,key) then act("add",key)
		else hint.Text = "That topping isn't on this ticket" end
	end
	for i,item in Defs.get("ramen").components do
		local key = item.key
		local b = widget(panel,"TextButton",key,0.75+((i-1)%2)*0.12,0.2+math.floor((i-1)/2)*0.21,
			0.113,0.18,slate,key.."\n"..Defs.ingredientName(item.id))
		b.Activated:Connect(function() add(key) end)
		choices[key] = b
	end

	local function render(s)
		local active = nil
		raw,free = nil,false
		local count = 0
		if s.atCounter and s.state=="Service" and not s.chore then
			orders,free = s.orders,s.activeOrderId==nil
			for _,o in orders do
				if o.id==s.activeOrderId and o.ramen then active=o end
				if o.arrived and o.ramen and o.ramen.stage=="raw" then
					raw = raw or o
					count += 1
				end
			end
		end
		batch.Visible = count>0
		if raw then batch.Text = "Boil All [B]\n"..count.." waiting" end
		if not current and not active then return end
		local changed = not active or not current or current.id~=active.id or current.createdAt~=active.createdAt
		if changed or active.ramen.stage~="broth" then held=nil end
		panel.Visible = active~=nil
		if not active or not active.ramen.pouring then ladle.Parent = nil end
		current = active
		if not active then
			if meal then meal:Destroy() end
			meal,liquid = nil,nil
			return
		end
		local p = active.ramen
		local stage = p.stage
		local pot = Rules.inPot(p)
		local broth,tray = stage=="broth",stage=="serve"
		local mode = if pot then "pot" elseif tray then "tray" else "bowl"
		if changed or lastMode~=mode or lastCount~=p.count then
			if meal then meal:Destroy() end
			local model,water = Models.build(pot,tray)
			for i,key in active.keys do
				if p.added[key] then Models.garnish(model,active.required[i]) end
			end
			model.Parent = view
			meal,liquid,lastMode,lastCount = model,water,mode,p.count
		end
		local rows = {"Ramen  #"..active.id,""}
		for i,key in active.keys do
			table.insert(rows,(if p.added[key] then "✓ " else key.."  ")..Defs.ingredientName(active.required[i]))
		end
		ticket.Text = table.concat(rows,"\n")
		title.Text = if pot then "1   Boil Noodles" elseif broth then "2   Pour Broth" elseif tray then "4   Serve" else "3   Add Toppings"
		action.Visible,clock.Visible,pour.Visible,gauge.Visible = pot or tray,pot,broth,broth
		status.Visible = pot or broth
		action.Position,action.Size = scale(0.75,0.69),scale(0.23,0.16)
		action.Text = if tray then "Serve" else "Lift"
		action.BackgroundColor3 = if tray then green elseif stage=="boiling" then slate else cyan
		hint.Text = if pot then "Lift in the green zone  •  You can work on another order while it boils"
			elseif broth then p.noodles.." noodles  •  Hold Pour or Space and release in the green zone"
			elseif tray then "Ready to serve  •  Click Serve or press Space"
			else p.broth.." broth  •  Add the toppings on the ticket"
		for key,b in choices do
			b.Visible = stage=="toppings"
			b.BackgroundColor3 = if p.added[key] then green else slate
			b.TextColor3 = if p.added[key] then navy else Color3.new(1,1,1)
		end
	end

	local nextUpdate = 0
	local function update()
		if not current then return end
		if held and blocked() then release() end
		local now = workspace:GetServerTimeNow()
		if now<nextUpdate then return end
		nextUpdate = now+0.033
		local o,p = current,current.ramen
		patience.Size = scale(0.21*math.clamp((o.expiresAt-now)/(o.expiresAt-o.createdAt),0,1),0.022)
		if clock.Visible or gauge.Visible then
			local nextOrder = readyBasket()
			action.Visible = clock.Visible or nextOrder~=nil
			action.Text = if nextOrder then "Lift #"..nextOrder.id.." [Space]" else "Lift"
			action.BackgroundColor3 = if nextOrder then cyan else slate
			if gauge.Visible then
				action.Position = scale(0.82,0.69)
				action.Size = scale(0.16,0.14)
				hint.Text = if nextOrder then "Space lifts the next basket  •  This bowl will wait"
					else p.noodles.." noodles  •  Hold Pour or Space and release in the green zone"
			end
		end
		if clock.Visible then
			local late = now-o.readyAt
			hand.Position = scale(math.clamp((Rules.boil+late)/span,0,0.975),-0.23)
			status.Text = if late<0 then string.format("%.1fs",-late) elseif late<=Rules.perfect then "Perfect!"
				elseif late<=Rules.good then "Good" else "Overcooked"
		else
			local t = if held then started else p.pouring
			local fill = p.fill or (if t then math.clamp((now-t)/Rules.pour,0,1) else 0)
			if liquid then
				liquid.Transparency = if fill==0 then 1 else 0
				liquid.Position = Vector3.new(0,0.76+0.27*fill,0)
			end
			if gauge.Visible then
				ladle.Parent = if t then view else nil
				level.Size,mark.Position = scale(0.56,fill),scale(-0.1,1-fill)
				status.Text = math.floor(fill*100).."%"
			end
		end
	end
	local function key(input,ingredient)
		if input.KeyCode==Enum.KeyCode.B then boilAll() return true end
		if input.KeyCode==Enum.KeyCode.Space and liftNext() then return true end
		if not current then return false end
		if input.KeyCode==Enum.KeyCode.Space then
			if current.ramen.stage=="broth" then hold(input) else primary() end
		elseif input.KeyCode==Enum.KeyCode.X then release() act("back",nil)
		elseif ingredient then add(ingredient)
		else return false end
		return true
	end
	return {render=render,update=update,key=key,release=release}
end

return View
