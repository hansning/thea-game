-- src/opening.lua: the first half hour of a new game (Hans, 2026-12-24).
--
-- Three gentle things keep a new player with the first tasks:
--   1. Thoughts: Thea thinks of the next step when it begins, and again if
--      nothing gets done for a while.
--   2. The gate: until the tutorial tasks are done she turns back at the gap
--      in the top fence, remembering something Mum or Dad used to say.
--   3. The clock runs slower, so the first tasks fit in one morning.
-- The words and numbers are in data/opening.lua.
--
-- Only games started from the beginning get the gate (opening.on, saved as
-- "opening"): older saves and testing mode never do. And it can't trap
-- anyone: if she runs out of seeds she finds a packet, if she's worn out she
-- thinks of bed, and after a few days it opens by itself.

local quests = require("src.quests")
local data = require("data.opening")

local opening = { on = false }

local lastStep, lastDone      -- the step on her mind, and how much of it was done
local idle, turn = 0, 1       -- seconds since something got done, and how often she's thought of it
local wallTimer = 0           -- a short pause before she says it again at the gate

local sinceLook = 0           -- seconds since update last looked

local seen = {}               -- the parts of the farm she has been to (8 x 8 tiles each)
local function forget() lastStep, lastDone, idle, turn, wallTimer, seen = nil, nil, 0, 1, 0, {} end

function opening.start() opening.on = true; forget() end
function opening.stop() opening.on = false; forget() end

-- today = day number. Does she turn back at the gate?
function opening.holding(today)
  return opening.on and today < data.openDay
end

function opening.clock(today) return opening.holding(today) and data.clock or 1 end

-- The step on her mind: its entry in data/opening.lua and how much is done,
-- or nil when none of these tasks is going on
function opening.current()
  for i, t in ipairs(data.thoughts) do
    local n, max = quests.progress(t.task, t.kind)
    if n and n < max and n >= (t.from or 0) then return t, n, i end
  end
end

-- What she thinks about it right now. ctx = what's going on:
--   carries(tool ID), tired(energy cost name), seeds (how many), water, region, late
-- which = how many times she has thought of it
function opening.thought(ctx, which)
  local t = opening.current()
  if not t or (t.at and t.at ~= ctx.region) or (t.day and ctx.late) then return nil end
  if t.people then
    for _, p in ipairs(t.people) do
      if not quests.counted(t.task, t.kind, p[1]) then return p[2] end
    end
    return nil
  end
  if t.cost and ctx.tired(t.cost) then return data.tired end
  if t.needs and not ctx.carries(t.needs) then return t.fetch end
  if t.kind == "water" and ctx.water <= 0 then return data.empty end
  if t.explore and which == 1 and ctx.tins then return t.explore end
  return t.say[(which - 1) % #t.say + 1]
end

-- At the gate: what she remembers
function opening.wall()
  local t, n = opening.current()
  if not t or not t.wall then return data.wait end
  return n > 0 and t.wallAfter or t.wall
end

-- She walked up to the gap in the fence. Returns the words, or nil while
-- she's only just said them.
function opening.bump()
  if wallTimer > 0 then return nil end
  wallTimer = 6
  idle = 0
  return opening.wall()
end

-- Every frame she's free to walk about. context() = what's going on (see
-- opening.thought); quiet = nothing else is being said.
-- Returns a line for her to think, or nil; and an item to put in her bag.
function opening.update(dt, context, quiet)
  wallTimer = math.max(0, wallTimer - dt)
  sinceLook = sinceLook + dt
  if sinceLook < 0.5 then return nil end       -- (twice a second is plenty, and costs next to nothing)
  dt, sinceLook = sinceLook, 0
  local t, n, i = opening.current()
  if not t then lastStep = nil return nil end
  if i ~= lastStep then
    -- (a step that starts with a scene has just been talked about: wait a while)
    lastStep, lastDone, idle, turn = i, n, 0, t.quiet and 2 or 1
  elseif n ~= lastDone then
    lastDone, idle, turn = n, 0, 2
  end
  if not quiet then return nil end
  local ctx = context()
  -- the short lessons about the menus, each once (data/opening.lua "lessons")
  for _, l in ipairs(opening.on and ctx.had and data.lessons or {}) do
    local st = quests.status[l.task]
    if st and not ctx.had[l.once] and l.region == ctx.region
        and (l.done and st.state == "done" or not l.done and l.task == t.task and n >= l.from) then
      idle = 0
      return l.say, l
    end
  end
  if opening.on and ctx.cityClothes and (quests.progress(data.clothes.task, data.clothes.kind) or 0) >= data.clothes.from then
    idle = 0
    return data.clothes.wish, { once = "clothes" }
  end
  if opening.on and t.kind == "plant" and ctx.seeds <= 0 then
    idle = 0
    return data.spareSeeds.say, data.spareSeeds
  end
  idle = idle + dt
  if idle < data.gaps[math.min(turn, #data.gaps)] then return nil end
  local text = opening.thought(ctx, turn)
  idle, turn = 0, turn + 1
  return text
end

-- Is Marguerite's bread still on the kitchen counter? (a new game, until it's
-- taken or the first night is over)
function opening.breadOut()
  local finds = require("src.farm").finds
  if not finds or (finds.thought and finds.thought.lunch) then return false end
  local st = quests.status["base.q_first_night"]
  return quests.status["base.q_home"] ~= nil and not (st and st.state == "done")
end

-- She's walking about the farm. New ground holds back the reminders: someone
-- looking around happily shouldn't be nagged about the next job. (The first
-- thought about a new step still comes.)
function opening.explore(col, row)
  local key = math.floor(row / 8) * 4096 + math.floor(col / 8)
  if seen[key] then return end
  seen[key] = true
  if turn > 1 then idle = 0 end
end

-- A box in the house has been sorted. Do Dad's old overalls lie at the bottom?
-- sorted = boxes done so far, owned = the clothes she has. Returns the words, or nil.
function opening.clothesIn(sorted, owned)
  local c = data.clothes
  if sorted <= c.boxes or owned[c.item] then return nil end
  owned[c.item] = true
  return c.found
end

-- Has she just come across the animal waiting at the porch? pet = it (src/critters.lua), or nil.
-- Returns what she says to it, the first time only.
function opening.meet(pet, x, y, had)
  if not pet or had.pet or (pet.x - x) ^ 2 + (pet.y - y) ^ 2 > data.meet.near ^ 2 then return nil end
  had.pet = true
  return data.meet[pet.id]
end

-- She has put something on at the mirror. Returns what Mum's apron or Dad's overalls
-- bring back, the first time only. had = the memories she's had (farm.finds.thought).
function opening.worn(id, had)
  if id == data.clothes.item and not had.overalls then
    had.overalls = true
    return data.clothes.worn
  end
  if id ~= data.apron.item or had.apron then return nil end
  had.apron = true
  local st = quests.status[data.apron.before]
  return st and st.state == "done" and data.apron.after or data.apron.say
end

-- A scene is about to play (data/cutscenes.lua). The one that sends her to
-- the Wick opens the gate; late in the day another one plays instead.
function opening.scene(task, name, hour)
  if task == data.gate then opening.on = false end
  return hour >= data.lateHour and data.late[name] or name
end

-- Saving: true while the opening is still going on; older saves have nothing
function opening.saveData() return opening.on or nil end
function opening.loadData(saved)
  forget()
  opening.on = saved == true and quests.status[data.gate] == nil
end

return opening
