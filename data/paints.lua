-- One tin includes the brush. Shades run from top to left to right.
local paints = {
  default = "base.paint_green",
  targets = {
    ["base.old_pump"] = {pose="pump_mended", repair=true, default="base.paint_green"},
    ["base.mailbox"] = {pose="mailbox", letter="Q"},
    ["base.farm_stand"] = {pose="farm_stand", letter="S"},
    ["base.garden_shed"] = {pose="workshop_posts", also={"workshop_back", "workshop_sides"}, clear=true},
  },
  order = {"base.paint_red", "base.paint_green", "base.paint_blue", "base.paint_yellow"},
  tins = {
    ["base.paint_red"]    = {colour="red",    shades={"apple","barn_red","barn_dark"}},
    ["base.paint_green"]  = {colour="green",  shades={"leaf","leaf","leaf_dark"}},
    ["base.paint_blue"]   = {colour="blue",   shades={"lake_light","lake","lake_dark"}},
    ["base.paint_yellow"] = {colour="yellow", shades={"wheat_light","wheat","wheat_dark"}},
  },
}
return paints
