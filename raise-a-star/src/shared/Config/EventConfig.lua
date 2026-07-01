--!strict
-- EventConfig — seasonal Dreamscapes + Dream Storms (staged spectacle).
-- Dream Storms are periodic server-wide events: a luck surge + raining Dream Eggs.

local EventConfig = {}

-- Which seasonal Dreamscape is active is chosen by month here (simple + no admin
-- panel needed for the MVP). Swap to a remote-config/DataStore flag for LiveOps.
EventConfig.Seasons = {
	Frostlight  = { months = { 12, 1, 2 },  accent = Color3.fromRGB(160, 220, 255), tag = "❄️ Frostlight" },
	Bloomtide   = { months = { 3, 4, 5 },   accent = Color3.fromRGB(255, 170, 210), tag = "🌸 Bloomtide" },
	Starfall    = { months = { 6, 7, 8 },   accent = Color3.fromRGB(255, 210, 120), tag = "🌟 Starfall" },
	Hollowdream = { months = { 9, 10, 11 }, accent = Color3.fromRGB(180, 130, 255), tag = "🎃 Hollowdream" },
}

-- Dream Storm cadence (server-side scheduler).
EventConfig.DreamStorm = {
	IntervalSeconds = 20 * 60, -- a storm every ~20 minutes
	DurationSeconds = 120,     -- lasts 2 minutes
	LuckMultiplier = 3.0,      -- rare+ odds surge during the storm (transparent)
	StardustMultiplier = 2.0,  -- tide surge too
	AnnounceLeadSeconds = 30,  -- heads-up toast before it starts
}

function EventConfig.currentSeason(month: number): (string, any)
	for name, s in pairs(EventConfig.Seasons) do
		for _, m in ipairs(s.months) do
			if m == month then
				return name, s
			end
		end
	end
	return "Starfall", EventConfig.Seasons.Starfall
end

return EventConfig
