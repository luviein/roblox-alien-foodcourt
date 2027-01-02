--!strict
-- Local models never enter Workspace. Only Confirm sends a theme ID.
local Themes = require(game:GetService("ReplicatedStorage").Shared.StallThemes)
local Picker = {}
local rgb = Color3.fromRGB
local navy, ink, white = rgb(12,23,53), rgb(6,12,32), rgb(239,247,255)
local aqua, edge = rgb(58,239,243), rgb(94,134,202)

local View = require(script.Parent.StallView)
local widget, round, stroke, preview = View.widget, View.round, View.stroke, View.preview
local Editor = require(script.Parent.StallEditor)

function Picker.build(parent: Instance, send: (any) -> (), changed: (boolean) -> ())
	local screen = Instance.new("ScreenGui")
	screen.Name = "DinerThemes"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 65
	screen.IgnoreGuiInset = true
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = parent
	local toggle = widget(screen,"TextButton","Change",0,0,0,0,navy,"CUSTOMIZE")
	toggle.AnchorPoint = Vector2.new(1,1)
	toggle.Position = UDim2.new(1,-16,1,-18)
	if game:GetService("UserInputService").TouchEnabled then
		toggle.Position = UDim2.new(1,-16,0,104)
	end
	toggle.Size = UDim2.fromOffset(150,40)
	toggle.TextScaled = false
	toggle.TextSize = 14
	toggle.Visible = false
	round(toggle,10)
	stroke(toggle)
	local shade = widget(screen,"Frame","Shade",0,0,1,1,ink)
	shade.BackgroundTransparency = 0.26
	shade.Active = true
	shade.Visible = false
	local panel = widget(shade,"Frame","Selector",0.5,0.5,0.91,0.9,navy)
	panel.AnchorPoint = Vector2.new(0.5,0.5)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(1120,750)
	limit.Parent = panel
	round(panel,18)
	stroke(panel)
	local heading = widget(panel,"TextLabel","Heading",0.055,0.025,0.86,0.085,navy,"Choose your diner")
	heading.TextXAlignment = Enum.TextXAlignment.Left
	local cards: { [string]: any } = {}
	local selected, current = "classic", "classic"
	local busy, available = false, false
	local profile: any = nil
	local editor = Editor.build(screen, send, function(active: boolean)
		toggle.Visible = available and not active
		changed(active)
	end)
	local plot = 0
	local hint = widget(panel,"TextLabel","Hint",0.045,0.887,0.59,0.054,navy,"")
	hint.TextWrapped = true
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextColor3 = rgb(193,211,246)
	local confirm = widget(panel,"TextButton","Confirm",0.675,0.862,0.285,0.103,aqua,"Confirm theme")
	confirm.TextColor3 = ink
	round(confirm,12)
	local function selectCard(id: string)
		selected = id
		for key, card in cards do
			local active = key == id
			card.line.Color = if active then aqua else edge
			card.line.Thickness = if active then 4 else 2
			card.mark.Visible = active
			card.button.BackgroundColor3 = if active then rgb(18,55,80) else ink
		end
	end
	for i,id in Themes.order do
		local button = widget(panel,"TextButton",id,0.04+((i-1)%2)*0.47,0.145+math.floor((i-1)/2)*0.355,0.45,0.33,ink,"")
		button.AutoButtonColor = false
		round(button,12)
		local name = widget(button,"TextLabel","Nameplate",0.045,0.806,0.9,0.15,ink,Themes.names[id])
		name.TextXAlignment = Enum.TextXAlignment.Left
		local mark = widget(button,"TextLabel","Checkmark",0.96,0.07,0.14,0.18,aqua,"✓")
		mark.AnchorPoint = Vector2.new(1,0)
		mark.BackgroundTransparency = 0
		mark.TextColor3 = ink
		mark.ZIndex = 3
		Instance.new("UIAspectRatioConstraint").Parent = mark
		round(mark,7)
		cards[id] = { button = button, line = stroke(button), mark = mark }
		button.Activated:Connect(function()
			if shade.Visible and not busy then selectCard(id) end
		end)
	end
	local function close()
		if not shade.Visible then return end
		shade.Visible, busy = false, false
		for _,card in cards do
			local view = card.button:FindFirstChild("Preview")
			if view then view:Destroy() end
		end
		toggle.Visible = available
		changed(false)
	end
	local function open()
		if shade.Visible or not available then return end
		if profile.stallIntroduced then
			editor.open(profile, plot)
			return
		end
		toggle.Visible = false
		shade.Visible = true
		changed(true)
		selectCard(current)
		hint.Text = "Everyone in the lobby will see your diner after you confirm."
		confirm.Text = "Confirm theme"
		for _,id in Themes.order do preview(cards[id].button,id,plot) end
	end
	toggle.Activated:Connect(open)
	local request = 0
	confirm.Activated:Connect(function()
		if busy or not shade.Visible or not available then return end
		busy = true
		request += 1
		local token = request
		confirm.Text = "Applying…"
		send({action = "chooseTheme", id = selected})
		task.delay(4,function()
			if token == request and busy then
				busy = false
				confirm.Text = "Try again"
				hint.Text = "Waiting for the server. Please confirm again."
			end
		end)
	end)
	return {
		update = function(enabled: boolean, index: number?, data: any)
			profile = data
			local id = data and data.stallTheme
			available = enabled and index ~= nil and id ~= nil
			if not available then close() editor.close() end
			plot = index or 0
			current = if id and Themes.valid(id) then id else "classic"
			toggle.Visible = available and not shade.Visible and not editor.isOpen()
			if available and not data.stallIntroduced then open() end
		end,
		saved = editor.close,
		failed = function(message: string)
			if editor.isOpen() then editor.error(message) else
				busy = false
				hint.Text = message
				confirm.Text = "Try again"
			end
		end,
		confirmed = function(id: string)
			current = id
			if selected == id then close() end
		end,
	}
end

return Picker
