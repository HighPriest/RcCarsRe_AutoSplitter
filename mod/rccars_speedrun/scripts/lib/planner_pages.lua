-- The planner's pages in the game's menus: the list of steps, and the page that changes one step.

local championship = rc.include("scripts/lib/championship.lua")
local planText = rc.include("scripts/lib/plan_text.lua")
local plannerTexts = rc.include("scripts/lib/planner_texts.lua")
local texts = rc.include("scripts/lib/texts.lua")

local ROUTE_PAGE, STEP_PAGE = "route", "step"

local ACTIONS = {"race", "buyPart", "sellPart", "buyCar", "sellCar"}
local PARTS = {"booster", "engine", "tires"}
-- What the choices of the step page stand for, in their order.
local STEP_CHOICES = {
  action = ACTIONS,
  car = championship.carNames,
  event = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10},
  part = PARTS,
  place = {1, 2, 3},
}
local FIELDS_OF_ACTIONS = {
  race = {car = true, event = true, place = true, hits = true, secondsAhead = true},
  buyPart = {car = true, part = true},
  sellPart = {car = true, part = true},
  buyCar = {car = true},
  sellCar = {car = true},
}

local plannerPages = {}

local function numbersUpTo(count)
  local numbers = {}
  for number = 1, count do numbers[number] = tostring(number) end
  return numbers
end

local function textsOf(keys, textsByKey)
  local list = {}
  for index, key in ipairs(keys) do list[index] = textsByKey[key] end
  return list
end

local function indexOf(value, list)
  for index, candidate in ipairs(list) do
    if candidate == value then return index end
  end
end

