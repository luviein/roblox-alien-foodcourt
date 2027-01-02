--!strict
-- IDs are the save keys and model names. Rows follow the two supplied sheets.
local Catalog = {}
Catalog.groups = {
	{ id = "theme", name = "Stall Theme", icon = "◈" },
	{ id = "sign", name = "Signage & Name", icon = "▣" },
	{ id = "roof", name = "Rooftop & Mascot", icon = "◉" },
	{ id = "counter", name = "Countertop", icon = "☕" },
	{ id = "lights", name = "Lighting & Neon", icon = "☀" },
	{ id = "material", name = "Counter Material", icon = "▱" },
	{ id = "plants", name = "Plants & Furniture", icon = "♧" },
	{ id = "effects", name = "Effects", icon = "★" },
}
export type Item = { id: string, group: string, name: string, cost: number, rarity: string }
Catalog.items = {} :: { [string]: Item }
Catalog.rows = {} :: { [string]: { Item } }
for _, group in Catalog.groups do Catalog.rows[group.id] = {} end

local function add(id: string, group: string, name: string, price: number, rarity: string)
	local item = { id = id, group = group, name = name, cost = price, rarity = rarity }
	Catalog.items[id] = item
	table.insert(Catalog.rows[group], item)
end

add("classic", "theme", "Orbital Classic", 0, "Free")
add("cyber", "theme", "Cyber Neon", 0, "Free")
add("solar", "theme", "Solar Diner", 0, "Free")
add("luxury", "theme", "Cosmic Luxury", 0, "Free")
add("garden", "theme", "Lunar Garden", 3500, "Rare")
add("mecha", "theme", "Mecha Kitchen", 5500, "Epic")
add("aqua", "theme", "Aqua Station", 6000, "Epic")
add("lounge", "theme", "Starlight Lounge", 12000, "Legendary")
add("bistro", "theme", "Galaxy Bistro", 3800, "Rare")
add("lab", "theme", "Botanical Lab", 5800, "Epic")
add("candy", "theme", "Candy Nebula", 7500, "Epic")
add("void", "theme", "Void Cantina", 13000, "Legendary")
add("backlit", "sign", "Backlit Nameplate", 150, "Common")
add("marquee", "sign", "Retro Marquee", 500, "Uncommon")
add("glyph", "sign", "Alien Glyph", 1200, "Rare")
add("panel", "sign", "Holographic Panel", 3500, "Epic")
add("emblem", "sign", "3D Food Emblem", 2000, "Rare")
add("led", "sign", "Animated LED Board", 4000, "Epic")
add("neon", "sign", "Neon Animation", 5500, "Epic")
add("projector", "sign", "Holo Projector", 8000, "Legendary")
add("ring", "sign", "Floating Ring Sign", 300, "Common")
add("billboard", "sign", "Digital Billboard", 650, "Uncommon")
add("ribbon", "sign", "Hologram Ribbon", 1500, "Rare")
add("logo", "sign", "3D Holographic Logo", 3800, "Epic")
add("ufosign", "sign", "Animated UFO Sign", 5200, "Epic")
add("stars", "sign", "Constellation Sign", 9000, "Legendary")
add("ufo", "roof", "Mini UFO", 350, "Common")
add("tentacle", "roof", "Alien Tentacle", 800, "Uncommon")
add("rocket", "roof", "Retro Rocket", 1800, "Rare")
add("chef", "roof", "Astro Chef", 4500, "Epic")
add("planet", "roof", "Burger Planet", 12000, "Legendary")
add("cat", "roof", "Space Cat Mascot", 3800, "Epic")
add("dish", "roof", "Satellite Dish", 2200, "Rare")
add("whale", "roof", "Cosmic Whale", 15000, "Legendary")
add("drink", "roof", "Giant Drink Cup", 400, "Common")
add("ramen", "roof", "Ramen Bowl", 900, "Uncommon")
add("corgi", "roof", "Space Corgi Mascot", 2000, "Rare")
add("octo", "roof", "Octo-Chef Mascot", 4200, "Epic")
add("hologram", "roof", "Giant Hologram Planet", 7800, "Epic")
add("bot", "roof", "Mecha Waiter Bot", 12000, "Legendary")
add("jar", "counter", "Alien Tip Jar", 100, "Common")
add("sauces", "counter", "Sauce Set", 200, "Common")
add("moon", "counter", "Moon Lamp", 450, "Uncommon")
add("menu", "counter", "Floating Menu", 1500, "Rare")
add("crystal", "counter", "Crystal Display", 3000, "Epic")
add("showcase", "counter", "Food Showcase", 2800, "Rare")
add("pad", "counter", "Holo Order Pad", 3200, "Epic")
add("robot", "counter", "Robot Assistant", 6500, "Legendary")
add("board", "counter", "Cutting Board & Knives", 150, "Common")
add("caddy", "counter", "Utensil Caddy", 350, "Common")
add("jars", "counter", "Ingredient Jars", 700, "Uncommon")
add("cake", "counter", "Dome Cake Stand", 1400, "Rare")
add("drinks", "counter", "Drink Dispenser", 2800, "Epic")
add("station", "counter", "Mini Station Robot", 6000, "Legendary")
add("cyan", "lights", "Cyan Underglow", 250, "Common")
add("nebula", "lights", "Nebula Glow", 700, "Uncommon")
add("spectrum", "lights", "Spectrum Pulse", 2200, "Rare")
add("aurora", "lights", "Aurora Lighting", 5500, "Epic")
add("trail", "lights", "Startrail Edge", 8000, "Legendary")
add("columns", "lights", "Spotlight Columns", 3000, "Rare")
add("pixel", "lights", "Pixel Scanline", 4800, "Epic")
add("beams", "lights", "Hologram Beams", 9500, "Legendary")
add("soft", "lights", "Soft Aura Glow", 200, "Common")
add("pulse", "lights", "Pulse Outline", 600, "Uncommon")
add("wave", "lights", "Wave Flow", 1800, "Rare")
add("equalizer", "lights", "Equalizer Bars", 3500, "Epic")
add("circuit", "lights", "Circuit Grid", 5800, "Epic")
add("rainbow", "lights", "Rainbow Sweep", 9500, "Legendary")
add("titanium", "material", "Brushed Titanium", 300, "Common")
add("carbon", "material", "Carbon Fibre", 650, "Uncommon")
add("marble", "material", "Lunar Marble", 1800, "Rare")
add("meteor", "material", "Meteorite Gold", 4000, "Epic")
add("glass", "material", "Starlight Glass", 7500, "Legendary")
add("hologlass", "material", "Holo Glass", 5000, "Epic")
add("terrazzo", "material", "Terrazzo Space", 2200, "Rare")
add("rose", "material", "Rose Gold Alloy", 6000, "Epic")
add("matte", "material", "Matte Composite", 250, "Common")
add("industrial", "material", "Industrial Panel", 350, "Uncommon")
add("frost", "material", "Frosted Glass", 1400, "Rare")
add("shell", "material", "Iridescent Shell", 3200, "Epic")
add("obsidian", "material", "Obsidian Gloss", 5500, "Epic")
add("resin", "material", "Nebula Resin", 8800, "Legendary")
add("succulent", "plants", "Space Succulent", 150, "Common")
add("mushroom", "plants", "Glow Mushrooms", 600, "Uncommon")
add("bench", "plants", "Lunar Bench", 1400, "Rare")
add("bonsai", "plants", "Nebula Bonsai", 3200, "Epic")
add("vines", "plants", "Hanging Vines", 900, "Uncommon")
add("divider", "plants", "Planter Divider", 2600, "Rare")
add("seat", "plants", "Arcade Seat", 3800, "Epic")
add("tableSet", "plants", "Lounge Table Set", 6500, "Epic")
add("cactus", "plants", "Space Cactus", 200, "Common")
add("tree", "plants", "Holo Tree", 800, "Uncommon")
add("chair", "plants", "Curved Lounge Chair", 1600, "Rare")
add("terrarium", "plants", "Hanging Terrarium", 2800, "Epic")
add("arch", "plants", "Planter Arch", 4800, "Epic")
add("booth", "plants", "Stargazer Booth", 9000, "Legendary")
add("dust", "effects", "Stardust Drift", 900, "Uncommon")
add("particles", "effects", "Floating Particles", 1200, "Rare")
add("planets", "effects", "Orbiting Planets", 2500, "Rare")
add("flyby", "effects", "UFO Flyby", 8000, "Legendary")
add("shower", "effects", "Meteor Shower", 4000, "Epic")
add("bubbles", "effects", "Bubble Stream", 3200, "Epic")
add("confetti", "effects", "Holo Confetti", 5500, "Epic")
add("rift", "effects", "Galactic Rift", 15000, "Legendary")
add("steam", "effects", "Steam Vents", 400, "Common")
add("petals", "effects", "Falling Petals (Alien)", 900, "Uncommon")
add("fish", "effects", "Hologram Fish", 1800, "Rare")
add("orbit", "effects", "Orbit Ring (Stall)", 3800, "Epic")
add("energy", "effects", "Energy Particles", 5200, "Epic")
add("portal", "effects", "Wormhole Portal", 12000, "Legendary")

function Catalog.cost(owned: { [string]: boolean }, selection: { [string]: string }): number
	local total = 0
	for _, id in selection do
		if not owned[id] then total += Catalog.items[id].cost end
	end
	return total
end

return Catalog
