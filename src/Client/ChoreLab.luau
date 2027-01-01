--!strict
-- Studio-only practice. This view never calls the remotes or reads a profile.
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ChoreDefs = require(Shared.ChoreDefs)
local ChoreView = require(script.Parent.ChoreView)

local ChoreLab = {}
local navy = Color3.fromRGB(13, 22, 43)
local cyan = Color3.fromRGB(102, 246, 245)
local pale = Color3.fromRGB(217, 238, 255)
local blue = Color3.fromRGB(37, 57, 91)

local function rounded(ui: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 9)
	c.Parent = ui
end

local function button(parent: Instance, name: string, title: string, x: number, y: number, w: number)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = title
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.BackgroundColor3 = blue
	b.TextColor3 = pale
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, 40)
	rounded(b)
	b.Parent = parent
	return b
end

function ChoreLab.build(parent: Instance, onOpen: (boolean) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "ChoreLab"
	gui.DisplayOrder = 55
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = parent

	local toggle = button(gui, "Toggle", "CHORE LAB", 0, 0, 122)
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = UDim2.new(1, -64, 0, 12)
	toggle.ZIndex = 20
	toggle.TextColor3 = cyan
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Color = cyan
	outline.Parent = toggle

	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.BackgroundColor3 = navy
	menu.AnchorPoint = Vector2.new(1, 0)
	menu.Position = UDim2.new(1, -12, 0, 60)
	menu.Size = UDim2.fromOffset(288, 254)
	menu.Visible = false
	rounded(menu)
	menu.Parent = gui
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Position = UDim2.fromOffset(12, 4)
	status.Size = UDim2.fromOffset(264, 34)
	status.Font = Enum.Font.GothamBold
	status.TextSize = 14
	status.TextColor3 = cyan
	status.BackgroundTransparency = 1
	status.Text = "STUDIO   /   PRACTICE"
	status.Parent = menu
	local ease = button(menu, "Ease", "Ease level  0", 12, 202, 128)
	local timer = button(menu, "Timer", "Timer  OFF", 148, 202, 128)
	local level = 0
	local timed = false
	local active: number? = nil
	local serial = 0
	local countdown: Tween? = nil
	local view

	local function showMenu(message: string)
		active = nil
		if countdown then
			countdown:Cancel()
			countdown = nil
		end
		view.render(nil)
		menu.Visible = true
		toggle.Visible = true
		status.Text = message
		toggle.Text = "CLOSE LAB"
		onOpen(true)
	end

	view = ChoreView.build(gui, function(stamp: number)
		if active ~= stamp then return end
		showMenu("COMPLETE   /   PLAY AGAIN")
	end)
	local back = button(view.panel, "Back", "×", 0, 0, 40)
	back.TextSize = 29
	back.TextColor3 = cyan
	back.ZIndex = 5
	back.AnchorPoint = Vector2.new(0.75, 0.25)
	back.Position = UDim2.fromScale(1, 0)
	back.Activated:Connect(function()
		if active then showMenu("STUDIO   /   PRACTICE") end
	end)

	local function close()
		if active then showMenu("") end
		menu.Visible = false
		toggle.Text = "CHORE LAB"
		onOpen(false)
	end

	local choices = {
		{ id = "trash", title = "Trash disposal", unit = "bags" },
		{ id = "dishes", title = "Wash dishes", unit = "plates" },
		{ id = "toilet", title = "Clean toilet", unit = "stains" },
	}
	local rows: { TextButton } = {}
	local function refresh()
		ease.Text = ("Ease level  %d"):format(level)
		timer.Text = if timed then "Timer  ON" else "Timer  OFF"
		for i, choice in choices do
			local def = ChoreDefs.get(choice.id)
			local count = def.work - level + (if choice.id == "toilet" then 2 else 0)
			local unit = if count == 1 then "plate" else choice.unit
			rows[i].Text = ("%s    /    %d %s"):format(choice.title, count, unit)
		end
	end

	for i, choice in choices do
		local row = button(menu, choice.id, "", 12, 40 + (i - 1) * 52, 264)
		rows[i] = row
		row.Activated:Connect(function()
			if not menu.Visible or not gui.Enabled then return end
			serial += 1
			local stamp = serial
			active = stamp
			local def = ChoreDefs.get(choice.id)
			menu.Visible = false
			toggle.Visible = false
			view.render({ id = choice.id, startedAt = stamp, work = ChoreDefs.workFor(def, level / def.work) })
			view.track.Visible = timed
			view.fill.Size = UDim2.fromScale(1, 1)
			if timed then
				local clock = TweenService:Create(view.fill, TweenInfo.new(def.duration, Enum.EasingStyle.Linear),
					{ Size = UDim2.fromScale(0, 1) })
				countdown = clock
				clock.Completed:Once(function(state)
					if state == Enum.PlaybackState.Completed and active == stamp then
						showMenu("TIME UP   /   TRY AGAIN")
					end
				end)
				clock:Play()
			end
		end)
	end
	ease.Activated:Connect(function()
		level = (level + 1) % 3
		refresh()
	end)
	timer.Activated:Connect(function()
		timed = not timed
		refresh()
	end)
	toggle.Activated:Connect(function()
		if not gui.Enabled then return end
		if menu.Visible then
			close()
		else
			showMenu("STUDIO   /   PRACTICE")
		end
	end)
	refresh()
	return {
		setAvailable = function(available: boolean)
			if gui.Enabled == available then return end
			gui.Enabled = available
			if not available then close() end
		end,
	}
end

return ChoreLab
