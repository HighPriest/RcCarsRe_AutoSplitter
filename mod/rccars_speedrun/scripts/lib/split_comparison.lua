-- Compares a run with the best finished run. `timeName` picks one of a split's two times.

local splitComparison = {}

local function findSplit(splits, event)
  for _, split in ipairs(splits) do
    if split.event == event then return split end
  end
end

--- Both runs are finished; a best run without splits does not exist yet.
function splitComparison.isFaster(splits, bestSplits, timeName)
  local bestFinish = bestSplits[#bestSplits]
  return not bestFinish or splits[#splits][timeName] < bestFinish[timeName]
end

--- One row for each finished event, in order, and one for the current event.
--- `difference` is negative when the event was finished earlier than in the best run.
function splitComparison.rows(splits, currentEvent, bestSplits, timeName)
  local rows = {}
  for _, split in ipairs(splits) do
    local best = findSplit(bestSplits, split.event)
    table.insert(rows, {
      event = split.event,
      time = split[timeName],
      difference = best and split[timeName] - best[timeName],
      isCurrent = split.event == currentEvent,
    })
  end

  if currentEvent and not findSplit(splits, currentEvent) then
    local best = findSplit(bestSplits, currentEvent)
    table.insert(rows, {
      event = currentEvent, bestTime = best and best[timeName], isCurrent = true,
    })
  end
  return rows
end

return splitComparison
