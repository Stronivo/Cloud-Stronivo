--!strict
-- Sound effects, per-zone music and ambience. Ids come from Config/Sounds; an id of
-- 0 (or a missing entry) is silently skipped, so the game runs fine without audio.
-- Music and ambience cross-fade (old track fades out while the new one fades in), so
-- walking from one zone into the next never cuts the sound abruptly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds"))

local SoundController = {}

local MUSIC_VOLUME = 0.32
local AMBIENT_VOLUME = 0.22
local FADE = TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local cache: { [string]: Sound } = {}

local function idOf(value: number?): string?
	if not value or value == 0 then
		return nil
	end
	return "rbxassetid://" .. tostring(value)
end

function SoundController.play(name: string)
	local id = idOf((Sounds.Sfx :: any)[name])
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

-- A looping layer (music or ambience) that cross-fades between tracks.
type Layer = { current: Sound?, track: string, volume: number, name: string }

local function newLayer(name: string, volume: number): Layer
	return { current = nil, track = "", volume = volume, name = name }
end

local function switch(layer: Layer, track: string, id: string?)
	if track == layer.track then
		return
	end
	layer.track = track
	local old = layer.current
	if old then
		local fade = TweenService:Create(old, FADE, { Volume = 0 })
		fade.Completed:Connect(function()
			old:Destroy()
		end)
		fade:Play()
		layer.current = nil
	end
	if not id then
		return
	end
	local s = Instance.new("Sound")
	s.Name = layer.name .. "_" .. track
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.Parent = SoundService
	s:Play()
	TweenService:Create(s, FADE, { Volume = layer.volume }):Play()
	layer.current = s
end

local musicLayer = newLayer("Music", MUSIC_VOLUME)
local ambientLayer = newLayer("Ambient", AMBIENT_VOLUME)

function SoundController.music(track: string)
	switch(musicLayer, track, idOf((Sounds.Music :: any)[track]))
end

function SoundController.ambient(track: string)
	switch(ambientLayer, track, idOf((Sounds.Ambient :: any)[track]))
end

return SoundController
