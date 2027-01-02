--!strict
local Rules = {
	boil = 5, perfect = 1.6, good = 3, overcook = 5,
	pour = 2.4, low = 0.53, high = 0.78,
}

function Rules.brothGrade(fill: number): string
	if fill >= Rules.low and fill <= Rules.high then return "Perfect" end
	if fill >= Rules.low-0.14 and fill <= Rules.high+0.14 then return "Good" end
	return "Sloppy"
end

return Rules
