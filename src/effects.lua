-- src/effects.lua: little bursts of pixels that make actions feel good.
-- A "particle" is one tiny square that flies, falls and fades away.
-- Nothing here changes the game; it only draws.

local palette = require("data.palette")
local sprites = require("src.sprites")
local iso = require("src.iso")

local effects = {}
local particles = {}
local popups = {}      -- things that rise and fade, like a picked carrot

local function add(x, y, vx, vy, colour, life, size, gravity)
  table.insert(particles, {
    x = x, y = y, vx = vx, vy = vy, colour = colour,
    ox = x, oy = y,      -- where it started: it's drawn relative to this spot
    life = life, maxLife = life, size = size or 1, gravity = gravity or 0,
  })
end

-- A puff of soil, for planting
-- A brief curl in the turned earth, using the same fading dots as the clods.
function effects.worm(x, y)
  for i = -4, 4 do
    add(x+i, y+math.sin(i), 0, 1, "rosecoat", 1.2, 2)
  end
end

function effects.dust(x, y)
  for i = 1, 14 do
    local a = math.random() * math.pi * 2
    local speed = 25 + math.random() * 35
    local colour = (i % 3 == 0) and "sand_light" or "soil_light"
    add(x, y, math.cos(a) * speed, math.sin(a) * speed * 0.5 - 35, colour, 0.5, 3, 140)
  end
end

-- A sparkle, for a happy moment (planted, picked)
function effects.sparkle(x, y)
  for i = 1, 8 do
    local a = i / 8 * math.pi * 2
    add(x, y, math.cos(a) * 45, math.sin(a) * 45, i % 2 == 0 and "wheat_light" or "cream", 0.35, 2)
  end
end

-- Little wind lines, for a shoo or a broom sweep
function effects.whoosh(x, y, dirX, dirY)
  for i = 1, 6 do
    local spread = (math.random() - 0.5) * 30
    add(x + dirY * spread * 0.4, y + dirX * spread * 0.4,
        dirX * 110 + dirY * spread, dirY * 110 + dirX * spread, "cream", 0.25, 2)
  end
end

-- Clods of earth flying up, for the broadfork
function effects.clods(x, y)
  for i = 1, 10 do
    local a = -math.pi / 2 + (math.random() - 0.5) * 2
    local speed = 50 + math.random() * 40
    add(x + (math.random() - 0.5) * 12, y, math.cos(a) * speed, math.sin(a) * speed,
        i % 2 == 0 and "soil_dark" or "soil_light", 0.55, 3, 260)
  end
end

-- Water drops falling onto a bed
function effects.water(x, y)
  for i = 1, 14 do
    add(x + (math.random() - 0.5) * 18, y - 16 - math.random() * 8,
        (math.random() - 0.5) * 10, 40 + math.random() * 40, i % 3 == 0 and "cream" or "lake_light", 0.4, 2, 200)
  end
end

-- A splash, for filling the can at the well
function effects.splash(x, y)
  for i = 1, 12 do
    local a = -math.pi / 2 + (math.random() - 0.5) * 2.4
    local speed = 40 + math.random() * 40
    add(x, y, math.cos(a) * speed, math.sin(a) * speed, i % 3 == 0 and "cream" or "lake_light", 0.5, 2, 220)
  end
end

-- Grass clippings flying off the scythe, for mowing
function effects.clippings(x, y, dirX)
  for i = 1, 16 do
    local a = -math.pi / 2 + (math.random() - 0.5) * 2.2
    local speed = 40 + math.random() * 50
    add(x + (math.random() - 0.5) * 16, y + (math.random() - 0.5) * 8,
        math.cos(a) * speed + dirX * 30, math.sin(a) * speed,
        i % 3 == 0 and "wheat" or (i % 3 == 1 and "grass_light" or "grass"), 0.6, 2, 180)
  end
end

-- A few seeds and bits of leaf flicked up when Thea pushes into tall grass
function effects.rustle(x, y)
  for i = 1, 4 do
    add(x + (math.random() - 0.5) * 12, y - 4 - math.random() * 6,
        (math.random() - 0.5) * 30, -20 - math.random() * 25,
        i % 2 == 0 and "wheat_light" or "grass_light", 0.45, 1, 120)
  end
end

-- A few drips, poured from the can a little at a time
function effects.drip(x, y)
  for i = 1, 3 do
    add(x + (math.random() - 0.5) * 6, y, (math.random() - 0.5) * 8, 50 + math.random() * 30,
        i == 1 and "cream" or "lake_light", 0.35, 2, 220)
  end
end

-- A picked carrot rises from the plot and fades
-- Little hearts drifting up, for petting or feeding an animal
function effects.hearts(x, y)
  for i = 1, 5 do
    add(x + (math.random() - 0.5) * 14, y, (math.random() - 0.5) * 12, -25 - math.random() * 20,
        i % 2 == 0 and "apple" or "thea", 0.9, 2)
  end
end

-- A picked crop pops up and fades. crop = the crop's ID
-- (data/crops.lua), drawn ripe.
function effects.pickUp(x, y, crop)
  table.insert(popups, { x = x, y = y, ox = x, oy = y, t = 0, life = 0.7, crop = crop or "base.carrot" })
end

function effects.update(dt)
  for i = #particles, 1, -1 do
    local p = particles[i]
    p.vy = p.vy + p.gravity * dt
    p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
    p.life = p.life - dt
    if p.life <= 0 then table.remove(particles, i) end
  end
  for i = #popups, 1, -1 do
    local p = popups[i]
    p.t = p.t + dt
    if p.t >= p.life then table.remove(popups, i) end
  end
end

-- Each burst is drawn around the isometric spot where it started; the way
-- it flies and falls from there stays on screen, like before.
local function screen(p)
  local sx, sy = iso.point(p.ox, p.oy)
  return sx + p.x - p.ox, sy + p.y - p.oy
end

function effects.draw()
  for _, p in ipairs(particles) do
    love.graphics.setColor(palette.get(p.colour, math.min(1, p.life / p.maxLife * 2)))
    local x, y = screen(p)
    love.graphics.rectangle("fill", math.floor(x), math.floor(y), p.size, p.size)
  end
  for _, p in ipairs(popups) do
    local k = p.t / p.life
    local x, y = screen(p)
    love.graphics.setColor(1, 1, 1, 1 - k * k)
    sprites.drawProduce(p.crop, math.floor(x - 12), math.floor(y - 14 - k * 18), 1)
  end
end

return effects
