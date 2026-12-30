-- Describes the steps of a route in the player's language.

local championship = rc.include("scripts/lib/championship.lua")
local plannerTexts = rc.include("scripts/lib/planner_texts.lua")
local texts = rc.include("scripts/lib/texts.lua")

local stepText = {}

local function raceText(step)
  local event = texts.eventNames[step.event]
  if step.place == 1 then return event end
  return event .. ", " .. rc.text(plannerTexts.places[step.place])
end

local function partText(verb, step, level)
  return string.format("%s: %s %d", rc.text(verb), rc.text(plannerTexts.parts[step.part]), level)
end

--- `level` is the part's level that the step buys or sells.
function stepText.describe(step, level)
  local carName = plannerTexts.carNames[step.car]
  if step.action == "buyCar" then return rc.text(plannerTexts.buy) .. ": " .. carName end
  if step.action == "sellCar" then return rc.text(plannerTexts.sell) .. ": " .. carName end

  local text
  if step.action == "race" then
    text = raceText(step)
  else
    local verb = step.action == "buyPart" and plannerTexts.buy or plannerTexts.sell
    text = partText(verb, step, level)
  end
  if step.car == championship.startingCar then return text end
  return text .. " (" .. carName .. ")"
end

function stepText.refusal(step, reason)
  local ofAction = plannerTexts.refusalsByAction[step.action]
  return rc.text(ofAction and ofAction[reason] or plannerTexts.refusals[reason])
end

return stepText
