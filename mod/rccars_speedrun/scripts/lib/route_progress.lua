-- Finds out how far a route has been followed. What the player did is a list of actions, which
-- look like the steps of a route.

local PARTS = {"booster", "engine", "tires"}
local PART_ACTIONS = {buyPart = true, sellPart = true}

local routeProgress = {}

local function addPartActions(actions, carName, before, after)
  for _, part in ipairs(PARTS) do
    local action = after[part] > before[part] and "buyPart" or "sellPart"
    for _ = 1, math.abs(after[part] - before[part]) do
      table.insert(actions, {action = action, car = carName, part = part})
    end
  end
end

--- What was bought and sold between two results of rc.career().
function routeProgress.trades(before, after, carNames)
  local actions = {}
  for number, name in ipairs(carNames) do
    local carBefore, carAfter = before.cars[number], after.cars[number]
    if carBefore.owned and carAfter.owned then
      addPartActions(actions, name, carBefore, carAfter)
    elseif carBefore.owned ~= carAfter.owned then
      table.insert(actions, {action = carAfter.owned and "buyCar" or "sellCar", car = name})
    end
  end
  return actions
end

local function fulfills(action, step)
  if action.action ~= step.action then return false end
  if step.action == "race" then
    return action.event == step.event and action.place <= step.place
  end
  if PART_ACTIONS[step.action] and action.part ~= step.part then return false end
  return action.car == step.car
end

--- For each step that is done, the number of the action that did it. Steps can be done in any
--- order; a race in a worse place than planned does not count.
function routeProgress.match(steps, actions)
  local doneBy = {}
  for actionNumber, action in ipairs(actions) do
    for stepNumber, step in ipairs(steps) do
      if not doneBy[stepNumber] and fulfills(action, step) then
        doneBy[stepNumber] = actionNumber
        break
      end
    end
  end
  return doneBy
end

return routeProgress
