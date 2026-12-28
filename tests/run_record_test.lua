local runRecord = dofile("mod/rccars_speedrun/scripts/lib/run_record.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local MAX_SETTING_BYTES = 1000

local function recordWithSplits(count)
  local splits = {}
  for event = 1, count do
    splits[event] = {event = event, realTime = event * 9999.999, inGameTime = event * 8888.888}
  end
  return {
    processStartedAt = 1798466661.234,
    startedAt = 1798466690.5,
    completedRacesTime = 88888.88,
    splits = splits,
  }
end

test("restores what it stored, with and without splits", function()
  for _, count in ipairs({0, 1, 10}) do
    local record = recordWithSplits(count)
    expectEqual(runRecord.decode(runRecord.encode(record)), record)
  end
end)

test("fits a complete run into one setting", function()
  assert(#runRecord.encode(recordWithSplits(10)) <= MAX_SETTING_BYTES)
end)

test("accepts spaces that the settings file adds at the end", function()
  local record = recordWithSplits(2)
  expectEqual(runRecord.decode(runRecord.encode(record) .. "   "), record)
end)

test("rejects text that is missing, damaged or from another version", function()
  local text = runRecord.encode(recordWithSplits(1))

  expectEqual(runRecord.decode(""), nil)
  expectEqual(runRecord.decode("1 1798466661.234 17984"), nil)
  expectEqual(runRecord.decode((text:gsub("^1", "2"))), nil)
end)
