-- Distances in tiles, delays in seconds. Farm visitors keep their own schedules.
return {
  species = {
    ["base.cottontail"] = { notice = 3.5, alert = 0.18, range = 7, forage = true },
    ["base.raccoon"] = { notice = 3, alert = 0.55, range = 8, forage = true },
    ["base.canada_goose"] = { notice = 4, alert = 1.2, range = 5, territorial = true,
      walkSpeed = 28, runSpeed = 92 },
  },
  -- Home tile relative to the top left of the place.
  habitats = {
    north_woods = {
      { "base.cottontail", 7, 25 }, { "base.raccoon", 13, 27 },
      { "base.cottontail", 23, 20 }, { "base.raccoon", 35, 24 },
    },
    marsh = {
      { "base.canada_goose", 9, 7 }, { "base.raccoon", 15, 15 },
    },
  },
}
