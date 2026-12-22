-- Real seconds and world pixels. The bell selects the whole move set.
local cat = require("data.encounter").cat
return {
  levels = {0, 1, 2, 4, 6}, -- completed encounters, independent of farm lessons
  cooldown = 2.6, hesitation = 0.25,
  companions = {
    ["base.barn_cat"] = {
      role="Scout", basic="Pounce", stamina=cat.stamina, cost=cat.cost,
      range=cat.range, windup=cat.windup, dash=cat.dash, rest=cat.rest,
      move="Sidestep", effect="decoy", tip="Draw the next rush away from you.",
      upgrade="The decoy also buys time to dodge.",
      trait="Soft landing", passive="Recover twice as fast after a miss.",
      teamwork="The next pounce costs no stamina.",
    },
    ["base.cottontail"] = {
      role="Support", basic="Hop kick", stamina=8, cost=2,
      range=46, windup=0.22, dash=0.16, rest=0.9,
      move="Rally", effect="rally", tip="Refresh your dodge and regain one footing.",
      upgrade="Rally also restores two stamina.",
      trait="Spring step", passive="Dodging a rush ends recovery early.",
      teamwork="Rally protects you from one rush too.",
    },
    ["base.red_fox"] = {
      role="Striker", basic="Quick dash", stamina=12, cost=3,
      range=66, windup=0.42, dash=0.14, rest=1,
      move="Ambush", effect="ambush", tip="Your next hit counts twice if the rival is resting.",
      upgrade="The bonus also works during a warning.",
      trait="Second wind", passive="A hit during rest refunds one stamina.",
      teamwork="The bonus works in any phase.",
    },
    ["base.rescue_raccoon"] = {
      role="Defender", basic="Paw tap", stamina=10, cost=2,
      range=38, windup=0.25, dash=0.2, rest=0.7,
      move="Leaf toss", effect="leaves", tip="Interrupt a warning or rush. Time it for the red ring.",
      upgrade="The rival rests for an extra second.",
      trait="Steady paws", passive="Start with protection from one rush.",
      teamwork="Leaf toss also restores one footing.",
    },
  },
}
