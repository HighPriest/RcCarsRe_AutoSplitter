local Run = dofile("mod/rccars_speedrun/scripts/lib/run.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local SURF, FISHERS, FORT, WAR_PATH = 1, 2, 3, 10
local STARTED_AT = 5000

local function finishRace(run, event, realTime, raceTime, place)
  run:startRace(event)
  run:finishRace(STARTED_AT + realTime, raceTime, place)
end

test("is idle and shows no time before it starts", function()
  local run = Run.new()

  expectEqual(run:phase(), "idle")
  expectEqual(run:realTime(STARTED_AT), 0)
  expectEqual(run:inGameTime(), 0)
end)

test("ignores races while idle", function()
  local run = Run.new()

  finishRace(run, WAR_PATH, 100, 90, 1)

  expectEqual(run:phase(), "idle")
  expectEqual(run:inGameTime(), 0)
  expectEqual(run.splits, {})
end)

test("counts real time from the start, also outside races", function()
  local run = Run.new(STARTED_AT)

  expectEqual(run:phase(), "running")
  expectEqual(run:realTime(STARTED_AT), 0)
  expectEqual(run:realTime(STARTED_AT + 12.5), 12.5)
  expectEqual(run:inGameTime(), 0)
end)

test("splits events in the order they are finished, with both times", function()
  local run = Run.new(STARTED_AT)

  finishRace(run, FORT, 100, 80, 1)
  finishRace(run, SURF, 200, 70, 1)

  expectEqual(run.splits, {
    {event = FORT, realTime = 100, inGameTime = 80},
    {event = SURF, realTime = 200, inGameTime = 150},
  })
end)

test("splits an event finished in the last place", function()
  local run = Run.new(STARTED_AT)

  finishRace(run, FISHERS, 100, 80, 6)

  expectEqual(run.splits, {{event = FISHERS, realTime = 100, inGameTime = 80}})
end)

test("counts a repeated event without splitting again", function()
  local run = Run.new(STARTED_AT)

  finishRace(run, SURF, 100, 80, 3)
  finishRace(run, SURF, 200, 75, 1)

  expectEqual(run.splits, {{event = SURF, realTime = 100, inGameTime = 80}})
  expectEqual(run:inGameTime(), 155)
end)

test("goes on after War Path is lost and finishes when it is won", function()
  local run = Run.new(STARTED_AT)

  finishRace(run, WAR_PATH, 300, 200, 2)
  expectEqual(run:phase(), "running")
  expectEqual(run.splits, {})

  finishRace(run, WAR_PATH, 600, 190, 1)
  expectEqual(run:phase(), "finished")
  expectEqual(run.splits, {{event = WAR_PATH, realTime = 600, inGameTime = 390}})
end)

test("keeps both times still after the finish", function()
  local run = Run.new(STARTED_AT)
  finishRace(run, WAR_PATH, 600, 190, 1)

  finishRace(run, SURF, 700, 80, 1)

  expectEqual(run:realTime(STARTED_AT + 900), 600)
  expectEqual(run:inGameTime(), 190)
  expectEqual(#run.splits, 1)
end)

test("counts races outside the championship without splitting", function()
  local run = Run.new(STARTED_AT)

  finishRace(run, nil, 100, 60, 1)

  expectEqual(run:inGameTime(), 60)
  expectEqual(run.splits, {})
end)

test("shows the current race live and takes it off again when it is left", function()
  local run = Run.new(STARTED_AT)
  finishRace(run, SURF, 100, 80, 1)

  run:startRace(FISHERS)
  run:updateRace(33.3)
  expectEqual(run:isRacing(), true)
  expectEqual(run:inGameTime(), 113.3)

  run:leaveRace()
  expectEqual(run:isRacing(), false)
  expectEqual(run:inGameTime(), 80)
end)

test("counts only the last attempt when a race is started again", function()
  local run = Run.new(STARTED_AT)

  run:startRace(nil)
  run:updateRace(40)
  finishRace(run, nil, 200, 65, 1)

  expectEqual(run:inGameTime(), 65)
end)

test("continues from a run's saved values", function()
  local splits = {{event = SURF, realTime = 100, inGameTime = 80}}
  local run = Run.new(STARTED_AT, 95, splits)

  finishRace(run, SURF, 200, 70, 1)
  finishRace(run, FISHERS, 300, 60, 1)

  expectEqual(run.splits, {
    {event = SURF, realTime = 100, inGameTime = 80},
    {event = FISHERS, realTime = 300, inGameTime = 225},
  })
end)
