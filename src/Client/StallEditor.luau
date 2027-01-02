--!strict
-- Draft state lives only for the lifetime of the window.
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(Shared.StallKit)
local Catalog = require(Shared.StallCatalog)
local View = require(script.Parent.StallView)
local widget, round, stroke = View.widget, View.round, View.stroke
local rgb = Color3.fromRGB
local ink, navy, blue = rgb(14,22,43), rgb(20,32,56), rgb(37,54,85)
local edge = rgb(80,114,170)
local cyan, white, muted = rgb(57,234,239), rgb(241,248,255), rgb(173,196,229)
local colors: { [string]: Color3 } = {
	Free = cyan, Common = muted, Uncommon = rgb(92,242,169), Rare = rgb(91,183,255),
	Epic = rgb(215,146,255), Legendary = rgb(255,206,77),
}
local function box(parent: Instance, key: string, x: number,y: number,w: number,h: number, color: Color3)
	local f = widget(parent,"Frame",key,x,y,w,h,color)
	round(f,12)
	local line = stroke(f)
	line.Thickness = 1
	return f
end
local function text(parent: Instance, key: string, x: number,y: number,w: number,h: number, value: string, size: number, color: Color3)
	local l = widget(parent,"TextLabel",key,x,y,w,h,ink,value)
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.UITextSizeConstraint.MaxTextSize = size + 2
	return l
end
local function button(parent: Instance, key: string, x: number,y: number,w: number,h: number, value: string)
	local b = widget(parent,"TextButton",key,x,y,w,h,blue,value)
	b.UITextSizeConstraint.MaxTextSize = 16
	round(b,7)
	if parent.Name ~= "Items" then stroke(b).Thickness = 1 end
	return b
end
local function highlight(b, yes)
	b.BackgroundColor3 = if yes then cyan else blue
	b.TextColor3 = if yes then ink else white
	b.UIStroke.Color = if yes then cyan else edge
end

local Controls = require(script.Parent.StallControls)
local function position(item: GuiObject, x: number, y: number, width: number, height: number)
	item.Position = UDim2.fromOffset(x,y)
	item.Size = UDim2.fromOffset(width,height)
end

