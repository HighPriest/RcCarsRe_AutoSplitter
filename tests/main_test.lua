local FakeGame = dofile("tests/fake_game.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local QUICK_RACE, GHOST_RACE, TRAINING, CHAMPIONSHIP, SPLIT_SCREEN = 1, 2, 4, 5, 9
local SURF, FISHERS, WAR_PATH = 1, 2, 10

local function completeRace(game, mode, event, seconds, place)
  game:startRace(mode, event)
  game:drive(seconds)
  game:finishRace(place)
end

test("has no run after a cancelled profile or a declined New Championship", function()
  local game = FakeGame.launch()

  game:cancelNewProfile()
  game:declineNewChampionship()
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

  expectEqual(game:savedRun(), nil)
end)

test("starts a run when a profile is created", function()
  local game = FakeGame.launch()

  game:createProfile()
  game:wait(20)
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

  expectEqual(game:savedRun().splits, {{event = SURF, realTime = 80, inGameTime = 60}})
end)

test("starts a run when New Championship is accepted", function()
  local game = FakeGame.launch()

  game:acceptNewChampionship()
  game:wait(10)
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

  expectEqual(game:savedRun().splits, {{event = SURF, realTime = 70, inGameTime = 60}})
end)

test("replaces an active run when another one starts", function()
  for _, startAgain in ipairs({"createProfile", "acceptNewChampionship"}) do
    local game = FakeGame.launch()
    game:createProfile()
    completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

    game[startAgain](game)
    expectEqual(game:savedRun().splits, {})
    expectEqual(game:savedRun().completedRacesTime, 0)

    completeRace(game, CHAMPIONSHIP, SURF, 50, 1)
    expectEqual(game:savedRun().splits, {{event = SURF, realTime = 50, inGameTime = 50}})
  end
end)

test("keeps an active run after a cancelled profile or a declined New Championship", function()
  local game = FakeGame.launch()
  game:createProfile()
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)
  local before = game:savedRun()

  game:cancelNewProfile()
  game:declineNewChampionship()

  expectEqual(game:savedRun(), before)
end)

test("counts pauses and quit races only in real time", function()
  local game = FakeGame.launch()
  game:createProfile()

  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(25)
  game:quitRace()

  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(30)
  game:pause(15)
  game:drive(40)
  game:finishRace(1)

  expectEqual(game:savedRun().splits, {{event = SURF, realTime = 110, inGameTime = 70}})
end)

test("counts unpaid, quick, ghost and training races in both times", function()
  local game = FakeGame.launch()
  game:createProfile()

  completeRace(game, CHAMPIONSHIP, SURF, 60, 6)
  completeRace(game, QUICK_RACE, FISHERS, 50, 1)
  completeRace(game, GHOST_RACE, FISHERS, 20, 1)
  completeRace(game, TRAINING, FISHERS, 40, 1)
  completeRace(game, CHAMPIONSHIP, FISHERS, 30, 4)

  expectEqual(game:savedRun().splits, {
    {event = SURF, realTime = 60, inGameTime = 60},
    {event = FISHERS, realTime = 212, inGameTime = 200},
  })
end)

test("counts split screen races only in real time", function()
  local game = FakeGame.launch()
  game:createProfile()

  completeRace(game, SPLIT_SCREEN, SURF, 40, 1)
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

  expectEqual(game:savedRun().splits, {{event = SURF, realTime = 103, inGameTime = 60}})
end)

test("finishes when War Path is won, not when it is lost", function()
  local game = FakeGame.launch()
  game:createProfile()

  completeRace(game, CHAMPIONSHIP, WAR_PATH, 100, 2)
  expectEqual(game:savedRun().splits, {})

  completeRace(game, CHAMPIONSHIP, WAR_PATH, 90, 1)
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)
  expectEqual(game:savedRun().splits, {{event = WAR_PATH, realTime = 193, inGameTime = 190}})
end)

test("continues a run after the game was closed during a race", function()
  local game = FakeGame.launch()
  game:createProfile()
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)
  game:startRace(CHAMPIONSHIP, FISHERS)
  game:drive(25)

  game:restart(100)
  completeRace(game, CHAMPIONSHIP, FISHERS, 50, 1)

  local splits = game:savedRun().splits
  expectEqual(splits[1], {event = SURF, realTime = 60, inGameTime = 60})
  expectEqual(splits[2].inGameTime, 110)
  local realTimeError = splits[2].realTime - (60 + 3 + 25 + 100 + 8 + 50)
  assert(math.abs(realTimeError) <= 1, "real time is off by " .. realTimeError)
end)

test("keeps the exact real time when the mod is reloaded", function()
  local game = FakeGame.launch()
  game:createProfile()

  game:wait(10.4)
  game:loadMod()
  game:wait(10.4)
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

  expectEqual(game:savedRun().splits, {{event = SURF, realTime = 80.8, inGameTime = 60}})
end)

test("keeps the same real time after a restart, with or without a mod reload", function()
  local function realTimeAfterRestart(reloadsMod)
    local game = FakeGame.launch()
    game:createProfile()
    game:restart(100.6)
    game:wait(10.7)
    if reloadsMod then game:loadMod() end
    completeRace(game, CHAMPIONSHIP, SURF, 60, 1)
    return game:savedRun().splits[1].realTime
  end

  expectEqual(realTimeAfterRestart(true), realTimeAfterRestart(false))
end)

test("ignores a damaged saved run", function()
  local game = FakeGame.launch()
  game.settings.run = "1 17984"

  game:loadMod()
  completeRace(game, CHAMPIONSHIP, SURF, 60, 1)

  expectEqual(game:savedRun(), nil)
end)
