-- Checks a planned route: a list of steps that race an event, or buy or sell a car or a part.
--   {action = "race", car =, event =, place =, hits =, secondsAhead =}
--   {action = "buyCar" or "sellCar", car =}
--   {action = "buyPart" or "sellPart", car =, part =}

local strategy = {}

-- With this much more cash and points only cars, levels and wins can stop a route.
local PLENTY = 1000000

-- Each one returns why the game refuses the step, as the career does.
local payments = {
  race = function(career, step)
    if not career.cars[step.car] then return "car" end
    return career:enter(step.event)
  end,
  buyCar = function(career, step) return career:buyCar(step.car) end,
  sellCar = function(career, step) return career:sellCar(step.car) end,
  buyPart = function(career, step) return career:buyPart(step.car, step.part) end,
  sellPart = function(career, step) return career:sellPart(step.car, step.part) end,
}

local function pay(career, step)
  return payments[step.action](career, step)
end

local function earn(career, step)
  if step.action == "race" then
    career:finish(step.event, step.place, step.hits, step.secondsAhead)
  end
end

local function take(career, step)
  local refusal = pay(career, step)
  if not refusal then earn(career, step) end
  return refusal
end

--- How much less cash and points would still have been enough for the step just paid.
local function surplus(career, step)
  if step.action == "race" then
    local requiredPoints = career.championship.events[step.event].requiredPoints
    return math.min(career.cash, career.points - requiredPoints)
  end
  if step.action == "sellCar" and not next(career.cars) then
    return career.cash - career:cheapestCarPrice()
  end
  return career.cash
end

--- The surplus at every step that cash and points can make possible; negative where they lack.
local function surpluses(startingCareer, steps)
  local career = startingCareer:copy()
  career.cash, career.points = career.cash + PLENTY, career.points + PLENTY
  local list = {}
  for index, step in ipairs(steps) do
    if pay(career, step) then break end
    list[index] = surplus(career, step) - PLENTY
    earn(career, step)
  end
  return list
end

--- The smallest payout of this race with which the route gets as far as it can.
local function neededPayout(career, steps, surplusList, raceIndex)
  local race = steps[raceIndex]
  local bestPayout = career:payout(
    race.event, race.place, career:mostPaidHits(race.event), race.secondsAhead)
  local missedPayout = bestPayout
    - career:payout(race.event, race.place, race.hits, race.secondsAhead)

  local notNeeded = math.huge
  for index = raceIndex + 1, #surplusList do
    local bestSurplus = surplusList[index] + missedPayout
    if bestSurplus < 0 then break end
    notNeeded = math.min(notNeeded, bestSurplus)
  end
  return bestPayout - notNeeded
end

local function raceTime(estimates, career, race)
  local carEstimates = estimates.cars[race.car]
  if not carEstimates then return nil end
  local time = carEstimates.eventTimes[race.event] + race.hits * estimates.secondsPerHit
  for part, level in pairs(career.cars[race.car]) do
    for boughtLevel = 1, level do time = time - carEstimates.partGains[part][boughtLevel] end
  end
  return time
end

--- Returns `results`, one for each step up to the first impossible one, and for that one
--- `failedStep` and `reason`. A result has the cash, points and estimated driving time after the
--- step, and for a race what the rest of the route needs from it when the other races go as
--- planned: the `neededPayout`, and the `fewestHits` that pay it with the planned lead. Without
--- estimates for a car the time is unknown from there on.
function strategy.evaluate(startingCareer, steps, estimates)
  local career = startingCareer:copy()
  local surplusList = surpluses(startingCareer, steps)
  local results = {}
  local time = 0

  for index, step in ipairs(steps) do
    local refusal = take(career, step)
    if refusal then return {results = results, failedStep = index, reason = refusal} end

    local result = {cash = career.cash, points = career.points}
    if step.action == "race" then
      local estimate = raceTime(estimates, career, step)
      time = time and estimate and time + estimate
      result.neededPayout = neededPayout(career, steps, surplusList, index)
      result.fewestHits = career:hitsForPayout(
        step.event, step.place, step.secondsAhead, result.neededPayout)
    end
    result.time = time
    results[index] = result
  end
  return {results = results}
end

--- The career after all steps, or nil when one of them is not possible.
function strategy.careerAfter(startingCareer, steps)
  local career = startingCareer:copy()
  for _, step in ipairs(steps) do
    if take(career, step) then return nil end
  end
  return career
end

return strategy
