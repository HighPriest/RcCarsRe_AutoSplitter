local Career = dofile("mod/rccars_speedrun/scripts/lib/career.lua")
local championship = dofile("mod/rccars_speedrun/scripts/lib/championship.lua")
local timeEstimates = dofile("mod/rccars_speedrun/scripts/lib/time_estimates.lua")
local strategy = dofile("mod/rccars_speedrun/scripts/lib/strategy.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local SURF, FISHERS, FORT, AAD_BASE, MINES = 1, 2, 3, 4, 5
local CAMPING, AWACS, RANCHO, SILO, WAR_PATH = 6, 7, 8, 9, 10
-- The limit is RcCarsRe's default LuaBudget; the planner also has to draw in the same call.
local AFFORDABLE_INSTRUCTIONS = 1000000 // 2

local function win(event, hits, secondsAhead, car)
  return {
    action = "race", car = car or "overkill", event = event,
    place = 1, hits = hits, secondsAhead = secondsAhead or 0,
  }
end

local function buy(part, car)
  return {action = "buyPart", car = car or "overkill", part = part}
end

local function evaluate(steps, career)
  return strategy.evaluate(career or Career.new(championship), steps, timeEstimates)
end

local function balances(results)
  local list = {}
  for index, result in ipairs(results) do list[index] = {result.cash, result.points} end
  return list
end

local function expectNoHitToSpare(steps, results)
  for index, step in ipairs(steps) do
    expectEqual(results[index].fewestHits, step.hits)
  end
end

-- The workbook counts the full bonus for Surf without hits, which takes a lead of 3 seconds.
local WORKBOOK_ENGINE_FIRST = {
  buy("engine"), win(SURF, 0, 3), win(FORT, 15), buy("booster"), win(AAD_BASE, 25),
  buy("engine"), buy("tires"), win(MINES, 17), win(AWACS, 20), buy("engine"),
  win(CAMPING, 6), buy("booster"), win(RANCHO, 6), buy("booster"), win(SILO, 10),
  buy("tires"), win(FISHERS, 8), win(WAR_PATH, 0),
}

local WORKBOOK_TIRES_FIRST = {
  buy("engine"), win(SURF, 0, 3), win(FORT, 15), buy("tires"), buy("booster"),
  win(AAD_BASE, 25), buy("tires"), win(MINES, 30), buy("engine"), buy("booster"),
  win(FISHERS, 10), win(AWACS, 40), buy("engine"), win(CAMPING, 40), win(RANCHO, 45),
  buy("tires"), win(SILO, 48), buy("booster"), win(WAR_PATH, 0),
}

test("agrees with the workbook's route that buys the engine first", function()
  local evaluation = evaluate(WORKBOOK_ENGINE_FIRST)

  expectEqual(evaluation.failedStep, nil)
  expectEqual(balances(evaluation.results), {
    {35, 0}, {100, 65}, {325, 390}, {275, 390}, {650, 915},
    {360, 915}, {295, 915}, {680, 1500}, {1180, 2300}, {450, 2300},
    {830, 2930}, {640, 2930}, {1120, 3810}, {600, 3810}, {1150, 4860},
    {860, 4860}, {1000, 5050}, {2000, 7050},
  })
  expectEqual(evaluation.results[#evaluation.results].time, 2764.75)
end)

test("agrees with the workbook's route that buys tires early", function()
  local evaluation = evaluate(WORKBOOK_TIRES_FIRST)

  expectEqual(evaluation.failedStep, nil)
  expectEqual(balances(evaluation.results), {
    {35, 0}, {100, 65}, {325, 390}, {260, 390}, {210, 390},
    {585, 915}, {295, 915}, {745, 1565}, {455, 1565}, {265, 1565},
    {415, 1765}, {1015, 2665}, {285, 2665}, {835, 3465}, {1510, 4540},
    {780, 4540}, {1520, 5780}, {1000, 5780}, {2000, 7780},
  })
  expectEqual(evaluation.results[#evaluation.results].time, 2782.25)
end)

test("finds that the workbook's routes have no hit to spare before War Path", function()
  expectNoHitToSpare(WORKBOOK_ENGINE_FIRST, evaluate(WORKBOOK_ENGINE_FIRST).results)
  expectNoHitToSpare(WORKBOOK_TIRES_FIRST, evaluate(WORKBOOK_TIRES_FIRST).results)
end)

test("does not change the career it starts from", function()
  local career = Career.new(championship)

  evaluate({buy("engine"), win(SURF, 3)}, career)

  expectEqual(career, Career.new(championship))
end)

test("continues from the money, points and cars of a running career", function()
  local career = Career.new(championship)
  career:buyPart("overkill", "engine")
  career:finish(SURF, 1, 3, 0)

  local evaluation = evaluate({win(FORT, 0)}, career)

  expectEqual(balances(evaluation.results), {{250, 315}})
  expectEqual(evaluation.results[1].time, 272 - 5)
end)

test("stops at an event with too few points", function()
  local evaluation = evaluate({win(SURF, 2), win(FORT, 0), win(SURF, 0)})

  expectEqual(evaluation.failedStep, 2)
  expectEqual(evaluation.reason, "points")
  expectEqual(#evaluation.results, 1)
end)

test("stops at an event with too little money", function()
  local evaluation = evaluate({buy("engine"), win(SURF, 3), buy("booster"), win(FORT, 0)})

  expectEqual({evaluation.failedStep, evaluation.reason}, {4, "cash"})
end)

test("stops at a part with too little money", function()
  local evaluation = evaluate({buy("tires"), win(SURF, 3), buy("tires"), win(FORT, 0)})

  expectEqual({evaluation.failedStep, evaluation.reason}, {3, "cash"})
end)

test("stops at War Path while another event is not won", function()
  local steps = {}
  for index, step in ipairs(WORKBOOK_TIRES_FIRST) do steps[index] = step end
  steps[11] = win(MINES, 30)

  local evaluation = evaluate(steps)

  expectEqual({evaluation.failedStep, evaluation.reason}, {19, "wins"})
end)

test("counts the wins of an earlier championship for War Path", function()
  local career = Career.new(championship, {true, true, true, true, true, true, true, true, true})
  career.cash, career.points = 1000, 5000

  expectEqual(evaluate({win(WAR_PATH, 0)}, career).failedStep, nil)
end)

test("changes to another car and refuses a race with the sold one", function()
  local career = Career.new(championship)
  career.cash = 400

  local evaluation = evaluate({
    win(SURF, 3), {action = "sellCar", car = "overkill"}, {action = "buyCar", car = "hummer"},
    win(FISHERS, 0, 0, "hummer"), win(FISHERS, 0),
  }, career)

  expectEqual(balances(evaluation.results), {{465, 65}, {1364, 65}, {114, 65}, {214, 215}})
  expectEqual({evaluation.failedStep, evaluation.reason}, {5, "car"})
end)

test("knows no time from the first race with a car without estimates", function()
  local career = Career.new(championship)
  career.cash = 1250

  local evaluation = evaluate({
    win(SURF, 0), {action = "buyCar", car = "hummer"},
    win(FISHERS, 0, 0, "hummer"), win(SURF, 0),
  }, career)

  expectEqual(evaluation.failedStep, nil)
  expectEqual(evaluation.results[2].time, 273)
  expectEqual(evaluation.results[3].time, nil)
  expectEqual(evaluation.results[4].time, nil)
end)

test("sells a part and pays a lower place", function()
  local second = win(SURF, 1)
  second.place = 2
  local fourth = win(SURF, 9)
  fourth.place = 4

  local evaluation = evaluate({
    buy("engine"), {action = "sellPart", car = "overkill", part = "engine"}, second, fourth,
  })

  expectEqual(balances(evaluation.results), {{35, 0}, {93, 0}, {128, 35}, {128, 35}})
  expectEqual(evaluation.results[4].fewestHits, 0)
end)

test("tells how many hits the later steps need", function()
  local evaluation = evaluate({buy("engine"), win(SURF, 3), win(FORT, 15), buy("engine")})
  expectEqual(evaluation.results[3].fewestHits, 8)

  evaluation = evaluate({win(SURF, 0), win(SURF, 3), win(FORT, 10), buy("booster")})
  expectEqual(evaluation.results[1].fewestHits, 0)
  expectEqual(evaluation.results[3].fewestHits, 0)
end)

test("counts the hits that only the points of a later event need", function()
  local evaluation = evaluate({win(SURF, 3), win(FORT, 0)})

  expectEqual(evaluation.results[1].fewestHits, 3)
end)

test("counts the hits that pay for another car after the only one is sold", function()
  local career = Career.new(championship)
  career.cash = 40

  local evaluation = evaluate({win(SURF, 3), {action = "sellCar", car = "overkill"}}, career)

  expectEqual(evaluation.failedStep, nil)
  expectEqual(evaluation.results[1].fewestHits, 3)
end)

test("tells how many hits would repair a route that fails", function()
  local evaluation = evaluate({buy("engine"), win(SURF, 0), win(FORT, 0)})

  expectEqual({evaluation.failedStep, evaluation.reason}, {3, "points"})
  expectEqual(evaluation.results[2].fewestHits, 3)
end)

test("asks for no hits that the lead already pays or that cannot save the route", function()
  local evaluation = evaluate({
    buy("engine"), win(SURF, 0, 2), win(FORT, 0), win(WAR_PATH, 0),
  })

  expectEqual({evaluation.failedStep, evaluation.reason}, {3, "points"})
  expectEqual(evaluation.results[2].fewestHits, 1)
end)

test("stays within the game's instruction limit for a long route", function()
  local career = Career.new(championship)
  career.cash = 100000
  career.points = 5000
  local steps = {}
  for round = 1, 3 do
    for event = SURF, SILO do
      table.insert(steps, win(event, 20))
      table.insert(steps, buy("engine"))
      table.insert(steps, {action = "sellPart", car = "overkill", part = "engine"})
    end
  end
  table.insert(steps, win(WAR_PATH, 20))

  local instructions = 0
  debug.sethook(function() instructions = instructions + 1000 end, "", 1000)
  local evaluation = evaluate(steps, career)
  debug.sethook()

  expectEqual(evaluation.failedStep, nil)
  if instructions > AFFORDABLE_INSTRUCTIONS then
    error("needs " .. instructions .. " instructions")
  end
end)
