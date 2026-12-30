-- The championship's prices and limits, from Scripts\championship.ini in the game's RCCars.pack.
-- Events are in the order of their numbers, which is also the order of the names in texts.lua.

local function car(price, boosterPrices, enginePrices)
  return {
    price = price,
    partPrices = {
      booster = boosterPrices,
      engine = enginePrices,
      -- The garage charges the engine's prices for tires and ignores the tire prices in the file.
      tires = enginePrices,
    },
  }
end

return {
  startingCash = 100,
  startingCar = "overkill",
  -- By the game's car numbers.
  carNames = {"overkill", "buggy", "hummer"},
  events = {
    {requiredPoints = 0, fee = 0, prizes = {50, 30, 15}},
    {requiredPoints = 15, fee = 50, prizes = {150, 100, 50}},
    {requiredPoints = 65, fee = 100, prizes = {250, 150, 75}},
    {requiredPoints = 250, fee = 150, prizes = {400, 250, 125}},
    {requiredPoints = 500, fee = 200, prizes = {500, 300, 150}},
    {requiredPoints = 1000, fee = 250, prizes = {600, 400, 200}},
    {requiredPoints = 1500, fee = 300, prizes = {700, 400, 200}},
    {requiredPoints = 2100, fee = 400, prizes = {850, 500, 250}},
    {requiredPoints = 3000, fee = 500, prizes = {1000, 600, 250}},
    {requiredPoints = 5000, fee = 1000, prizes = {2000, 750, 350}, requiresOtherWins = true},
  },
  cars = {
    overkill = car(1000, {50, 190, 520}, {65, 290, 730}),
    buggy = car(2000, {220, 520, 890}, {175, 790, 1325}),
    hummer = car(1250, {170, 430, 710}, {210, 775, 1290}),
  },
}
