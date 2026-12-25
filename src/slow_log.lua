-- src/slow_log.lua: notes slow moments in the game's log (Hans, 2026-12-24).
-- On for every game while Hans tries the game on the R36, real saves too
-- (ALWAYS below; false = only in testing mode). On the handheld everything the game prints goes to
-- ports/thea/log.txt on the SD card, so after a play the log says where the
-- game slowed down and what it was busy with. main.lua calls slowLog.frame()
-- at the end of each frame.
--   SLOW farm tile 34,36: 4 slow frames, worst 140 ms (rules 3, drawing 90, waiting 47), 80 batches, 41 MB, painting ground (ahead)
--   LUA LuaJIT 2.1 arm64, fast mode on
--   SPEED farm: 38 fps over 30 s, 5 slow frames
-- "waiting" is the graphics chip and the screen: if it's the big one, the
-- game's own work isn't what's slow.
local slowLog = {}

local SLOW = 0.066            -- seconds: a frame longer than this (15 fps) is slow
local LINE_EVERY = 1          -- at most one SLOW line a second (they're added up)
local SUMMARY_EVERY = 30
local ALWAYS = true
local testing = require("data.testing")

local last                                        -- when the last frame ended
local slow, worst = 0, nil                        -- slow frames since the last line, and the worst of them
local lineAt = 0
local sumAt, frames, slowSum, sumPlace = nil, 0, 0, nil

local function say(text)
  print(text)
  io.stdout:flush()                               -- (so it's in the file even if the game is quit at once)
end

-- place = the name of where Thea is; col, row = her tile; update and draw =
-- the game's own work this frame, in seconds; busy = what it was doing, or nil
function slowLog.frame(place, col, row, update, draw, busy)
  if not (ALWAYS or testing.on) then return end
  local now = love.timer.getTime()
  if not last then                                -- once: can this machine run Lua the fast way (LuaJIT's compiler)?
    say("LUA " .. (type(jit) == "table" and jit.version .. " " .. jit.arch .. ", fast mode " .. (jit.status() and "on" or "off") or _VERSION))
  end
  local took = last and now - last or 0
  last = now
  if sumPlace ~= place or not sumAt or now - sumAt > SUMMARY_EVERY then
    if sumAt and now - sumAt > 5 then
      say(string.format("SPEED %s: %d fps over %d s, %d slow frames", sumPlace, frames / (now - sumAt) + 0.5, now - sumAt, slowSum))
    end
    sumAt, frames, slowSum, sumPlace = now, 0, 0, place
  end
  frames = frames + 1
  if took > SLOW and took < 5 then                -- (longer: the game was in the background)
    slow, slowSum = slow + 1, slowSum + 1
    if not worst or took > worst.took then
      worst = { took = took, place = place, col = col, row = row, update = update, draw = draw, busy = busy,
                batches = love.graphics.getStats().drawcalls }
    end
  end
  if worst and now - lineAt > LINE_EVERY then
    local w = worst
    say(string.format("SLOW %s tile %d,%d: %d slow frame%s, worst %d ms (rules %d, drawing %d, waiting %d), %d batches, %d MB%s",
      w.place, w.col, w.row, slow, slow == 1 and "" or "s", w.took * 1000, w.update * 1000, w.draw * 1000,
      math.max(0, w.took - w.update - w.draw) * 1000, w.batches, collectgarbage("count") / 1024, w.busy and ", " .. w.busy or ""))
    slow, worst, lineAt = 0, nil, now
  end
end

return slowLog