--- Creates the pages and the button on the championship screen that opens them.
function plannerPages.register(planner)
  local selectedStep = 1

  local function runBalanceText(plan)
    if not planner:isFollowing() then return "" end
    local text = rc.text(plannerTexts.now) .. " " .. planText.balance(planner:careerOfRun())
    if not plan.planned then return text end
    return string.format("%s   %s %s", text, rc.text(plannerTexts.planned),
      planText.balance(plan.planned))
  end

  local function refreshRoutePage()
    local plan, steps, isFollowing = planner:plan(), planner.steps, planner:isFollowing()
    local rows = {}
    for number in ipairs(steps) do
      rows[number] = planText.routeRow(plan, steps, number, isFollowing)
    end

    rc.updatePage(ROUTE_PAGE, "route", {value = planner.routeNumber})
    rc.updatePage(ROUTE_PAGE, "start", {
      value = planner.keepsWins and 2 or 1, disabled = isFollowing,
    })
    rc.updatePage(ROUTE_PAGE, "steps", {rows = rows, selected = selectedStep})
    rc.updatePage(ROUTE_PAGE, "state", {text = planText.routeState(plan, steps)})
    rc.updatePage(ROUTE_PAGE, "balance", {text = runBalanceText(plan)})

    local isEmpty = #steps == 0
    rc.updatePage(ROUTE_PAGE, "add", {disabled = #steps == planner.MAX_STEPS})
    rc.updatePage(ROUTE_PAGE, "change", {disabled = isEmpty})
    rc.updatePage(ROUTE_PAGE, "remove", {disabled = isEmpty})
    rc.updatePage(ROUTE_PAGE, "up", {disabled = selectedStep == 1})
    rc.updatePage(ROUTE_PAGE, "down", {disabled = selectedStep >= #steps})
    rc.updatePage(ROUTE_PAGE, "done", {
      disabled = isEmpty or not isFollowing,
      text = plan.doneBy[selectedStep] and plannerTexts.markNotDone or plannerTexts.markDone,
    })
    rc.updatePage(ROUTE_PAGE, "clear", {disabled = isEmpty})
  end

  local function refreshStepPage()
    local steps = planner.steps
    local step = steps[selectedStep]
    if not step then return end
    local usedFields = FIELDS_OF_ACTIONS[step.action]
    for field, choices in pairs(STEP_CHOICES) do
      rc.updatePage(STEP_PAGE, field, {
        value = indexOf(step[field], choices),
        disabled = field ~= "action" and not usedFields[field],
      })
    end
    local mostPaid = planner:mostPaidHits(step.event)
    for _, field in ipairs({"hits", "secondsAhead"}) do
      rc.updatePage(STEP_PAGE, field, {
        max = mostPaid, value = step[field], disabled = not usedFields[field],
      })
    end
    rc.updatePage(STEP_PAGE, "state", {
      text = planText.stepState(planner:plan(), steps, selectedStep),
    })
    rc.updatePage(STEP_PAGE, "add", {disabled = #steps == planner.MAX_STEPS})
    rc.updatePage(STEP_PAGE, "previous", {disabled = selectedStep == 1})
    rc.updatePage(STEP_PAGE, "next", {disabled = selectedStep == #steps})
  end

  local function refresh()
    selectedStep = math.max(1, math.min(selectedStep, #planner.steps))
    refreshRoutePage()
    refreshStepPage()
  end

  local function select(number)
    selectedStep = number
    refresh()
  end

  local function addStep()
    local previous = math.min(selectedStep, #planner.steps)
    select(planner:insertStepAfter(previous))
  end

  local function moveStep(newNumber)
    planner:moveStep(selectedStep, newNumber)
    select(newNumber)
  end

  local function askToClear()
    rc.messageBox({
      text = plannerTexts.clearQuestion, yes = plannerTexts.yes, no = plannerTexts.no,
      onAnswer = function(isConfirmed)
        if not isConfirmed then return end
        planner:clearRoute()
        refresh()
      end,
    })
  end

  local routePresses = {
    steps = function() rc.openPage(STEP_PAGE) end,
    add = function()
      addStep()
      rc.openPage(STEP_PAGE)
    end,
    change = function() rc.openPage(STEP_PAGE) end,
    remove = function()
      planner:removeStep(selectedStep)
      refresh()
    end,
    up = function() moveStep(selectedStep - 1) end,
    down = function() moveStep(selectedStep + 1) end,
    done = function()
      planner:toggleDone(selectedStep)
      refresh()
    end,
    clear = askToClear,
  }

  local stepPresses = {
    previous = function() select(selectedStep - 1) end,
    next = function() select(selectedStep + 1) end,
    add = addStep,
  }

  rc.registerPage({
    id = ROUTE_PAGE,
    title = plannerTexts.planner,
    items = {
      {type = "choice", id = "route", text = plannerTexts.route,
       values = numbersUpTo(planner.ROUTE_COUNT)},
      {type = "choice", id = "start", text = plannerTexts.start,
       values = {plannerTexts.newProfile, plannerTexts.newChampionship}},
      {type = "list", id = "steps", columns = {
        {text = plannerTexts.step, width = 0.4},
        {text = plannerTexts.hits, width = 0.12, align = "right"},
        {text = plannerTexts.neededHits, width = 0.1, align = "right"},
        {text = plannerTexts.cash, width = 0.12, align = "right"},
        {text = plannerTexts.points, width = 0.12, align = "right"},
        {text = plannerTexts.time, width = 0.14, align = "right"},
      }},
      {type = "text", id = "state", text = ""},
      {type = "text", id = "balance", text = ""},
    },
    buttons = {
      {id = "add", text = plannerTexts.addStep},
      {id = "change", text = plannerTexts.changeStep},
      {id = "remove", text = plannerTexts.removeStep},
      {id = "up", text = plannerTexts.moveUp},
      {id = "down", text = plannerTexts.moveDown},
      {id = "done", text = plannerTexts.markDone},
      {id = "clear", text = plannerTexts.clearRoute},
    },
    onPress = function(id) routePresses[id]() end,
    onSelect = function(_, number) select(number) end,
    onChange = function(id, value)
      if id == "route" then
        planner:chooseRoute(value)
        selectedStep = 1
      else
        planner:chooseKeepsWins(value == 2)
      end
      refresh()
    end,
  })

  rc.registerPage({
    id = STEP_PAGE,
    title = plannerTexts.step,
    items = {
      {type = "choice", id = "action", text = plannerTexts.action,
       values = textsOf(ACTIONS, plannerTexts.actions)},
      {type = "choice", id = "car", text = plannerTexts.car,
       values = textsOf(championship.carNames, plannerTexts.carNames)},
      {type = "choice", id = "event", text = plannerTexts.event, values = texts.eventNames},
      {type = "choice", id = "part", text = plannerTexts.part,
       values = textsOf(PARTS, plannerTexts.parts)},
      {type = "choice", id = "place", text = plannerTexts.place, values = plannerTexts.places},
      {type = "slider", id = "hits", text = plannerTexts.hits, min = 0, max = 1},
      {type = "slider", id = "secondsAhead", text = plannerTexts.secondsAhead, min = 0, max = 1},
      {type = "text", id = "state", text = ""},
    },
    buttons = {
      {id = "previous", text = plannerTexts.previousStep},
      {id = "next", text = plannerTexts.nextStep},
      {id = "add", text = plannerTexts.addStep},
    },
    onPress = function(id) stepPresses[id]() end,
    onChange = function(id, value)
      local choices = STEP_CHOICES[id]
      planner:changeStep(selectedStep, id, choices and choices[value] or value)
      refresh()
    end,
  })

  local function open()
    if planner:isFollowing() then selectedStep = planner:plan().nextStep or selectedStep end
    refresh()
    rc.openPage(ROUTE_PAGE)
  end
  local hasButton = rc.registerMenu({
    id = "routePlanner", name = plannerTexts.planner, screen = "championship", onSelect = open,
  })
  if not hasButton then
    rc.warn("The route planner cannot be opened: "
      .. "another mod has the button on the championship screen")
  end
end

return plannerPages
