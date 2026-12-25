-- data/structure_art.lua: painted farm structures, made by
-- tools/pack_structures.py (don't edit by hand: run the tool).
-- anchor = where the structure's world corner (the top corner of its
-- first tile, at ground level) is in the picture, in its pixels.
-- Pictures are at 2x: 2 pixels per screen pixel.
-- A name ending in _winter is used in winter, if there is one.
return {
  -- the open workshop, a layer each (tools/build_workshop.py), 300x260
  workshop_broken = { file = "structures/workshop_broken.png", anchor = { 164, 136 } },
  workshop_broken_winter = { file = "structures/workshop_broken_winter.png", anchor = { 164, 136 } },
  workshop_floor = { file = "structures/workshop_floor.png", anchor = { 164, 136 } },
  workshop_back = { file = "structures/workshop_back.png", anchor = { 164, 136 } },
  workshop_sides = { file = "structures/workshop_sides.png", anchor = { 164, 136 } },
  workshop_bench = { file = "structures/workshop_bench.png", anchor = { 164, 136 } },
  workshop_rack = { file = "structures/workshop_rack.png", anchor = { 164, 136 } },
  workshop_posts = { file = "structures/workshop_posts.png", anchor = { 164, 136 } },
  workshop_roof = { file = "structures/workshop_roof.png", anchor = { 164, 136 } },
  workshop_roof_winter = { file = "structures/workshop_roof_winter.png", anchor = { 164, 136 } },
  fence_span_broken = { file = "structures/fence_span_broken.png", anchor = { 21.2, 31.4 } },   -- 49x62
  fence_span_mended = { file = "structures/fence_span_mended.png", anchor = { 19.3, 32.7 } },   -- 44x61
  dock_broken = { file = "structures/dock_broken.png", anchor = { 84.5, 16.4 } },   -- 109x71
  dock_mended = { file = "structures/dock_mended.png", anchor = { 91.0, 15.1 } },   -- 117x71
}
