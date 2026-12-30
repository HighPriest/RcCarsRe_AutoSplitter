-- Follows a championship run in the game, shows it, and keeps it across reloads and game restarts.
-- With RcCarsRe's Lua API 1.30 or later it also plans the run's route.

local Run = rc.include("scripts/lib/run.lua")
local runRecord = rc.include("scripts/lib/run_record.lua")
local splitComparison = rc.include("scripts/lib/split_comparison.lua")
local estimateProcessStart = rc.include("scripts/lib/process_start.lua")
local hudLayout = rc.include("scripts/lib/hud_layout.lua")
local texts = rc.include("scripts/lib/texts.lua")
local timerDisplay = rc.include("scripts/lib/timer_display.lua")
local Planner = rc.include("scripts/lib/planner.lua")
local plannerPages = rc.include("scripts/lib/planner_pages.lua")
local routeDisplay = rc.include("scripts/lib/route_display.lua")

local RUN_SETTING = "run"
local BEST_RUN_SETTINGS = {realTime = "bestRealTime", inGameTime = "bestInGameTime"}
local RUN_STARTING_EVENTS = {created = true, newchampionship = true}

local QUICK_RACE, GHOST_RACE, TRAINING, CHAMPIONSHIP = 1, 2, 4, 5
-- In-game time counts the modes that the game adds to the profile's play time.
local COUNTED_MODES = {
  [QUICK_RACE] = true, [GHOST_RACE] = true, [TRAINING] = true, [CHAMPIONSHIP] = true,
}

rc.options{
  {key = "showTimer", type = "bool", default = false, label = texts.showTimer},
  {key = "showRoute", type = "bool", default = true, label = texts.showRoute},
  {key = "splitTime", type = "enum", values = {"realTime", "inGameTime"}, default = "realTime",
   label = texts.splitTime, labels = {texts.realTime, texts.inGameTime}},
  {key = "side", type = "enum", values = {"left", "right"}, default = "left",
   label = texts.side, labels = {texts.left, texts.right}},
  {key = "size", type = "slider", min = 0.75, max = 1.5, step = 0.25, default = 1,
   label = texts.size},
}

local run = Run.new()
local bestSplits = {}
local processStartedAt
local planner

local function now()
  return processStartedAt + os.clock()
end

local function saveRun()
  rc.setSetting(RUN_SETTING, runRecord.encode({
    processStartedAt = processStartedAt,
    startedAt = run.startedAt,
    completedRacesTime = run.completedRacesTime,
    splits = run.splits,
  }))
end

local function saveIfBest(finishedSplits)
  for timeName, setting in pairs(BEST_RUN_SETTINGS) do
    if splitComparison.isFaster(finishedSplits, bestSplits[timeName], timeName) then
      bestSplits[timeName] = finishedSplits
      rc.setSetting(setting, runRecord.encodeSplits(finishedSplits))
    end
  end
end

local function followRace()
  local player = rc.player(1)
  if not player then
    run:leaveRace()
  elseif player.finished then
    run:finishRace(now(), player.raceTime, player.place)
    saveRun()
    if planner and run:phase() == "finished" then planner:endRun() end
  else
    run:updateRace(player.raceTime)
  end
end

local function drawTimer(sideTop)
  local times = {realTime = run:realTime(now()), inGameTime = run:inGameTime()}
  local timeName = rc.setting("splitTime")
  local rows = splitComparison.rows(
    run.splits, run:currentEvent(), bestSplits[timeName], timeName)
  timerDisplay.draw(times, rows, rc.setting("size"), rc.setting("side"), sideTop)
end

function onLoad()
  for timeName, setting in pairs(BEST_RUN_SETTINGS) do
    bestSplits[timeName] = runRecord.decodeSplits(rc.setting(setting, ""))
  end

  local record = runRecord.decode(rc.setting(RUN_SETTING, ""))
  processStartedAt = estimateProcessStart(os.time(), os.clock(), record and record.processStartedAt)
  if record then
    run = Run.new(record.startedAt, record.completedRacesTime, record.splits)
    saveRun()
  end

  if rc.registerPage then
    planner = Planner.load()
    plannerPages.register(planner)
  end
end

function onProfile(event, name)
  if not RUN_STARTING_EVENTS[event] then return end
  -- A finished run becomes the best one only now, so that it stays compared with the one it beat.
  if run:phase() == "finished" then saveIfBest(run.splits) end
  run = Run.new(now())
  saveRun()
  if planner then planner:startRun(name) end
end

function onCareer()
  planner:updateCareer()
end

function onRaceStart(race)
  if not COUNTED_MODES[race.mode] then return end
  run:startRace(race.mode == CHAMPIONSHIP and race.trackIndex or nil)
  if planner and race.mode == CHAMPIONSHIP then planner:startRace(race.trackIndex) end
end

function onHit(car)
  if planner and car == rc.player(1).index then planner:countHit() end
end

function onFrame()
  if run:isRacing() then followRace() end
  local sideTop = hudLayout.SIDE_TOP
  if planner then
    planner:followRace()
    if rc.setting("showRoute") then
      sideTop = routeDisplay.draw(planner, rc.setting("size"), rc.setting("side"))
    end
  end
  if rc.setting("showTimer") then drawTimer(sideTop) end
end
