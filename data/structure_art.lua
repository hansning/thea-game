-- data/structure_art.lua: painted farm structures, made by
-- tools/pack_structures.py (don't edit by hand: run the tool).
-- anchor = where the structure's world corner (the top corner of its
-- first tile, at ground level) is in the picture, in its pixels.
-- Pictures are at 2x: 2 pixels per screen pixel.
return {
  garden_shed_broken = { file = "structures/garden_shed_broken.png", anchor = { 80, 72 } },   -- 160x156 (tools/build_leanto.py)
  garden_shed_mended = { file = "structures/garden_shed_mended.png", anchor = { 80, 72 } },   -- 160x156 (the same)
  fence_span_broken = { file = "structures/fence_span_broken.png", anchor = { 21.2, 31.4 } },   -- 49x62
  fence_span_mended = { file = "structures/fence_span_mended.png", anchor = { 19.3, 32.7 } },   -- 44x61
  dock_broken = { file = "structures/dock_broken.png", anchor = { 84.5, 16.4 } },   -- 109x71
  dock_mended = { file = "structures/dock_mended.png", anchor = { 91.0, 15.1 } },   -- 117x71
}
