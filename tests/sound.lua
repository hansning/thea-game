-- tests/sound.lua: the right sound at the right time, with a pretend sound card
-- (run: luajit tests/sound.lua from the project folder)
package.path = "./?.lua;" .. package.path
local data = require("data.sounds")

-- every file the data names is there
local function there(f) assert(io.open("assets/sounds/" .. f .. ".ogg", "rb"), "missing sound: " .. f):close() end
for _, a in pairs(data.actions) do there(a.file) end
for _, c in ipairs(data.choruses) do there(c.file) end
for _, b in ipairs(data.birds) do there(b.file) end
there(data.music.farm.file); there(data.wind.calm.file); there(data.wind.windy.file); there(data.menu.file); there(data.roofRain.file)
for i = 1, data.floor.kinds do there("step_wood_" .. i) end

-- pretend parts of the game
local plays, playing, volume = {}, {}, {}
love = { math = { newRandomGenerator = function() return { random = function() return 0.5 end } end }, audio = {} }
function love.audio.newSource(path)
  local n = path:match("([%w_]+)%.ogg$")
  return { play = function() plays[n] = (plays[n] or 0) + 1; playing[n] = true end, stop = function() playing[n] = false end,
    isPlaying = function() return playing[n] end, setVolume = function(_, v) volume[n] = v end,
    setPitch = function() end, setLooping = function() end }
end
local paused = 0
function love.audio.pause() paused = paused + 1; return {} end
function love.audio.play() paused = paused - 1 end
local player = { animTime = 0, feetTile = function() return 1, 1 end }
local inside, letter = false, "."
local scene = { active = false, coversWorld = function() return false end }
package.loaded["src.player"] = player
package.loaded["src.map"] = { isInside = function() return inside end, letter = function() return letter end, regionAt = function() return inside and "house" or "farm" end }
package.loaded["src.farm"] = { plotAt = function() end }
local today = { hour = 10, number = 1, key = "spring", ofSeason = 1 }
local seasons = {}
for _, x in ipairs(require("data.calendar").seasons) do seasons[x.key] = x end
function today.season() return seasons[today.key] end
function today.dayOfSeason() return today.ofSeason end
package.loaded["src.day"] = today
local sky = { today = {} }
package.loaded["src.weather"] = sky
package.loaded["src.cutscene"] = scene
local sound = require("src.sound")
local state = { scene = "place", options = { music = 10, sound = 10 } }
local function run(seconds, each) for _ = 1, seconds * 60 do if each then each() end sound.update(1 / 60, state, false) end end
local function count(prefix) local n = 0 for k, v in pairs(plays) do if k:find(prefix, 1, true) == 1 then n = n + v end end return n end
local function walk() player.animTime = player.animTime + 1 / 60 end

run(3); assert(playing.wind and volume.wind > 0.2, "wind blows outdoors")
run(10, walk); player.running = true; run(10, walk); player.running = false
letter = "d"; run(5, walk); assert(count("step") == 0, "walking and running outdoors are silent")
inside = true; run(10, walk); assert(count("step_wood") == 2, "two knocks coming in, then quiet, got " .. count("step_wood"))
assert(not playing.wind, "no wind indoors")
inside = false; run(1, walk); inside = true; run(10, walk); assert(count("step_wood") == 4, "and again the next time")
player.animTime = 0
player.action, player.actionTime = "chop", 0
run(0.5, function() player.actionTime = player.actionTime + 1 / 60 end); assert(plays.chop == 1, "one chop, one sound")
player.actionTime = 0
run(0.5, function() player.actionTime = player.actionTime + 1 / 60 end); assert(plays.chop == 2, "a second chop straight after")
player.action = nil
inside = false
run(120); assert(count("bird") == 0 and not playing.dawn, "no birds at 10 in the morning in spring")
today.key, today.hour = "winter", 8; run(120); assert(count("bird") >= 2, "a chickadee on a winter morning")
today.key, today.hour = "spring", 10
scene.active, scene.music = true, "going_home"; run(1); assert(playing.going_home, "the opening has its tune")
scene.active = false; run(5); assert(not playing.going_home, "it fades when the scene ends")
sound.update(1 / 60, state, true); assert(paused == 1); sound.update(1 / 60, state, false); assert(paused == 0, "pauses and comes back")
local n = plays.first_light or 0
run(130); assert(plays.first_light == n + 1, "the farm's piece comes after a minute or two of quiet")
playing.first_light = false; run(200); assert(plays.first_light == n + 1, "then a long silence")
run(300); assert(plays.first_light == n + 2, "and again")
local function heard(file, season, hour, ofSeason)
  today.key, today.hour, today.ofSeason = season, hour, ofSeason or 1
  run(4)
  return playing[file] and volume[file] or 0
