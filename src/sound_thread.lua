-- src/sound_thread.lua: runs src/sound_player.lua beside the game, on another core of the chip.
-- A thread is a little Lua program of its own: it shares nothing with the game except two channels,
-- the orders coming in and the numbers of finished pieces going out. Started by src/sound.lua.
require("love.audio")
require("love.sound")
require("love.timer")
require("love.filesystem")
local soundPlayer = require("src.sound_player")

local orders, ended = love.thread.getChannel("sound orders"), love.thread.getChannel("sound ended")
local LOOK_EVERY = 0.25       -- seconds: how often it looks if the music has ended
local TELL_EVERY = 30         -- seconds between lines in the log
local LONG = 0.02             -- seconds: an order that takes longer is worth a line

-- For the speed log (src/slow_log.lua): how long the sound card kept us waiting. None of it slows the game now.
--   SOUND 12 orders over 20 ms, worst 118 ms (play water)
local count, worst, worstWhat, toldAt = 0, 0, nil, love.timer.getTime()
local function note(o, took)
  if took > LONG then
    count = count + 1
    if took > worst then worst, worstWhat = took, o.order .. " " .. (o.file or "") end
  end
  if count > 0 and love.timer.getTime() - toldAt > TELL_EVERY then
    print(string.format("SOUND %d orders over %d ms, worst %d ms (%s)", count, LONG * 1000, worst * 1000, worstWhat))
    count, worst, toldAt = 0, 0, love.timer.getTime()
  end
end

while true do
  local o = orders:demand(LOOK_EVERY)
  if o then
    if o.order == "quit" then break end
    local began = love.timer.getTime()
    pcall(soundPlayer.carryOut, o)                 -- (trouble with a sound must never stop the game)
    note(o, love.timer.getTime() - began)
  end
  local ok, number = pcall(soundPlayer.finished)
  if ok and number then ended:push(number) end
end
