-- Fails when two values differ; tables are compared by content, numbers to half a millisecond.

local TOLERANCE = 0.0005

local function findDifference(actual, expected, path)
  if type(actual) == "number" and type(expected) == "number" then
    if math.abs(actual - expected) > TOLERANCE then
      return string.format("%s is %.4f, expected %.4f", path, actual, expected)
    end
  elseif type(actual) == "table" and type(expected) == "table" then
    for key, value in pairs(expected) do
      local difference = findDifference(actual[key], value, path .. "." .. tostring(key))
      if difference then return difference end
    end
    for key in pairs(actual) do
      if expected[key] == nil then return path .. "." .. tostring(key) .. " is unexpected" end
    end
  elseif actual ~= expected then
    return string.format("%s is %s, expected %s", path, tostring(actual), tostring(expected))
  end
end

return function(actual, expected)
  local difference = findDifference(actual, expected, "value")
  if difference then error(difference, 2) end
end
