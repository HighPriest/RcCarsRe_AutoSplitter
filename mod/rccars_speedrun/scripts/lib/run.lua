-- The rules of a championship run: when it splits and finishes, and what its two times count.
-- All times are in seconds. An event is its number in the championship; other races have none.

local WAR_PATH = 10

local Run = {}
Run.__index = Run

--- A run without `startedAt` is idle.
function Run.new(startedAt, completedRacesTime, splits)
  return setmetatable({
    startedAt = startedAt,
    completedRacesTime = completedRacesTime or 0,
    splits = splits or {},
  }, Run)
end

--- "idle", "running" or "finished".
function Run:phase()
  if not self.startedAt then return "idle" end
  local lastSplit = self.splits[#self.splits]
  return lastSplit and lastSplit.event == WAR_PATH and "finished" or "running"
end

function Run:realTime(now)
  local phase = self:phase()
  if phase == "idle" then return 0 end
  if phase == "finished" then return self.splits[#self.splits].realTime end
  return now - self.startedAt
end

--- Includes the current race until it is left.
function Run:inGameTime()
  return self.completedRacesTime + (self.currentRace and self.currentRace.time or 0)
end

function Run:isRacing()
  return self.currentRace ~= nil
end

--- nil outside the championship's races.
function Run:currentEvent()
  return self.currentRace and self.currentRace.event
end

function Run:startRace(event)
  if self:phase() ~= "running" then return end
  self.currentRace = {event = event, time = 0}
end

function Run:updateRace(raceTime)
  self.currentRace.time = raceTime
end

function Run:leaveRace()
  self.currentRace = nil
end

function Run:finishRace(now, raceTime, place)
  if not self.currentRace then return end
  local event = self.currentRace.event
  self.currentRace = nil
  self.completedRacesTime = self.completedRacesTime + raceTime

  if self:isSplit(event, place) then
    table.insert(self.splits, {
      event = event,
      realTime = self:realTime(now),
      inGameTime = self.completedRacesTime,
    })
  end
end

function Run:isSplit(event, place)
  if not event or (event == WAR_PATH and place ~= 1) then return false end
  for _, split in ipairs(self.splits) do
    if split.event == event then return false end
  end
  return true
end

return Run
