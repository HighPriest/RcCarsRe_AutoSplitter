-- Writes what a plan (route_plan.lua) says about a route, for the planner's pages.

local plannerTexts = rc.include("scripts/lib/planner_texts.lua")
local stepText = rc.include("scripts/lib/step_text.lua")
local timeText = rc.include("scripts/lib/time_text.lua")

local WHITE, GRAY, YELLOW, RED = 0xFFFFFF, 0x909090, 0xFFD040, 0xFF6060

local planText = {}

function planText.balance(balance)
  return string.format("$%d, %s: %d", balance.cash, rc.text(plannerTexts.points), balance.points)
end

--- Which step is not possible, and why.
function planText.refusal(plan, steps)
  return string.format("%s %d: %s", rc.text(plannerTexts.step), plan.failedStep,
    stepText.refusal(steps[plan.failedStep], plan.reason))
end

function planText.routeState(plan, steps)
  if #steps == 0 then return rc.text(plannerTexts.emptyRoute) end
  if plan.failedStep then return planText.refusal(plan, steps) end
  local text = rc.text(plannerTexts.possible)
  if not plan.time then return text end
  return string.format("%s %s %s", text, rc.text(plannerTexts.drivingTime),
    timeText.wholeSeconds(plan.time))
end

local function rowColor(plan, number, isFollowing)
  if plan.doneBy[number] then return GRAY end
  if number == plan.failedStep then return RED end
  return isFollowing and number == plan.nextStep and YELLOW or WHITE
end

function planText.routeRow(plan, steps, number, isFollowing)
  local step, result = steps[number], plan.results[number]
  local isRace = step.action == "race"
  return {
    color = rowColor(plan, number, isFollowing),
    cells = {
      number .. ". " .. stepText.describe(step, plan.levels[number]),
      isRace and tostring(step.hits) or "",
      result and result.fewestHits and tostring(result.fewestHits) or "",
      result and tostring(result.cash) or "",
      result and tostring(result.points) or "",
      result and result.time and timeText.wholeSeconds(result.time) or "",
    },
  }
end

function planText.stepState(plan, steps, number)
  local result = plan.results[number]
  local state
  if result then
    state = planText.balance(result)
    if result.fewestHits then
      state = string.format("%s. %s %d", state, rc.text(plannerTexts.enoughHits), result.fewestHits)
    end
  elseif plan.doneBy[number] then
    state = rc.text(plannerTexts.markDone)
  elseif number == plan.failedStep then
    state = stepText.refusal(steps[number], plan.reason)
  else
    state = rc.text(plannerTexts.blocked)
  end
  return string.format("%d / %d: %s", number, #steps, state)
end

return planText
