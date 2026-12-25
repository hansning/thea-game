-- tests/calendar.lua: the five-day week, the eight months, older saves and the
-- weekend's visitors. Run from the repo folder with:  luajit tests/calendar.lua
love = { graphics = {} }
math.randomseed(7)
local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end
local calendar = require("data.calendar")
local day = require("src.day")
local M, S, Y = calendar.daysPerMonth, calendar.daysPerSeason, calendar.daysPerYear

-- 1. The settings fit together
check(#calendar.weekdays == 5 and #calendar.months == 8 and Y == 8 * M and S == 2 * M, "5-day weeks, 8 months, 2 to a season")
check(M % #calendar.weekdays == 0, "every month starts on a Onesday")
check(calendar.partStart(1) == 1 and calendar.partEnd(calendar.parts) == S, "ten parts fill a season")
for p = 1, calendar.parts - 1 do check(calendar.partEnd(p) + 1 == calendar.partStart(p + 1), "part " .. p .. " meets the next") end

-- 2. A new farm starts in spring; the year itself starts in winter
day.number, day.shift = 1, 0
check(day.weekdayName() == "Onesday" and day.monthName() == calendar.months[3] and day.dayOfMonth() == 1 and day.year() == 1
  and day.season().key == "spring", "the farm starts on " .. day.dateText())
check(day.dateText(true) == "Onesday, Mudpril 1, Spring", "the date says the season too")
local markets, seen = 0, {}
for n = 1, Y do
  day.number = n
  seen[day.monthName()] = day.season().key
  if require("src.farmers_market").isMarketDay(n) then markets = markets + 1 end
end
for i, key in ipairs({ "winter", "winter", "spring", "spring", "summer", "summer", "autumn", "autumn" }) do
  check(seen[calendar.months[i]] == key, calendar.months[i] .. " is in " .. key)
end
check(day.weekdayName(3 * S) == "Fivesday" and day.year(3 * S) == 1 and day.season().key == "winter", "autumn ends year 1")
check(day.year(3 * S + 1) == 2 and day.monthName(3 * S + 1) == calendar.months[1] and day.dayOfMonth(3 * S + 1) == 1,
  "then winter opens year 2")
check(markets == 3 * S / 5, markets .. " markets a year, none in winter")

-- 3. Older farms (10-day seasons from spring) keep their day numbers and season
for _, t in ipairs({ { 1, "spring", 1, 1 }, { 6, "spring", 16, 1 }, { 25, "autumn", 13, 1 }, { 40, "winter", 28, 2 }, { 41, "spring", 1, 2 } }) do
  day.loadData(t[1], nil)
  check(day.number == t[1] and day.season().key == t[2] and day.dayOfSeason() == t[3] and day.year() == t[4],
    "old day " .. t[1] .. " is now " .. day.dateText() .. ", year " .. day.year())
end
-- a save from this version comes back on the same date
day.loadData(25, nil)
local before, saved = day.dateText(), day.saveData()
day.shift = 0
day.loadData(25, saved)
check(day.dateText() == before, "saved and loaded: still " .. before)
-- if months are ever made another length, a farm stays in its year and season
day.loadData(201, { daysPerSeason = 40, shift = 0 })
check(day.year() == 2 and day.season().key == "summer" and day.dayOfSeason() == 1, "another month length keeps the year and season")
-- crops in older farms stay as far along as they were
local farm, crops = require("src.farm"), require("data.crops")
farm.setup()
local plot
for _, p in ipairs(farm.plots) do if p.field and not p.blocked then plot = p; break end end
for _, t in ipairs({ { 1, 1 }, { 0.5, 0.5 } }) do
  local old = { plots = { { col = plot.col, row = plot.row, soil = "bed", crop = "base.bok_choy", growth = 15 * 40 * t[1] } } }
  farm.loadData(old, false, 16)
  local q = farm.plotAt(plot.col, plot.row)
  check(math.abs(q.growth / crops["base.bok_choy"].growTime - t[2]) < 0.001, "an older crop stays " .. t[2] * 100 .. "% grown")
end
farm.setup()
day.number, day.shift = 1, 0

-- 4. Visitors: only on Fivesday, fewer in winter and rain, on open ground
local crowd = require("src.town_crowd")
local data = require("data.town_crowd")
local map = require("src.map")
check(#crowd.plan(4, false, false) == 0, "no visitors on Foursday")
check(#crowd.plan(5, true, false) == data.count, data.count .. " visitors on Fivesday")
check(#crowd.plan(5, true, true) < data.count and #crowd.plan(3 * S + 5, false, false) == data.winter, "fewer in rain and winter")
local villagers = require("src.villagers")
for _, list in ipairs({ data.market, data.shops, require("data.farmers_market").comeFrom }) do
  for _, s in ipairs(list) do
    check(not map.isSolid((s[1] - 0.5) * map.TILE, (map.regions.village.first - 1 + s[2] - 0.5) * map.TILE),
      "spot " .. s[1] .. "," .. s[2] .. " is open")
  end
end
-- a whole Fivesday, with Thea stepping out to a shop at noon
day.number = 5
local most, moved, fps = 0, 0, 20
local seconds = require("data.farming").secondsPerHour
for frame = 0, 15 * seconds * fps do
  local hour = 6 + frame / (seconds * fps)
  villagers.update(1 / fps, hour)
  crowd.update(1 / fps, hour, not (hour > 12 and hour < 12.5), true, false)
  most = math.max(most, #crowd.list)
  for _, p in ipairs(crowd.list) do
    if p.moving then moved = moved + 1
    elseif p.goal then assert(not map.isSolid(p.x, p.y), p.id .. " stopped inside something") end
  end
  if hour > 12 and hour < 12.5 then assert(#crowd.list == 0) end
end
check(most == data.count and moved > 0, "all " .. most .. " are in town at once, and they walk about")
check(#crowd.list == 0, "everyone has gone home by 9 PM")
day.number = 6
crowd.update(1 / fps, 12, true, false, false)
check(#crowd.list == 0, "quiet again on Onesday")
-- "Change season" in the testing menu: only the date jumps on
day.number, day.shift = 3, 0
local weekday, seen = day.weekday(), {}
for _ = 1, 4 do
  day.skipSeason()
  seen[#seen + 1] = day.season().key
  assert(day.number == 3 and day.weekday() == weekday and day.dayOfSeason() == 3)
end
check(table.concat(seen, " ") == "summer autumn winter spring", "changing season goes round the year")
day.shift = 0
print("All calendar checks passed.")
