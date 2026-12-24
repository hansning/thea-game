-- tests/sound.lua: the right sound at the right time, with a pretend sound card
-- (run: luajit tests/sound.lua from the project folder)
package.path = "./?.lua;" .. package.path
local data = require("data.sounds")

-- every file the data names is there
local function there(f) assert(io.open("assets/sounds/" .. f .. ".ogg", "rb"), "missing sound: " .. f):close() end
for _, a in pairs(data.actions) do there(a.file) end
for _, b in ipairs(data.birds) do there(b.file) end
there(data.music.farm.file); there(data.wind.file); there(data.menu.file)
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
package.loaded["src.map"] = { isInside = function() return inside end, letter = function() return letter end, regionAt = function() return "farm" end }
package.loaded["src.farm"] = { plotAt = function() end }
package.loaded["src.day"] = { hour = 10, season = function() return { key = "spring" } end }
package.loaded["src.cutscene"] = scene
local sound = require("src.sound")
local state = { scene = "place", options = { music = 10, sound = 10 } }
local function run(seconds, each) for _ = 1, seconds * 60 do if each then each() end sound.update(1 / 60, state, false) end end
local function count(prefix) local n = 0 for k, v in pairs(plays) do if k:find(prefix, 1, true) == 1 then n = n + v end end return n end
local function walk() player.animTime = player.animTime + 1 / 60 end

run(3); assert(playing.wind and volume.wind > 0.4, "wind blows outdoors")
run(2.9, walk); assert(count("step_grass") == 10, "ten steps in 2.9 seconds of walking, got " .. count("step_grass"))
letter = "d"; run(0.6, walk); assert(count("step_dirt") == 2, "a path sounds like dirt")
player.animTime = 0; inside = true; run(3); assert(not playing.wind, "no wind indoors")
run(0.6, walk); assert(count("step_wood") >= 2, "floorboards"); player.animTime = 0
player.action, player.actionTime = "chop", 0
run(0.5, function() player.actionTime = player.actionTime + 1 / 60 end); assert(plays.chop == 1, "one chop, one sound")
player.actionTime = 0
run(0.5, function() player.actionTime = player.actionTime + 1 / 60 end); assert(plays.chop == 2, "a second chop straight after")
player.action = nil
inside = false; run(120); assert(plays.bird_chickadee >= 2 and plays.bird_dove >= 1, "birds call")
scene.active, scene.music = true, "going_home"; run(1); assert(playing.going_home, "the opening has its tune")
scene.active = false; run(5); assert(not playing.going_home, "it fades when the scene ends")
sound.update(1 / 60, state, true); assert(paused == 1); sound.update(1 / 60, state, false); assert(paused == 0, "pauses and comes back")
local n = plays.first_light or 0
run(130); assert(plays.first_light == n + 1, "the farm's piece comes after a minute or two of quiet")
playing.first_light = false; run(200); assert(plays.first_light == n + 1, "then a long silence")
run(300); assert(plays.first_light == n + 2, "and again")
state.options.sound = 0; local before = count("step"); run(1, walk); assert(count("step") == before, "Sound 0 is silent")
print("sound: all good")
