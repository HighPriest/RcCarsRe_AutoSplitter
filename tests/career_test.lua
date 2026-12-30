-- The expected cash and points were read from the game, not calculated.

local Career = dofile("mod/rccars_speedrun/scripts/lib/career.lua")
local championship = dofile("mod/rccars_speedrun/scripts/lib/championship.lua")
local expectEqual = dofile("tests/expect_equal.lua")

local SURF, FISHERS, FORT, AAD_BASE, MINES = 1, 2, 3, 4, 5
local CAMPING, AWACS, RANCHO, SILO, WAR_PATH = 6, 7, 8, 9, 10

local function race(career, event, place, hits, secondsAhead)
  expectEqual(career:enter(event), nil)
  career:finish(event, place, hits, secondsAhead)
end

local function buyParts(career, car, parts)
  for _, part in ipairs(parts) do expectEqual(career:buyPart(car, part), nil) end
end

local function expectBalance(career, cash, points)
  expectEqual({cash = career.cash, points = career.points}, {cash = cash, points = points})
end

local function careerWithCash(cash)
  local career = Career.new(championship)
  career.cash = cash
  return career
end

test("starts with the Overkill, without parts", function()
  local career = Career.new(championship)

  expectBalance(career, 100, 0)
  expectEqual(career.cars, {overkill = {booster = 0, engine = 0, tires = 0}})
end)

test("reproduces a career played in the original game", function()
  local career = Career.new(championship)
  local stages = {
    {parts = {"engine"}, event = SURF, bonus = 15, cash = 100, points = 65},
    {event = FORT, bonus = 75, cash = 325, points = 390},
    {parts = {"booster"}, event = AAD_BASE, bonus = 125, cash = 650, points = 915},
    {parts = {"engine", "tires"}, event = MINES, bonus = 85, cash = 680, points = 1500},
    {event = AWACS, bonus = 115, cash = 1195, points = 2315},
    {parts = {"engine"}, event = CAMPING, bonus = 40, cash = 855, points = 2955},
    {parts = {"tires"}, event = RANCHO, bonus = 35, cash = 1050, points = 3840},
    {event = SILO, bonus = 40, cash = 1590, points = 4880},
    {parts = {"booster", "booster"}, event = FISHERS, bonus = 30, cash = 1010, points = 5060},
    {event = WAR_PATH, bonus = 170, cash = 2180, points = 7230},
  }

  for _, stage in ipairs(stages) do
    buyParts(career, "overkill", stage.parts or {})
    race(career, stage.event, 1, stage.bonus / 5, 0)
    expectBalance(career, stage.cash, stage.points)
  end
  expectEqual(career.cars, {overkill = {booster = 3, engine = 3, tires = 2}})
end)

test("reproduces a career with a quit race, repeated races and a sold part", function()
  local career = Career.new(championship)
  buyParts(career, "overkill", {"engine"})
  race(career, SURF, 1, 0, 52)
  expectBalance(career, 100, 65)
  race(career, FORT, 1, 0, 4)
  expectBalance(career, 270, 335)
  career:enter(FISHERS)
  race(career, AAD_BASE, 1, 1, 4)
  expectBalance(career, 495, 760)
  race(career, MINES, 1, 0, 359)
  expectBalance(career, 945, 1410)
  buyParts(career, "overkill", {"tires"})
  expectEqual(career:sellPart("overkill", "engine"), nil)
  expectBalance(career, 938, 1410)
  race(career, AAD_BASE, 1, 0, 364)
  expectBalance(career, 1313, 1935)
  race(career, AWACS, 1, 0, 483)
  race(career, RANCHO, 1, 0, 601)
  race(career, SILO, 1, 0, 594)
  race(career, SILO, 1, 0, 587)
  expectBalance(career, 4113, 6435)
end)

test("sells every car and part for the same amounts as the garage", function()
  local sales = {
    overkill = {booster = 467, engine = 656, tires = 656, carWithSecondLevels = 1749},
    buggy = {booster = 800, engine = 1192, tires = 1192, carWithSecondLevels = 4197},
    hummer = {booster = 638, engine = 1160, tires = 1160, carWithSecondLevels = 3432},
  }

  for car, amounts in pairs(sales) do
    local career = careerWithCash(100000)
    career:buyCar(car)
    for _, part in ipairs({"booster", "engine", "tires"}) do
      buyParts(career, car, {part, part, part})
      local cash = career.cash
      expectEqual(career:sellPart(car, part), nil)
      expectEqual(career.cash - cash, amounts[part])
    end
    local cash = career.cash
    expectEqual(career:sellCar(car), nil)
    expectEqual(career.cash - cash, amounts.carWithSecondLevels)
    expectEqual(career.cars[car], nil)
  end
end)

