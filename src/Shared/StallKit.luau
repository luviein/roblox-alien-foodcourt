--!strict
-- Only authored, replicated models can be previewed or sold.
local storage = game:GetService("ReplicatedStorage")
local Catalog = require(script.Parent.StallCatalog)
local Themes = require(script.Parent.StallThemes)
local Kit = {}
local anchors: { [string]: Vector3 } = {
	theme = Vector3.new(0,0,-55), sign = Vector3.new(0,11.2,-52.45),
	roof = Vector3.new(7.8,12.6,-56), counter = Vector3.new(-3.4,4.19,-55),
	lights = Vector3.new(0,0.85,-53.2), material = Vector3.new(0,4.19,-55),
	plants = Vector3.new(12.4,0,-54), effects = Vector3.new(0,13,-56),
}

function Kit.template(id: string): Model?
	local folder = storage:FindFirstChild("StallAssets")
	local model = folder and folder:FindFirstChild(id)
	if model and model:IsA("Model") and model.Archivable and model:FindFirstChildWhichIsA("BasePart",true) then
		return model
	end
	return nil
end

function Kit.available(id: string): boolean
	return Themes.valid(id) or Kit.template(id) ~= nil
end

function Kit.build(frame: CFrame, index: number, selection: { [string]: string })
	local theme = selection.theme
	local facade, label = Themes.build(frame, if Themes.valid(theme) then theme else "classic", index)
	for _, group in Catalog.groups do
		local id = selection[group.id]
		if not id or Themes.valid(id) then continue end
		local template = Kit.template(id)
		if not template then continue end
		local prop = template:Clone()
		for _, part in prop:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			elseif part:IsA("LuaSourceContainer") then
				part:Destroy()
			end
		end
		-- Full theme shells provide their own visible structure. Keep the actual
		-- collision geometry, service items and owner sign in their fixed places.
		if group.id == "theme" then
			for _, child in facade:GetChildren() do
				if child:IsA("BasePart") and child.Name ~= "OwnerSign" and child.Name ~= "Plate"
					and child.Name ~= "PlateRim" and child.Name ~= "PrepMat" then
					child.Transparency = 1
				end
			end
		end
		local offset = template:GetAttribute("MountOffset")
		prop:PivotTo(frame * CFrame.new(anchors[group.id]) * (if typeof(offset) == "CFrame" then offset else CFrame.identity))
		prop.Parent = facade
	end
	return facade, label
end

return Kit
