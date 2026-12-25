-- data/liftoff.lua: buildings whose roof lifts off (Hans, 2026-12-15).
-- When Thea walks through the door of one of these, there's no zoom: the
-- roof and front walls fade away and the rooms show in place, at the same
-- size as the farm around them. Everything beyond a small ring round the
-- building fades to paper, so the player's eye stays inside.
--
-- Each entry is an indoor region (src/map.lua) whose front door is on the
-- farm. Its way out (E) is lined up with the farm door (D), so the rooms sit
-- where the house stands. It only looks right when the rooms are the same
-- size as the building outside: the farmhouse is being reshaped for that.
-- Buildings not listed keep the old zoom through the door.
return {
  buildings = {
    house = true,                       -- the farmhouse's ground floor
    house_up = { above = "house" },     -- its attic: shown over the ground floor
  },
  storey = 32,             -- how far up an upper floor is drawn (screen units)
  dimBelow = 0.45,         -- how much the floor below dims while Thea is upstairs
  fadeTime = 0.45,         -- seconds for the roof to fade away or come back
  walkThroughTime = 0.4,   -- seconds Thea takes to glide through a doorway
  ring = 3,                -- tiles round the building that stay clear
  paper = 0.82,            -- how strongly the rest fades to paper (0 to 1)
}
