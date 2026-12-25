-- Stable keys go in saves. The order only matters when meeting a new animal.
return {
  legacy={
    ["base.barn_cat"]={mood="curious",talent="agility"},
    ["base.farm_dog"]={mood="loyal",talent="resilience"},
    ["base.cottontail"]={mood="gentle",talent="resilience"},
    ["base.red_fox"]={mood="brave",talent="strength"},
    ["base.rescue_raccoon"]={mood="cautious",talent="agility"},
  },
  moods={"brave","cautious","playful","loyal","curious","gentle"},
  talents={"strength","agility","resilience","stamina"},
  gifts={"fleet","coat","nose","wind"},
  giftOdds=8,
  descriptions={
    brave="Brave · Closes in quickly.",
    cautious="Cautious · Warns me earlier about a rush.",
    playful="Playful · Grows closer faster through care.",
    loyal="Loyal · Answers my commands sooner.",
    curious="Curious · Finds wood on our daily walk.",
    gentle="Gentle · Gives me more time to dodge.",
    strength="Strength", agility="Agility", resilience="Resilience",
    stamina="Stamina from level 2",
    fleet="Fleet-footed · Runs faster into battle.",
    coat="Thick coat · Recovers faster in winter.",
    nose="Keen nose · Spots rare colours farther away.",
    wind="Second wind · Regains two stamina once per fight.",
  },
}