local Editor = {}
function Editor.build(screen: ScreenGui, send: (any) -> (), changed: (boolean) -> ())
	local window: any = nil
	local failure: any = nil
	local function close()
		if not window then return end
		window:Destroy()
		window, failure = nil, nil
		changed(false)
	end

	local function open(profile, index: number)
		if window then return end
		local shade = widget(screen,"Frame","Editor",0,0,1,1,ink)
		window = shade
		shade.Active = true
		shade.BackgroundTransparency = 0.56
		changed(true)
		local panel = box(shade,"Panel",0.5,0.5,1,1,navy)
		panel.AnchorPoint = Vector2.new(0.5,0.5)
		panel.Size = UDim2.fromOffset(1144,554)
		panel.UIStroke.Thickness = 2
		local scale = Instance.new("UIScale")
		scale.Parent = panel
		local function fitPanel()
			local size = shade.AbsoluteSize
			scale.Scale = math.max(0.1,math.min(size.X*0.956/1144,size.Y*0.955/554))
		end
		shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
		fitPanel()
		local function section(key: string,x: number,y: number,w: number,h: number,color: Color3)
			local f = box(panel,key,0,0,1,1,color)
			position(f,x,y,w,h)
			return f
		end
		local function action(parent: Instance, key: string, x: number,y: number,w: number,h: number, caption: string)
			local b = button(parent,key,0,0,1,1,caption)
			position(b,x,y,w,h)
			return b
		end

		local badge = section("Shop",20,16,50,44,blue)
		local heading = text(panel,"Heading",0,0,1,1,"Stall Customization",28,white)
		position(heading,87,11,263,32)
		local subtitle = text(panel,"Subtitle",0,0,1,1,"Style your diner and make it uniquely yours!",13,muted)
		position(subtitle,88,45,336,18)
		local balance = section("Wallet",944,23,104,32,navy)
		local amount = string.format("%d c",profile.cash)
		local credits = text(balance,"Balance",0,0,1,1,amount,15,rgb(255,220,100))
		credits.TextXAlignment = Enum.TextXAlignment.Center
		local bounds = game:GetService("TextService"):GetTextSize(amount,17,credits.Font,Vector2.new(1000,32))
		local width = math.min(64,bounds.X + 2)
		local coin = widget(balance,"Frame","Coin",0,0,1,1,navy)
		coin.BackgroundTransparency = 1
		-- Center the 22px coin and the measured label together with a 7px gap.
		local start = (104 - 22 - 7 - width)/2
		position(coin,start - 8,0,38,32)
		position(credits,start + 29,0,width,32)
		Controls.header(panel,badge,coin)
		local exit = action(panel,"Close",1081,22,41,33,"")
		Controls.close(exit)
		local stage = section("Stage",234,86,534,328,ink)
		local stageLabel = text(stage,"Previewing",0.035,0.032,0.69,0.067,"",14,white)
		stageLabel.RichText = true
		local visitor = button(stage,"Visitor",0.966,0.025,0.244,0.086,"")
		visitor.AnchorPoint = Vector2.new(1,0)
		visitor.Size = UDim2.fromOffset(130,28)
		Controls.eye(visitor)
		local visitorLabel = text(visitor,"View",0.285,0.1,0.70,0.8,"Visitor View",13,white)
		local holder = widget(stage,"Frame","Holder",0.013,0.132,0.974,0.727,ink)
		local function stageButton(key: string, x: number)
			local b = action(stage,key,0,0,36,28,"")
			b.AnchorPoint = Vector2.new(0.5,0.5)
			b.Position = UDim2.fromScale(x,0.924)
			return b
		end
		Controls.arrow(stageButton("Left",0.33),-1)
		Controls.arrow(stageButton("Right",0.67),1)
		local left, right = stage.Left, stage.Right
		local rotate = text(stage,"Rotate",0.41,0.88,0.18,0.083,"Rotate",13,white)
		rotate.TextXAlignment = Enum.TextXAlignment.Center
		local expand = stageButton("Expand",0.94)
		local glyph = widget(expand,"Frame","Glyph",0,0,1,1,blue)
		glyph.BackgroundTransparency = 1
		Controls.expand(glyph,false)
		local nameBar = section("NameBar",234,419,534,48,ink)
		text(nameBar,"Caption",0.04,0.19,0.21,0.62,"Stall Name",15,white)
		local field = widget(nameBar,"TextBox","StallName",0.262,0.145,0.718,0.67,blue,profile.stallName or "")
		field.ClearTextOnFocus = false
		field.PlaceholderText = game.Players.LocalPlayer.DisplayName
		field.PlaceholderColor3 = muted
		field.UITextSizeConstraint.MaxTextSize = 19
		round(field,7)
		Controls.pencil(nameBar)
		local pane = section("Catalog",779,86,363,386,ink)
		local title = text(pane,"Category",0.036,0.017,0.91,0.065,"",19,white)
		local list = widget(pane,"ScrollingFrame","Items",0,0,1,1,ink)
		position(list,10,38,343,230)
		list.ScrollBarThickness = 1
		list.ScrollBarImageTransparency = 0.85
		list.CanvasSize = UDim2.new()
		local detail = box(pane,"Detail",0.032,0.706,0.936,0.277,navy)
		local detailName = text(detail,"Item",0.043,0.07,0.92,0.22,"",17,white)
		local detailInfo = text(detail,"Status",0.043,0.31,0.92,0.17,"",13,muted)
		local equip = action(detail,"Equip",14,57,311,38,"")
		local reset = action(panel,"Reset",36,493,168,37,"Reset to Default")
		reset.UITextSizeConstraint.MaxTextSize = 15
		local cancel = action(panel,"Cancel",742,493,157,41,"Cancel")
		local confirm = action(panel,"Confirm",911,493,212,41,"Confirm Changes")
		highlight(confirm,true)
		local info = text(panel,"Info",0,0,1,1,"ⓘ",16,muted)
		position(info,250,502,20,20)
		local status = text(panel,"Status",0,0,1,1,"",13,muted)
		position(status,274,493,450,39)
		status.TextWrapped = true

		local draft: { [string]: string } = { theme = "classic" }
		for key, id in profile.stallEquipped or {} do
			if Catalog.items[id] and Kit.available(id) then draft[key] = id end
		end
		if Catalog.items[profile.stallTheme] and Kit.available(profile.stallTheme) then draft.theme = profile.stallTheme end
		local owned = profile.stallOwned or {}
		local group, selected = "theme", draft.theme
		local busy, enlarged, visiting = false, false, false
		local angle = -0.13
		local orient: any = nil
		local number: any = nil
		local tabs: { [string]: any } = {}
		local cards: { [string]: any } = {}
		local function updateName()
			if not number then return end
			local name = if field.Text == "" then field.PlaceholderText else field.Text
			number.Text = string.format("%02d  •  %s",index,name)
			number.Size = UDim2.fromScale(0.29,0.05)
		end
		local lastPreview = ""
		local function show()
			local preview = table.clone(draft)
			if selected ~= "" and Kit.available(selected) then preview[group] = selected end
			local key = ""
			for _, category in Catalog.groups do key ..= (preview[category.id] or "") .. "/" end
			if lastPreview == key then return end
			lastPreview = key
			holder:ClearAllChildren()
			local view, turn, sign = View.preview(holder,preview.theme,index,preview)
			view.Size = UDim2.fromScale(1,1)
			view.Position = UDim2.fromScale(0,0)
			orient, number = turn, sign
			updateName()
			orient(angle,visiting)
			stageLabel.Text = 'Previewing  •  <font color="#39EAEF">' .. Catalog.items[preview.theme].name .. '</font>'
		end
		local function spin(delta: number)
			angle += delta
			orient(angle,visiting)
		end
		left.Activated:Connect(function() spin(-math.pi/6) end)
		right.Activated:Connect(function() spin(math.pi/6) end)
		visitor.Activated:Connect(function()
			visiting = not visiting
			visitorLabel.Text = if visiting then "Studio View" else "Visitor View"
			angle = if visiting then 0 else -0.13
			spin(0)
		end)
		expand.Activated:Connect(function()
			enlarged = not enlarged
			stage.ZIndex = if enlarged then 5 else 1
			stage.Active = enlarged
			if enlarged then position(stage,18,86,1106,386) else position(stage,234,86,534,328) end
			Controls.expand(glyph,enlarged)
		end)
		field:GetPropertyChangedSignal("Text"):Connect(updateName)
		local function refresh()
			local cost = Catalog.cost(owned,draft)
			confirm.Text = if cost > 0 then "Buy & Apply  •  " .. cost .. " c" else "Confirm Changes"
			highlight(confirm,profile.cash >= cost)
			status.TextColor3 = muted
			status.Text = if profile.temporary then "Temporary session • changes won't save" else "Only confirmed changes are visible to others."
			for key, tab in tabs do highlight(tab, group == key) end
			for id, card in cards do
				local item = Catalog.items[id]
				local equipped = draft[group] == id
				card.line.Color = if id == selected then cyan else edge
				card.line.Thickness = if id == selected then 3 else 1
				card.state.Text = if equipped then "✓ Equipped" elseif not Kit.available(id) then "Coming soon"
					elseif item.cost == 0 or owned[id] then "Owned" else item.cost .. " c"
				card.state.TextColor3 = if equipped then cyan else muted
			end
			if selected == "" then
				detailName.Text, detailInfo.Text, equip.Text = "Default", "No accessory", "Select an item"
				detailInfo.TextColor3 = muted
				highlight(equip,false)
				show()
				return
			end
			local item = Catalog.items[selected]
			local available = Kit.available(selected)
			local active = draft[group] == selected
			local price = if owned[selected] then 0 else item.cost
			detailName.Text = item.name
			detailInfo.TextColor3 = colors[item.rarity]
			detailInfo.Text = item.rarity .. (if item.cost > 0 then "   •   " .. item.cost .. " c" else "   •   Owned")
			equip.Text = if not available then "Coming soon" elseif active then (if group == "theme" then "✓ Equipped" else "Unequip")
				elseif price > 0 then "Add for " .. price .. " c" else "Equip"
			highlight(equip,available and not active)
			if active then equip.BackgroundColor3 = rgb(60,79,114) end
			if available and not active then status.Text = "Preview only • equip to include this item." end
			if cost > profile.cash then status.Text = "You need " .. (cost - profile.cash) .. " more credits." end
			show()
		end

		local function choose(key: string)
			if busy then return end
			group = key
			title.Text = tabs[key].Text
			list:ClearAllChildren()
			table.clear(cards)
			list.CanvasPosition = Vector2.zero
			selected = draft[key] or ""
			for i,item in Catalog.rows[key] do
				local id = item.id
				local b = button(list,id,0,0,0.45,0.4,"")
				position(b,5+169*((i-1)%2),5+115*math.floor((i-1)/2),159,106)
				b.BackgroundColor3 = navy
				local line = stroke(b)
				if Kit.available(id) then
					local v = View.preview(b, if key == "theme" then id else draft.theme,index,
						if key == "theme" then nil else {theme = draft.theme, [key] = id})
					v.Size = UDim2.fromScale(0.97,0.54)
				else
					local badge = text(b,"Rarity",0.06,0.09,0.88,0.19,item.rarity,15,colors[item.rarity])
					local price = text(b,"Price",0.08,0.315,0.84,0.18,item.cost .. " c",14,muted)
					price.TextXAlignment = Enum.TextXAlignment.Center
					badge.TextXAlignment = Enum.TextXAlignment.Center
				end
				local label = text(b,"Caption",0.04,0.57,0.92,0.20,item.name,16,white)
				label.TextXAlignment = Enum.TextXAlignment.Center
				local state = text(b,"Ownership",0.06,0.79,0.88,0.16,"",14,muted)
				state.TextXAlignment = Enum.TextXAlignment.Center
				cards[id] = {button = b, line = line, state = state, order = i-1}
				b.Activated:Connect(function()
					if busy or selected == id then return end
					selected = id
					refresh()
				end)
			end
			list.CanvasSize = UDim2.fromOffset(0,115*math.ceil(#Catalog.rows[key]/2))
			refresh()
		end
		for i, category in Catalog.groups do
			local key = category.id
			local tab = action(panel,key,20,89+(i-1)*45,201,37,category.name)
			tabs[key] = tab
			tab.Activated:Connect(function() choose(key) end)
		end
		equip.Activated:Connect(function()
			if busy or selected == "" or not Kit.available(selected) then return end
			if draft[group] == selected then
				if group == "theme" then return end
				draft[group] = nil
				selected = ""
			else
				draft[group] = selected
			end
			refresh()
		end)
		reset.Activated:Connect(function()
			if busy then return end
			draft = {theme = "classic"}
			field.Text = ""
			choose("theme")
		end)
		local function discard()
			if not busy then close() end
		end
		exit.Activated:Connect(discard)
		cancel.Activated:Connect(discard)
		local attempts = 0
		failure = function(message: string)
			busy = false
			field.TextEditable = true
			confirm.Text = "Try again"
			status.TextColor3 = rgb(255,164,151)
			status.Text = message
		end
		confirm.Activated:Connect(function()
			if busy then return end
			if selected ~= "" and draft[group] ~= selected and Kit.available(selected) then
				status.Text = "Equip your preview first, or select the equipped item."
				return
			end
			local total = Catalog.cost(owned,draft)
			if total > profile.cash then return end
			if (utf8.len(field.Text) or 23) > 22 then
				status.Text = "Use up to 22 characters for your stall name."
				return
			end
			busy = true
			attempts += 1
			local token = attempts
			field.TextEditable = false
			confirm.Text = "Applying…"
			send({action = "customize", selection = draft, name = field.Text, total = total})
			task.delay(12,function()
				if window == shade and busy and token == attempts then failure("Check your connection and try again.") end
			end)
		end)
		choose("theme")
	end
	return {
		open = open, close = close,
		isOpen = function() return window ~= nil end,
		error = function(message: string) if failure then failure(message) end end,
	}
end

return Editor
