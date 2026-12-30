-- The routes that the player plans, and during a run what the player has done of the chosen one.

local championship = rc.include("scripts/lib/championship.lua")
local Career = rc.include("scripts/lib/career.lua")
local routePlan = rc.include("scripts/lib/route_plan.lua")
local routeProgress = rc.include("scripts/lib/route_progress.lua")
local storedSteps = rc.include("scripts/lib/stored_steps.lua")

local ROUTE_NUMBER_SETTING, KEEPS_WINS_SETTING = "routeNumber", "routeKeepsWins"
local RUN_PROFILE_SETTING, RUN_ACTIONS_LIST = "routeRunProfile", "routeRunActions"
local NO_PROFILE = ""
local CHAMPIONSHIP_MODE = 5

local DEFAULT_STEP = {
  action = "race", car = championship.startingCar, event = 1, part = "booster",
  place = 1, hits = 0, secondsAhead = 0,
}

local Planner = {ROUTE_COUNT = 5, MAX_STEPS = 100}
Planner.__index = Planner

local function withDefaults(step)
  for field, value in pairs(DEFAULT_STEP) do
    if step[field] == nil then step[field] = value end
  end
  return step
end

local function copyOf(step)
  local copy = {}
  for field, value in pairs(step) do copy[field] = value end
  return copy
end

-- The settings file drops spaces at the ends of a value, but a profile's name can have them.
local function profileMark(name)
  return "<" .. name .. ">"
end

--- As the game pays it. The clock of a car that has not finished yet goes on.
local function leadOverNextCar(player)
  for index = 1, rc.race().cars do
    local car = rc.car(index)
    if car and car.place == player.place + 1 then
      return math.floor(car.raceTime - player.raceTime + 0.5)
    end
  end
end

local function routeListName(number)
  return "route" .. number
end

function Planner.load()
  local planner = setmetatable({
    keepsWins = rc.setting(KEEPS_WINS_SETTING, false),
    runProfile = rc.setting(RUN_PROFILE_SETTING, NO_PROFILE),
    runActions = storedSteps.load(RUN_ACTIONS_LIST),
    lastReport = rc.career(),
  }, Planner)
  planner:loadRoute(rc.setting(ROUTE_NUMBER_SETTING, 1))
  return planner
end

function Planner:loadRoute(number)
  self.routeNumber = number
  self.steps = storedSteps.load(routeListName(number))
  for _, step in ipairs(self.steps) do withDefaults(step) end
  self.currentPlan = nil
end

function Planner:chooseRoute(number)
  rc.setSetting(ROUTE_NUMBER_SETTING, number)
  self:loadRoute(number)
end

--- "New championship" keeps the wins of the profile, a new profile has none.
function Planner:chooseKeepsWins(keepsWins)
  rc.setSetting(KEEPS_WINS_SETTING, keepsWins)
  self.keepsWins = keepsWins
  self.currentPlan = nil
end

function Planner:saveRoute()
  storedSteps.save(routeListName(self.routeNumber), self.steps)
  self.currentPlan = nil
end

--- Plans the first event that the route does not have yet. Returns the number of the new step.
function Planner:insertStepAfter(number)
  local planned = {}
  for _, step in ipairs(self.steps) do
    if step.action == "race" then planned[step.event] = true end
  end
  local event = 1
  while planned[event] and event < #championship.events do event = event + 1 end

  local previous = self.steps[number]
  table.insert(self.steps, number + 1,
    withDefaults({event = event, car = previous and previous.car}))
  self:saveRoute()
  return number + 1
end

function Planner:changeStep(number, field, value)
  local step = self.steps[number]
  step[field] = value
  local mostPaid = self:mostPaidHits(step.event)
  step.hits = math.min(step.hits, mostPaid)
  step.secondsAhead = math.min(step.secondsAhead, mostPaid)
  self:saveRoute()
end

function Planner:removeStep(number)
  table.remove(self.steps, number)
  self:saveRoute()
end

function Planner:moveStep(number, newNumber)
  table.insert(self.steps, newNumber, table.remove(self.steps, number))
  self:saveRoute()
