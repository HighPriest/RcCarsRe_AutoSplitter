local splitComparison = dofile("mod/rccars_speedrun/scripts/lib/split_comparison.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local SURF, FISHERS, FORT, WAR_PATH = 1, 2, 3, 10

local function split(event, realTime, inGameTime)
  return {event = event, realTime = realTime, inGameTime = inGameTime}
end

local BEST = {split(SURF, 100, 80), split(FORT, 250, 200), split(WAR_PATH, 500, 400)}

test("compares each event with the same event of the best run", function()
  local rows = splitComparison.rows(
    {split(FORT, 240, 210), split(SURF, 330, 290), split(FISHERS, 400, 350)}, nil, BEST, "realTime")

  expectEqual(rows, {
    {event = FORT, time = 240, difference = -10, isCurrent = false},
    {event = SURF, time = 330, difference = 230, isCurrent = false},
    {event = FISHERS, time = 400, isCurrent = false},
  })
end)

test("compares the time that was asked for", function()
  local rows = splitComparison.rows({split(FORT, 240, 210)}, nil, BEST, "inGameTime")

  expectEqual(rows, {{event = FORT, time = 210, difference = 10, isCurrent = false}})
end)

test("adds the current event with its time in the best run", function()
  local rows = splitComparison.rows({}, FORT, BEST, "realTime")
  expectEqual(rows, {{event = FORT, bestTime = 250, isCurrent = true}})

  local rowsWithoutBest = splitComparison.rows({}, FORT, {}, "realTime")
  expectEqual(rowsWithoutBest, {{event = FORT, isCurrent = true}})
end)

test("marks an event that is raced again instead of adding it twice", function()
  local rows = splitComparison.rows({split(SURF, 90, 70)}, SURF, BEST, "realTime")

  expectEqual(rows, {{event = SURF, time = 90, difference = -10, isCurrent = true}})
end)

test("prefers the run that finished earlier in the time that is asked for", function()
  local splits = {split(WAR_PATH, 490, 410)}

  expectEqual(splitComparison.isFaster(splits, BEST, "realTime"), true)
  expectEqual(splitComparison.isFaster(splits, BEST, "inGameTime"), false)
  expectEqual(splitComparison.isFaster(splits, {}, "inGameTime"), true)
end)
