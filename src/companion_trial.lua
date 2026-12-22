-- A repeatable encounter outside the farm. It opens from the
-- pause menu in testing mode (src/pause.lua) and never touches the farm or the save.
local trial = {}
local strength, hearts = 6, 3
local warning, interval = 0.85, 2.6

-- hero = who is playing: { hero = ID in data/heroes.lua, shown = their name }
function trial.new(hero)
  return { hero = hero, phase = "meet", wild = strength, hearts = hearts, time = 0,
    strike = interval, pounce = 1.2, dodge = 0, trust = 0, hit = 0 }
end

local function finish(s, outcome)
  s.phase, s.outcome = "done", outcome
end

-- Return true to close. A new button press is required after the last pounce.
function trial.update(s, input, dt)
  local pressed = input.wasPressed
  if pressed("pause") then return true end
  if s.phase == "done" then
    if pressed("back") then return true end
    if pressed("confirm") then
      local fresh = trial.new(s.hero)
      for key in pairs(s) do s[key] = nil end
      for key, value in pairs(fresh) do s[key] = value end
    end
    return
  end
  s.time = s.time + dt
  s.hit = math.max(0, s.hit - dt)
  if pressed("down") then return finish(s, "Scared off") end
  if s.phase == "tired" then
    if pressed("confirm") then return finish(s, "Caught") end
    if pressed("right") then return finish(s, "Knocked out") end
    return
  end
  if pressed("left") then
    s.fox = not s.fox
    s.guard = false
    -- Recalling ends the rush. Ring again to resume with a full warning.
    s.phase = s.fox and "fight" or "recalled"
    s.strike, s.dodge, s.message = interval, 0, nil
    return
  end
  if s.phase == "recalled" then
    if pressed("back") then return true end
    return
  end
  if s.phase == "meet" then
    if pressed("back") then return true end
    if pressed("confirm") then
      s.trust = s.trust + 1
      if s.trust == 3 then finish(s, "Befriended") end
    end
    return
  end

  if s.fox and pressed("right") then s.guard = not s.guard end
  s.dodge = math.max(0, s.dodge - dt)
  -- Every frame labelled "Dodge now" must be a safe time to dodge.
  if pressed("back") and s.strike <= warning then s.dodge = s.strike + 0.85 end
  s.strike = s.strike - dt
  if s.strike <= 0 then
    s.strike = interval
    if s.guard then
      s.guard, s.message = false, "Fox blocked the rush!"
    elseif s.dodge > 0.7 then
      s.message = "Clean dodge!"
    else
      s.hearts, s.message = s.hearts - 1, (s.hero and s.hero.shown or "Thea") .. " stumbled."
      if s.hearts == 0 then return finish(s, "Retreated") end
    end
  end
  if s.fox and not s.guard then
    s.pounce = s.pounce - dt
    if s.pounce <= 0 then
      s.pounce, s.hit, s.wild = 1.35, 0.42, s.wild - 1
      if s.wild == 1 then s.phase = "tired" end
    end
  end
end

local results = {
  ["Scared off"] = "A rustle in the hedge, then quiet.",
  Caught = "The lasso held. Trust will take time.",
  ["Knocked out"] = "The raccoon naps under the trees.",
  Befriended = "A little paw rests on your hand.",
  Retreated = "Time to rest back at the farm.",
}

function trial.draw(s)
  local g = love.graphics
  local hud, sprites = require("src.hud"), require("src.sprites")
  local palette, w = require("data.palette"), require("src.screen").W
  local function colour(name, alpha) g.setColor(palette.get(name, alpha or 1)) end
  local function line(text, y, font)
    g.setFont(font or hud.smallFont)
    colour("ink")
    g.printf(text, 40, y, w - 80, "center")
  end
  local function meter(x, label, n, total, tint)
    g.setFont(hud.smallFont)
    colour("bark")
    g.print(label, x, 112)
    for i = 1, total do
      colour(i <= n and tint or "driftwood", i <= n and 1 or 0.22)
      g.rectangle("fill", x + (i-1)*240/total, 152, 240/total-5, 14, 6)
    end
  end
  line("At the orchard gate", 46, hud.headFont)
  local hero = require("data.heroes")[s.hero and s.hero.hero or "thea"]
  meter(72, s.hero and s.hero.shown or hero.name, s.hearts, hearts, "leaf")
  meter(w-307, "Raccoon", s.outcome == "Knocked out" and 0 or s.wild, strength, "apple")
  colour("grass_light", 0.6)
  g.ellipse("fill", w/2, 333, 306, 88)
  local fighting = s.phase == "fight"
  local rush = fighting and s.strike < warning
  local dodge = fighting and s.dodge > 0.7
  local tx = dodge and 98 or 151
  local rx = rush and 541 - (1-s.strike/warning)^3 * 322 or 541
  if s.outcome == "Befriended" then rx = 260 end
  g.setColor(1,1,1)
  local worn = require("src.wardrobe").sheet(s.hero and s.hero.hero or "thea")
  sprites.drawPainted(worn or hero.walk, "stand_front", 0, tx, 356, false, 3)
  if s.fox then
    local x = s.guard and 233 or 318 + 120 * s.hit/0.42
    if not sprites.drawPainted("base.red_fox_painted", s.guard and "sit" or "stand", 0, x, 372, false, 3) then
      local sheet = sprites.sheets[require("data.animals")["base.red_fox"].sheet]
      g.draw(sheet.image, sheet.rows[1][s.guard and 7 or 1], x, 372, 0, 5, 5, 12, 22)
    end
    colour("lake_light")
    g.polygon("fill", x+9,329, x+35,338, x+13,355)
    g.setColor(1,1,1)
  end
  if s.outcome ~= "Scared off" then
    sprites.drawPainted("base.raccoon_painted", s.wild == 1 and "sit" or "prowl", 0, rx, 356, true, 4)
    if s.outcome == "Caught" then
      colour("wheat_dark")
      g.setLineWidth(4)
      g.ellipse("line", rx, 325, 57, 19)
      g.line(tx+18, 290, rx-57, 325)
    end
  end

  if s.outcome then
    line(s.outcome, 436, hud.headFont)
    line(results[s.outcome], 510)
    line("A / Z  Retry       B / X  Leave", 608)
  elseif s.phase == "tired" then
    line("The raccoon is tired.", 444, hud.font)
    line("A / Z  Throw lasso", 514)
    line("Down  Scare off       Right  Knock out", 568)
  elseif s.phase == "recalled" then
    line("Your fox is back. The raccoon waits.", 444, hud.font)
    line("Left  Ring bell to resume", 514)
    line("Down  Scare off       B / X  Leave", 568)
  elseif fighting then
    line(rush and (s.guard and "Guard ready" or dodge and "Dodging!" or "Rush! Dodge now!") or
      (s.guard and "Guarding" or s.message or "Watch for the rush."), 433, hud.font)
    line(s.fox and "Left  Recall fox" or "Left  Ring bell", 505)
    line("B / X  Dodge       Right  Guard / attack", 551)
    line("Down  Scare off       Select / Esc  Leave", 617)
  else
    line("A raccoon sniffs the wind.", 437, hud.font)
    line("Left  Ring bell for your fox", 501)
    line("A / Z  Offer berries   " .. s.trust .. " / 3", 551)
    line("Down  Scare off       B / X  Leave", 617)
  end
end

return trial
