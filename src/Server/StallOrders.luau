--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Catalog = require(Shared.StallCatalog)
local Kit = require(Shared.StallKit)
local TextService = game:GetService("TextService")
local Orders = {}

function Orders.validName(value: any): boolean
	if type(value) ~= "string" or #value > 88 or value:find("%c") then return false end
	local length = utf8.len(value)
	return length ~= nil and length <= 22
end

function Orders.filter(player: Player, name: string): string?
	if name == "" then return "" end
	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	if ok and result ~= "" and not result:find("#") then return result end
	return nil
end

function Orders.quote(profile, selection: any, expected: any, available: ((string) -> boolean)?): (number?, string?)
	if typeof(selection) ~= "table" or type(selection.theme) ~= "string" then return nil, "Choose a theme." end
	for group, id in selection do
		if type(id) ~= "string" then return nil, "Invalid selection." end
		local item = Catalog.items[id]
		if not item or item.group ~= group or not (available or Kit.available)(id) then
			return nil, "This item is unavailable."
		end
	end
	local cost = Catalog.cost(profile.stallOwned, selection)
	if cost ~= expected then return nil, "Total changed. Reopen Customize." end
	if cost > profile.cash then return nil, "Not enough credits." end
	return cost, nil
end

function Orders.commit(profile, selection, filtered: string, cost: number)
	profile.cash -= cost
	for _, id in selection do profile.stallOwned[id] = true end
	profile.stallTheme = selection.theme
	profile.stallEquipped = table.clone(selection)
	profile.stallName = filtered
	profile.stallIntroduced = true
end

return Orders
