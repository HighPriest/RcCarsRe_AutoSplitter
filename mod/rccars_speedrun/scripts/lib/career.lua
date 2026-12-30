-- The money and points of a championship career, by the game's rules.
-- An action that the game refuses changes nothing and returns what stands in its way:
-- "points", "wins", "cash", "car" or "level".

local PAY_PER_HIT, PAY_PER_SECOND_AHEAD = 5, 5
-- The game's 0.9 is a 32-bit number and slightly too small: a part for 50 sells for 44, not 45.
local RESALE_SHARE = 0.8999999761581421

local Career = {}
Career.__index = Career

local function newCar()
  return {booster = 0, engine = 0, tires = 0}
end

local function shallowCopy(source)
  local copy = {}
  for key, value in pairs(source) do copy[key] = value end
  return copy
end

local function resaleValue(price)
  return math.floor(price * RESALE_SHARE)
end

--- "New championship" keeps the events that were won before; pass them as `wonEvents`.
function Career.new(championship, wonEvents)
  return setmetatable({
    championship = championship,
    cash = championship.startingCash,
    points = 0,
    cars = {[championship.startingCar] = newCar()},
    wonEvents = wonEvents or {},
  }, Career)
end

--- The career that the game reports with rc.career().
function Career.fromGame(championship, report)
  local wonEvents, cars = {}, {}
  for event, place in pairs(report.places) do wonEvents[event] = place == 1 or nil end
  for number, name in ipairs(championship.carNames) do
    local car = report.cars[number]
    if car.owned then
      cars[name] = {booster = car.booster, engine = car.engine, tires = car.tires}
    end
  end

  local career = Career.new(championship, wonEvents)
  career.cash, career.points, career.cars = report.cash, report.points, cars
  return career
end

function Career:copy()
  local copy = setmetatable(shallowCopy(self), Career)
  copy.wonEvents = shallowCopy(self.wonEvents)
  copy.cars = {}
  for name, car in pairs(self.cars) do copy.cars[name] = shallowCopy(car) end
  return copy
end

function Career:hasWonAllExcept(exception)
  for event in ipairs(self.championship.events) do
    if event ~= exception and not self.wonEvents[event] then return false end
  end
  return true
end

--- Pays the fee, which is lost when the race is quit.
function Career:enter(event)
  local terms = self.championship.events[event]
  if not next(self.cars) then return "car" end
  if self.points < terms.requiredPoints then return "points" end
  if terms.requiresOtherWins and not self:hasWonAllExcept(event) then return "wins" end
  if self.cash < terms.fee then return "cash" end
  self.cash = self.cash - terms.fee
end

--- `secondsAhead` is the lead over the next car when the results page is left.
function Career:payout(event, place, hits, secondsAhead)
  local prizes = self.championship.events[event].prizes
  if not prizes[place] then return 0 end
  local bonus = PAY_PER_HIT * hits + PAY_PER_SECOND_AHEAD * math.floor(secondsAhead + 0.5)
  return prizes[place] + math.min(bonus, prizes[3])
end

--- More hits than this never pay.
function Career:mostPaidHits(event)
  return self.championship.events[event].prizes[3] // PAY_PER_HIT
end

--- The fewest hits that pay at least `payout`, if hits can pay that much.
function Career:hitsForPayout(event, place, secondsAhead, payout)
  local payoutWithoutHits = self:payout(event, place, 0, secondsAhead)
  return math.max(0, math.ceil((payout - payoutWithoutHits) / PAY_PER_HIT))
end

--- The shortest lead, in whole seconds, that pays at least `payout`, if a lead can pay that much.
function Career:leadForPayout(event, place, hits, payout)
  local payoutWithoutLead = self:payout(event, place, hits, 0)
  return math.max(0, math.ceil((payout - payoutWithoutLead) / PAY_PER_SECOND_AHEAD))
end

function Career:finish(event, place, hits, secondsAhead)
  local payout = self:payout(event, place, hits, secondsAhead)
  self.cash = self.cash + payout
  self.points = self.points + payout
  if place == 1 then self.wonEvents[event] = true end
end

function Career:buyCar(name)
  local price = self.championship.cars[name].price
  if self.cars[name] then return "car" end
  if self.cash < price then return "cash" end
  self.cash = self.cash - price
  self.cars[name] = newCar()
end

function Career:carResaleValue(name)
  local terms = self.championship.cars[name]
  local value = resaleValue(terms.price)
  for part, level in pairs(self.cars[name]) do
    for soldLevel = 1, level do
      value = value + resaleValue(terms.partPrices[part][soldLevel])
    end
  end
  return value
end

function Career:ownsOtherCar(name)
  for ownedName in pairs(self.cars) do
    if ownedName ~= name then return true end
  end
  return false
end

function Career:cheapestCarPrice()
  local price = math.huge
  for _, terms in pairs(self.championship.cars) do price = math.min(price, terms.price) end
  return price
end

function Career:sellCar(name)
  if not self.cars[name] then return "car" end
  local cashAfterSale = self.cash + self:carResaleValue(name)
  if not self:ownsOtherCar(name) and cashAfterSale < self:cheapestCarPrice() then return "cash" end
  self.cash = cashAfterSale
  self.cars[name] = nil
end

--- Parts are bought and sold one level at a time.
function Career:buyPart(carName, part)
  local car = self.cars[carName]
  if not car then return "car" end
  local price = self.championship.cars[carName].partPrices[part][car[part] + 1]
  if not price then return "level" end
  if self.cash < price then return "cash" end
  self.cash = self.cash - price
  car[part] = car[part] + 1
end

function Career:sellPart(carName, part)
  local car = self.cars[carName]
  if not car then return "car" end
  local price = self.championship.cars[carName].partPrices[part][car[part]]
  if not price then return "level" end
  self.cash = self.cash + resaleValue(price)
  car[part] = car[part] - 1
end

return Career
