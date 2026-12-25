-- src/journal.lua: Thea's journal (Start). What she knows, rather than what
-- she carries (that's the backpack, src/backpack.lua, on X).
-- It's a book of pages, turned with L / R, one page at a time in big words
-- (data/ui.lua); Up / Down scroll a long page:
--   To do, Coming up        - Thea's tasks (src/quests.lua): asked, and done
--   Skills                  - her stats, points to spend, and skills (src/stats.lua)
--   Fix-it list             - Dad's list of repairs, once she's found it (src/repairs.lua)
--   Calendar, Out and about - this season's days and weather, and who's around
--   Animals, Insects        - animals she's met and how much they trust her; bugs netted
--   People, The farm        - the villagers and how well she knows them; the farm in numbers
--   Garden, Trees and shrubs, Tools - the field guide (src/field_guide.lua):
--                             everything there is, "? ? ?" until Thea finds it
--   Notes                   - the last things that happened (the lines shown at the bottom)
-- B or Start closes it. On the calendar page, Y twice starts a brand-new farm.
-- The game waits while it's open. Nothing here is saved: every page is
-- worked out fresh from the rest of the game.
-- (Drawn from plain shapes for now; ChatGPT may paint a proper book later.)

local farming = require("data.farming")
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
local stats = require("src.stats")
local statData = require("data.stats")
local repairs = require("src.repairs")
local repairData = require("data.repairs")
local house = require("src.house")
local guide = require("src.field_guide")
local sprites = require("src.sprites")
local crops = require("data.crops")
local treeArt = require("data.tree_art")

local journal = {}

local wipeAsked = false   -- true after the first Y press on the calendar page

-- The book: one wide page, in screen pixels (the middle 720x720 square)
local BX, BY, BW, BH = 24, 92, screen.H - 48, screen.H - 144
local PAGE_W = BW - 64
local LEFT_X = BX + 32
local TOP = BY + 18
local scroll, pageHeight = 0, 0   -- how far the open page is scrolled; how tall it was last drawn

-- The notes page: the last things Thea was told (main.lua calls journal.note)
journal.notes = {}
local MAX_NOTES = 14
function journal.note(text, when)
  if text == "" or (journal.notes[1] and journal.notes[1].text == text) then return end
  table.insert(journal.notes, 1, { text = text, when = when })
  journal.notes[MAX_NOTES + 1] = nil
end

local PAGES   -- (filled in at the bottom, once the page functions exist)

-- ctx.onNewFarm() starts a brand-new farm (after Y twice on the calendar)
function journal.update(state, input, ctx)
  if input.wasPressed("back") or input.wasPressed("journal") then
    state.menu, wipeAsked = nil, false
    stats.announce()
    return
  end
  local page = math.max(1, math.min(state.journalPage or 1, #PAGES))
  local turned = false
  if input.wasPressed("prevPage") or input.wasPressed("left") then page = (page - 2) % #PAGES + 1; turned = true end
  if input.wasPressed("nextPage") or input.wasPressed("right") then page = page % #PAGES + 1; turned = true end
  if turned then wipeAsked, scroll = false, 0 end
  state.journalPage = page
  if PAGES[page].update then PAGES[page].update(input); return end
  -- Up / Down scroll a page that's longer than the book
  local view = BH - 36
  local step = hud.font:getHeight() * 2
  if input.wasPressed("down") then scroll = math.min(math.max(0, pageHeight - view), scroll + step) end
  if input.wasPressed("up") then scroll = math.max(0, scroll - step) end
  if PAGES[page].name == "Calendar" and input.wasPressed("newFarm") then
    if wipeAsked then wipeAsked = false; ctx.onNewFarm() else wipeAsked = true end
  end
end

local function ink(name, alpha) love.graphics.setColor(palette.get(name or "ink", alpha)) end

-- A page heading with a line under it; returns where the next line goes
local pageName      -- the open page's name: it's on the ribbon, so not repeated as a heading
local function heading(text, x, y)
  if text == pageName then return y end
  love.graphics.setFont(hud.headFont)
  ink("bark")
  love.graphics.print(text, x, y)
  local h = hud.headFont:getHeight()
  ink("wheat_dark")
  love.graphics.rectangle("fill", x, y + h + 2, math.min(PAGE_W, hud.headFont:getWidth(text)), 3)
  return y + h + 16
end

-- A name or title line (body size); returns where the next line goes
local function line(text, x, y, colour)
  love.graphics.setFont(hud.font)
  ink(colour or "ink")
  love.graphics.printf(text, x, y, PAGE_W)
  local _, h = hud.wrap(hud.font, text, PAGE_W)
  return y + h + 2
end

-- A paragraph of small words, wrapped to the page; returns where the next line goes
local function para(text, x, y, colour, width)
  love.graphics.setFont(hud.smallFont)
  ink(colour or "ink")
  love.graphics.printf(text, x, y, width or PAGE_W)
  local _, h = hud.wrap(hud.smallFont, text, width or PAGE_W)
  return y + h + 8
end

-- n of max little hearts in a row (trust, friendship)
local function hearts(n, max, x, y)
  for i = 1, max do
    ink(i <= n and "apple" or "limestone")
    local hx = x + (i - 1) * 26
    love.graphics.circle("fill", hx + 6, y + 6, 6)
    love.graphics.circle("fill", hx + 16, y + 6, 6)
    love.graphics.polygon("fill", hx, y + 8, hx + 22, y + 8, hx + 11, y + 20)
  end
  return max * 26
end

journal.hearts = hearts

-- The book itself: the cover, one cream page, and the page's name on a
-- ribbon above it with L / R either side and a dot per page
local function drawBook(state)
  love.graphics.setColor(palette.get("ink", 0.7))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  local page = state.journalPage or 1
  ink("barn_dark")
  love.graphics.rectangle("fill", BX - 10, BY - 10, BW + 20, BH + 20, 16)
  require("src.frame").page(BX, BY, BW, BH)

  -- the ribbon: "L   Calendar   R", and the dots underneath
  local f = hud.headFont
  local name = PAGES[page].name
  local w = f:getWidth(name) + 60
  local x = screen.W / 2 - w / 2
  ink("barn_red")
  love.graphics.rectangle("fill", x, 8, w, f:getHeight() + 8, 10)
  love.graphics.setFont(f)
  ink("cream")
  love.graphics.printf(name, x, 12, w, "center")
  love.graphics.setFont(hud.font)
  ink("fence_light")
  love.graphics.print("L", x - 40, 12 + (f:getHeight() - hud.font:getHeight()) / 2)
  love.graphics.print("R", x + w + 18, 12 + (f:getHeight() - hud.font:getHeight()) / 2)
  local dotsW = #PAGES * 18
  for i = 1, #PAGES do
    ink(i == page and "cream" or "driftwood")
    love.graphics.circle("fill", screen.W / 2 - dotsW / 2 + (i - 0.5) * 18, BY - 18, i == page and 5 or 3.5)
  end
end

-- ------------------------------------------------------------ Skills
local statRow = 1        -- the stat Up / Down has chosen
local function skillsUpdate(input)
  local n = #statData.stats
  if input.wasPressed("up") then statRow = (statRow - 2) % n + 1 end
  if input.wasPressed("down") then statRow = statRow % n + 1 end
  if input.wasPressed("confirm") then stats.add(statData.stats[statRow].id) end
end

local function skillsPage(y)
  local _, into, cost = stats.levelOf(stats.xp)
  y = line(stats.points == 0 and "No points to spend" or
    stats.points == 1 and "1 point to spend" or stats.points .. " points to spend", LEFT_X, y,
    stats.points > 0 and "barn_red" or "bark")
  -- how far to the next point
  ink("limestone", 0.5)
  love.graphics.rectangle("fill", LEFT_X, y + 2, PAGE_W, 8, 4)
  ink("leaf")
  love.graphics.rectangle("fill", LEFT_X, y + 2, math.max(8, PAGE_W * (cost and into / cost or 1)), 8, 4)
  y = y + 20

  local rowH = 42
  for i, s in ipairs(statData.stats) do
    if i == statRow then
      ink("wheat", 0.55)
      love.graphics.rectangle("fill", LEFT_X - 12, y, PAGE_W + 24, rowH - 2, 8)
    end
    love.graphics.setFont(hud.font)
    ink("ink")
    love.graphics.print(s.name, LEFT_X, y + (rowH - 2 - hud.font:getHeight()) / 2)
    -- ten pips, the last one at the page's right edge
    for p = 1, statData.max do
      ink(p <= stats.value(s.id) and "leaf" or "limestone")
      love.graphics.circle(p <= stats.value(s.id) and "fill" or "line",
        LEFT_X + PAGE_W - 10 - (statData.max - p) * 30, y + rowH / 2 - 1, 9)
    end
    y = y + rowH
  end

  -- the chosen stat: what it's good for, and its skills
  local chosen = statData.stats[statRow]
  y = para(chosen.about, LEFT_X, y + 10, "bark") - 2
  for _, s in ipairs(statData.skills) do
    if s.needs[chosen.id] then
      local has = stats.has(s.id)
      y = para(s.name .. (has and "" or " (" .. stats.needsText(s) .. ")") .. ": " .. s.text, LEFT_X, y,
        has and "leaf_dark" or "driftwood") - 4
    end
  end
  return y
end

-- Dad's fix-it list: found in the first box Thea sorts
local function fixitPage(y)
  if house.sortedCount() == 0 then
    return para("Dad always kept a list of jobs that needed doing. It must be in one of the boxes in the house.",
      LEFT_X, y, "driftwood")
  end
  y = para("In Dad's handwriting:", LEFT_X, y, "driftwood") + 4
  for _, id in ipairs(repairData.listOrder) do
    local kind, example = repairData.kinds[id], nil
    for _, rep in ipairs(repairData) do example = example or rep.kind == id and rep or nil end
    local done, all = repairs.count(id)
    if day.reached(kind.year) or done > 0 then
      local skill = stats.skill(kind.skill)
      y = line(kind.name .. (all > 1 and "   " .. done .. " of " .. all or ""), LEFT_X, y, done == all and "driftwood" or "ink")
      local text = done == all and "Done!" or
        repairs.costText(example) .. (all > 1 and " each" or "")
        .. (stats.has(kind.skill) and "" or ". First: " .. skill.name .. " (" .. stats.needsText(skill) .. ")")
      y = para(text, LEFT_X, y, done == all and "leaf_dark" or "bark") + 12
    end
  end
  return y
end

-- This month, a week to a row (data/calendar.lua)
local function calendarPage(y)
  local season = day.season()
  y = heading(day.monthName() .. ", year " .. day.year(), LEFT_X, y)
  local left = calendar.daysPerSeason - day.dayOfSeason()
  local nextSeason = day.seasonOf(day.number + left + 1).name
  y = line(season.name .. ". " .. (left == 0 and (nextSeason .. " starts tomorrow.")
    or (nextSeason .. " in " .. (left + 1) .. " days.")), LEFT_X, y, "bark") + 4

  local first = day.number - day.dayOfMonth() + 1
  local perRow, gap, cellH = #calendar.weekdays, 8, 74
  local cellW = math.floor((PAGE_W - gap * (perRow - 1)) / perRow)
  local small = hud.smallFont
  love.graphics.setFont(small)
  for i, name in ipairs(calendar.weekdays) do
    ink(i == calendar.weekend and "barn_red" or "bark")
    love.graphics.printf(name, LEFT_X + (i - 1) * (cellW + gap) - gap, y, cellW + 2 * gap, "center")
  end
  y = y + small:getHeight() + 4
  for i = 0, calendar.daysPerMonth - 1 do
    local n = first + i
    local cx = LEFT_X + (i % perRow) * (cellW + gap)
    local cy = y + math.floor(i / perRow) * (cellH + gap)
    ink(n == day.number and "wheat_light" or "sand_light")
    love.graphics.rectangle("fill", cx, cy, cellW, cellH, 8)
    ink(n == day.number and "barn_red" or "limestone")
    love.graphics.setLineWidth(n == day.number and 3 or 1)
    love.graphics.rectangle("line", cx, cy, cellW, cellH, 8)
    love.graphics.setLineWidth(1)
    love.graphics.setFont(small)
    ink("ink", n > day.number and 0.5 or 1)
    love.graphics.print(tostring(i + 1), cx + 6, cy + 2)
    if n <= day.number + 2 then
      hud.weatherIcon(weather.forDay(n).icon, cx + cellW - 28, cy + cellH / 2 + 6, 20)
    end
  end
  y = y + math.ceil(calendar.daysPerMonth / perRow) * (cellH + gap) + 4
  y = para("Today: " .. weather.today.name:lower() .. ". The next two days show the forecast.", LEFT_X, y, "driftwood")
  if not season.frozen then y = para("Fivesday is market day in the Wick.", LEFT_X, y, "driftwood") end
  if season.frozen then y = para("The ground is frozen: crops rest until spring.", LEFT_X, y, "lake_dark") end
  if wipeAsked then
    y = para("Start a brand-new farm? This farm will be gone. Y again: yes. B: no.", LEFT_X, y + 6, "barn_red")
  else
    y = para("Y twice: start a brand-new farm", LEFT_X, y + 6, "driftwood")
  end
  return y
end

local function outAndAboutPage(y)
  local season = day.season()
  y = heading("Out and about this " .. season.name:lower(), LEFT_X, y)
  local wildlife = require("data.wildlife")
  local shiny = require("src.shiny")
  local count = 0
  for _,id in ipairs(wildlife.collection) do
    if shiny.found(id) then count=count+1 end
  end
  y = line("Shiny sightings   "..count.." / "..#wildlife.collection, LEFT_X, y)
  y = para("Watch for a little gold star. Get a clear view within four tiles to record a colour. No need to catch it.",LEFT_X,y,"bark")
  for _,id in ipairs(wildlife.collection) do
    local variant = wildlife.colours[id]
    if shiny.found(id) then
      shiny.glint(LEFT_X+10,y+14)
      y = para(variant.name, LEFT_X+26, y, "ink", PAGE_W-26)
    else
      y = para("? ? ?   "..variant.clue, LEFT_X, y, "driftwood")
    end
  end
  y = line("On the trail",LEFT_X,y+8)
  y = para(wildlife.tips[season.key],LEFT_X,y,"bark")
  local lines = {}
  for _, def in ipairs(insects.thisSeason()) do table.insert(lines, def.name .. ": " .. def.about .. ".") end
  local r = animals["base.raccoon"]
  table.insert(lines, r.name .. ": comes at night, at most once. Stays in its den on snowy or frosty nights.")
  lines[#lines] = lines[#lines] .. " " .. r.guide
  if #lines == 1 and season.frozen then
    table.insert(lines, 1, "No insects: they're sleeping through the winter.")
  end
  for _, text in ipairs(lines) do y = para("- " .. text, LEFT_X, y) end
  return y
end

-- One line about where an animal stands with Thea
local function animalStatus(a)
  if a.tame then return "Tame. " .. (a.def.tameNote or a.def.about or "") end
  if a.resident then return "Lives on the farm now, still wild." end
  if a.trust > 0 then return "Getting used to you." end
  return a.def.shy and "Shy: runs if you walk up. Stand still and it may come to you."
    or "Wild. Offer food to win its trust."
end

local function animalsPage(y)
  y = heading("Animals", LEFT_X, y)
  local breeds, seen = require("data.breeds"), {}
  for _,hen in ipairs(require("src.hens").flock) do
    if not seen[hen.breed] then
      local breed = breeds.kinds[hen.breed]
      y = line(breed.name, LEFT_X, y)
      y = para(breed.note, LEFT_X, y, "bark")+8
      seen[hen.breed] = true
    end
  end
  for _, a in ipairs(critters.list) do
    love.graphics.setFont(hud.font)
    ink("ink")
    love.graphics.print(a.nickname or a.def.name, LEFT_X, y)
    hearts(require("src.bond").hearts(a), 5, LEFT_X + PAGE_W - 130, y + 8)
    local label = a.shiny and require("data.wildlife").colours["base.raccoon"].name or a.nickname and a.def.name
    y = para((label and label.." · " or "")..animalStatus(a), LEFT_X, y + hud.font:getHeight() + 2, "bark")
    if a.tame and a.def.job and a.def.training then
      local training = a.def.training
      y = para("Training: " .. (a.skill or 0) .. " / " .. training.maxSkill
        .. "  ·  " .. (a.lessons or 0) .. " / " .. training.lessonsPerLevel, LEFT_X, y, "bark")
    end
    local data = require("data.companion_skills")
    local move = data.companions[a.id]
    if a.tame and move then
      local level = require("src.companion_skills").level(a)
      local nextXP = data.levels[level+1]
      local progress = nextXP and ("   ·   "..a.fightXP.."/"..nextXP.." XP") or "   ·   Mastered"
      y = line(move.role.."   ·   Level "..level..progress, LEFT_X,y)
      local profile = require("src.personality")
      y = para(require("src.stages").hint(a), LEFT_X,y,"bark")
      y = para(profile.summary(a.profile), LEFT_X,y,"bark")
      y = para("Stamina "..a.fightMax.."   ·   At home in "..move.habitat, LEFT_X,y,"bark")
      y = para("Strength "..profile.stat(a,move,"strength").."   Agility "..profile.stat(a,move,"agility").."   Resilience "..profile.stat(a,move,"resilience")
        .."\nAwareness "..move.awareness.."   Cunning "..move.cunning, LEFT_X,y)
      y = para(move.basic.." starts at "..move.cost.." stamina. R (E) "..move.move..". "..move.tip, LEFT_X,y)
      y = para("Level 3   "..move.upgrade, LEFT_X,y,level>=3 and "ink" or "bark")
      y = para("Level 5   "..move.trait..". "..move.passive, LEFT_X,y,level>=5 and "ink" or "bark")
      y = para("Five hearts   "..move.teamwork, LEFT_X,y,"bark")
    end
    if a.def.guide then y = para(a.def.guide, LEFT_X, y, "ink") end
    y = y + 8
  end
  y = line("Working together", LEFT_X, y)
  y = para("At three hearts, L (Q) guards against one rush. Guard and R share a rest. At four hearts, your companion responds right away.",LEFT_X,y)
  y = para("Earn 1 XP each day you pet, practise or take a long walk together. Each finished encounter earns 1 XP, however it ends.",LEFT_X,y)
  y = para("Stronger rivals cost extra stamina per attack. Familiar ground saves one point of that extra effort.",LEFT_X,y)
  y = para("After level 5, strength adds power, agility shortens recovery and resilience builds stamina. Awareness gives earlier warnings and cunning brings commands back sooner.",LEFT_X,y)
  y = line("Night raider", LEFT_X, y)
  return para("Raids crops at night. Scarecrows, a guard fox, or the crate keep it off.", LEFT_X, y, "bark")
end

local function insectsPage(y)
  local entries=guide.pests()
  for _,entry in ipairs(guide.dampGarden()) do entries[#entries+1]=entry end
  for _, pest in ipairs(entries) do
    y = heading(pest.name, LEFT_X, y)
    y = para(pest.guide, LEFT_X, y, "ink") + 8
  end
  y = heading("Insects netted", LEFT_X, y)
  local ids = {}
  for id in pairs(insectKinds) do table.insert(ids, id) end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local def, n = insectKinds[id], catching.bugs[id] or 0
    love.graphics.setFont(hud.font)
    ink(n > 0 and "ink" or "limestone")
    love.graphics.print(n > 0 and def.name or "? ? ?", LEFT_X, y)
    love.graphics.printf(n > 0 and ("x" .. n) or "", LEFT_X, y, PAGE_W, "right")
    y = para(n > 0 and def.caught or ("Not netted yet. Look for them: " .. def.about .. "."), LEFT_X,
      y + hud.font:getHeight() + 2, "bark") + 8
  end
  return y
end

local function peoplePage(y)
  y = heading("People", LEFT_X, y)
  local job = stats.jobName()
  if job then
    y = para("Me: " .. (job:find("^[AE]") and "an " or "a ") .. job:lower() .. " in Port Aldery, once. A farmer now.",
      LEFT_X, y, "driftwood") + 4
  end
  local anyone = false
  for _, v in ipairs(villagers.list) do
   if not v.def.townsfolk then           -- (townsfolk aren't friends to keep track of)
    local met = v.friendship > 0
    anyone = anyone or met
    love.graphics.setFont(hud.font)
    ink(met and "ink" or "limestone")
    love.graphics.print(met and v.def.name or "Someone in the village", LEFT_X, y)
    y = y + hud.font:getHeight() + 4
    local heartsW = hearts(math.min(v.friendship, villagerData.friends), villagerData.friends, LEFT_X, y)
    if met then
      love.graphics.setFont(hud.smallFont)
      ink("bark")
      love.graphics.print(villagers.levelName(v), LEFT_X + heartsW + 14, y - 3)
    end
    local about = met and v.def.about or "Not met yet."
    local pot = met and require("src.seedlings").growing(v.id)
    if pot then about = about .. " Growing a " .. pot .. " I started." end
    y = para(about, LEFT_X, y + 28, "bark") + 8
   end
  end
  if not anyone then y = para("Say hello in the village. A chat a day makes friends.", LEFT_X, y, "driftwood") end
  return y
end

local function farmPage(y)
  y = heading("Planting now", LEFT_X, y)
  for _,text in ipairs(require("src.planting_now").lines()) do
    y = para(text, LEFT_X, y)
  end
  y = para("A rough guess for open beds I water daily. My skills, tired soil and covers can change the timing.", LEFT_X, y, "driftwood") + 8
  y = heading("The farm", LEFT_X, y)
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
    "Market reputation: " .. math.floor(require("src.farmers_market").reputation + 0.5) .. " of 100",
  }
  for _, text in ipairs(lines) do y = line(text, LEFT_X, y) + 6 end
  y = y + 10
  return para("Need more farmland? " .. farming.plough.who .. " ploughs new fields with her horses: write to her at the mailbox.",
    LEFT_X, y, "driftwood")
end

local function todoPage(y)
  local active = quests.journal()
  y = heading("To do", LEFT_X, y)
  local requests = require("src.requests")
  if requests.current and requests.current.accepted and requests.summary() then
    table.insert(active, {title="Village notice", lines={{text=requests.summary()}}})
  end
  if #active == 0 then y = para("Nothing on the list right now.", LEFT_X, y, "driftwood") end
  local small = hud.smallFont
  for _, q in ipairs(active) do
    y = line(q.title, LEFT_X, y, "barn_red") + 2
    for _, l in ipairs(q.lines) do
      ink(l.done and "leaf" or "limestone")
      love.graphics.setLineWidth(2)
      love.graphics.rectangle(l.done and "fill" or "line", LEFT_X + 2, y + 6, 16, 16, 3)
      love.graphics.setLineWidth(1)
      y = para(l.text, LEFT_X + 30, y, l.done and "driftwood" or "ink", PAGE_W - 30) - 2
    end
    y = y + 14
  end
  return y
end

local function comingUpPage(y)
  local _, waiting, done, total = quests.journal()
  y = heading("Coming up", LEFT_X, y)
  if #waiting == 0 then y = para("Nothing that you know of.", LEFT_X, y, "driftwood") end
  for _, text in ipairs(waiting) do y = para(text, LEFT_X, y) end
  y = heading("Done (" .. #done .. " of " .. total .. ")", LEFT_X, y + 14)
  for _, title in ipairs(done) do y = para(title, LEFT_X, y, "driftwood") end
  return y
end

-- ------------------------------------------------------------ field guide
-- A small picture beside an entry, its foot at (x, y): the crop ripe, the
-- shrub or tree, the tool's icon. Painted pictures where there are any.
local PIC = 72        -- the picture column's width
local function guidePicture(kind, e, x, y)
  love.graphics.setColor(1, 1, 1)
  sprites.exact = true                 -- (screen pixels here, not the world canvas)
  if kind == "garden" then
    if not sprites.drawPainted("base.crops", e.id .. "/3", 0, x, y, false, 2.4) then
      sprites.drawProduce(e.id, x - 24, y - 48, 2)
    end
  elseif kind == "plants" then
    local p = require("data.plants").kinds[e.id]
    if p and p.form == "shrub" then
      sprites.drawPainted("base.shrubs", p.art .. "_fruit", 0, x, y, false, 1.3)
    else
      local letter = e.id
      for l, def in pairs(require("data.trees")) do if def.id == e.id then letter = l end end
      local tree = treeArt.painted[letter] or "maple"
      local own = treeArt.own[tree]
      sprites.drawPainted(own and own.sheet or "base.trees_summer", own and (own.fruit or own.leaves) or tree, 0, x, y, false,
        own and own.fruit and 0.75 or 0.5)      -- (the pawpaw is a small tree: a bit bigger here)
    end
  elseif kind == "tools" then
    sprites.drawToolIcon(e.icon, x - 24, y - 50, 0, 3, 3)
  end
  sprites.exact = false
end

-- One chapter of the field guide: how many found, then each entry
local function guideChapter(kind, title, list, hint, y)
  local n = 0
  for _, e in ipairs(list) do if guide.has(e.id) then n = n + 1 end end
  y = heading(title, LEFT_X, y)
  y = para("Found " .. n .. " of " .. #list .. ". " .. hint, LEFT_X, y, "driftwood") + 6
  for _, e in ipairs(list) do
    local top = y
    if guide.has(e.id) then
      y = line(e.name, LEFT_X + PIC, y)
      for _, text in ipairs(e.lines) do
        if text ~= "" then y = para(text, LEFT_X + PIC, y, "bark", PAGE_W - PIC) - 4 end
      end
      y = math.max(y, top + PIC) + 4
      guidePicture(kind, e, LEFT_X + PIC / 2 - 6, math.min(y - 8, top + PIC))
    else
      y = line("? ? ?", LEFT_X + PIC, y, "limestone") + 8
    end
    y = y + 6
  end
  return y
end

local function gardenPage(y)
  y = heading("Plant families", LEFT_X, y)
  y = para("Tomatoes and peppers are cousins. They feed on much the same things and share pests. I give each bed a change of family after picking. If I see pale soil, I can try finished compost or let it rest over winter.", LEFT_X, y, "ink") + 8
  y = heading("Compost", LEFT_X, y)
  y = para("I mix scraps and fibre. In warm weather a tended pile takes two to four months. Left alone it can take a year or more. Compost helps sandy soil hold water and nutrients and heavy soil drain.", LEFT_X, y, "ink") + 8
  return guideChapter("garden", "Garden", guide.garden(), "Grow, buy or pick a crop to add it.", y)
end
local function plantsPage(y)
  return guideChapter("plants", "Trees and shrubs", guide.plants(),
    "Walk up to one on the farm, in the woods or in town.", y)
end
local function toolsPage(y)
  return guideChapter("tools", "Tools", guide.tools(), "Each one joins the guide once it's yours.", y)
end

local function notesPage(y)
  y = heading("Lately", LEFT_X, y)
  if #journal.notes == 0 then return para("Nothing written yet.", LEFT_X, y, "driftwood") end
  for _, n in ipairs(journal.notes) do
    love.graphics.setFont(hud.smallFont)
    ink("driftwood")
    love.graphics.print(n.when or "", LEFT_X, y)
    y = para(n.text, LEFT_X, y + hud.smallFont:getHeight(), "ink") + 8
  end
  return y
end

PAGES = {
  { name = "To do", draw = todoPage },
  { name = "Coming up", draw = comingUpPage },
  { name = "Skills", draw = skillsPage, update = skillsUpdate, hint = "Up/Down choose   A add a point   L/R turn   B close" },
  { name = "Fix-it list", draw = fixitPage },
  { name = "Calendar", draw = calendarPage },
  { name = "Out and about", draw = outAndAboutPage },
  { name = "Animals", draw = animalsPage },
  { name = "Insects", draw = insectsPage },
  { name = "Garden", draw = gardenPage },
  { name = "Trees and shrubs", draw = plantsPage },
  { name = "Tools", draw = toolsPage },
  { name = "People", draw = peoplePage },
  { name = "The farm", draw = farmPage },
  { name = "Notes", draw = notesPage },
}

function journal.draw(state)
  drawBook(state)
  local page = PAGES[math.max(1, math.min(state.journalPage or 1, #PAGES))]
  pageName = page.name
  -- the page's words, scrolled; how tall they were decides how far Down goes
  local view = BH - 36
  screen.clip(BX, BY + 4, BW, view + 8)
  local bottom = page.draw(TOP - scroll)
  screen.clip()
  pageHeight = bottom + scroll - TOP
  scroll = math.max(0, math.min(scroll, pageHeight - view))
  hud.scrollArrows(BX + BW - 22, BY + 10, BY + view, scroll > 0, scroll + view < pageHeight, "wheat_dark")
  love.graphics.setFont(hud.smallFont)
  ink("limestone")
  love.graphics.printf(page.hint or "L/R turn the page   Up/Down scroll   B close", BX, BY + BH + 14, BW, "center")
end

return journal
