-- Records what RcCarsRe tells scripts during a championship.
-- Every record goes to game_dbg.log and, to test it as a channel to LiveSplit, to the mod's settings file.

local LONG_FRAME_SECONDS = 0.5

local recordCount = 0
local previousClock = os.clock()
local previousRace = {}

local function describe(fields)
  local parts = {}
  for name, value in pairs(fields) do
    parts[#parts + 1] = name .. "=" .. tostring(value)
  end
  table.sort(parts)
  return table.concat(parts, " ")
end

local function readRace()
  local race = rc.race()
  local player = rc.player(1) or {}
  return {
    state = race.state,
    mode = race.mode,
    track = race.track,
    trackIndex = race.trackIndex,
    laps = race.laps,
    cars = race.cars,
    time = race.time,
    raceTime = player.raceTime,
    lap = player.lap,
    place = player.place,
    finished = player.finished,
    name = player.name,
    screen = rc.screen().menu,
  }
end

local function record(event, fields)
  recordCount = recordCount + 1
  local line = string.format("#%d clock=%.3f time=%d %s %s",
    recordCount, os.clock(), os.time(), event, describe(fields or {}))

  local writeStart = os.clock()
  rc.setSetting("lastRecord", line)
  local writeMilliseconds = (os.clock() - writeStart) * 1000

  rc.log(string.format("%s | written in %.0f ms", line, writeMilliseconds))
end

local function recordWithRace(event, fields)
  local allFields = readRace()
  for name, value in pairs(fields or {}) do
    allFields[name] = value
  end
  record(event, allFields)
end

function onLoad()
  record("load", {version = rc.version})
end

function onMenu(name)
  recordWithRace("menu", {menu = name})
end

function onCountdown(number)
  recordWithRace("countdown", {number = number})
end

function onRaceStart()
  recordWithRace("raceStart")
end

function onLap(car, lap, lapTime)
  recordWithRace("lap", {car = car, finishedLap = lap, lapTime = lapTime})
end

function onHit(car, strength)
  recordWithRace("hit", {car = car, strength = strength})
end

function onPause(kind)
  recordWithRace("pause", {kind = kind})
end

function onResume()
  recordWithRace("resume")
end

function onRaceEnd(results)
  for _, result in ipairs(results) do
    record("result", result)
  end
  recordWithRace("raceEnd")
end

local function recordLongFrame(frameSeconds)
  local clock = os.clock()
  local elapsed = clock - previousClock
  previousClock = clock
  if elapsed > LONG_FRAME_SECONDS then
    record("longFrame", {elapsed = elapsed, dt = frameSeconds})
  end
end

local function hasChanged(race)
  local placeChangedAfterFinish = race.finished and race.place ~= previousRace.place
  return race.state ~= previousRace.state
    or race.mode ~= previousRace.mode
    or race.track ~= previousRace.track
    or race.finished ~= previousRace.finished
    or placeChangedAfterFinish
end

local function recordRaceChange()
  local race = readRace()
  if hasChanged(race) then
    record("change", race)
    record("before", previousRace)
  end
  previousRace = race
end

function onFrame(frameSeconds)
  recordLongFrame(frameSeconds)
  recordRaceChange()
  rc.hudText(400, 4, "PROBE " .. rc.screen().menu, 0xffffff40, 1, "center")
end
