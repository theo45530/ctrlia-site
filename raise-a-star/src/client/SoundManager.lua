--!strict
-- SoundManager — the sonic identity (GDD: a distinct sound is part of the brand).
-- Plays a soft looping dream-ambient bed and a 3-4 note signature "twinkle" motif
-- on join. Swap the placeholder SoundIds for your composed assets later.

local SoundService = game:GetService("SoundService")

local SoundManager = {}

-- Set these to your uploaded audio ids when ready.
local AMBIENT_SOUND_ID = 0
local MOTIF_NOTE_ID = 0 -- a single celesta/bell note; motif is built by re-pitching it

local function bellNote(pitch: number, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = MOTIF_NOTE_ID > 0 and ("rbxassetid://" .. MOTIF_NOTE_ID) or "rbxasset://sounds/electronicpingshort.wav"
	s.PlaybackSpeed = pitch
	s.Volume = volume
	s.Parent = SoundService
	s:Play()
	game:GetService("Debris"):AddItem(s, 3)
end

-- the signature logo sound — reuse it on the title, Dawn Gift, etc.
function SoundManager.playMotif()
	local pitches = { 1.0, 1.25, 1.5, 2.0 }
	task.spawn(function()
		for _, p in ipairs(pitches) do
			bellNote(p, 0.4)
			task.wait(0.16)
		end
	end)
end

function SoundManager.start()
	local ambient = Instance.new("Sound")
	ambient.Name = "DreamAmbient"
	ambient.SoundId = AMBIENT_SOUND_ID > 0 and ("rbxassetid://" .. AMBIENT_SOUND_ID) or "rbxasset://sounds/uuhhh.mp3"
	ambient.Looped = true
	ambient.Volume = AMBIENT_SOUND_ID > 0 and 0.25 or 0 -- muted until a real bed is set
	ambient.Parent = SoundService
	if AMBIENT_SOUND_ID > 0 then
		ambient:Play()
	end

	task.delay(1.5, SoundManager.playMotif)
end

return SoundManager
