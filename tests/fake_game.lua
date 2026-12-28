-- Stands in for RcCarsRe: runs the mod's main script and makes the calls that the game makes.

local MAIN_SCRIPT = "mod/rccars_speedrun/scripts/main.lua"
local MOD_FOLDER = "mod/rccars_speedrun/"
local MAX_SETTING_BYTES = 1000

local runRecord = dofile("mod/rccars_speedrun/scripts/lib/run_record.lua")

local FakeGame = {}
FakeGame.__index = FakeGame

function FakeGame.launch()
  local game = setmetatable({epochSeconds = 1798466687.25, settings = {}}, FakeGame)
  game:openProcess()
  return game
end

function FakeGame:openProcess()
  self.processStartedAt = self.epochSeconds
  self:wait(8)
  self:loadMod()
end

function FakeGame:loadMod()
  self.scripts = self:createScriptEnvironment()
  assert(loadfile(MAIN_SCRIPT, "t", self.scripts))()
  self:call("onLoad")
end

function FakeGame:createScriptEnvironment()
  local included = {}
  local environment = {
    math = math, string = string, table = table,
    ipairs = ipairs, pairs = pairs, tonumber = tonumber, tostring = tostring, type = type,
    setmetatable = setmetatable,
    os = {
      clock = function() return self.epochSeconds - self.processStartedAt end,
      time = function() return math.floor(self.epochSeconds) end,
    },
  }
  environment.rc = {
    include = function(path)
      included[path] = included[path] or assert(loadfile(MOD_FOLDER .. path, "t", environment))()
      return included[path]
    end,
    setting = function(key, default) return self.settings[key] or default end,
    setSetting = function(key, value)
      assert(#value <= MAX_SETTING_BYTES)
      self.settings[key] = value
    end,
    race = function() return self.race or {state = "menu", mode = 0, trackIndex = 0} end,
    player = function() return self.race and self.player end,
  }
  return environment
end

function FakeGame:call(callbackName, ...)
  local callback = self.scripts and self.scripts[callbackName]
  if callback then callback(...) end
end

function FakeGame:wait(seconds)
  self.epochSeconds = self.epochSeconds + seconds
  self:call("onFrame", seconds)
end

function FakeGame:restart(secondsClosed)
  self.scripts, self.race = nil, nil
  self:wait(secondsClosed)
  self:openProcess()
end

function FakeGame:createProfile()
  self:call("onMenu", "newplayer")
  self:call("onProfile", "created", "Probe")
  self:call("onMenu", "players")
end

function FakeGame:cancelNewProfile()
  self:call("onMenu", "newplayer")
  self:call("onMenu", "players")
end

function FakeGame:acceptNewChampionship()
  self:call("onMenu", "other")
  self:call("onProfile", "newchampionship", "Probe")
  self:call("onMenu", "championship")
end

function FakeGame:declineNewChampionship()
  self:call("onMenu", "other")
  self:call("onMenu", "championship")
end

function FakeGame:startRace(mode, trackIndex)
  self:call("onMenu", "none")
  self.race = {state = "racing", mode = mode, trackIndex = trackIndex}
  self.player = {raceTime = 0, finished = false, place = 6}
  self:call("onRaceStart", self.race)
end

function FakeGame:drive(seconds)
  self.player.raceTime = self.player.raceTime + seconds
  self:wait(seconds)
end

function FakeGame:pause(seconds)
  self:call("onPause", "menu")
  self:wait(seconds)
  self:call("onResume")
end

function FakeGame:finishRace(place)
  self.player.finished, self.player.place = true, place
  self:call("onRaceEnd", {})
  self:wait(0)
  self:wait(3)
  self:leaveRace("championship")
end

function FakeGame:quitRace()
  self:call("onPause", "menu")
  self:call("onResume")
  self:leaveRace("championship")
end

function FakeGame:leaveRace(menu)
  self.race = nil
  self:call("onMenu", menu)
  self:wait(0)
end

function FakeGame:savedRun()
  return runRecord.decode(self.settings.run or "")
end

return FakeGame
