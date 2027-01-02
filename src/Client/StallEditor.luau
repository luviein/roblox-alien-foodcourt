--!strict
-- Draft state lives only for the lifetime of the window.
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(Shared.StallKit)
local Catalog = require(Shared.StallCatalog)
local View = require(script.Parent.StallView)
local widget, round, stroke = View.widget, View.round, View.stroke
local rgb = Color3.fromRGB
local ink, navy, blue = rgb(8,16,38), rgb(16,30,62), rgb(36,57,95)
local edge = rgb(80,114,170)
local cyan, white, muted = rgb(67,233,239), rgb(241,248,255), rgb(173,196,229)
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
	l.UITextSizeConstraint.MaxTextSize = size
	return l
end
local function button(parent: Instance, key: string, x: number,y: number,w: number,h: number, value: string)
	local b = widget(parent,"TextButton",key,x,y,w,h,blue,value)
	b.UITextSizeConstraint.MaxTextSize = 17
	round(b,9)
	return b
end
local function highlight(b, yes)
	b.BackgroundColor3 = if yes then cyan else blue
	b.TextColor3 = if yes then ink else white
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
		shade.BackgroundTransparency = 0.33
		changed(true)
		local panel = box(shade,"Panel",0.5,0.52,0.94,0.89,navy)
		panel.AnchorPoint = Vector2.new(0.5,0.5)
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(1400,865)
		limit.Parent = panel
		text(panel,"Heading",0.026,0.023,0.6,0.065,"Stall Customization",32,white)
		text(panel,"Subtitle",0.026,0.095,0.6,0.038,"Style your diner and make it uniquely yours!",16,muted)
		local credits = text(panel,"Balance",0.68,0.043,0.22,0.06,"",22,rgb(255,213,97))
		credits.TextXAlignment = Enum.TextXAlignment.Right
		local exit = button(panel,"Close",0.93,0.035,0.047,0.074,"×")
		local stage = box(panel,"Stage",0.214,0.16,0.451,0.60,ink)
		local stageLabel = text(stage,"Previewing",0.035,0.022,0.59,0.067,"",17,cyan)
		local visitor = button(stage,"Visitor",0.64,0.014,0.34,0.092,"Visitor view")
		local holder = widget(stage,"Frame","Holder",0.013,0.121,0.974,0.736,ink)
		local left = button(stage,"Left",0.28,0.87,0.115,0.105,"‹")
		local right = button(stage,"Right",0.605,0.87,0.115,0.105,"›")
		local rotate = text(stage,"Rotate",0.41,0.88,0.18,0.083,"Rotate",15,white)
		rotate.TextXAlignment = Enum.TextXAlignment.Center
		local expand = button(stage,"Expand",0.805,0.87,0.17,0.105,"Expand")
		local nameBar = box(panel,"NameBar",0.214,0.774,0.451,0.081,ink)
		text(nameBar,"Caption",0.026,0.19,0.22,0.62,"Stall name",16,white)
		local field = widget(nameBar,"TextBox","StallName",0.255,0.12,0.72,0.76,blue,profile.stallName or "")
		field.ClearTextOnFocus = false
		field.PlaceholderText = game.Players.LocalPlayer.DisplayName
		field.PlaceholderColor3 = muted
		field.UITextSizeConstraint.MaxTextSize = 18
		round(field,7)
		local pane = box(panel,"Catalog",0.675,0.16,0.306,0.695,ink)
		local title = text(pane,"Category",0.048,0.027,0.91,0.065,"",23,white)
		local list = widget(pane,"ScrollingFrame","Items",0.035,0.11,0.93,0.628,ink)
		list.ScrollBarThickness = 4
		list.ScrollBarImageColor3 = cyan
		list.CanvasSize = UDim2.new()
		local detail = box(pane,"Detail",0.04,0.76,0.92,0.21,navy)
		local detailName = text(detail,"Item",0.04,0.06,0.92,0.26,"",18,white)
		local detailInfo = text(detail,"Status",0.04,0.36,0.92,0.19,"",15,muted)
		local equip = button(detail,"Equip",0.037,0.6,0.926,0.34,"")
		local reset = button(panel,"Reset",0.019,0.893,0.18,0.078,"Reset to Default")
		local cancel = button(panel,"Cancel",0.623,0.893,0.126,0.078,"Cancel")
		local confirm = button(panel,"Confirm",0.76,0.893,0.22,0.078,"Confirm Changes")
		highlight(confirm,true)
		local status = text(panel,"Status",0.215,0.883,0.395,0.096,"",15,muted)
		status.TextWrapped = true

		local draft: { [string]: string } = { theme = "classic" }
		for key, id in profile.stallEquipped or {} do
			if Catalog.items[id] and Kit.available(id) then draft[key] = id end
		end
		if Catalog.items[profile.stallTheme] and Kit.available(profile.stallTheme) then draft.theme = profile.stallTheme end
		local owned = profile.stallOwned or {}
		local group, selected = "theme", draft.theme
		local busy, enlarged, visiting = false, false, false
		local angle = -0.24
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
			stageLabel.Text = "Previewing  •  " .. Catalog.items[preview.theme].name
		end
		local function spin(delta: number)
			angle += delta
			orient(angle,visiting)
		end
		left.Activated:Connect(function() spin(-math.pi/6) end)
		right.Activated:Connect(function() spin(math.pi/6) end)
		visitor.Activated:Connect(function()
			visiting = not visiting
			visitor.Text = if visiting then "Studio view" else "Visitor view"
			angle = if visiting then 0 else -0.24
			spin(0)
		end)
		expand.Activated:Connect(function()
			enlarged = not enlarged
			stage.ZIndex = if enlarged then 5 else 1
			stage.Active = enlarged
			stage.Position = if enlarged then UDim2.fromScale(0.016,0.15) else UDim2.fromScale(0.214,0.16)
			stage.Size = if enlarged then UDim2.fromScale(0.968,0.72) else UDim2.fromScale(0.451,0.6)
			expand.Text = if enlarged then "Shrink" else "Expand"
		end)
		field:GetPropertyChangedSignal("Text"):Connect(updateName)
		local function refresh()
			local cost = Catalog.cost(owned,draft)
			credits.Text = string.format("%d c", profile.cash)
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
			if available and not active then status.Text = "Preview only • equip to include this item." end
			if cost > profile.cash then status.Text = "You need " .. (cost - profile.cash) .. " more credits." end
			show()
		end

		local function resizeList()
			local h = math.max(75,math.floor(list.AbsoluteSize.Y*0.47))
			for _,card in cards do
				local row = math.floor(card.order/2)
				card.button.Position = UDim2.new((card.order%2)*0.49+0.014,0,0,5+row*(h+8))
				card.button.Size = UDim2.new(0.46,0,0,h)
			end
			list.CanvasSize = UDim2.fromOffset(0,5+math.ceil(#Catalog.rows[group]/2)*(h+8))
		end
		list:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeList)
		local function choose(key: string)
			if busy then return end
			group = key
			title.Text = tabs[key].Text:gsub("^%S+%s+","")
			list:ClearAllChildren()
			table.clear(cards)
			list.CanvasPosition = Vector2.zero
			selected = draft[key] or ""
			for i,item in Catalog.rows[key] do
				local id = item.id
				local b = button(list,id,0,0,0.45,0.4,"")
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
			resizeList()
			refresh()
		end
		for i, category in Catalog.groups do
			local key = category.id
			local tab = button(panel,key,0.017,0.16+(i-1)*0.088,0.184,0.078,category.icon .. "   " .. category.name)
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