end

function Planner:clearRoute()
  self.steps = {}
  self:saveRoute()
end

--- A second of lead pays as much as a hit, so this is also the longest lead that pays.
function Planner:mostPaidHits(event)
  return self:startingCareer():mostPaidHits(event)
end

function Planner:startingCareer()
  local report = self.keepsWins and rc.career()
  local wonEvents = report and Career.fromGame(championship, report).wonEvents
  return Career.new(championship, wonEvents)
end

--- Whether the current profile is the one that the run is played with.
function Planner:isFollowing()
  local report = rc.career()
  return report ~= nil and profileMark(report.name) == self.runProfile
end

function Planner:careerOfRun()
  local career = Career.fromGame(championship, rc.career())
  local race = rc.race()
  -- The game has already taken the fee, but the plan still has the whole race ahead.
  if race.mode == CHAMPIONSHIP_MODE then
    career.cash = career.cash + championship.events[race.trackIndex].fee
  end
  return career
end

--- See route_plan.lua. Kept until something changes, because long routes take a while.
function Planner:plan()
  if not self.currentPlan then
    local startingCareer = self:startingCareer()
    if self:isFollowing() then
      self.currentPlan = routePlan.evaluate(
        self.steps, self.runActions, self:careerOfRun(), startingCareer)
    else
      self.currentPlan = routePlan.evaluate(self.steps, {}, startingCareer, startingCareer)
    end
  end
  return self.currentPlan
end

function Planner:saveRun()
  rc.setSetting(RUN_PROFILE_SETTING, self.runProfile)
  storedSteps.save(RUN_ACTIONS_LIST, self.runActions)
  self.currentPlan = nil
end

function Planner:startRun(profileName)
  self.runProfile, self.runActions, self.race = profileMark(profileName), {}, nil
  self.lastReport = rc.career()
  self:saveRun()
end

function Planner:endRun()
  self.runProfile, self.runActions, self.race = NO_PROFILE, {}, nil
  self:saveRun()
end

function Planner:toggleDone(number)
  local actionNumber = self:plan().doneBy[number]
  if actionNumber then
    table.remove(self.runActions, actionNumber)
  else
    table.insert(self.runActions, copyOf(self.steps[number]))
  end
  self:saveRun()
end

--- Call it when the game reports that the career has changed.
function Planner:updateCareer()
  local before, after = self.lastReport, rc.career()
  self.lastReport, self.currentPlan = after, nil
  if not self:isFollowing() or not before or before.name ~= after.name then return end

  local trades = routeProgress.trades(before, after, championship.carNames)
  if #trades == 0 then return end
  table.move(trades, 1, #trades, #self.runActions + 1, self.runActions)
  self:saveRun()
end

function Planner:startRace(event)
  if not self:isFollowing() then return end
  self.race = {event = event, hits = 0}
  self.currentPlan = nil
end

function Planner:countHit()
  if self.race then self.race.hits = self.race.hits + 1 end
end

--- Call it in every frame. The race counts when it is left, because the game pays only then.
function Planner:followRace()
  local race = self.race
  if not race then return end
  if rc.race().mode == CHAMPIONSHIP_MODE then
    local player = rc.player(1)
    if player and player.finished then
      race.place, race.lead = player.place, leadOverNextCar(player)
    end
    return
  end

  self.race, self.currentPlan = nil, nil
  if race.place then
    table.insert(self.runActions,
      withDefaults({event = race.event, place = race.place, hits = race.hits}))
    self:saveRun()
  end
end

--- What the rest of the route needs from the current race, if it is planned: `hits` when the lead
--- is as planned, and the `lead` in seconds with the hits so far.
function Planner:raceGoals()
  local plan = self:plan()
  for number, step in ipairs(self.steps) do
    if step.action == "race" and step.event == self.race.event and not plan.doneBy[number] then
      local result = plan.results[number]
      return result and {
        hits = result.fewestHits,
        lead = Career.new(championship):leadForPayout(
          step.event, step.place, self.race.hits, result.neededPayout),
      }
    end
  end
end

return Planner
