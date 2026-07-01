--!strict
-- Util — small pure helpers shared by client and server.

local Util = {}

-- Weighted random pick. `entries` is an array of { id = any, weight = number }.
-- `rng` optional Random for determinism/testing. Returns the chosen id.
function Util.weightedPick(entries: { { id: any, weight: number } }, rng: Random?): any
	local total = 0
	for _, e in ipairs(entries) do
		total += e.weight
	end
	if total <= 0 then
		return entries[1] and entries[1].id or nil
	end
	local roll = (rng and rng:NextNumber() or math.random()) * total
	local acc = 0
	for _, e in ipairs(entries) do
		acc += e.weight
		if roll <= acc then
			return e.id
		end
	end
	return entries[#entries].id
end

-- Format a number for UI: 1234567 -> "1.23M".
function Util.abbreviate(n: number): string
	local abs = math.abs(n)
	local sign = n < 0 and "-" or ""
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in ipairs(units) do
		if abs >= u[1] then
			return string.format("%s%.2f%s", sign, abs / u[1], u[2])
		end
	end
	return sign .. tostring(math.floor(abs + 0.5))
end

-- UTC day index — used by daily systems (Dawn Gift, Daily Dreams) so "a day"
-- means a calendar day boundary, not a rolling 24h window.
function Util.dayNumber(t: number?): number
	return math.floor((t or os.time()) / 86400)
end

-- Shallow-ish deep copy for plain data tables (no cycles, no instances).
function Util.deepCopy<T>(t: T): T
	if typeof(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in pairs(t :: any) do
		out[k] = Util.deepCopy(v)
	end
	return (out :: any) :: T
end

return Util
