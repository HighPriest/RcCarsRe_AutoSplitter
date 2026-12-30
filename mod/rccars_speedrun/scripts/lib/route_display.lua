-- Draws what the player has to do for the route: the hits and the lead that a race needs, and the
-- next step in the menus where races and purchases are chosen.

local hudLayout = rc.include("scripts/lib/hud_layout.lua")
local planText = rc.include("scripts/lib/plan_text.lua")
local plannerTexts = rc.include("scripts/lib/planner_texts.lua")
local stepText = rc.include("scripts/lib/step_text.lua")

local NEXT_STEP_SCREENS = {championship = true, garage = true}
local STRIP_HEIGHT, WIDEST_STRIP = 22, 536
local BELOW_TIMER = {top = 64, left = hudLayout.STRIP_LEFT}
-- Between the game's lines about the bonus and its limit.
local CENTER_OF_RESULTS = {top = 430, center = 400}
local TEXT_GAP = 12
local UNKNOWN = "-"

local PADDING, colors = hudLayout.PADDING, hudLayout.colors

local routeDisplay = {}

local function goalPart(label, value, goal)
  local text = rc.text(label) .. " " .. (value or UNKNOWN)
  if not goal then return {text = text, color = colors.white} end
  local isReached = (value or 0) >= goal
  return {text = text .. " / " .. goal, color = isReached and colors.green or colors.white}
end

local function raceParts(planner)
  local race, goals = planner.race, planner:raceGoals()
  if not goals then return {goalPart(plannerTexts.hits, race.hits)} end
  return {
    goalPart(plannerTexts.hits, race.hits, goals.hits),
    goalPart(plannerTexts.lead, race.lead, goals.lead),
  }
end

local function nextStepParts(plan, steps)
  local parts = {
    {text = rc.text(plannerTexts.nextStep), color = colors.gray},
    {text = stepText.describe(steps[plan.nextStep], plan.levels[plan.nextStep]),
     color = colors.white},
  }
  if plan.failedStep then
    table.insert(parts, {text = planText.refusal(plan, steps), color = colors.red})
  end
  return parts
end

--- One part below the other. Returns where the panel ends.
local function drawPanel(parts, chosenSize, side)
  local function width(size)
    local widest = 0
    for _, part in ipairs(parts) do widest = math.max(widest, rc.textWidth(part.text, size)) end
    return widest + 2 * PADDING
  end
  local size = hudLayout.shrinkToFit(chosenSize, width, hudLayout.freeSideWidth(side))
  local left, lineHeight = hudLayout.panelLeft(side, width(size)), hudLayout.lineHeight(size)
  local bottom = hudLayout.SIDE_TOP + #parts * lineHeight

  rc.hudRect(left, hudLayout.SIDE_TOP, width(size), bottom - hudLayout.SIDE_TOP, colors.background)
  for number, part in ipairs(parts) do
    local top = hudLayout.SIDE_TOP + (number - 1) * lineHeight
    rc.hudText(left + PADDING, top, part.text, part.color, size)
  end
  return bottom + PADDING
end

--- One part beside the other.
local function drawStrip(parts, chosenSize, position)
  local function width(size)
    local total = 2 * PADDING + (#parts - 1) * TEXT_GAP
    for _, part in ipairs(parts) do total = total + rc.textWidth(part.text, size) end
    return total
  end
  local size = hudLayout.shrinkToFit(chosenSize, hudLayout.lineHeight, STRIP_HEIGHT)
  size = hudLayout.shrinkToFit(size, width, WIDEST_STRIP)

  local left = position.left or position.center - width(size) / 2
  rc.hudRect(left, position.top, width(size), hudLayout.lineHeight(size), colors.background)
  local textLeft = left + PADDING
  for _, part in ipairs(parts) do
    rc.hudText(textLeft, position.top, part.text, part.color, size)
    textLeft = textLeft + rc.textWidth(part.text, size) + TEXT_GAP
  end
end

--- Returns where the free side of the screen begins below the route's panel.
function routeDisplay.draw(planner, size, side)
  local steps, screen = planner.steps, rc.screen().menu
  if #steps == 0 or not planner:isFollowing() then return hudLayout.SIDE_TOP end

  if planner.race and hudLayout.freeSideWidth(side) then
    return drawPanel(raceParts(planner), size, side)
  elseif planner.race and screen == "results" then
    drawStrip(raceParts(planner), size, CENTER_OF_RESULTS)
  elseif NEXT_STEP_SCREENS[screen] and planner:plan().nextStep then
    drawStrip(nextStepParts(planner:plan(), steps), size, BELOW_TIMER)
  end
  return hudLayout.SIDE_TOP
end

return routeDisplay
