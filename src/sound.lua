-- src/sound.lua: plays the game's sounds and music.
--
-- It only watches. Once a frame main.lua calls sound.update, which looks at what
-- Thea is doing and where she is, and plays what fits (data/sounds.lua). So
-- nothing else in the game has to know about sound, and no sound can change the game.
-- If a file is missing or the machine has no sound, it stays quiet.
-- It never touches the sound card itself, because that can make the game wait: it sends orders to
-- src/sound_player.lua, which works in a thread beside the game (straight away in the browser).

local data = require("data.sounds")
local player = require("src.player")
local map = require("src.map")
local day = require("src.day")
local cutscene = require("src.cutscene")
local weather = require("src.weather")
local calendar = require("data.calendar")

local sound = {}

local away = false          -- the game is in the background
local music, musicNow       -- the piece playing, and its fade, 0 to 1
local lastAction, lastTime, due = nil, 0, nil
local wait = {}             -- seconds until each bird calls again
local lastMenu, lastRow
-- (its own dice, so sounds never change what the game's dice roll)
local dice = love.math.newRandomGenerator(os.time())

-- Orders go to the thread, or straight to the player where there are no threads.
local thread, orders, ended, direct
local function send(order)
  if not thread and not direct then
    local web = love.system and love.system.getOS() == "Web"
    if love.thread and not web then
      thread = love.thread.newThread("src/sound_thread.lua")
      orders, ended = love.thread.getChannel("sound orders"), love.thread.getChannel("sound ended")
      thread:start()
    else
      direct = require("src.sound_player")
    end
  end
  if direct then direct.carryOut(order) else orders:push(order) end
end

-- The number of a piece of music that has ended since the last look, or nil
local function finished()
  if direct then return direct.finished() end
  return ended and ended:pop()
end

local function level(state, which) return (state.options and state.options[which] or 7) / 10 end

local function play(state, file, loud, pitch)
  local volume = loud * level(state, "sound")
  if volume > 0 then send({ order = "play", file = file, volume = volume, pitch = pitch }) end
end

-- Walking makes no sound, because any step gets tiresome over a whole day (Hans, 2026-12-25). Only
-- coming in from outdoors does: a couple of soft knocks on the floorboards, then quiet.
local wasInside, knocks, untilKnock = nil, 0, 0
local function feet(state, dt)
  local inside = map.isInside(player.feetTile())
  if inside and wasInside == false then knocks, untilKnock = data.floor.knocks, 0 end
  if not inside then knocks = 0 end
  wasInside = inside
  if knocks == 0 or player.action or player.animTime == 0 then return end
  untilKnock = untilKnock - dt
  if untilKnock <= 0 then
    play(state, "step_wood_" .. (knocks - 1) % data.floor.kinds + 1, data.floor.loud, 0.94 + dice:random() * 0.12)
    knocks, untilKnock = knocks - 1, data.floor.every
  end
end

local function work(state, dt)
  -- a new job: another action, or the same one begun again
  if player.action and (player.action ~= lastAction or player.actionTime < lastTime) then
    local a = data.actions[player.action]
    due = a and { a = a, left = a.at * (player.actionSlow or 1) } or nil
  end
  lastAction, lastTime = player.action, player.actionTime or 0
  if due then
    due.left = due.left - dt
    if due.left <= 0 then
      play(state, due.a.file, due.a.loud, 0.95 + dice:random() * 0.1)
      due = nil
    end
  end
end

-- How full a chorus is right now, 0 to 1: when = { starts, full, fading, gone }, in hours
-- from sunrise or sunset. Hours after midnight count on from the evening before.
local function fullness(c)
  local season = day.season()
  local much = c.seasons[season.key] or 0
  if c.lastPart and c.lastPart[season.key] and day.dayOfSeason(day.number) > calendar.partEnd(c.lastPart[season.key]) then much = 0 end
  local w, h = c.when, day.hour - season[c.from]
  if h < -12 then h = h + 24 end
  if much == 0 or h <= w[1] or h >= w[4] then return 0 end
  if h < w[2] then much = much * (h - w[1]) / (w[2] - w[1])
  elseif h > w[3] then much = much * (w[4] - h) / (w[4] - w[3]) end
  local today = weather.today
  if today.rain or today.snow then much = much * c.wet end
  return much
end

-- Tells a playing sound its volume, only when it has changed enough to hear (not 60 times a second)
local volumeOf = {}
local function setVolume(file, volume)
  volume = math.floor(volume * 200 + 0.5) / 200
  if volume ~= volumeOf[file] then
    volumeOf[file] = volume
    send({ order = "volume", file = file, volume = volume })
  end
end

-- A long loop that drifts towards how full it should be (want, 0 to 1), never jumping
local fullNow, looping = {}, {}      -- looping = the ones playing now
local function loop(state, dt, bed, want)
  local now = fullNow[bed.file] or 0
  now = now + math.max(-dt / 2, math.min(dt / 2, want - now))
  fullNow[bed.file] = now
  local volume = now * bed.loud * level(state, "sound")
  if volume > 0 and not looping[bed.file] then      -- (a file isn't loaded before its season)
    looping[bed.file], volumeOf[bed.file] = true, volume
    send({ order = "play", file = bed.file, volume = volume, loop = true })
  elseif volume <= 0 and looping[bed.file] then
    looping[bed.file] = nil
    send({ order = "stop", file = bed.file })
  elseif volume > 0 then
    setVolume(bed.file, volume)
  end
end

-- Rain on the farmhouse roof: a little while each wet morning
local rainDay, rainHeard = nil, 0
local function roofRain(state, dt)
  local r = data.roofRain
  if rainDay ~= day.number then rainDay, rainHeard = day.number, 0 end
  local place = map.regionAt(player.feetTile())
  local home = place == "house" or place == "house_up"
  local on = home and state.scene == "place" and weather.today.rain and day.hour < r["until"] and rainHeard < r.lasts and not cutscene.active
  if on then rainHeard = rainHeard + dt end
  loop(state, dt / 3, r, on and 1 or 0)        -- (a third of the usual speed: it comes and goes over 6 seconds)
end

local function air(state, dt, outdoors)
  local windy = weather.today.wind
  loop(state, dt, data.wind.calm, outdoors and not windy and 1 or 0)
  loop(state, dt, data.wind.windy, outdoors and windy and 1 or 0)
  for _, c in ipairs(data.choruses) do loop(state, dt, c, outdoors and fullness(c) or 0) end
  if not outdoors then return end
  local season = day.season().key
  for i, b in ipairs(data.birds) do
    wait[i] = (wait[i] or b.gap[1] * (0.3 + dice:random())) - dt
    if wait[i] <= 0 then
      wait[i] = b.gap[1] + dice:random() * (b.gap[2] - b.gap[1])
      if b.seasons[season] and day.hour >= b.hours[1] and day.hour < b.hours[2] then
        play(state, b.file, b.loud * (0.6 + 0.4 * dice:random()), 0.97 + dice:random() * 0.06)
      end
    end
  end
end

-- Music comes from a scene (its "music" step), or now and then on the farm with
-- long silences between. A scene's piece fades when the scene ends.
local fromScene, quiet = false, nil      -- quiet = seconds of silence left before the farm's next piece
local function between(range) return range[1] + dice:random() * (range[2] - range[1]) end

local piece = 0                          -- counts the pieces started, so an old one's end isn't taken for a new one's
local function start(state, file, scene)
  if music then send({ order = "stop", file = music }) end
  music, musicNow, fromScene, piece = file, 1, scene, piece + 1
  volumeOf[file] = data.music.loud * level(state, "music")
  send({ order = "play", file = file, kind = "stream", volume = volumeOf[file], tell = piece })
end

local sceneMusic                         -- the scene music already started, so it plays only once
local function tune(state, dt)
  local farmMusic = data.music.farm
  local want = cutscene.active and cutscene.music or nil
  if want and want ~= sceneMusic then start(state, want, true) end
  sceneMusic = want
  if music then
    if (fromScene and not want) or state.scene == "title" then musicNow = musicNow - dt / 4 end
    setVolume(music, math.max(0, musicNow) * data.music.loud * level(state, "music"))
    local over = finished() == piece
    if musicNow <= 0 or over then
      if not over then send({ order = "stop", file = music }) end
      music, quiet = nil, between(fromScene and farmMusic.first or farmMusic.gap)
    end
  elseif state.scene == "place" and not cutscene.active and map.regionAt(player.feetTile()) == "farm" then
    quiet = (quiet or between(farmMusic.first)) - dt
    if quiet <= 0 then start(state, farmMusic.file, false) end
  end
end

-- inBackground = the game is in the background: everything holds its breath
function sound.update(dt, state, inBackground)
  if not love.audio then return end
  if away ~= (inBackground or false) then
    away = inBackground or false
    send({ order = away and "pause" or "resume" })
  end
  if away then return end

  local playing = state.scene ~= "title"
  local col, row = player.feetTile()
  local outdoors = playing and not cutscene.coversWorld()
    and (state.scene == "overworld" or not map.isInside(col, row))
  tune(state, dt)
  air(state, dt, outdoors)
  roofRain(state, dt)
  if state.scene == "place" then
    work(state, dt)
    feet(state, dt)
  end

  local menu = state.menu or (state.scene == "title" and state.titlePage) or nil
  if menu ~= lastMenu or state.titleIndex ~= lastRow then
    if lastRow then play(state, data.menu.file, data.menu.loud) end
    lastMenu, lastRow = menu, state.titleIndex
  end
end

-- The game is closing: let the thread finish what it's doing and end
function sound.quit()
  if not thread then return end
  orders:push({ order = "quit" })
  thread:wait()
  thread = nil
end

return sound
