local FakeGame = dofile("tests/fake_game.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local CHAMPIONSHIP = 5
local SURF, FISHERS, FORT, WAR_PATH = 1, 2, 3, 10
local RACE, BUY_PART, SELL_PART, BUY_CAR, SELL_CAR = 1, 2, 3, 4, 5
local BOOSTER, ENGINE = 1, 2
local NEW_CHAMPIONSHIP = 2
local GRAY, YELLOW, RED, WHITE = 0x909090, 0xFFD040, 0xFF6060, 0xFFFFFF
local INSTRUCTION_LIMIT = 1000000

local function openPlanner(game)
  game.menu:chooseEntry("championship")
  return game.menu
end

local function closePlanner(game)
  while #game.menu.open > 0 do game.menu:goBack() end
end

local function addRace(menu, event, hits)
  menu:press("add")
  menu:change("action", RACE)
  menu:change("event", event)
  if hits > 0 then menu:change("hits", hits) end
  menu:goBack()
end

local function addPart(menu, part, action)
  menu:press("add")
  menu:change("action", action or BUY_PART)
  menu:change("part", part)
  menu:goBack()
end

--- Buy engine 1, win Surf with 3 hits and Fort with 15, buy engine 2.
local function planShortRoute(game)
  local menu = openPlanner(game)
  addPart(menu, ENGINE)
  addRace(menu, SURF, 3)
  addRace(menu, FORT, 15)
  addPart(menu, ENGINE)
  closePlanner(game)
end

local function completeRace(game, event, hits, place)
  game:startRace(CHAMPIONSHIP, event)
  game:drive(60)
  game:hitOpponents(hits)
  game:finishRace(place or 1)
end

local function rowColors(menu)
  local colors = {}
  for number, row in ipairs(menu:item("steps").rows) do colors[number] = row.color end
  return colors
end

local function shownLines(game)
  game:wait(0)
  return game.hud:lines()
end

test("has a button on the championship screen only", function()
  local game = FakeGame.launch()

  assert(game.menu.entries.championship)
  assert(not game.menu.entries.main)
  expectEqual(game.warnings, {})
end)

test("warns when another mod has the button on the championship screen", function()
  local game = FakeGame.launch()
  game.isChampionshipButtonTaken = true

  game:restart(5)

  expectEqual(game.warnings, {
    "The route planner cannot be opened: another mod has the button on the championship screen",
  })
end)

test("plans a route and shows the balance after every step", function()
  local game = FakeGame.launch()
  planShortRoute(game)

  local menu = openPlanner(game)

  expectEqual(menu:rows("steps"), {
    "1. Buy: Engine 1|||35|0|0:00",
    "2. Surf|3|3|100|65|4:28",
    "3. Fort|15|8|325|390|8:59",
    "4. Buy: Engine 2|||35|390|8:59",
  })
  expectEqual(menu:textOf("state"), "The route works. Driving time: 8:59")
  expectEqual(menu:textOf("balance"), "")
end)

test("marks the first impossible step and names the reason", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  local menu = openPlanner(game)
  addPart(menu, BOOSTER)

  menu:selectRow("steps", 3)
  menu:press("change")
  menu:change("hits", 7)
  expectEqual(menu:textOf("state"), "3 / 5: $285, Points: 350. Hits needed: 8")
  menu:press("next")
  expectEqual(menu:textOf("state"), "4 / 5: not enough cash")
  menu:press("next")
  expectEqual(menu:textOf("state"), "5 / 5: an earlier step is not possible")
  menu:goBack()

  expectEqual(rowColors(menu), {WHITE, WHITE, WHITE, RED, WHITE})
  expectEqual(menu:textOf("state"), "Step 4: not enough cash")
end)

test("lets the player fill in only what the action uses", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  menu:press("add")

  local function usedFields()
    local used = {}
    for _, field in ipairs({"car", "event", "part", "place", "hits", "secondsAhead"}) do
      if not menu:item(field).disabled then table.insert(used, field) end
    end
    return used
  end

  expectEqual(usedFields(), {"car", "event", "place", "hits", "secondsAhead"})
  menu:change("action", BUY_PART)
  expectEqual(usedFields(), {"car", "part"})
  menu:change("action", SELL_CAR)
  expectEqual(usedFields(), {"car"})
end)

test("offers no more hits than the event pays", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  menu:press("add")

  menu:change("event", FORT)
  menu:change("hits", 15)
  menu:change("event", SURF)

  expectEqual({menu:item("hits").max, menu:item("hits").value}, {3, 3})
  menu:goBack()
  expectEqual(menu:rows("steps"), {"1. Surf|3|0|165|65|4:33"})
end)

test("plans the first event that the route does not have yet", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  addRace(menu, SURF, 0)
  addRace(menu, FORT, 0)

  menu:press("add")

  expectEqual(menu:item("event").value, FISHERS)
end)

test("moves and removes steps", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  local menu = openPlanner(game)

  menu:selectRow("steps", 4)
  assert(menu:item("down").disabled)
  menu:press("up")
  menu:press("up")
  expectEqual(menu:item("steps").selected, 2)
  menu:press("remove")
  menu:selectRow("steps", 1)
  assert(menu:item("up").disabled)
  menu:press("down")

  expectEqual({menu:rows("steps")[1], menu:rows("steps")[2]},
    {"1. Surf|3|3|165|65|4:33", "2. Buy: Engine 1|||100|65|4:33"})
end)

test("clears a route only when the player confirms it", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  local menu = openPlanner(game)

  menu:press("clear")
  menu:answer(false)
  expectEqual(#menu:rows("steps"), 4)

  menu:press("clear")
  menu:answer(true)
  expectEqual(#menu:rows("steps"), 0)
  expectEqual(menu:textOf("state"), "Add the first step.")
  for _, button in ipairs({"change", "remove", "up", "down", "done", "clear"}) do
    assert(menu:item(button).disabled, button)
  end
end)

test("keeps several routes across a restart of the game", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  local menu = openPlanner(game)
  menu:change("route", 2)
  expectEqual(#menu:rows("steps"), 0)
  addRace(menu, SURF, 1)
  closePlanner(game)

  game:restart(30)

  menu = openPlanner(game)
  expectEqual(menu:item("route").value, 2)
  expectEqual(menu:rows("steps"), {"1. Surf|1|0|155|55|4:33"})
  menu:change("route", 1)
  expectEqual(#menu:rows("steps"), 4)
end)

test("keeps the longest route, and nothing of it after it is cleared", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  for _ = 1, 100 do
    menu:press("add")
    menu:goBack()
  end
  assert(menu:item("add").disabled)
  closePlanner(game)

  game:restart(30)
  menu = openPlanner(game)
  expectEqual(#menu:rows("steps"), 100)
  menu:press("clear")
  menu:answer(true)
  addRace(menu, SURF, 0)
  closePlanner(game)

  game:restart(30)
  menu = openPlanner(game)
  expectEqual(#menu:rows("steps"), 1)
end)

test("counts earlier wins only for a New Championship", function()
  local game = FakeGame.launch()
  for event = 1, 9 do game.places[event] = event == FISHERS and 2 or 1 end
  local menu = openPlanner(game)
  addRace(menu, SURF, 3)
  for event = FORT, 9 do addRace(menu, event, 15) end
  addRace(menu, 9, 15)
  addRace(menu, WAR_PATH, 0)
  expectEqual(menu:textOf("state"), "Step 10: every other event has to be won")

  menu:change("start", NEW_CHAMPIONSHIP)
  expectEqual(menu:textOf("state"), "Step 10: every other event has to be won")

  closePlanner(game)
  game.places[FISHERS] = 1
  game:reportCareerChange()

  menu = openPlanner(game)
  assert(menu:textOf("state"):find("^The route works"), menu:textOf("state"))
end)

test("follows the route during a run", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()

  game:changeCareer("buyPart", "overkill", "engine")
  completeRace(game, SURF, 3)

  expectEqual(shownLines(game), {"Next Fort"})
  local menu = openPlanner(game)
  expectEqual(rowColors(menu), {GRAY, GRAY, YELLOW, WHITE})
  expectEqual(menu:rows("steps"), {
    "1. Buy: Engine 1|||||", "2. Surf|3||||",
    "3. Fort|15|8|325|390|4:30", "4. Buy: Engine 2|||35|390|4:30",
  })
  expectEqual(menu:item("steps").selected, 3)
  expectEqual(menu:textOf("balance"), "Now: $100, Points: 65   Plan: $100, Points: 65")
end)

test("warns before the money is spent when a race paid less than planned", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")
  completeRace(game, SURF, 3)

  completeRace(game, FORT, 7)

  expectEqual(shownLines(game), {"Next Buy: Engine 2 Step 4: not enough cash"})
  expectEqual(game.hud:colorOf("Step 4: not enough cash"), 0xFFFF7060)
  expectEqual(openPlanner(game):textOf("balance"),
    "Now: $285, Points: 350   Plan: $325, Points: 390")
end)

test("counts the hits that the rest of the route needs beside a race", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")
  completeRace(game, SURF, 3)

  game:startRace(CHAMPIONSHIP, FORT)
  game:hitOpponents(7)
  expectEqual(shownLines(game), {"Hits 7 / 8", "Lead - / 1"})
  expectEqual(game.hud:colorOf("Hits 7 / 8"), 0xFFFFFFFF)
  game:call("onHit", 2, 1)
  game:hitOpponents(1)
  expectEqual(shownLines(game), {"Hits 8 / 8", "Lead - / 0"})
  expectEqual(game.hud:colorOf("Hits 8 / 8"), 0xFF70E070)
  game:quitRace()

  game:startRace(CHAMPIONSHIP, SURF)
  expectEqual(shownLines(game), {"Hits 0"})
end)

test("shows how much lead makes up for the missing hits", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")
  completeRace(game, SURF, 3)

  game:startRace(CHAMPIONSHIP, FORT)
  game:drive(60)
  game:hitOpponents(4)
  expectEqual(shownLines(game), {"Hits 4 / 8", "Lead - / 4"})
  game:crossFinishLine(1)
  game:letNextCarDrive(2.4)
  expectEqual(shownLines(game), {"Hits 4 / 8", "Lead 2 / 4"})
  expectEqual(game.hud:colorOf("Lead 2 / 4"), 0xFFFFFFFF)

  game:showScreen("results")
  game:letNextCarDrive(0.2)
  game:hitOpponents(1)
  expectEqual(shownLines(game), {"Hits 5 / 8 Lead 3 / 3"})
  expectEqual(game.hud:colorOf("Lead 3 / 3"), 0xFF70E070)
  local strip = game.hud.rectangles[1]
  assert(math.abs(strip.left + strip.right - 800) < 0.01)
  game:leaveResults()

  expectEqual(shownLines(game), {"Next Buy: Engine 2"})
end)

test("subtracts the planned lead from the hits, but not from the lead goal", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  addRace(menu, SURF, 1)
  menu:press("change")
  menu:change("secondsAhead", 2)
  menu:goBack()
  addRace(menu, FORT, 0)
  closePlanner(game)
  game:createProfile()

  game:startRace(CHAMPIONSHIP, SURF)
  expectEqual(shownLines(game), {"Hits 0 / 1", "Lead - / 3"})
  game:hitOpponents(1)
  expectEqual(shownLines(game), {"Hits 1 / 1", "Lead - / 2"})
end)

test("shows no lead when no car is behind", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()

  game:startRace(CHAMPIONSHIP, SURF)
  game.race.cars = 1
  game:crossFinishLine(1)

  expectEqual(shownLines(game), {"Hits 0 / 3", "Lead - / 3"})
end)

test("keeps a race open that was quit or ended in a worse place than planned", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")

  game:startRace(CHAMPIONSHIP, SURF)
  game:quitRace()
  expectEqual(shownLines(game), {"Next Surf"})
  completeRace(game, SURF, 3, 2)

  local menu = openPlanner(game)
  expectEqual(rowColors(menu), {GRAY, YELLOW, WHITE, WHITE})
  menu:press("change")
  menu:change("place", 2)
  menu:goBack()
  expectEqual(rowColors(menu), {GRAY, GRAY, RED, WHITE})
end)

test("lets the player mark a step as done and take that back", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  assert(openPlanner(game):item("done").disabled)
  closePlanner(game)
  game:createProfile()

  local menu = openPlanner(game)
  expectEqual(menu:textOf("done"), "Done")
  menu:press("done")
  expectEqual(rowColors(menu)[1], GRAY)
  expectEqual(menu:textOf("done"), "Not done")
  menu:press("change")
  menu:change("part", BOOSTER)
  menu:goBack()
  expectEqual(rowColors(menu)[1], YELLOW)
  menu:press("change")
  menu:change("part", ENGINE)
  menu:goBack()

  menu:press("done")
  expectEqual(rowColors(menu)[1], YELLOW)
end)

test("accepts steps in another order", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()

  completeRace(game, SURF, 3)

  expectEqual(rowColors(openPlanner(game)), {YELLOW, GRAY, WHITE, WHITE})
end)

test("follows a route that repeats an event", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  addRace(menu, SURF, 0)
  addRace(menu, SURF, 0)
  addRace(menu, FORT, 0)
  closePlanner(game)
  game:createProfile()

  completeRace(game, SURF, 0)
  expectEqual(shownLines(game), {"Next Surf"})
  game:startRace(CHAMPIONSHIP, SURF)
  expectEqual(shownLines(game), {"Hits 0 / 0", "Lead - / 0"})
  game:finishRace(1)

  expectEqual(rowColors(openPlanner(game)), {GRAY, GRAY, YELLOW})
end)

test("notices car purchases and sales", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  menu:press("add")
  menu:change("action", BUY_CAR)
  menu:change("car", 3)
  menu:press("add")
  menu:change("action", SELL_CAR)
  menu:change("car", 1)
  closePlanner(game)
  game:createProfile()
  game.career.cash = 1300
  game:showScreen("garage")

  game:changeCareer("buyCar", "hummer")
  expectEqual(shownLines(game), {"Next Sell: Road Rage"})
  game:changeCareer("sellCar", "overkill")

  expectEqual(rowColors(openPlanner(game)), {GRAY, GRAY})
end)

test("goes on with the route after a restart of the game", function()
  for _, profileName in ipairs({"Probe", " "}) do
    local game = FakeGame.launch()
    planShortRoute(game)
    game:createProfile(profileName)
    game:changeCareer("buyPart", "overkill", "engine")
    completeRace(game, SURF, 3)

    game:restart(30)
    game:showScreen("garage")

    expectEqual(shownLines(game), {"Next Fort"})
  end
end)

test("follows only the profile of the run", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")
  local career = game.career

  game:useProfile("Other")
  game:reportCareerChange()
  game:changeCareer("buyPart", "overkill", "engine")
  game:changeCareer("sellPart", "overkill", "engine")
  completeRace(game, SURF, 3)
  expectEqual(shownLines(game), {})
  expectEqual(openPlanner(game):textOf("balance"), "")
  closePlanner(game)

  game.profileName, game.career = "Probe", career
  game:reportCareerChange()
  expectEqual(rowColors(openPlanner(game)), {GRAY, YELLOW, WHITE, WHITE})
end)

test("starts the route again with a New Championship", function()
  local game = FakeGame.launch()
  planShortRoute(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")
  completeRace(game, SURF, 3)

  game:acceptNewChampionship()

  expectEqual(rowColors(openPlanner(game)), {YELLOW, WHITE, WHITE, WHITE})
end)

test("does not take the parts lost with a New Championship for sold ones", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  addPart(menu, ENGINE)
  addPart(menu, ENGINE, SELL_PART)
  closePlanner(game)
  game:createProfile()
  game:changeCareer("buyPart", "overkill", "engine")

  game:acceptNewChampionship()

  expectEqual(rowColors(openPlanner(game)), {YELLOW, WHITE})
end)

test("stops following when War Path is won", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  addRace(menu, WAR_PATH, 0)
  addPart(menu, ENGINE)
  closePlanner(game)
  game:createProfile()

  completeRace(game, WAR_PATH, 0, 2)
  assert(#shownLines(game) == 1)
  completeRace(game, WAR_PATH, 0, 1)

  expectEqual(shownLines(game), {})
  expectEqual(rowColors(openPlanner(game)), {RED, WHITE})
end)

test("draws nothing about the route when it is empty or switched off", function()
  local game = FakeGame.launch()
  game:createProfile()
  game:showScreen("championship")
  expectEqual(shownLines(game), {})

  planShortRoute(game)
  expectEqual(#shownLines(game), 1)
  game.settings.showRoute = false
  expectEqual(shownLines(game), {})
end)

test("puts the timer below the goals of the race", function()
  local game = FakeGame.launch()
  game.settings.showTimer = true
  planShortRoute(game)
  game:createProfile()

  game:startRace(CHAMPIONSHIP, SURF)

  expectEqual(shownLines(game),
    {"Hits 0 / 3", "Lead - / 3", "Real time 0:00.00", "In-game 0:00.00", "Surf"})
  local goals, timer = game.hud.rectangles[1], game.hud.rectangles[2]
  assert(goals.bottom >= game.hud.texts[2].bottom)
  assert(timer.top >= goals.bottom and timer.bottom <= 455)
end)

test("keeps the lines clear of the game's texts in every language and picture", function()
  for _, language in ipairs({"en", "hu", "ru", "pl"}) do
    for _, picture in ipairs({{1280, 720}, {1024, 768}, {3440, 1440}}) do
      local game = FakeGame.launch()
      game.hud.language, game.hud.scale = language, 2
      game.hud.screen.w, game.hud.screen.h = picture[1], picture[2]
      planShortRoute(game)
      game:createProfile()

      local function expectStripWithin(left, right, top, bottom)
        game:wait(0)
        local strip = game.hud.rectangles[1]
        local isWithin = strip.left >= left and strip.right <= right
          and strip.top >= top and strip.bottom <= bottom
        assert(isWithin, string.format("%s: %.1f to %.1f, down to %.1f", language, strip.left,
          strip.right, strip.bottom))
      end

      game:startRace(CHAMPIONSHIP, SURF)
      game:quitRace()
      expectStripWithin(258, 800, 62, 86.5)

      game:startRace(CHAMPIONSHIP, SURF)
      game:crossFinishLine(1)
      game:showScreen("results")
      expectStripWithin(130, 670, 427, 455)
    end
  end
end)

test("shows every page in every language", function()
  for _, language in ipairs({"en", "hu", "ru", "pl"}) do
    local game = FakeGame.launch()
    game.hud.language = language
    planShortRoute(game)
    game:createProfile()
    game:changeCareer("buyPart", "overkill", "engine")
    completeRace(game, SURF, 0, 3)
    local menu = openPlanner(game)
    for action = 1, 5 do
      menu:press("add")
      menu:change("action", action)
      menu:change("car", 3)
      menu:goBack()
    end
  end
end)

test("changes the longest route within the game's instruction limit", function()
  local game = FakeGame.launch()
  local menu = openPlanner(game)
  for number = 1, 100 do
    menu:press("add")
    menu:change("event", number <= 9 and number or 9)
    menu:change("hits", 3)
    if number < 100 then menu:goBack() end
  end
  game:createProfile()
  game.menu.open = {"route", "step"}

  local instructions = 0
  debug.sethook(function() instructions = instructions + 1000 end, "", 1000)
  menu:change("hits", 2)
  debug.sethook()

  if instructions > INSTRUCTION_LIMIT then error("needs " .. instructions) end
end)

test("leaves the timer alone in a game without menu pages", function()
  local game = FakeGame.launch(false)
  game.settings.showTimer = true
  game:createProfile()

  game:startRace(CHAMPIONSHIP, SURF)
  game:hitOpponents(1)
  game:drive(60)

  expectEqual(shownLines(game), {"Real time 1:00.00", "In-game 1:00.00", "Surf"})
end)
