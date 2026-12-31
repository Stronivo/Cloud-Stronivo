--!strict
-- Every sound goes through here. Recordings are free ones from the Creator
-- Store (ProSoundEffects and APM, licensed for use in any Roblox game).
--
-- clip -> [emitter -> camera's listener] -> world equalizer -> world fader -> ears
-- interface clip -> world fader; music clip -> music fader -> ears
local Store = require(script.Parent.Store)

local Sound = {}

-- `level` is how loud the recording itself is (measured, RMS): quiet ones are
-- lifted and loud ones held back, so volumes below mean the same for all.
type Clip = { ids: { number }, level: number, from: number?, to: number?, volume: number?, loose: number? }
local CLIPS: { [string]: Clip } = {
	-- beds
	rain = { ids = { 9112853287 }, level = 0.01 },
	wind = { ids = { 9113286969 }, level = 0.006 },
	birds = { ids = { 9112749254 }, level = 0.002 },
	insects = { ids = { 9114894498 }, level = 0.006 },
	surf = { ids = { 9125394552 }, level = 0.057 },
	lava = { ids = { 9112863708 }, level = 0.053 },
	quake = { ids = { 9112775181 }, level = 0.129 },
	-- places
	falls = { ids = { 9120549564 }, level = 0.072 },
	fire = { ids = { 9118030782 }, level = 0.009 },
	-- weather and volcano
	thunder = { ids = { 9120021237 }, level = 0.08, to = 14 },
	crack = { ids = { 9120016037, 9120016241 }, level = 0.063 },
	blast = { ids = { 1843024924 }, level = 0.106 },
	impact = { ids = { 9126082854 }, level = 0.057, to = 3.2 },
	-- fights
	swing = { ids = { 9119749145 }, level = 0.12, loose = 0.12 },
	lunge = { ids = { 9126229255 }, level = 0.145, from = 0.03, loose = 0.1 },
	loose = { ids = { 9113166206 }, level = 0.05, from = 0.88, to = 1.4, loose = 0.08 },
	stick = { ids = { 9113161857, 9113161406 }, level = 0.12, loose = 0.08 },
	hit = { ids = { 9118634451, 9125871199 }, level = 0.03, from = 0.32, to = 1, loose = 0.15 },
	shatter = { ids = { 9114591515 }, level = 0.16, from = 1.02, to = 2.4, loose = 0.1 },
	growl = { ids = { 9113980319 }, level = 0.055, from = 0.1, to = 1.8, loose = 0.2 },
	-- steps
	grass = { ids = { 9114518077 }, level = 0.03, from = 0.05, to = 0.36, loose = 0.18 },
	stone = { ids = { 9118634451 }, level = 0.03, from = 0.33, to = 0.62, loose = 0.18 },
	wood = { ids = { 9114523345 }, level = 0.05, loose = 0.14 },
	sand = { ids = { 9113480004 }, level = 0.02, from = 0.57, to = 0.95, loose = 0.18 },
	puddle = { ids = { 9117947974 }, level = 0.006, loose = 0.18 },
	-- the small one: a clay child rings instead of speaking
	ping = { ids = { 9117040377, 9117042092, 9117041278 }, level = 0.03, loose = 0.1 },
	sniff = { ids = { 9119308485, 9119308503 }, level = 0.02, loose = 0.08 },
	-- interface
	click = { ids = { 9114775311 }, level = 0.06, loose = 0.06 },
	page = { ids = { 9118835420 }, level = 0.016, from = 0.15, to = 1, loose = 0.06 },
	loot = { ids = { 9119447936 }, level = 0.013, from = 0.6, to = 2.4, loose = 0.06 },
	level = { ids = { 9114134302 }, level = 0.08, to = 3 },
	-- music
	dawn = { ids = { 1838199820 }, level = 0.027 },
	day = { ids = { 9043826145 }, level = 0.079 },
	dusk = { ids = { 1841350319 }, level = 0.066 },
	night = { ids = { 9042041264 }, level = 0.019 },
	drums = { ids = { 1841280975 }, level = 0.228 },
}
Sound.Clips = CLIPS
local EVEN = 0.05 -- the loudness every clip is brought to
local LOUDEST = 10
local MAX_LIVE = 28
local random = Random.new()

local ears: AudioDeviceOutput
local world: AudioFader, music: AudioFader
local muffle: AudioEqualizer
local live = 0

local function wire(from: Instance, to: Instance)
	local cable = Instance.new("Wire")
	cable.SourceInstance, cable.TargetInstance = from, to
	cable.Parent = from
end

local function player(name: string): (AudioPlayer, Clip)
	local clip = assert(CLIPS[name], "no sound " .. name)
	local made = Instance.new("AudioPlayer")
	made.Name = name
	made.Asset = "rbxassetid://" .. clip.ids[random:NextInteger(1, #clip.ids)]
	if clip.from or clip.to then
		made.PlaybackRegion = NumberRange.new(clip.from or 0, clip.to or 600)
	end
	return made, clip
end

local function gain(clip: Clip, volume: number): number
	return math.min(LOUDEST, volume * (clip.volume or 1) * EVEN / clip.level)
end

local function emitter(at: Attachment, reach: number): AudioEmitter
	local made = Instance.new("AudioEmitter")
	made:SetDistanceAttenuation({
		[0] = 1,
		[reach * 0.08] = 1,
		[reach * 0.3] = 0.4,
		[reach * 0.6] = 0.12,
		[reach] = 0,
	})
	made.Parent = at
	return made
end

local function spot(at: Vector3): Attachment
	local made = Instance.new("Attachment")
	made.Name = "Sound"
	made.Position = at -- terrain sits at the origin
	made.Parent = workspace.Terrain
	return made
end

export type Options = { volume: number?, pitch: number?, at: Vector3?, reach: number?, ui: boolean? }

function Sound.play(name: string, options: Options?)
	if not ears or live >= MAX_LIVE then
		return
	end
	local o: Options = options or {}
	local made, clip = player(name)
	local loose = clip.loose or 0
	made.PlaybackSpeed = (o.pitch or 1) * (1 + random:NextNumber(-loose, loose))
	made.Volume = gain(clip, o.volume or 1)
	local place: Instance = world
	if o.at then
		local point = spot(o.at)
		wire(made, emitter(point, o.reach or 160))
		place = point
	else
		wire(made, if o.ui then world else muffle)
	end
	made.Parent = place
	live += 1
	local done = false
	local function finish()
		if not done then
			done = true
			live -= 1
			made:Destroy()
			if place ~= world then
				place:Destroy()
			end
		end
	end
	made.Ended:Once(finish)
	task.delay(20, finish)
	made:Play()
end

export type Loop = { set: (volume: number) -> (), stop: () -> () }

local function loop(name: string, target: Instance, parent: Instance): Loop
	local made, clip = player(name)
	made.Looping = true
	wire(made, target)
	made.Volume = 0
	made.Parent = parent
	return {
		set = function(volume)
			made.Volume = gain(clip, volume)
			if volume > 0.002 and not made.IsPlaying then
				made:Play()
			elseif volume <= 0.002 and made.IsPlaying then
				made:Stop()
			end
		end,
		stop = function()
			made:Destroy()
		end,
	}
end

function Sound.bed(name: string): Loop
	return loop(name, muffle, world)
end

function Sound.tune(name: string): Loop
	return loop(name, music, music)
end

-- A sound that comes from one place, like a fire.
function Sound.source(name: string, at: Vector3, reach: number): Loop
	local point = spot(at)
	local made = loop(name, emitter(point, reach), point)
	return {
		set = made.set,
		stop = function()
			point:Destroy()
		end,
	}
end

function Sound.underwater(on: boolean)
	muffle.HighGain, muffle.MidGain = if on then -60 else 0, if on then -18 else 0
end

-- While a slider moves, before the server has answered.
function Sound.levels(musicLevel: number, sfxLevel: number)
	music.Volume, world.Volume = musicLevel, sfxLevel
end

function Sound.start()
	local service = game:GetService("SoundService")
	ears = Instance.new("AudioDeviceOutput")
	world, music, muffle =
		Instance.new("AudioFader"), Instance.new("AudioFader"), Instance.new("AudioEqualizer")
	world.Name, music.Name, muffle.Name = "World", "Music", "Muffle"
	wire(world, ears)
	wire(music, ears)
	wire(muffle, world)
	ears.Parent, world.Parent, music.Parent, muffle.Parent = service, service, service, service
	local listener = Instance.new("AudioListener")
	wire(listener, muffle)
	listener.Parent = workspace.CurrentCamera
	Store.watch(function(profile)
		Sound.levels(profile.settings.music, profile.settings.sfx)
	end)
end

return Sound
