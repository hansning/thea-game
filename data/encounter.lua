-- First outdoor encounter. Seconds, world pixels and stamina points.
return {
  reach = 120, retreat = 192, tired = 8,
  settle = 1,   -- B must be left alone this long after a fight before it offers a knock-out
  lasso = { reach = 72, flight = 0.35, confirm = 2 },
  -- no tool in hand: a clap stops a rush, but doesn't tire the animal (the tools: data/tools.lua "defence")
  hands = { reach = 52, tire = 0, wait = 8, rest = 0 },
  cat = { stamina = 10, cost = 2, range = 54, windup = 0.35, dash = 0.2, rest = 0.8 },
  raccoon = { stamina = 3, warning = 0.85, speed = 156, rest = 1.2, steps = 3 },
  patterns = {
    veteran = { hint = "Veteran raccoon", stamina = 8,
      warning = 1.1, speed = 180, rest = 1.8, steps = 5 },
    bold = { hint = "Bold raccoon · Long rush, long rest", stamina = 4,
      warning = 1.1, speed = 180, rest = 1.8, steps = 5 },
    quick = { hint = "Quick raccoon · Short, frequent rushes", stamina = 3,
      warning = 0.7, speed = 140, rest = 0.8, steps = 2 },
  },
  dodge = { duration = 0.2, speed = 190, cooldown = 0.85 },
}
