-- src/save.lua: saving and loading the farm.
--
-- The game saves each morning when Thea wakes up, and loads the newest save
-- when it starts. Saves are plain text (a Lua table), so you can open one
-- and read it.
--
-- Where saves go: LÖVE's save folder. On the R36 Max the PortMaster launcher
-- points this at ports/thea/conf/, inside the game's own folder.
--
-- Safe saving: if the power cuts out halfway through writing a file, that
-- file is broken. So we take turns between two files, slot1 and slot2, and
-- each save ends with an "end" marker. When loading we pick the newest file
-- that is complete. A broken write can only ever spoil the older copy.

local save = {}

local FILES = { "thea-slot1.sav", "thea-slot2.sav" }
local END_MARK = "-- end of save"
save.VERSION = 4   -- bump this if the save layout ever changes
-- Version history (older saves still load; see farm.loadData):
--   1: plots saved in list order
--   2: plots saved with their column and row (so new trees or map changes
--      can't shift a plot's data onto the wrong tile)
--   3: wild animals' trust, by animal ID
--   4: money, the farm stand, seed orders, and seeds that run out (older
--      saves get the starting money and carrot seeds: market.loadData)
local OLDEST = 1

-- Turn a Lua value (numbers, strings, true/false, tables) into text
local function serialize(value, out)
  local t = type(value)
  if t == "number" then
    -- whole numbers stay whole; others keep 4 decimal places (plenty)
    out[#out + 1] = value == math.floor(value) and string.format("%d", value)
      or string.format("%.4f", value)
  elseif t == "string" then
    out[#out + 1] = string.format("%q", value)
  elseif t == "boolean" then
    out[#out + 1] = tostring(value)
  elseif t == "table" then
    out[#out + 1] = "{"
    for k, v in pairs(value) do
      if type(k) == "string" and k:match("^[%a_][%w_]*$") then
        out[#out + 1] = k .. "="
      else
        out[#out + 1] = "["; serialize(k, out); out[#out + 1] = "]="
      end
      serialize(v, out)
      out[#out + 1] = ","
    end
    out[#out + 1] = "}"
  else
    out[#out + 1] = "nil"
  end
end

-- Read one save file. Returns the data table, or nil if it's missing or broken.
local function readFile(name)
  if not love.filesystem.getInfo(name) then return nil end
  local text = love.filesystem.read(name)
  if not text or not text:find(END_MARK, 1, true) then return nil end   -- cut short
  local chunk = loadstring(text)
  if not chunk then return nil end
  setfenv(chunk, {})          -- the save can't touch anything else in the game
  local ok, data = pcall(chunk)
  if not ok or type(data) ~= "table" or type(data.version) ~= "number"
     or data.version < OLDEST or data.version > save.VERSION then return nil end
  data.file = name
  return data
end

-- The newest complete save, or nil if there isn't one
function save.load()
  local best
  for _, name in ipairs(FILES) do
    local data = readFile(name)
    if data and (not best or data.count > best.count) then best = data end
  end
  -- An older save gets copied once before the game changes it, just in case
  if best and best.version < save.VERSION then
    local backup = "thea-backup-v" .. best.version .. ".sav"
    if not love.filesystem.getInfo(backup) then
      love.filesystem.write(backup, love.filesystem.read(best.file))
    end
  end
  return best
end

-- Write the game. data is a table (see main.lua's gatherSave).
-- Returns true if it worked, or false and a reason.
function save.write(data)
  local newest = save.load()
  data.version = save.VERSION
  data.file = nil
  data.count = (newest and newest.count or 0) + 1     -- which save is newer
  local name = FILES[data.count % 2 + 1]              -- take turns: slot1, slot2, slot1...
  local out = { "return " }
  serialize(data, out)
  out[#out + 1] = "\n" .. END_MARK .. "\n"
  local ok, err = love.filesystem.write(name, table.concat(out))
  if not ok then return false, err end
  -- read it straight back to make sure it really landed on the card
  if not readFile(name) then return false, "the save didn't read back" end
  return true
end

-- Remove both save files (for starting a new farm)
function save.clear()
  for _, name in ipairs(FILES) do love.filesystem.remove(name) end
end

return save
