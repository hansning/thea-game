-- src/journal.lua: Thea's journal (Start). What she knows, rather than what
-- she carries (that's the backpack, src/backpack.lua, on X).
-- It's a book with five pages, chosen with L / R:
--   To do    - Thea's tasks (src/quests.lua): what's asked of her, and what's done
--   Calendar - this season's days, the weather, and who's out and about
--   Wildlife - the animals she's met and how much they trust her, and bugs netted
--   People   - the villagers and how well she knows them, and the farm in numbers
--   Notes    - the last things that happened (the lines shown at the bottom)
-- B or Start closes it. On the calendar page, Y twice starts a brand-new farm.
-- The game waits while it's open. Nothing here is saved: every page is
-- worked out fresh from the rest of the game.
-- (Drawn from plain shapes for now; ChatGPT may paint a proper book later.)

local screen = require("src.screen")
local palette = require("data.palette")
local calendar = require("data.calendar")
local animals = require("data.animals")
local insectKinds = require("data.insects")
local day = require("src.day")
local weather = require("src.weather")
local insects = require("src.insects")
local hud = require("src.hud")
local critters = require("src.critters")
local catching = require("src.catching")
local villagers = require("src.villagers")
local villagerData = require("data.villagers")
local market = require("src.market")
local farm = require("src.farm")
local quests = require("src.quests")

local journal = {}

local PAGES = { "To do", "Calendar", "Wildlife", "People", "Notes" }
local wipeAsked = false   -- true after the first Y press on the calendar page

-- The book: two pages side by side, in screen pixels
local BX, BY, BW, BH = 36, 70, screen.W - 72, 590
local PAGE_W = BW / 2 - 40
local LEFT_X, RIGHT_X = BX + 26, BX + BW / 2 + 14
local TOP = BY + 30

-- The notes page: the last things Thea was told (main.lua calls journal.note)
journal.notes = {}
local MAX_NOTES = 14
function journal.note(text, when)
  if text == "" or (journal.notes[1] and journal.notes[1].text == text) then return end
  table.insert(journal.notes, 1, { text = text, when = when })
  journal.notes[MAX_NOTES + 1] = nil
end

-- ------------------------------------------------------------ buttons
-- ctx (from main.lua) has onNewFarm()
function journal.update(state, input, ctx)
  if input.wasPressed("back") or input.wasPressed("journal") then
    state.menu, wipeAsked = nil, false
    return
  end
  local page = state.journalPage or 1
  if input.wasPressed("prevPage") then page = (page - 2) % #PAGES + 1; wipeAsked = false end
  if input.wasPressed("nextPage") then page = page % #PAGES + 1; wipeAsked = false end
  state.journalPage = page
  if PAGES[page] == "Calendar" and input.wasPressed("newFarm") then
    if wipeAsked then wipeAsked = false; ctx.onNewFarm() else wipeAsked = true end
  end
end

-- ------------------------------------------------------------ drawing helpers
local function ink(name, alpha) love.graphics.setColor(palette.get(name or "ink", alpha)) end

local function heading(text, x, y)
  love.graphics.setFont(hud.font)
  ink("bark")
  love.graphics.print(text, x, y)
  ink("wheat_dark")
  love.graphics.rectangle("fill", x, y + 30, hud.font:getWidth(text), 2)
  return y + 42
end

-- A paragraph in small writing; returns the y below it
local function para(text, x, y, colour)
  love.graphics.setFont(hud.smallFont)
  ink(colour or "ink")
  love.graphics.printf(text, x, y, PAGE_W)
  local _, lines = hud.smallFont:getWrap(text, PAGE_W)
  return y + #lines * hud.smallFont:getHeight() + 6
end

-- n out of max little hearts (trust, friendship)
local function hearts(n, max, x, y)
  for i = 1, max do
    ink(i <= n and "apple" or "limestone")
    local hx = x + (i - 1) * 16
    love.graphics.circle("fill", hx + 4, y + 4, 4)
    love.graphics.circle("fill", hx + 10, y + 4, 4)
    love.graphics.polygon("fill", hx, y + 5, hx + 14, y + 5, hx + 7, y + 13)
  end
end

local function drawBook(state)
  love.graphics.setColor(palette.get("ink", 0.7))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  -- the bookmarks (one per page) peek out above the cover
  love.graphics.setFont(hud.smallFont)
  local tabW = 104
  for i, name in ipairs(PAGES) do
    local x = BX + 60 + (i - 1) * (tabW + 12)
    local on = i == (state.journalPage or 1)
    ink(on and "barn_red" or "barn_dark")
    love.graphics.rectangle("fill", x, BY - (on and 44 or 34), tabW, 60, 8)
    ink(on and "cream" or "limestone")
    love.graphics.printf(name, x, BY - (on and 36 or 28), tabW, "center")
  end
  ink("fence_light")
  love.graphics.print("L", BX + 34, BY - 26)
  love.graphics.print("R", BX + 60 + #PAGES * (tabW + 12), BY - 26)
  -- the cover, then the two paper pages and the spine
  ink("barn_dark")
  love.graphics.rectangle("fill", BX - 10, BY - 10, BW + 20, BH + 20, 16)
  ink("cream")
  love.graphics.rectangle("fill", BX, BY, BW / 2 - 2, BH, 8)
  love.graphics.rectangle("fill", BX + BW / 2 + 2, BY, BW / 2 - 2, BH, 8)
  ink("sand_light")
  love.graphics.rectangle("fill", BX + BW / 2 - 16, BY, 32, BH)   -- shade toward the spine
  ink("limestone")
  love.graphics.rectangle("fill", BX + BW / 2 - 1, BY, 2, BH)
end

-- ------------------------------------------------------------ the pages
local function calendarPage()
  local season = day.season()
  local y = heading(season.name .. ", year " .. day.year(), LEFT_X, TOP)
  local left = calendar.daysPerSeason - day.dayOfSeason()
  local nextSeason = day.seasonOf(day.number + left + 1).name
  y = para(left == 0 and (nextSeason .. " starts tomorrow.") or (nextSeason .. " in " .. left .. " days."), LEFT_X, y, "bark")

  -- the days of this season: past days show their weather, today is
  -- circled, and the next two days show the forecast
  local first = day.number - day.dayOfSeason() + 1
  local cell, gap = 50, 6
  for i = 0, calendar.daysPerSeason - 1 do
    local n = first + i
    local cx = LEFT_X + (i % 5) * (cell + gap)
    local cy = y + 6 + math.floor(i / 5) * (cell + gap + 16)
    ink(n == day.number and "wheat_light" or "sand_light")
    love.graphics.rectangle("fill", cx, cy, cell, cell, 6)
    ink(n == day.number and "barn_red" or "limestone")
    love.graphics.setLineWidth(n == day.number and 3 or 1)
    love.graphics.rectangle("line", cx, cy, cell, cell, 6)
    love.graphics.setFont(hud.smallFont)
    ink("ink", n > day.number and 0.5 or 1)
    love.graphics.print(tostring(i + 1), cx + 4, cy + 2)
    if n <= day.number + 2 then
      local wx = weather.forDay(n)
      hud.weatherIcon(wx.icon, cx + cell / 2 + 6, cy + cell / 2 + 6, 12)
      if n == day.number then
        ink("bark")
        love.graphics.printf(wx.name, cx - 10, cy + cell, cell + 20, "center")
      end
    end
  end
  y = y + 2 * (cell + gap + 16) + 4
  y = para("The next two days show the forecast.", LEFT_X, y, "driftwood")
  if season.frozen then y = para("The ground is frozen: crops rest until spring.", LEFT_X, y, "lake_dark") end
  if wipeAsked then
    para("Start a brand-new farm? This farm will be gone. Y again: yes. B: no.", LEFT_X, BY + BH - 70, "barn_red")
  else
    para("Y twice: start a brand-new farm", LEFT_X, BY + BH - 40, "driftwood")
  end

  -- right page: who's about this season, and when
  y = heading("Out and about this " .. season.name:lower(), RIGHT_X, TOP)
  local lines = {}
  for _, def in ipairs(insects.thisSeason()) do table.insert(lines, def.name .. ": " .. def.about .. ".") end
  local r = animals["base.raccoon"]
  table.insert(lines, r.name .. ": comes at night, at most once. Stays in its den on snowy or frosty nights.")
  if #lines == 1 and season.frozen then
    table.insert(lines, 1, "No insects: they're sleeping through the winter.")
  end
  for _, text in ipairs(lines) do y = para("- " .. text, RIGHT_X, y) end
end

-- What the journal says about how an animal and Thea get on
local function animalStatus(a)
  if a.tame then return "Tame. " .. (a.def.tameNote or a.def.about or "") end
  if a.resident then return "Lives on the farm now, still wild." end
  if a.trust > 0 then return "Getting used to you." end
  return a.def.shy and "Shy: runs if you walk up. Stand still and it may come to you."
    or "Wild. Offer food to win its trust."
end

local function wildlifePage()
  local y = heading("Animals", LEFT_X, TOP)
  for _, a in ipairs(critters.list) do
    love.graphics.setFont(hud.font)
    ink("ink")
    love.graphics.print(a.def.name, LEFT_X, y)
    if not a.tame then hearts(a.trust, a.def.trustNeeded, LEFT_X + PAGE_W - a.def.trustNeeded * 16, y + 8) end
    y = para(animalStatus(a), LEFT_X, y + 30, "bark")
    if a.tame and a.def.job and a.def.training then
      local training = a.def.training
      local skill = a.skill or 0
      local lessons = a.lessons or 0
      y = para("Training: " .. skill .. " / " .. training.maxSkill
        .. "  ·  " .. lessons .. " / " .. training.lessonsPerLevel, LEFT_X, y, "bark")
    end
    y = y + 6
  end
  love.graphics.setFont(hud.font)
  ink("ink")
  love.graphics.print("Raccoon", LEFT_X, y)
  para("Raids crops at night. Scarecrows, a guard fox, or the crate keep it off.", LEFT_X, y + 30, "bark")

  y = heading("Insects netted", RIGHT_X, TOP)
  local ids = {}
  for id in pairs(insectKinds) do table.insert(ids, id) end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local def, n = insectKinds[id], catching.bugs[id] or 0
    love.graphics.setFont(hud.font)
    ink(n > 0 and "ink" or "limestone")
    love.graphics.print(n > 0 and def.name or "? ? ?", RIGHT_X, y)
    love.graphics.setFont(hud.smallFont)
    love.graphics.printf(n > 0 and ("x" .. n) or "", RIGHT_X, y + 6, PAGE_W, "right")
    y = para(n > 0 and def.caught or ("Not netted yet. Look for them: " .. def.about .. "."), RIGHT_X, y + 30, "bark") + 6
  end
end

local function peoplePage()
  local y = heading("People", LEFT_X, TOP)
  local anyone = false
  for _, v in ipairs(villagers.list) do
   if not v.def.townsfolk then           -- (townsfolk aren't friends to keep track of)
    local met = v.friendship > 0
    anyone = anyone or met
    love.graphics.setFont(hud.font)
    ink(met and "ink" or "limestone")
    love.graphics.print(met and v.def.name or "Someone in the village", LEFT_X, y)
    if met then
      love.graphics.setFont(hud.smallFont)
      ink("bark")
      love.graphics.printf(villagers.levelName(v), LEFT_X, y + 6, PAGE_W, "right")
    end
    hearts(math.min(v.friendship, villagerData.friends), villagerData.friends, LEFT_X, y + 32)
    y = para(met and v.def.about or "Not met yet.", LEFT_X, y + 50, "bark") + 6
   end
  end
  if not anyone then para("Say hello in the village. A chat a day makes friends.", LEFT_X, y, "driftwood") end

  -- right page: the farm in numbers (a little business notebook)
  y = heading("The farm", RIGHT_X, TOP)
  local fields, growing, beds = 0, 0, 0
  for _, p in ipairs(farm.plots) do
    if p.field then fields = fields + 1 end
    if p.crop then growing = growing + 1 end
    if p.soil == "bed" then beds = beds + 1 end
  end
  local standN, standValue = market.standTotal()
  local lines = {
    "Money: " .. market.dollars(market.money),
    "Farmland: " .. fields .. " tiles (" .. beds .. " raked into beds)",
    "Crops growing: " .. growing,
    "On the farm stand: " .. standN .. (standN > 0 and (", about " .. market.dollars(standValue) .. " tonight") or ""),
    -- the Saturday market (src/farmers_market.lua)
    "Market reputation: " .. math.floor(require("src.farmers_market").reputation + 0.5) .. " of 100",
  }
  for _, text in ipairs(lines) do y = para(text, RIGHT_X, y) end
  y = y + 10
  para("Need more farmland? The neighbour ploughs a new field with the horses: ask at the mailbox.",
    RIGHT_X, y, "driftwood")
end

-- Thea's tasks: the ones on the go on the left (a tick beside each step
-- done), and on the right what might come next and what's finished
local function todoPage()
  local active, waiting, done, total = quests.journal()
  local y = heading("To do", LEFT_X, TOP)
  if #active == 0 then y = para("Nothing on the list right now.", LEFT_X, y, "driftwood") end
  for _, q in ipairs(active) do
    if y > BY + BH - 60 then break end
    love.graphics.setFont(hud.smallFont)
    ink("barn_red")
    love.graphics.print(q.title, LEFT_X, y)
    y = y + hud.smallFont:getHeight() + 4
    for _, line in ipairs(q.lines) do
      ink(line.done and "leaf" or "limestone")
      love.graphics.rectangle(line.done and "fill" or "line", LEFT_X + 2, y + 5, 10, 10, 2)
      local x = LEFT_X + 20
      love.graphics.setFont(hud.smallFont)
      ink(line.done and "driftwood" or "ink")
      love.graphics.printf(line.text, x, y, PAGE_W - 20)
      local _, lines = hud.smallFont:getWrap(line.text, PAGE_W - 20)
      y = y + #lines * hud.smallFont:getHeight() + 4
    end
    y = y + 10
  end

  y = heading("Coming up", RIGHT_X, TOP)
  if #waiting == 0 then y = para("Nothing that you know of.", RIGHT_X, y, "driftwood") end
  for _, text in ipairs(waiting) do y = para(text, RIGHT_X, y) end
  y = heading("Done (" .. #done .. " of " .. total .. ")", RIGHT_X, y + 14)
  for _, title in ipairs(done) do
    if y > BY + BH - 30 then break end
    y = para(title, RIGHT_X, y, "driftwood")
  end
end

local function notesPage()
  local y = heading("Lately", LEFT_X, TOP)
  if #journal.notes == 0 then para("Nothing written yet.", LEFT_X, y, "driftwood") return end
  local x = LEFT_X
  for _, n in ipairs(journal.notes) do
    -- how tall this note is, so it can move to the right page when the left is full
    local _, lines = hud.smallFont:getWrap(n.text, PAGE_W)
    local h = 18 + #lines * hud.smallFont:getHeight() + 12
    if y + h > BY + BH - 16 then
      if x == RIGHT_X then break end
      x, y = RIGHT_X, TOP
    end
    love.graphics.setFont(hud.smallFont)
    ink("driftwood")
    love.graphics.print(n.when or "", x, y)
    para(n.text, x, y + 18)
    y = y + h
  end
end

function journal.draw(state)
  drawBook(state)
  local page = PAGES[state.journalPage or 1]
  if page == "To do" then todoPage()
  elseif page == "Calendar" then calendarPage()
  elseif page == "Wildlife" then wildlifePage()
  elseif page == "People" then peoplePage()
  else notesPage() end
  love.graphics.setFont(hud.smallFont)
  ink("limestone")
  love.graphics.printf("L / R turn the page     B close", BX, BY + BH + 16, BW, "center")
end

return journal
