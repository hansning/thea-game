-- Average each marked part separately in each frame. Mask channels are
-- ordered red, green, blue. Unmarked pixels keep the original painting.
local recolour = {}
function recolour.partsOf(parts, mask, picture, frame)
  if not mask or not picture or mask:getWidth()~=picture:getWidth()
      or mask:getHeight()~=picture:getHeight() then return nil end
  local sums, across = {}, math.ceil(mask:getWidth()/frame[1])
  for _,name in ipairs(parts) do sums[name] = {} end
  local function part(x,y)
    local r,g,b = mask:getPixel(x,y)
    local kind = r>0.5 and parts[1] or g>0.5 and parts[2] or b>0.5 and parts[3]
    if kind then return kind, math.floor(y/frame[2])*across + math.floor(x/frame[1]) end
  end
  for y = 0, mask:getHeight() - 1 do
    for x = 0, mask:getWidth() - 1 do
      local kind, n = part(x, y)
      if kind then
        local r, g, b, a = picture:getPixel(x, y)
        local sum = sums[kind][n] or { 0, 0, 0, 0 }
        sums[kind][n] = sum
        sum[1], sum[2], sum[3], sum[4] = sum[1] + r * a, sum[2] + g * a, sum[3] + b * a, sum[4] + a
      end
    end
  end
  return function(x, y)
    local kind, n = part(x, y)
    if kind then return kind, sums[kind][n] end
  end
end

-- One marked pixel in its new colour, keeping the painting's light and shade
function recolour.tint(kind, colour, average, r, g, b)
  local n = average[4]
  if kind == "skin" then      -- each channel on its own, so rosy cheeks stay rosy
    return math.min(1, r * colour[1] * n / average[1]), math.min(1, g * colour[2] * n / average[2]),
      math.min(1, b * colour[3] * n / average[3])
  end
  -- (never much brighter than the average: the soft edge against the face would sparkle)
  local light = math.min(1.25, (r + g + b) * n / (average[1] + average[2] + average[3]))
  return math.min(1, colour[1] * light), math.min(1, colour[2] * light), math.min(1, colour[3] * light)
end

function recolour.mapper(parts, colours, mask, picture, frame)
  local partAt = recolour.partsOf(parts, mask, picture, frame)
  if not partAt then return nil end
  return function(x,y,r,g,b,a)
    local kind, average = partAt(x,y)
    if not kind then return nil end
    if not colours[kind] or average[4]==0 then return r,g,b,a end
    local nr,ng,nb = recolour.tint(kind,colours[kind],average,r,g,b)
    return nr,ng,nb,a
  end
end
return recolour
