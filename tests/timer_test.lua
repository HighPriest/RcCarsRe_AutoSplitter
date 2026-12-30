local FakeGame = dofile("tests/fake_game.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local QUICK_RACE, CHAMPIONSHIP, SPLIT_SCREEN = 1, 5, 9
local SURF, FISHERS, WAR_PATH = 1, 2, 10
local GREEN, RED, YELLOW = 0xFF70E070, 0xFFFF7060, 0xFFFFD040
local PICTURE_SHAPES = {{1280, 720}, {1024, 768}, {3440, 1440}}
local HUD_SCALES = {0.8, 1, 2}

-- Measured on screenshots, in HUD units.
local FREE_LEFT = {left = 0, right = 200, top = 195, bottom = 455}
local FREE_LEFT_BESIDE_TEXT = {left = 0, right = 103, top = 195, bottom = 455}
local FREE_RIGHT = {left = 600, right = 800, top = 195, bottom = 455}
local FREE_SIDES = {
  race = {left = FREE_LEFT, right = FREE_RIGHT},
  pause = {left = FREE_LEFT_BESIDE_TEXT, right = FREE_RIGHT},
  champwin = {left = FREE_LEFT_BESIDE_TEXT, right = FREE_RIGHT},
}

local function expectWithin(area, game)
  local drawn = game.hud.rectangles[1]
  assert(drawn.left >= area.left and drawn.right <= area.right
    and drawn.top >= area.top and drawn.bottom <= area.bottom,
    string.format("%s: drawn from %.1f, %.1f to %.1f, %.1f", game.hud.screen.menu,
      drawn.left, drawn.top, drawn.right, drawn.bottom))
end

local function launchWithTimer(settings)
  local game = FakeGame.launch()
  game.settings.showTimer = true
  for key, value in pairs(settings or {}) do game.settings[key] = value end
  return game
end

local function completeRace(game, event, seconds)
  game:startRace(CHAMPIONSHIP, event)
  game:drive(seconds)
  game:finishRace(1)
end

local function completeRun(game, surfSeconds, warPathSeconds)
  game:createProfile()
  completeRace(game, SURF, surfSeconds)
  completeRace(game, WAR_PATH, warPathSeconds)
end

test("shows nothing until the player switches the timer on", function()
  local game = FakeGame.launch()
  game:createProfile()
  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(10)

  expectEqual(#game.hud.texts + #game.hud.rectangles, 0)
end)

test("shows both times and the current event during a race", function()
  local game = launchWithTimer()
  game:createProfile()
  game:wait(20)
  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(65.5)

  expectEqual(game.hud:lines(), {"Real time 1:25.50", "In-game 1:05.50", "Surf"})
end)

test("shows only the times in menus and on the results page", function()
  local game = launchWithTimer()
  game:createProfile()
  completeRace(game, SURF, 60)

  for _, screen in ipairs({"championship", "results", "garage", "main"}) do
    game:showScreen(screen)
    game:wait(0)
    expectEqual(game.hud:lines(), {"Real time 1:03.00 In-game 1:00.00"})
  end
end)

test("shows no current event in a quick race", function()
  local game = launchWithTimer()
  game:createProfile()
  game:startRace(QUICK_RACE, SURF)
  game:drive(10)

  expectEqual(game.hud:lines(), {"Real time 0:10.00", "In-game 0:10.00"})
end)

test("draws nothing over a split screen race", function()
  local game = launchWithTimer()
  game:createProfile()
  game.hud.screen.split = true
  game:startRace(SPLIT_SCREEN, SURF)
  game:drive(10)

  expectEqual(#game.hud.texts + #game.hud.rectangles, 0)
end)

test("compares a run with the best one, which changes when the next run starts", function()
  local game = launchWithTimer()
  completeRun(game, 60, 100)
  game:showScreen("champwin")
  game:wait(0)
  expectEqual(game.hud:lines(),
    {"Real time 2:43.00", "In-game 2:40.00", "Surf 1:00.00", "War Path 2:43.00"})

  completeRun(game, 55, 107)
  game:loadMod()
  game:showScreen("champwin")
  game:wait(0)
  expectEqual(game.hud:lines(),
    {"Real time 2:45.00", "In-game 2:42.00", "Surf 0:55.00 -5.00", "War Path 2:45.00 +2.00"})

  game:createProfile()
  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(1)
  expectEqual(game.hud:lines(), {"Real time 0:01.00", "In-game 0:01.00", "Surf 1:00.00"})
end)

test("shows gains in green, losses in red and the current event in yellow", function()
  local game = launchWithTimer()
  completeRun(game, 60, 100)
  completeRun(game, 55, 107)
  game:showScreen("champwin")
  game:wait(0)
  expectEqual(game.hud:colorOf("-5.00"), GREEN)
  expectEqual(game.hud:colorOf("+2.00"), RED)

  game:createProfile()
  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(1)
  expectEqual(game.hud:colorOf("Surf"), YELLOW)
end)

test("keeps a best run for each of the two times", function()
  local game = launchWithTimer()
  completeRun(game, 60, 100)
  game:createProfile()
  game:wait(50)
  completeRace(game, SURF, 50)
  completeRace(game, WAR_PATH, 100)
  game:restart(1000)
  game:createProfile()

  local function bestSurfTime(timeName)
    game.settings.splitTime = timeName
    game:startRace(CHAMPIONSHIP, SURF)
    game:drive(1)
    return game.hud:lines()[3]
  end
  expectEqual(bestSurfTime("realTime"), "Surf 1:00.00")
  expectEqual(bestSurfTime("inGameTime"), "Surf 0:50.00")
end)

test("does not keep a run that was replaced before its end as the best one", function()
  local game = launchWithTimer()
  game:createProfile()
  completeRace(game, SURF, 10)
  game:acceptNewChampionship()
  game:startRace(CHAMPIONSHIP, SURF)
  game:drive(1)

  expectEqual(game.hud:lines()[3], "Surf")
end)

test("grows with the text size that the player chose", function()
  local game = launchWithTimer({size = 1})
  local function panelWidth()
    game:showScreen("race")
    game:wait(0)
    return game.hud.rectangles[1].right - game.hud.rectangles[1].left
  end
  local normalWidth = panelWidth()

  game.settings.size = 0.75
  assert(panelWidth() < normalWidth)
end)

test("is on the left, or on the side that the player chose", function()
  local game = launchWithTimer()
  game:createProfile()
  for _, screen in ipairs({"race", "pause", "champwin"}) do
    for side, area in pairs(FREE_SIDES[screen]) do
      game.settings.side = side
      game:showScreen(screen)
      game:wait(0)
      expectWithin(area, game)
    end
    game.settings.side = nil
    game:wait(0)
    expectWithin(FREE_SIDES[screen].left, game)
  end
end)

test("stays in the free space of each screen, for every text size and picture shape", function()
  local game = launchWithTimer()
  game:createProfile()
  for event = SURF, WAR_PATH - 1 do completeRace(game, event, 60) end
  game:startRace(CHAMPIONSHIP, WAR_PATH)

  for _, shape in ipairs(PICTURE_SHAPES) do
    game.hud.screen.w, game.hud.screen.h = shape[1], shape[2]
    for _, hudScale in ipairs(HUD_SCALES) do
      game.hud.scale = hudScale
      for size = 0.75, 1.5, 0.25 do
        game.settings.size = size
        for screen, area in pairs({
          race = FREE_LEFT,
          pause = FREE_LEFT_BESIDE_TEXT,
          champwin = FREE_LEFT_BESIDE_TEXT,
          results = {left = 250, right = 700, top = 20, bottom = 48},
          other = {left = 250, right = 700, top = 20, bottom = 65},
        }) do
          game:showScreen(screen)
          game:wait(0)
          expectWithin(area, game)
        end
      end
    end
  end
end)

test("leaves out the oldest events when there is no room for all", function()
  local game = launchWithTimer({size = 1.5})
  game:createProfile()
  for event = SURF, WAR_PATH - 1 do completeRace(game, event, 60) end
  game:startRace(CHAMPIONSHIP, WAR_PATH)
  game:drive(1)

  local lines = game.hud:lines()
  assert(not lines[3]:find("Surf"))
  assert(lines[#lines - 1]:find("Silo"))
  expectEqual(lines[#lines], "War Path")
end)

test("speaks the language of the game", function()
  local game = launchWithTimer()
  game.hud.language = "pl"
  game:wait(0)

  expectEqual(game.hud:lines(), {"Rzeczywisty 0:00.00 W grze 0:00.00"})
end)
