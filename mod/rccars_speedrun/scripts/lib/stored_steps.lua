-- Keeps lists of steps in the mod's settings file, which holds at most 1000 bytes in one value.

local routeRecord = rc.include("scripts/lib/route_record.lua")

-- The longest step takes 27 bytes with its comma.
local STEPS_IN_A_SETTING = 35

local storedSteps = {}

local function settingName(listName, number)
  return listName .. "." .. number
end

function storedSteps.save(listName, steps)
  local settingCount = math.ceil(#steps / STEPS_IN_A_SETTING)
  for number = 1, settingCount do
    local first = (number - 1) * STEPS_IN_A_SETTING + 1
    local part = {table.unpack(steps, first, math.min(first + STEPS_IN_A_SETTING - 1, #steps))}
    rc.setSetting(settingName(listName, number), routeRecord.encode(part))
  end

  local unused = settingCount + 1
  while rc.setting(settingName(listName, unused)) do
    rc.setSetting(settingName(listName, unused), nil)
    unused = unused + 1
  end
end

function storedSteps.load(listName)
  local records, number = {}, 1
  local record = rc.setting(settingName(listName, number))
  while record do
    table.insert(records, record)
    number = number + 1
    record = rc.setting(settingName(listName, number))
  end
  return routeRecord.decode(table.concat(records, ","))
end

return storedSteps
