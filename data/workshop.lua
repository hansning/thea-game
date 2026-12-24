-- data/workshop.lua: the open workshop (Hans, 2026-12-24: "an open space with a roof
-- rather than a space like a room", for the tools and a crafting table). It's the
-- garden shed once its fallen boards are cleared. Drawn by src/workshop.lua; the
-- pictures are cut by tools/build_workshop.py.
--
-- Tiles count from the shed's back corner: "0,0" is the first tile, "2,3" the last.
--   spots = what Thea can use there: "bench" (scrub, craft) or "rack" (swap tools)
--   solid = the boxes she can't walk through ({ left, top, right, bottom } in a
--           24x24 tile). Everything else is open floor.
local POST = 5

return {
  spots = {
    ["1,0"] = "bench", ["2,0"] = "bench",
    ["0,2"] = "rack", ["0,3"] = "rack",
  },
  solid = {
    ["0,0"] = { { 0, 0, POST, POST } },
    ["1,0"] = { { 2, 2, 24, 18 } }, ["2,0"] = { { 0, 0, 24, 18 } },
    ["0,2"] = { { 0, 4, 9, 24 } }, ["0,3"] = { { 0, 0, 9, 24 } },
    ["2,3"] = { { 24 - POST, 24 - POST, 24, 24 } },
  },
  -- how far to turn each tool's icon so it hangs straight (radians, clockwise)
  hang = { ["base.scythe"] = -0.5, ["base.broadfork"] = -0.3, ["base.rake"] = 0.6, ["base.shovel"] = -0.6,
           ["base.axe"] = 0.1, ["base.garden_fork"] = 0.8 },
  craftLabel = "Craft",
}