test("charges the prices of the garage", function()
  local prices = {
    buggy = {car = 2000, booster = 1630, engine = 2290, tires = 2290},
    hummer = {car = 1250, booster = 1310, engine = 2275, tires = 2275},
  }

  for car, amounts in pairs(prices) do
    local career = careerWithCash(100000)
    expectEqual(career:buyCar(car), nil)
    expectEqual(100000 - career.cash, amounts.car)
    for _, part in ipairs({"booster", "engine", "tires"}) do
      local cash = career.cash
      buyParts(career, car, {part, part, part})
      expectEqual(cash - career.cash, amounts[part])
    end
  end
end)

test("pays 5 for each hit and each second ahead, up to the third prize", function()
  local career = Career.new(championship)

  expectEqual(career:payout(SURF, 1, 0, 1.56), 60)
  expectEqual(career:payout(SURF, 1, 2, 0.37), 60)
  expectEqual(career:payout(SURF, 1, 4, 0.37), 65)
  expectEqual(career:payout(FISHERS, 2, 1, 4), 125)
  expectEqual(career:payout(FISHERS, 3, 1, 4), 75)
end)

test("pays nothing below third place, not even the bonus", function()
  local career = Career.new(championship)

  expectEqual(career:payout(FISHERS, 4, 10, 10), 0)
end)

test("opens an event at exactly its points and its fee", function()
  local career = Career.new(championship)
  expectEqual(career:enter(FORT), "points")

  career.points = 65
  career.cash = 99
  expectEqual(career:enter(FORT), "cash")
  expectBalance(career, 99, 65)

  career.cash = 100
  expectEqual(career:enter(FORT), nil)
  expectBalance(career, 0, 65)
end)

test("opens War Path only after a win in every other event", function()
  local career = careerWithCash(5000)
  career.points = 6635
  for event = SURF, SILO do
    if event ~= CAMPING then career:finish(event, 1, 0, 0) end
  end
  career:finish(CAMPING, 2, 0, 0)
  expectEqual(career:enter(WAR_PATH), "wins")

  career:finish(CAMPING, 1, 0, 0)
  career:finish(CAMPING, 3, 0, 0)
  expectEqual(career:enter(WAR_PATH), nil)
end)

test("keeps the events won before a new championship", function()
  local career = Career.new(championship, {
    true, true, true, true, true, true, true, true, true,
  })
  career.cash = 1000
  expectEqual(career:enter(WAR_PATH), "points")

  career.points = 5000
  expectEqual(career:enter(WAR_PATH), nil)
end)

test("refuses a part that is too expensive, missing or beyond the last level", function()
  local career = careerWithCash(64)
  expectEqual(career:buyPart("overkill", "tires"), "cash")
  expectEqual(career:sellPart("overkill", "tires"), "level")
  expectEqual(career:buyPart("hummer", "tires"), "car")
  expectEqual(career:sellPart("hummer", "tires"), "car")

  career.cash = 5000
  buyParts(career, "overkill", {"tires", "tires", "tires"})
  expectEqual(career:buyPart("overkill", "tires"), "level")
end)

test("refuses a car that is too expensive or already owned", function()
  local career = careerWithCash(1249)

  expectEqual(career:buyCar("hummer"), "cash")
  expectEqual(career:buyCar("overkill"), "car")
  expectEqual(career:sellCar("hummer"), "car")
end)

test("sells the only car only when the money is enough for another one", function()
  local career = careerWithCash(100)
  expectEqual(career:sellCar("overkill"), "cash")

  career.cash = 101
  expectEqual(career:sellCar("overkill"), nil)
  expectBalance(career, 1000, 0)
  expectEqual(career:enter(SURF), "car")
end)

test("sells a car freely while another one is owned", function()
  local career = careerWithCash(1250)
  career:buyCar("hummer")

  expectEqual(career:sellCar("overkill"), nil)
  expectBalance(career, 899, 0)
end)
