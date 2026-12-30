-- Writes times the way the timer shows them: 4:05.30 or 1:04:05.30, and +1.25 for a difference.

local HUNDREDTHS_PER_MINUTE = 60 * 100
-- 4.35 * 100 is slightly less than 435.
local ROUNDING_ERROR = 1e-6

local timeText = {}

--- Cuts off after the hundredths, as the game's race clock does.
function timeText.clock(seconds)
  local hundredths = math.floor(seconds * 100 + ROUNDING_ERROR)
  local minutes = hundredths // HUNDREDTHS_PER_MINUTE
  local restSeconds = hundredths % HUNDREDTHS_PER_MINUTE / 100
  if minutes < 60 then return string.format("%d:%05.2f", minutes, restSeconds) end
  return string.format("%d:%02d:%05.2f", minutes // 60, minutes % 60, restSeconds)
end

--- For estimates: 46:05 or 1:02:05.
function timeText.wholeSeconds(seconds)
  return (timeText.clock(math.floor(seconds)):gsub("%.%d+$", ""))
end

function timeText.difference(seconds)
  local hundredths = math.floor(seconds * 100 + 0.5)
  local sign = hundredths < 0 and "-" or "+"
  local size = math.abs(hundredths)
  if size < HUNDREDTHS_PER_MINUTE then return string.format("%s%.2f", sign, size / 100) end
  return sign .. timeText.clock(size / 100)
end

return timeText