end
local dawn = heard("dawn", "spring", 6)
assert(dawn > 0.25, "birdsong early on a spring morning")
assert(heard("dawn", "spring", 8.1) < dawn / 2 and heard("dawn", "spring", 8.6) == 0, "it thins out, and it's over by 8:30")
assert(heard("dawn", "winter", 7.5) == 0, "no dawn chorus in winter")
assert(heard("crickets", "summer", 14) == 0 and heard("crickets", "summer", 20.6) > 0.2, "crickets on a summer evening, not in the afternoon")
assert(heard("crickets", "summer", 1) > 0.2 or heard("crickets", "summer", 25) > 0.2, "still going after midnight")
assert(heard("crickets", "autumn", 20, 5) > 0 and heard("crickets", "autumn", 20, 28) == 0, "the cold ends them")
assert(heard("crickets", "spring", 21) == 0, "none in spring")
assert(heard("peepers", "spring", 19.5) > 0.2 and heard("peepers", "spring", 13) == 0, "peepers on a spring evening")
assert(heard("peepers", "spring", 19.5, 30) == 0 and heard("peepers", "summer", 21) == 0, "and done by summer")
local dry = heard("crickets", "summer", 22)
sky.today = { rain = true }; assert(heard("crickets", "summer", 22) < dry / 2, "rain quiets them"); sky.today = {}
sky.today = { wind = true }; run(4)
assert(playing.gusts and volume.gusts > 0.5 and not playing.wind, "gusts on a windy day")
sky.today = {}; run(4); assert(playing.wind and not playing.gusts, "and calm again after")
inside = true; assert(heard("crickets", "summer", 22) == 0, "not indoors"); inside = false
today.key, today.hour, today.number, sky.today = "spring", 7, 5, { rain = true }
run(8); assert(not playing.roof_rain, "not on the roof while she's outdoors")
inside = true; run(8); assert(playing.roof_rain and volume.roof_rain > 0.25, "rain on the roof on a wet morning indoors")
run(45); assert(not playing.roof_rain, "just for a little bit")
inside = false; run(3); inside = true; run(8); assert(not playing.roof_rain, "once a morning")
today.number = 6; run(8); assert(playing.roof_rain, "and again the next wet morning")
today.number, today.hour = 7, 15; run(8); assert(not playing.roof_rain, "not in the afternoon")
today.number, today.hour, sky.today = 8, 7, {}; run(8); assert(not playing.roof_rain, "not on a dry morning")
inside = false
state.options.sound = 0; local before = count("step"); inside = true; run(1, walk); assert(count("step") == before, "Sound 0 is silent")

-- With threads, the game only sends orders: it never touches the sound card itself
package.loaded["src.sound"], package.loaded["src.sound_player"] = nil, nil
local sent, back, started, waited = {}, {}, 0, 0
love.audio.newSource = function() error("the game touched the sound card") end
love.audio.pause, love.audio.play = love.audio.newSource, love.audio.newSource
love.thread = {
  newThread = function(file) assert(file == "src/sound_thread.lua"); return { start = function() started = started + 1 end, wait = function() waited = waited + 1 end } end,
  getChannel = function(name)
    if name == "sound ended" then return { pop = function() return table.remove(back, 1) end } end
    return { push = function(_, o) sent[#sent + 1] = o end }
  end }
sound = require("src.sound")
state.scene, scene.active, inside, player.action = "place", false, false, nil
state.options.sound = 10
today.key, today.hour = "spring", 12
run(5)
assert(started == 1, "one thread, got " .. started)
local breeze = 0
for _, o in ipairs(sent) do if o.file == "wind" then breeze = breeze + 1 end end
assert(breeze > 5 and breeze < 80, "a fading sound sends a few orders, not one a frame, got " .. breeze)
local before = #sent
run(10); assert(#sent == before, "nothing to say when nothing changes")
run(130)
local piece
for _, o in ipairs(sent) do if o.tell then piece = o end end
assert(piece and piece.file == "first_light" and piece.kind == "stream", "the farm's piece is ordered")
back[1] = piece.tell - 1; run(1); before = #sent
run(500); assert(#sent == before, "an old piece's end doesn't count: this one is still playing")
back[1] = piece.tell; run(1); run(490)
assert(sent[#sent].tell == piece.tell + 1, "once it's over, the next comes after the silence")
sound.update(1 / 60, state, true); sound.update(1 / 60, state, true)
assert(sent[#sent].order == "pause" and sent[#sent - 1].order ~= "pause", "told to pause once")
sound.update(1 / 60, state, false); assert(sent[#sent].order == "resume")
sound.quit(); assert(sent[#sent].order == "quit" and waited == 1, "the thread ends with the game")
print("sound: all good")
