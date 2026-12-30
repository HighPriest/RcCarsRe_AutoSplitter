-- Converts a list of steps to and from text: "race:overkill:1:1:3:0,buyPart:overkill:engine".

local FIELDS = {
  race = {"car", "event", "place", "hits", "secondsAhead"},
  buyCar = {"car"},
  sellCar = {"car"},
  buyPart = {"car", "part"},
  sellPart = {"car", "part"},
}

local routeRecord = {}

function routeRecord.encode(steps)
  local records = {}
  for _, step in ipairs(steps) do
    local values = {step.action}
    for _, field in ipairs(FIELDS[step.action]) do table.insert(values, step[field]) end
    table.insert(records, table.concat(values, ":"))
  end
  return table.concat(records, ",")
end

local function decodeStep(record)
  local nextValue = record:gmatch("[^:]+")
  local step = {action = nextValue()}
  for _, field in ipairs(FIELDS[step.action]) do
    local value = nextValue()
    step[field] = tonumber(value) or value
  end
  return step
end

function routeRecord.decode(text)
  local steps = {}
  for record in text:gmatch("[^,]+") do table.insert(steps, decodeStep(record)) end
  return steps
end

return routeRecord
