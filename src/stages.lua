-- Reaching Grand unlocks a choice. Only the bell changes the chosen look.
local data = require("data.companion_skills")
local rules = data.stages
local growth = require("src.growth")
local bond = require("src.bond")
local stages = {}

local function eligible(a)
  local level = growth.level(a)
  if level >= rules.grand.level and bond.hearts(a) >= rules.grand.hearts then
    return "grand"
  end
  if a.def.rescue or level >= rules.grown.level then return "grown" end
  return "young"
end

function stages.restore(a, saved)
  if not a.tame or not data.companions[a.id] then return end
  -- Pre-v10 companions keep their earned progress. Grand always starts unselected.
  a.stage = saved and rules[saved.stage] and saved.stage or eligible(a)
  a.look = a.stage == "young" and "young" or "grown"
  if a.stage == "grand" and saved and saved.look == "grand" then a.look = "grand" end
end

local function busy(a)
  return a.combat or require("src.encounter").active
end

function stages.pet(a)
  if not a.stage or busy(a) then return end
  local nextStage = eligible(a)
  if a.stage == "young" and nextStage ~= "young" then
    a.stage, a.look, a.glow = "grown", "grown", 0.85
    return "Look at you, all grown up!"
  elseif a.stage == "grown" and nextStage == "grand" then
    a.stage, a.glow = "grand", 0.85
    return "You're ready to look grand! Let's try it at the bell."
  end
end

function stages.toggle(a)
  if a.stage ~= "grand" or busy(a) then return false end
  a.look = a.look == "grand" and "grown" or "grand"
  a.glow = 0.85
  return true
end

function stages.hint(a)
  local label = rules[a.look or "grown"].name.." · "
  if a.stage == "grand" then return label.."Choose Grown or Grand at the bell." end
  if eligible(a) ~= a.stage then return label.."Time for a scratch behind the ears." end
  if a.stage == "young" then return label.."Growing up at level "..rules.grown.level.."." end
  return label.."Grand at level "..rules.grand.level.." with "..rules.grand.hearts.." hearts."
end

return stages
