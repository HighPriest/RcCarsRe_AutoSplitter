-- Puts together what the planner shows about a route: what is done, what comes next, and whether
-- the rest is possible.

local strategy = rc.include("scripts/lib/strategy.lua")
local routeProgress = rc.include("scripts/lib/route_progress.lua")
local timeEstimates = rc.include("scripts/lib/time_estimates.lua")

local routePlan = {}

--- The level that each step buys or sells when all steps are taken in order.
local function partLevels(steps)
  local levels, installed = {}, {}
  for number, step in ipairs(steps) do
    local parts = installed[step.car] or {}
    installed[step.car] = step.action ~= "sellCar" and parts or nil
    if step.action == "buyPart" then
      parts[step.part] = (parts[step.part] or 0) + 1
      levels[number] = parts[step.part]
    elseif step.action == "sellPart" then
      levels[number] = parts[step.part] or 0
      parts[step.part] = levels[number] - 1
    end
  end
  return levels
end

--- `career` is the balance from which the steps that are not done go on, and `startingCareer` the
--- one at the start of the route. The result has, by step number, `doneBy`, `levels` and the
--- `results` of strategy.evaluate, then `nextStep`, `failedStep` with its `reason`, `time`, and
--- the career that was `planned` after the steps that are done, if that is possible.
function routePlan.evaluate(steps, actions, career, startingCareer)
  local doneBy = routeProgress.match(steps, actions)
  local doneSteps, openSteps, openNumbers = {}, {}, {}
  for number, step in ipairs(steps) do
    if doneBy[number] then
      table.insert(doneSteps, step)
    else
      table.insert(openSteps, step)
      table.insert(openNumbers, number)
    end
  end

  local evaluation = strategy.evaluate(career, openSteps, timeEstimates)
  local results = {}
  for index, result in ipairs(evaluation.results) do results[openNumbers[index]] = result end
  local lastResult = evaluation.results[#evaluation.results]
  return {
    doneBy = doneBy,
    levels = partLevels(steps),
    results = results,
    nextStep = openNumbers[1],
    failedStep = openNumbers[evaluation.failedStep],
    reason = evaluation.reason,
    time = lastResult and lastResult.time,
    planned = strategy.careerAfter(startingCareer, doneSteps),
  }
end

return routePlan
