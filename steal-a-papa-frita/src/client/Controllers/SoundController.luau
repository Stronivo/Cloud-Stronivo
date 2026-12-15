--!strict
-- Sound effects and per-zone music. Ids come from Config/Sounds (all PLACEHOLDER = 0
-- for now); an id of 0 is silently skipped, so the game runs fine without audio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds"))

local SoundController = {}

local cache: { [string]: Sound } = {}
local music: Sound? = nil
local currentTrack = ""

local function idOf(value: number): string?
	if value == 0 then
		return nil
	end
	return "rbxassetid://" .. tostring(value)
end

function SoundController.play(name: string)
	local id = idOf((Sounds.Sfx :: any)[name] or 0)
	if not id then
		return
	end
	local sound = cache[name]
	if not sound then
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = 0.6
		s.Parent = SoundService
		cache[name] = s
		sound = s
	end
	local s = sound :: Sound
	s.PlaybackSpeed = 1 + (math.random() - 0.5) * 0.1
	SoundService:PlayLocalSound(s)
end

function SoundController.music(track: string)
	if track == currentTrack then
		return
	end
	currentTrack = track
	local id = idOf((Sounds.Music :: any)[track] or 0)
	if music then
		music:Stop()
	end
	if not id then
		return
	end
	if not music then
		local s = Instance.new("Sound")
		s.Looped = true
		s.Volume = 0.35
		s.Parent = SoundService
		music = s
	end
	local s = music :: Sound
	s.SoundId = id
	s:Play()
end

return SoundController
