-- src/save.lua: saving and loading the farm.
--
-- The game saves each morning when Thea wakes up, or from the pause menu
-- when saving and quitting. Saves are plain text (a Lua table), so you can
-- open one and read it.
--
-- Where saves go: LÖVE's save folder. On the R36 Max the PortMaster launcher
-- points this at ports/thea/conf/, inside the game's own folder.
--
-- Safe saving: if the power cuts out halfway through writing a file, that
-- file is broken. So we take turns between two files, slot1 and slot2, and
-- each save ends with an "end" marker. When loading we pick the newest file
-- that is complete. A broken write can only ever spoil the older copy.
--
-- There are three save spots for real games, plus one for testing mode, each
-- with its own pair of files. save.use(spot) picks which one everything else
-- here reads and writes, so testing can never touch a real farm.

local save = {}

save.SPOTS = 3            -- how many real games can be kept
-- The testing farm keeps the file names from before there were spots
local SPOT_FILES = { testing = { "thea-slot1.sav", "thea-slot2.sav", backup = "thea-backup-v" } }
for i = 1, save.SPOTS do
  local name = "thea-game" .. i
  SPOT_FILES[i] = { name .. "-a.sav", name .. "-b.sav", backup = name .. "-backup-v" }
end
local files = SPOT_FILES.testing      -- the spot in use
local END_MARK = "-- end of save"
local OPTIONS_FILE = "thea-options.txt"
save.VERSION = 32   -- bump this if the save layout ever changes
-- Version history (older saves still load; see farm.loadData):
--   1: plots saved in list order
--   2: plots saved with their column and row (so new trees or map changes
--      can't shift a plot's data onto the wrong tile)
--   3: wild animals' trust, by animal ID
--   4: money, the farm stand, seed orders, and seeds that run out (older
--      saves get the starting money and carrot seeds: market.loadData)
--   5: the area map got its new shape (2026-12-21): the explored land of
--      older saves is dropped, since it belongs to the old shape
--   6: optional nicknames by companion ID (critters.loadData defaults to nil) and
--      the rescued raccoon's colour (older residents have the ordinary coat)
--   7: the farm was laid out again like the painting (2026-12-22): crops and
--      worked ground move to the new beds (src/farm_move.lua)
--   8: the house, shed and greenhouse stand in one row (2026-12-22): the fenced
--      bed that was there moves to the end of the row with its crops (src/farm_move.lua)
--   9: individual companion profiles (older animals get a species default)
--  10: companion stage and chosen look by ID (src/stages.lua)
--  11: paint colour by farm object ID (green by default)
--  12: coop, individual hens, mail orders and waiting eggs
--  13: remember helpful neighbours and weeds on each crop
--  14: mornings left on a seed ribbon, absent on older farms
--  15: compost bin, ingredients, warm mornings and enriched soil
--  16: trellises stay on their plots across harvests
--  17: cold cellar and nights kept cold per batch
--  18: how long a season is, and how far the date is ahead of the day number
--      (src/day.lua). Older farms had 10-day seasons,
--      and crops grew five times faster (farm.loadData keeps them as far along)
--  19: last harvested family and tired or lively beds
--  20: garden pests and the first ladybug rescue
--  21: the farm buildings stand on one line with room between them: the fenced
--      bed moves with its crops (src/farm_move.lua)
--  22: the neighbours' farms grew, which moved the North Woods down the grid: picked
--      shrubs and sap taps move with it (src/plants.lua)
--  23: Gather autumn leaves for fibre and splash through drying puddles
--  24: Craft and lift stepping stones, garden edging and paintable birdhouses
--  25: Weekly village requests with optional handover and kind expiry
--  26: clothes are worn in pieces: a top, a bottom, shoes, an accessory (src/wardrobe.lua)
--  27: Optional winter chores at covers, the coop and fallen branches
--  28: Slugs after rain and a movable stone shelter for a garden toad
--  29: last morning find per companion (absent on older farms)
--  30: picking dates on the farm stand (absent on older farms)
--  31: the garden shed is an open workshop, 3 x 4 tiles; what stood there moves (src/farm_move.lua)
--  32: the barn moved into the field by the gate, the farm stand and mailbox to the gate, the
--      stones to the far corner; what stood there moves (src/farm_move.lua)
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

-- (the speed counter is on for now, while Hans hunts for slow spots: 2026-12-25)
local function defaultOptions()
  return { music = 7, sound = 7, showHints = true, showFps = true }
end

