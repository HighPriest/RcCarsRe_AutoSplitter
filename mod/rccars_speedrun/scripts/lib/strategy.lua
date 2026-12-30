-- Checks a planned route: a list of steps that race an event, or buy or sell a car or a part.
--   {action = "race", car =, event =, place =, hits =, secondsAhead =}
--   {action = "buyCar" or "sellCar", car =}
--   {action = "buyPart" or "sellPart", car =, part =}

local strategy = {}

-- Each one returns why the game refuses the step, as the career does.
local actions = {
  race = function(career, step)
    if not career.cars[step.car] then return "car" end
    local refusal = career:enter(step.event)
    if refusal then return refusal end
    career:finish(step.event, step.place, step.hits, step.secondsAhead)
  end,
  buyCar = function(career, step) return career:buyCar(step.car) end,
  sellCar = function(career, step) return career:sellCar(step.car) end,
  buyPart = function(career, step) return career:buyPart(step.car, step.part) end,
  sellPart = function(career, step) return career:sellPart(step.car, step.part) end,
}

local function take(career, step)
  return actions[step.action](career, step)
end

local function lastPossibleStep(career, steps, firstIndex)
  for index = firstIndex, #steps do
    if take(career, steps[index]) then return index - 1 end
  end
  return #steps
end

local function lastPossibleStepWithHits(career, steps, raceIndex, hits)
  local race = steps[raceIndex]
  local trial = career:copy()
  trial:enter(race.event)
  trial:finish(race.event, race.place, hits, race.secondsAhead)
  return lastPossibleStep(trial, steps, raceIndex + 1)
end

--- The fewest hits in this race with which the route gets as far as it can.
local function fewestHits(career, steps, raceIndex)
  local enough = career:mostPaidHits(steps[raceIndex].event)
  local farthest = lastPossibleStepWithHits(career, steps, raceIndex, enough)
  local tooFew = -1
  while enough - tooFew > 1 do
    local middle = (enough + tooFew) // 2
    if lastPossibleStepWithHits(career, steps, raceIndex, middle) == farthest then
      enough = middle
    else
      tooFew = middle
    end
  end
  return enough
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
--- step, and for a race `fewestHits`: how many hits the rest of the route needs from it when the
--- other races go as planned. Without estimates for a car the time is unknown from there on.
function strategy.evaluate(startingCareer, steps, estimates)
  local career = startingCareer:copy()
  local results = {}
  local time = 0

  for index, step in ipairs(steps) do
    local before = career:copy()
    local refusal = take(career, step)
    if refusal then return {results = results, failedStep = index, reason = refusal} end

    local result = {cash = career.cash, points = career.points}
    if step.action == "race" then
      local estimate = raceTime(estimates, career, step)
      time = time and estimate and time + estimate
      result.fewestHits = fewestHits(before, steps, index)
    end
    result.time = time
    results[index] = result
  end
  return {results = results}
end

return strategy
