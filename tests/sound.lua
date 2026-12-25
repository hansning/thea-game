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
for _, g in ipairs({ "grass", "dirt", "wood" }) do for i = 1, data.steps.kinds do there("step_" .. g .. "_" .. i) end end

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
run(4, walk); local walked = count("step_grass")
assert(walked >= 9 and walked <= 11, "about two and a half steps a second, got " .. walked)
player.running = true; run(4, function() walk(); walk() end); player.running = false
assert(count("step_grass") - walked <= 14, "running is only a little quicker, never a shuffle")
player.animTime = 0; run(0.1)
letter = "d"; run(0.7, walk); assert(count("step_dirt") == 2, "a path sounds like dirt")
player.animTime = 0; inside = true; run(3); assert(not playing.wind, "no wind indoors")
run(0.7, walk); assert(count("step_wood") >= 2, "floorboards"); player.animTime = 0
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
state.options.sound = 0; local before = count("step"); run(1, walk); assert(count("step") == before, "Sound 0 is silent")
print("sound: all good")
