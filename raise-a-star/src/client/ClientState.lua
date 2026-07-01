--!strict
-- ClientState — a tiny local mirror of the server profile + a change signal.
-- The UI subscribes; services patch it from ProfileUpdated payloads.

local ClientState = {}

ClientState.data = {
	stardust = 0,
	tidePool = 0,
	lumis = {},
	equipped = nil,
	islandTier = 0,
	stats = { hatches = 0, evolutions = 0 },
	dawnGift = { streak = 0, index = 0 },
	quests = { day = 0, list = {}, tokens = 0 },
	ascend = { count = 0, multiplier = 1.0, stars = {} },
	codex = {},
	codexCount = 0,
	codexTotal = 0,
	cosmetics = {},
	pendingEggs = 0,
	trade = false,
	stormActive = false,
	seasonTag = "",
	biome = "DawnMeadow",
}

local listeners: { (any) -> () } = {}
local structuralListeners: { (any) -> () } = {}

-- keys that change every tick (currency) — they should update the HUD but NOT
-- trigger expensive panel rebuilds / server refetches.
local CURRENCY_ONLY = { stardust = true, tidePool = true }

function ClientState.subscribe(fn: (any) -> ()): () -> ()
	table.insert(listeners, fn)
	fn(ClientState.data)
	return function()
		for i, l in ipairs(listeners) do
			if l == fn then table.remove(listeners, i) break end
		end
	end
end

-- Fires only when a non-currency ("structural") key changes — inventory, quests,
-- codex, trade, equipped, ascend, etc. Panels use this to avoid per-tick rebuilds.
function ClientState.subscribeStructural(fn: (any) -> ()): () -> ()
	table.insert(structuralListeners, fn)
	return function()
		for i, l in ipairs(structuralListeners) do
			if l == fn then table.remove(structuralListeners, i) break end
		end
	end
end

-- Merge a partial payload into local state and notify listeners.
function ClientState.patch(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local structural = false
	for k, v in pairs(payload) do
		ClientState.data[k] = v
		if not CURRENCY_ONLY[k] then
			structural = true
		end
	end
	for _, l in ipairs(listeners) do
		task.spawn(l, ClientState.data)
	end
	if structural then
		for _, l in ipairs(structuralListeners) do
			task.spawn(l, ClientState.data)
		end
	end
end

return ClientState
