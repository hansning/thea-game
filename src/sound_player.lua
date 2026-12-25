-- src/sound_player.lua: the only part of the game that touches the sound card.
--
-- Telling the sound card anything can mean waiting for it. On the R36 the speed log showed the game
-- standing still for exactly 60, 120 or 180 ms at a time, which is what a queue of such waits looks
-- like. So src/sound.lua decides what should be heard and sends short orders (tables), and this carries
-- them out: in a thread of its own (src/sound_thread.lua), where waiting holds nothing up, or straight
-- away where there are no threads (the browser, and the tests). Loading a sound the first time happens
-- here too.
--
-- The orders:
--   { order = "play", file =, kind =, volume =, pitch =, loop =, tell = }   from the start, even if it's playing already
--       tell = a number that comes back from finished() once the piece has ended (music)
--   { order = "volume", file =, volume = }
--   { order = "stop", file = }
--   { order = "pause" } and { order = "resume" }                    everything at once
local soundPlayer = {}

local sources = {}          -- the loaded sounds, by file name (false = couldn't be loaded)
local held = nil            -- what was playing when the game went to the background
local tellFile, tell        -- the piece to report on, and its number

-- Short sounds stay in memory; long music (kind = "stream") is read from the file bit by bit.
local function get(file, kind)
  if sources[file] == nil then
    local ok, s = pcall(love.audio.newSource, "assets/sounds/" .. file .. ".ogg", kind or "static")
    sources[file] = ok and s or false
  end
  return sources[file]
end

local orders = {}

function orders.play(o)
  local s = get(o.file, o.kind)
  if o.tell then tellFile, tell = o.file, o.tell end
  if not s then return end
  if s:isPlaying() then s:stop() end               -- (stopping a silent one would be a wait for nothing)
  s:setVolume(o.volume)
  s:setPitch(o.pitch or 1)
  s:setLooping(o.loop or false)
  s:play()
end

function orders.volume(o)
  local s = sources[o.file]
  if s then s:setVolume(o.volume) end
end

function orders.stop(o)
  local s = sources[o.file]
  if s then s:stop() end
  if o.file == tellFile then tellFile, tell = nil, nil end      -- (it was told to stop: no need to say so)
end

function orders.pause() held = held or love.audio.pause() end

function orders.resume()
  if held then love.audio.play(held) end
  held = nil
end

function soundPlayer.carryOut(o) orders[o.order](o) end

-- The number of the piece that has just ended, once, or nil. (A paused piece hasn't ended.)
function soundPlayer.finished()
  if not tell or held then return nil end
  local s = sources[tellFile]
  if s and s:isPlaying() then return nil end
  local number = tell
  tellFile, tell = nil, nil
  return number
end

return soundPlayer
