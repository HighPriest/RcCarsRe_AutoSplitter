-- Stands in for RcCarsRe: runs the mod's main script and makes the calls that the game makes.

local MAIN_SCRIPT = "mod/rccars_speedrun/scripts/main.lua"
local MOD_FOLDER = "mod/rccars_speedrun/"
local MAX_SETTING_BYTES = 1000

local runRecord = dofile("mod/rccars_speedrun/scripts/lib/run_record.lua")
local Career = dofile("mod/rccars_speedrun/scripts/lib/career.lua")
local championship = dofile("mod/rccars_speedrun/scripts/lib/championship.lua")
local FakeHud = dofile("tests/fake_hud.lua")
local FakeMenu = dofile("tests/fake_menu.lua")

local CHAMPIONSHIP = 5

local FakeGame = {}
FakeGame.__index = FakeGame

--- With `hasMenuPages` false it is a game before Lua API 1.30.
function FakeGame.launch(hasMenuPages)
  local game = setmetatable({
    epochSeconds = 1798466687.25, settings = {}, defaults = {}, warnings = {},
    hud = FakeHud.new(), hasMenuPages = hasMenuPages ~= false,
  }, FakeGame)
  game:useProfile("Old")
  game:openProcess()
  return game
end

function FakeGame:openProcess()
  self.processStartedAt = self.epochSeconds
  self:wait(8)
  self:loadMod()
end

function FakeGame:useProfile(name)
  self.profileName, self.career, self.places = name, Career.new(championship), {}
end

function FakeGame:reportCareer()
  local cars = {}
  for number, carName in ipairs(championship.carNames) do
    local car = self.career.cars[carName]
    cars[number] = {
      owned = car ~= nil, booster = car and car.booster or 0,
      engine = car and car.engine or 0, tires = car and car.tires or 0,
    }
  end
  return {
    name = self.profileName, cash = self.career.cash, points = self.career.points, car = 1,
    cars = cars, places = {table.unpack(self.places, 1, #championship.events)},
  }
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
    setmetatable = setmetatable, next = next,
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
      assert(#tostring(value) <= MAX_SETTING_BYTES)
      self.settings[key] = type(value) == "string" and value:match("^%s*(.-)%s*$") or value
    end,
    warn = function(message) table.insert(self.warnings, message) end,
    race = function() return self.race or {state = "menu", mode = 0, trackIndex = 0} end,
    player = function() return self.race and self.player end,
    car = function(index)
      if not self.race then return nil end
      self.nextCar.place = self.player.place + 1
      return ({self.player, self.nextCar})[index]
    end,
  }
  self.hud:addFunctionsTo(environment.rc)
  if self.hasMenuPages then
    self.menu = FakeMenu.new(self)
    self.menu:addFunctionsTo(environment.rc)
    environment.rc.career = function() return self:reportCareer() end
  end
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

function FakeGame:changeCareer(method, ...)
  local refusal = self.career[method](self.career, ...)
  assert(not refusal, refusal)
  self:reportCareerChange()
end

function FakeGame:reportCareerChange()
  if self.hasMenuPages then self:call("onCareer") end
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

function FakeGame:createProfile(name)
  self:showScreen("newplayer")
  self:useProfile(name or "Probe")
  self:call("onProfile", "created", self.profileName)
  self:reportCareerChange()
  self:showScreen("players")
end

function FakeGame:cancelNewProfile()
  self:showScreen("newplayer")
  self:showScreen("players")
end

function FakeGame:acceptNewChampionship()
  self:showScreen("other")
  self.career = Career.new(championship)
  self:call("onProfile", "newchampionship", self.profileName)
  self:reportCareerChange()
  self:showScreen("championship")
end

function FakeGame:declineNewChampionship()
  self:showScreen("other")
  self:showScreen("championship")
end

function FakeGame:startRace(mode, trackIndex)
  if mode == CHAMPIONSHIP then
    self.career.cash = self.career.cash - championship.events[trackIndex].fee
    self:reportCareerChange()
  end
  self:showScreen("none")
  self.hits = 0
  self.race = {state = "racing", mode = mode, trackIndex = trackIndex, cars = 2}
  self.player = {index = 1, raceTime = 0, finished = false, place = 6}
  self.nextCar = {index = 2, raceTime = 0, finished = false}
  self:showScreen("race")
  self:call("onRaceStart", self.race)
end

function FakeGame:drive(seconds)
  self.player.raceTime = self.player.raceTime + seconds
  self:letNextCarDrive(seconds)
end

function FakeGame:letNextCarDrive(seconds)
  self.nextCar.raceTime = self.nextCar.raceTime + seconds
  self:wait(seconds)
end

function FakeGame:hitOpponents(count)
  self.hits = self.hits + count
  for _ = 1, count do self:call("onHit", self.player.index, 1) end
end

function FakeGame:pause(seconds)
  self:call("onPause", "menu")
  self:showScreen("pause")
  self:wait(seconds)
  self:call("onResume")
  self:showScreen("race")
end

--- The next car finishes at the same moment, unless a test lets it drive on.
function FakeGame:finishRace(place)
  self:crossFinishLine(place)
  self:showScreen("results")
  self:wait(3)
  self:leaveResults()
end

function FakeGame:crossFinishLine(place)
  self.player.finished, self.player.place = true, place
  self:call("onRaceEnd", {})
  self:wait(0)
end

function FakeGame:leaveResults()
  local place = self.player.place
  if self.race.mode == CHAMPIONSHIP then self:payRace(self.race.trackIndex, place) end
  self:leaveRace("championship")
end

function FakeGame:payRace(event, place)
  self.places[event] = math.min(place, self.places[event] or place)
  local secondsAhead = self.nextCar.raceTime - self.player.raceTime
  self:changeCareer("finish", event, place, self.hits, secondsAhead)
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
