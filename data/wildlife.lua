-- Distances in tiles, delays in seconds. Farm visitors keep their own schedules.
return {
  species = {
    ["base.cottontail"] = { notice = 3.5, hearing = 1.5, alert = 0.18, range = 7, forage = true },
    ["base.raccoon"] = { notice = 3, hearing = 1, alert = 0.55, range = 8, forage = true },
    ["base.canada_goose"] = { notice = 4, hearing = 1, alert = 1.2, range = 5, territorial = true,
      lostAfter = 0.65, walkSpeed = 28, runSpeed = 92 },
  },
  -- Eligible ground letters and optional distance from water in tiles.
  terrain = {
    woodland = { ground = ",a" },
    meadow = { ground = "a" },
    shallows = { ground = "arb", water = 3 },
    beach = { ground = "b", water = 2 },
  },
  -- One visitor at most per patch. Bounds are local columns and rows, inclusive.
  -- Chance is a daily percentage. Keep the first trail encounters dependable.
  habitats = {
    north_woods = {
      { id="base.cottontail", terrain="woodland", bounds={7,25,9,29} },
      { id="base.raccoon", terrain="woodland", bounds={13,24,17,30}, level=1 },
      { id="base.cottontail", terrain="woodland", bounds={19,15,24,22} },
      { id="base.raccoon", terrain="woodland", bounds={34,21,41,28}, level=8, pattern="bold" },
    },
    marsh = {
      { id="base.canada_goose", terrain="shallows", bounds={9,5,10,9} },
      { id="base.raccoon", terrain="shallows", bounds={14,13,22,15}, level=5, pattern="quick" },
    },
    cedar_hollow = {
      { id="base.cottontail", terrain="meadow", bounds={7,10,13,15} },
      { id="base.raccoon", terrain="shallows", bounds={12,4,22,8}, level=14, pattern="bold", chance=75,
        visitor={every=3, level=30, pattern="veteran"} },
    },
    sandbar = {
      { id="base.canada_goose", terrain="beach", bounds={9,12,23,17} },
      { id="base.cottontail", terrain="meadow", bounds={8,2,22,5}, chance=60 },
    },
  },
}
