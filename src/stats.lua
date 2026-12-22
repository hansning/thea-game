-- src/stats.lua: Thea's own stats, levels and skills (numbers: data/stats.lua).
--
-- main.lua reports each job with stats.event("mow"). Enough of them make a
-- level, and each level gives a point to put into a stat (journal, Skills).
-- Skills are never saved: they follow from the stats, so ask
-- stats.has("base.tinkerer").

local data = require("data.stats")
local farming = require("data.farming")
local testing = require("data.testing")

local stats = {}

stats.say = function(text) end      -- main.lua fills this in: a line for Thea to say

local skillById, jobById = {}, {}
local fresh = {}                    -- skills learned since the journal was opened
for _, s in ipairs(data.skills) do skillById[s.id] = s end
for _, j in ipairs(data.jobs) do jobById[j.id] = j end

-- job = her old job's ID, or nil (testing mode's quick start, older saves)
function stats.newGame(job)
  stats.xp, stats.today = 0, 0       -- experience ever, and since this morning
  stats.points = testing.on and data.testingPoints or data.startPoints
  stats.job = jobById[job or ""] and job or nil
  stats.values, fresh = {}, {}
  for _, s in ipairs(data.stats) do
    stats.values[s.id] = stats.job and jobById[job].start[s.id] or 0
  end
end

function stats.jobName() return stats.job and jobById[stats.job].name end
function stats.value(id) return stats.values[id] or 0 end

-- ------------------------------------------------------------ levels
-- The level this much experience makes, how far into the next one it is, and
-- what the next one costs (nil at the top)
function stats.levelOf(xp)
  local level = 0
  while level < data.maxLevel do
    local cost = data.levelBase + data.levelStep * (level + 1)
    if xp < cost then return level, xp, cost end
    xp, level = xp - cost, level + 1
  end
  return level, 0, nil
end
function stats.level() return (stats.levelOf(stats.xp)) end

-- Thea did a job (a kind from quests.event, or "chop", "clear"...)
function stats.event(kind)
  local gain = data.xp[kind] or 1
  local before = stats.level()
  local full = math.min(gain, math.max(0, data.dailyFull - stats.today))
  stats.today = stats.today + gain
  stats.xp = stats.xp + full + (gain - full) * data.dailyAfter
  local gained = stats.level() - before
  if gained > 0 then
    stats.points = stats.points + gained
    stats.say("I'm getting better at this! I have " .. (stats.points == 1 and "a point" or stats.points .. " points")
      .. " to put into something. (Start, Skills)")
  end
end
function stats.newDay() stats.today = 0 end

-- ------------------------------------------------------------ skills
local function met(skill)
  if testing.on and skill.id=="base.good_neighbours" then return true end
  for id, n in pairs(skill.needs) do if stats.value(id) < n then return false end end
  return true
end
function stats.has(id) return met(skillById[id]) end
function stats.skill(id) return skillById[id] end

-- What a skill takes, in words: "Empathy 4 and Observation 3"
function stats.needsText(skill)
  local words = {}
  for _, s in ipairs(data.stats) do
    if skill.needs[s.id] then words[#words + 1] = s.name .. " " .. skill.needs[s.id] end
  end
  return table.concat(words, " and ")
end

-- Put a point into a stat. Returns true if it worked.
function stats.add(id)
  if stats.points < 1 or stats.value(id) >= data.max then return false end
  local had = {}
  for _, s in ipairs(data.skills) do had[s.id] = met(s) end
  stats.points = stats.points - 1
  stats.values[id] = stats.value(id) + 1
  for _, s in ipairs(data.skills) do
    if met(s) and not had[s.id] then fresh[#fresh + 1] = s end
  end
  return true
end

-- The journal closes: say what she just learned (one line, however many)
function stats.announce()
  if #fresh == 1 then stats.say(fresh[1].name .. "! " .. fresh[1].learned)
  elseif #fresh > 1 then
    local names = {}
    for i, s in ipairs(fresh) do names[i] = s.name end
    local last = table.remove(names)
    stats.say("I've learned " .. table.concat(names, ", ") .. " and " .. last .. "!")
  end
  fresh = {}
end

-- ------------------------------------------------------------ what they change
function stats.energyMax() return farming.energyMax + data.energyPerEndurance * stats.value("endurance") end
function stats.energyCost(n) return n * (1 - data.savedPerStrength * stats.value("strength")) end
function stats.wakeHour()
  return farming.dayStartHour - (stats.has("base.early_riser") and 1 or 0)
end
-- What the shops in town ask (prices can be quarters, like the stand's)
function stats.shopPrice(price)
  if not stats.has("base.haggler") then return price end
  return math.floor(price * (1 - data.haggle) * 4 + 0.5) / 4
end

-- ------------------------------------------------------------ saving
function stats.saveData()
  return { xp = stats.xp, today = stats.today, points = stats.points, job = stats.job, values = stats.values }
end
-- saved is nil for saves from before stats: no old job, and the free points to spend
function stats.loadData(saved)
  stats.newGame()
  if not saved then return end
  stats.xp, stats.today = saved.xp or 0, saved.today or 0
  stats.points = saved.points or 0
  stats.job = jobById[saved.job or ""] and saved.job or nil
  for _, s in ipairs(data.stats) do
    stats.values[s.id] = math.min(data.max, saved.values and saved.values[s.id] or 0)
  end
end

stats.newGame()
return stats