-- Options are separate from the farm, so starting a new game keeps them.
function save.loadOptions()
  if not love.filesystem.getInfo(OPTIONS_FILE) then return defaultOptions() end

  local text, err = love.filesystem.read(OPTIONS_FILE)
  if not text then return defaultOptions(), err or "could not read options" end

  local options = defaultOptions()
  local foundLine = false
  for line in text:gmatch("[^\r\n]+") do
    foundLine = true
    local key, value = line:match("^([%a]+)=([%w]+)$")
    if not key then return defaultOptions(), "options file is invalid" end

    if key == "music" or key == "sound" then
      local volume = tonumber(value)
      if not volume or volume < 0 or volume > 10 or volume % 1 ~= 0 then
        return defaultOptions(), "options volume is invalid"
      end
      options[key] = volume
    elseif key == "showHints" then
      if value ~= "true" and value ~= "false" then
        return defaultOptions(), "button hints setting is invalid"
      end
      options.showHints = value == "true"
    elseif key == "showFps" then        -- the speed (frames a second) in the corner
      options.showFps = value == "true"
    else
      return defaultOptions(), "unknown option: " .. key
    end
  end
  if not foundLine then return defaultOptions(), "options file is empty" end
  return options
end

-- Returns true if the small settings file was written and read back correctly.
function save.writeOptions(options)
  if type(options) ~= "table" then return false, "options must be a table" end
  for _, key in ipairs({ "music", "sound" }) do
    local value = options[key]
    if type(value) ~= "number" or value < 0 or value > 10 or value % 1 ~= 0 then
      return false, key .. " volume must be a whole number from 0 to 10"
    end
  end
  if type(options.showHints) ~= "boolean" then return false, "button hints setting must be on or off" end

  local text = "music=" .. options.music .. "\nsound=" .. options.sound
    .. "\nshowHints=" .. tostring(options.showHints)
    .. "\nshowFps=" .. tostring(options.showFps == true) .. "\n"
  local ok, err = love.filesystem.write(OPTIONS_FILE, text)
  if not ok then return false, err end
  local written, readErr = love.filesystem.read(OPTIONS_FILE)
  if written ~= text then return false, readErr or "options did not read back correctly" end
  return true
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
     or data.version < OLDEST or type(data.count) ~= "number" then return nil end
  if data.version > save.VERSION then return nil, true end
  data.file = name
  return data
end

-- The newest complete save in a spot, or nil if there isn't one.
-- The second answer is true if a newer version of the game saved there.
local function newestIn(spotFiles)
  local best, newer
  for _, name in ipairs(spotFiles) do
    local data, future = readFile(name)
    newer = newer or future
    if data and (not best or data.count > best.count) then best = data end
  end
  return best, newer
end

local function scan()
  local best, newer = newestIn(files)
  -- An older save gets copied once before the game changes it, just in case
  if best and best.version < save.VERSION then
    local backup = files.backup .. best.version .. ".sav"
    if not love.filesystem.getInfo(backup) then
      love.filesystem.write(backup, love.filesystem.read(best.file))
    end
  end
  return best, newer
end

-- Choose the spot to play in: 1 to save.SPOTS, or "testing"
function save.use(spot)
  files = assert(SPOT_FILES[spot], "no such save spot")
end

-- What the start screen shows for a spot, without choosing it. status is
-- "empty", "saved", "newer" (a newer game saved it) or "broken" (can't be read);
-- summary is the hero's name, date and money (src/game_save.lua).
function save.peek(spot)
  local best, newer = newestIn(SPOT_FILES[spot])
  if newer then return { status = "newer" } end
  if best then return { status = "saved", summary = best.summary or {} } end
  for _, name in ipairs(SPOT_FILES[spot]) do
    if love.filesystem.getInfo(name) then return { status = "broken" } end
  end
  return { status = "empty" }
end

function save.load()
  return (scan())
end

-- Write the game. data is a table (see main.lua's gatherSave).
-- Returns true if it worked, or false and a reason.
function save.write(data)
  local newest, newer = scan()
  if newer then return false, "A newer game saved this farm. Update before saving." end
  data.version = save.VERSION
  data.file = nil
  data.count = (newest and newest.count or 0) + 1     -- which save is newer
  local name = files[data.count % 2 + 1]              -- take turns: slot1, slot2, slot1...
  local out = { "return " }
  serialize(data, out)
  out[#out + 1] = "\n" .. END_MARK .. "\n"
  local ok, err = love.filesystem.write(name, table.concat(out))
  if not ok then return false, err end
  -- read it straight back to make sure it really landed on the card
  if not readFile(name) then return false, "the save didn't read back" end
  return true
end

-- Remove both save files of the spot in use (for starting a new farm)
function save.clear()
  for _, name in ipairs(files) do love.filesystem.remove(name) end
end

return save
