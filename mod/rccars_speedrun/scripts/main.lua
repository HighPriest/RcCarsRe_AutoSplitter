-- Follows a championship run in the game and keeps it across mod reloads and game restarts.

local Run = rc.include("scripts/lib/run.lua")
local runRecord = rc.include("scripts/lib/run_record.lua")
local estimateProcessStart = rc.include("scripts/lib/process_start.lua")

local RUN_SETTING = "run"
local RUN_STARTING_EVENTS = {created = true, newchampionship = true}

local QUICK_RACE, GHOST_RACE, TRAINING, CHAMPIONSHIP = 1, 2, 4, 5
-- In-game time counts the modes that the game adds to the profile's play time.
local COUNTED_MODES = {
  [QUICK_RACE] = true, [GHOST_RACE] = true, [TRAINING] = true, [CHAMPIONSHIP] = true,
}

local run = Run.new()
local processStartedAt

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

function onLoad()
  local record = runRecord.decode(rc.setting(RUN_SETTING, ""))
  processStartedAt = estimateProcessStart(os.time(), os.clock(), record and record.processStartedAt)
  if record then
    run = Run.new(record.startedAt, record.completedRacesTime, record.splits)
    saveRun()
  end
end

function onProfile(event)
  if not RUN_STARTING_EVENTS[event] then return end
  run = Run.new(now())
  saveRun()
end

function onRaceStart(race)
  if not COUNTED_MODES[race.mode] then return end
  run:startRace(race.mode == CHAMPIONSHIP and race.trackIndex or nil)
end

function onFrame()
  if not run:isRacing() then return end

  local player = rc.player(1)
  if not player then
    run:leaveRace()
  elseif player.finished then
    run:finishRace(now(), player.raceTime, player.place)
    saveRun()
  else
    run:updateRace(player.raceTime)
  end
end
