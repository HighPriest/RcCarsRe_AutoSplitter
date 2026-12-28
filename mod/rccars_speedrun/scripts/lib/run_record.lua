-- Converts a run to and from the one line of text that the mod keeps in its settings file.
-- Version, start of the game's process, start of the run, time of completed races, then the splits.

local FORMAT_VERSION = "1"
local TIME_PATTERN = "(%d+%.%d+)"
local HEADER_PATTERN = "^" .. FORMAT_VERSION .. string.rep(" " .. TIME_PATTERN, 3)
local SPLIT_PATTERN = string.format(" (%%d+):%s:%s", TIME_PATTERN, TIME_PATTERN)

local runRecord = {}

function runRecord.encode(record)
  local fields = {string.format("%s %.3f %.3f %.3f",
    FORMAT_VERSION, record.processStartedAt, record.startedAt, record.completedRacesTime)}
  for _, split in ipairs(record.splits) do
    table.insert(fields,
      string.format("%d:%.3f:%.3f", split.event, split.realTime, split.inGameTime))
  end
  return table.concat(fields, " ")
end

--- Returns nil when the text is not a run of this format version.
function runRecord.decode(text)
  local processStartedAt, startedAt, completedRacesTime = text:match(HEADER_PATTERN)
  if not completedRacesTime then return nil end

  local splits = {}
  for event, realTime, inGameTime in text:gmatch(SPLIT_PATTERN) do
    table.insert(splits, {
      event = tonumber(event),
      realTime = tonumber(realTime),
      inGameTime = tonumber(inGameTime),
    })
  end
  return {
    processStartedAt = tonumber(processStartedAt),
    startedAt = tonumber(startedAt),
    completedRacesTime = tonumber(completedRacesTime),
    splits = splits,
  }
end

return runRecord
