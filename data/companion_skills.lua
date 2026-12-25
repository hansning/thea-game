-- Real seconds and world pixels. The bell selects the whole move set.
local cat = require("data.encounter").cat
return {
  stages = {
    young = {name="Young", scale=0.7},
    grown = {name="Grown", level=5, scale=1},
    grand = {name="Grand", level=20, hearts=5, scale=1.35},
  },
  -- Cumulative XP. Paced for the old 40-day year (tests/growth.lua). Keep the first five unlocks intact.
  levels = {
    0, 1, 2, 4, 6, 9, 12, 15, 18, 21,
    25, 29, 33, 37, 41, 46, 51, 56, 61, 66,
    71, 76, 81, 86, 91, 96, 101, 106, 112, 119,
  },
  cooldown = 2.6, hesitation = 0.25,
  companions = {
    ["base.barn_cat"] = {
      habitat="woodland", strength=4, agility=4, resilience=3, awareness=5, cunning=3,
      role="Scout", basic="Pounce", stamina=cat.stamina, cost=cat.cost,
      range=cat.range, windup=cat.windup, dash=cat.dash, rest=cat.rest,
      move="Sidestep", effect="decoy", tip="Draw the next rush away from you.",
      upgrade="The decoy also buys time to dodge.",
      trait="Soft landing", passive="Recover twice as fast after a miss.",
      teamwork="The next pounce saves two stamina.",
    },
    ["base.farm_dog"] = {
      habitat="meadow", strength=4, agility=3, resilience=5, awareness=4, cunning=3,
      role="Helper", basic="Shoulder bump", stamina=cat.stamina, cost=cat.cost,
      range=cat.range, windup=cat.windup, dash=cat.dash, rest=cat.rest,
      move="Cheering bark", effect="rally", tip="Refresh your dodge and regain one footing.",
      upgrade="The bark also restores two stamina.",
      trait="Steady friend", passive="Dodging a rush ends recovery early.",
      teamwork="The bark protects you from one rush too.",
    },
    ["base.cottontail"] = {
      habitat="meadow", strength=3, agility=5, resilience=4, awareness=4, cunning=3,
      role="Support", basic="Hop kick", stamina=8, cost=2,
      range=46, windup=0.22, dash=0.16, rest=0.9,
      move="Rally", effect="rally", tip="Refresh your dodge and regain one footing.",
      upgrade="Rally also restores two stamina.",
      trait="Spring step", passive="Dodging a rush ends recovery early.",
      teamwork="Rally protects you from one rush too.",
    },
    ["base.red_fox"] = {
      habitat="woodland", strength=5, agility=4, resilience=3, awareness=3, cunning=4,
      role="Striker", basic="Quick dash", stamina=12, cost=3,
      range=66, windup=0.42, dash=0.14, rest=1,
      move="Ambush", effect="ambush", tip="Your next hit counts twice if the rival is resting.",
      upgrade="The bonus also works during a warning.",
      trait="Second wind", passive="A hit during rest refunds one stamina.",
      teamwork="The bonus works in any phase.",
    },
    ["base.rescue_raccoon"] = {
      habitat="shallows", strength=3, agility=2, resilience=5, awareness=4, cunning=5,
      role="Defender", basic="Paw tap", stamina=10, cost=2,
      range=38, windup=0.25, dash=0.2, rest=0.7,
      move="Leaf toss", effect="leaves", tip="Interrupt a warning or rush. Time it for the red ring.",
      upgrade="The rival rests for an extra second.",
      trait="Steady paws", passive="Start with protection from one rush.",
      teamwork="Leaf toss also restores one footing.",
    },
  },
}
