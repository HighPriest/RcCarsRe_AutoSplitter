-- Stands in for RcCarsRe: runs the mod's main script and makes the calls that the game makes.

local MAIN_SCRIPT = "mod/rccars_speedrun/scripts/main.lua"
local MOD_FOLDER = "mod/rccars_speedrun/"
local MAX_SETTING_BYTES = 1000

local runRecord = dofile("mod/rccars_speedrun/scripts/lib/run_record.lua")
local FakeHud = dofile("tests/fake_hud.lua")

local FakeGame = {}
FakeGame.__index = FakeGame

function FakeGame.launch()
  local game = setmetatable({
    epochSeconds = 1798466687.25, settings = {}, defaults = {}, hud = FakeHud.new(),
  }, FakeGame)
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
    options = function(options)
      for _, option in ipairs(options) do self.defaults[option.key] = option.default end
    end,
    setting = function(key, default)
      if self.settings[key] ~= nil then return self.settings[key] end
      if self.defaults[key] ~= nil then return self.defaults[key] end
      return default
    end,
    setSetting = function(key, value)
      assert(#value <= MAX_SETTING_BYTES)
      self.settings[key] = value
    end,
    race = function() return self.race or {state = "menu", mode = 0, trackIndex = 0} end,
    player = function() return self.race and self.player end,
  }
  self.hud:addFunctionsTo(environment.rc)
  return environment
end

function FakeGame:call(callbackName, ...)
  local callback = self.scripts and self.scripts[callbackName]
  if callback then callback(...) end
end

function FakeGame:wait(seconds)
  self.epochSeconds = self.epochSeconds + seconds
  self.hud:clear()
  self:call("onFrame", seconds)
end

function FakeGame:showScreen(name)
  self.hud.screen.menu = name
  self:call("onMenu", name)
end

function FakeGame:restart(secondsClosed)
  self.scripts, self.race = nil, nil
  self:wait(secondsClosed)
  self:openProcess()
end

function FakeGame:createProfile()
  self:showScreen("newplayer")
  self:call("onProfile", "created", "Probe")
  self:showScreen("players")
end

function FakeGame:cancelNewProfile()
  self:showScreen("newplayer")
  self:showScreen("players")
end

function FakeGame:acceptNewChampionship()
  self:showScreen("other")
  self:call("onProfile", "newchampionship", "Probe")
  self:showScreen("championship")
end

function FakeGame:declineNewChampionship()
  self:showScreen("other")
  self:showScreen("championship")
end

function FakeGame:startRace(mode, trackIndex)
  self:showScreen("none")
  self.race = {state = "racing", mode = mode, trackIndex = trackIndex}
  self.player = {raceTime = 0, finished = false, place = 6}
  self:showScreen("race")
  self:call("onRaceStart", self.race)
end

function FakeGame:drive(seconds)
  self.player.raceTime = self.player.raceTime + seconds
  self:wait(seconds)
end

function FakeGame:pause(seconds)
  self:call("onPause", "menu")
  self:showScreen("pause")
  self:wait(seconds)
  self:call("onResume")
  self:showScreen("race")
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
  self:showScreen(menu)
  self:wait(0)
end

function FakeGame:savedRun()
  return runRecord.decode(self.settings.run or "")
end

return FakeGame
