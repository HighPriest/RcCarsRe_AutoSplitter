-- Finds when the game's process started, so that os.clock can be used as a precise time of day.

-- os.time has whole seconds, so two estimates for the same process differ by less than one.
local SAME_PROCESS_SECONDS = 1

return function(epochSeconds, processSeconds, previousEstimate)
  local estimate = epochSeconds - processSeconds
  if previousEstimate and math.abs(estimate - previousEstimate) <= SAME_PROCESS_SECONDS then
    return previousEstimate
  end
  return estimate
end
