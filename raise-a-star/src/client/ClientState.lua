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
}

local listeners: { (any) -> () } = {}

function ClientState.subscribe(fn: (any) -> ()): () -> ()
	table.insert(listeners, fn)
	fn(ClientState.data)
	return function()
		for i, l in ipairs(listeners) do
			if l == fn then
				table.remove(listeners, i)
				break
			end
		end
	end
end

-- Merge a partial payload into local state and notify listeners.
function ClientState.patch(payload: any)
	if type(payload) ~= "table" then
		return
	end
	for k, v in pairs(payload) do
		ClientState.data[k] = v
	end
	for _, l in ipairs(listeners) do
		task.spawn(l, ClientState.data)
	end
end

return ClientState
