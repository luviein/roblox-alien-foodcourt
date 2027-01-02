--!strict
local StationUI = {}
local Ramen = require(game:GetService("ReplicatedStorage").Shared.RamenRules)
local navy = Color3.fromRGB(20,31,57)
local slate = Color3.fromRGB(53,72,109)
local green = Color3.fromRGB(71,232,150)
local orange = Color3.fromRGB(255,139,72)
local scale = UDim2.fromScale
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


StationUI.widget = widget

function StationUI.timers(root,send,blocked)
	local bubbles,orders = {},{}
	local nextUpdate = 0
	local handsFree = false
	local function render(s)
		table.clear(orders)
		handsFree = s.activeOrderId == nil
		if s.atCounter and s.state=="Service" and not s.chore then
			for _,o in s.orders do
				if s.activeOrderId == o.id then continue end
				local p = o.pizza or o.ramen
				if p and (p.stage=="baking" or p.stage=="boiling" or p.stage=="ready"
					or p.stage=="broth" or p.stage=="burnt" or p.stage=="overcooked") then table.insert(orders,o) end
			end
		end
		for i in orders do
			if bubbles[i] then continue end
			local b = widget(root,"TextButton","StationTimer",0.008,0.47+(i-1)*0.11,0.105,0.1,slate,"")
			b.ZIndex = 13
			b.Activated:Connect(function()
				if orders[i] and not blocked() then send({action="selectOrder",orderId=orders[i].id}) end
			end)
			bubbles[i] = b
		end
		for i,b in bubbles do b.Visible = orders[i] ~= nil end
	end
	local function update()
		if #orders == 0 then return end
		local now = workspace:GetServerTimeNow()
		if now < nextUpdate then return end
		nextUpdate = now+0.05
		local nextRamen = if handsFree then Ramen.nextBasket(orders,now) else nil
		local nextPizza = nil
		if handsFree and not nextRamen then
			for _,o in orders do
				if o.pizza and now>=o.readyAt and now<o.burnAt and now<o.expiresAt
					and (not nextPizza or o.burnAt<nextPizza.burnAt) then nextPizza=o end
			end
		end
		for i,o in orders do
			local b,left = bubbles[i],o.readyAt-now
			if o.ramen and o.ramen.stage=="broth" then
				b.BackgroundColor3,b.TextColor3 = slate,Color3.new(1,1,1)
				b.Text = "Ramen #"..o.id.."\nAdd broth"
				continue
			end
			b.BackgroundColor3 = if left>0 then slate elseif now<o.burnAt then green else orange
			b.TextColor3 = if left>0 then Color3.new(1,1,1) else navy
			b.Text = (if o.ramen then "Ramen #" else "Pizza #")..o.id.."\n"..(if left>0 then string.format("%.1fs",left)
				elseif o==nextRamen then "Lift [Space]"
				elseif o==nextPizza then string.format("[Space] %.1fs",o.burnAt-now)
				elseif now<o.burnAt then string.format("Ready %.1fs",o.burnAt-now) elseif o.ramen then "Overcooked" else "Burnt")
		end
	end
	return {render=render,update=update}
end

return StationUI
