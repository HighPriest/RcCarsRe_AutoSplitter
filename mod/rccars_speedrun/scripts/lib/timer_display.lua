-- Draws the timer: beside a race both times and the events, on other screens only the times.

local hudLayout = rc.include("scripts/lib/hud_layout.lua")
local texts = rc.include("scripts/lib/texts.lua")
local timeText = rc.include("scripts/lib/time_text.lua")

local STRIP_TOP, STRIP_HEIGHT, STRIP_HEIGHT_OVER_RESULTS = 22, 40, 25
local COLUMN_GAP = 8
local TIMES_SCALE = 1.4
local LONGEST_CLOCK, LONGEST_DIFFERENCE = "0:00:00.00", "+0:00.00"

local PADDING, STRIP_LEFT = hudLayout.PADDING, hudLayout.STRIP_LEFT
local colors = hudLayout.colors
local lineHeight, shrinkToFit = hudLayout.lineHeight, hudLayout.shrinkToFit

local timerDisplay = {}

local function widestText(list, size)
  local width = 0
  for _, text in ipairs(list) do
    width = math.max(width, rc.textWidth(rc.text(text), size))
  end
  return width
end

local function timesLineHeight(size)
  return lineHeight(size * TIMES_SCALE)
end

local function labeledTimeWidth(size)
  return widestText({texts.realTime, texts.inGameTime}, size) + COLUMN_GAP
    + rc.textWidth(LONGEST_CLOCK, size * TIMES_SCALE)
end

local function panelWidth(size)
  local rowWidth = widestText(texts.eventNames, size) + rc.textWidth(LONGEST_CLOCK, size)
    + rc.textWidth(LONGEST_DIFFERENCE, size) + 2 * COLUMN_GAP
  return math.max(rowWidth, labeledTimeWidth(size)) + 2 * PADDING
end

local function drawLabeledTime(label, seconds, left, right, y, size)
  local labelDrop = timesLineHeight(size) - lineHeight(size)
  rc.hudText(left, y + labelDrop, rc.text(label), colors.gray, size)
  rc.hudText(right, y, timeText.clock(seconds), colors.white, size * TIMES_SCALE, "right")
end

local function drawRow(row, left, right, y, size)
  local clockRight = right - rc.textWidth(LONGEST_DIFFERENCE, size) - COLUMN_GAP
  local nameColor = row.isCurrent and colors.yellow or colors.white
  rc.hudText(left, y, texts.eventNames[row.event], nameColor, size)
  if row.time then
    rc.hudText(clockRight, y, timeText.clock(row.time), colors.white, size, "right")
  elseif row.bestTime then
    rc.hudText(clockRight, y, timeText.clock(row.bestTime), colors.gray, size, "right")
  end
  if row.difference then
    local color = row.difference <= 0 and colors.green or colors.red
    rc.hudText(right, y, timeText.difference(row.difference), color, size, "right")
  end
end

local function drawStrip(times, chosenSize, height)
  local size = shrinkToFit(chosenSize, timesLineHeight, height)
  local timeWidth = labeledTimeWidth(size)
  local left = STRIP_LEFT + PADDING
  local right = left + 2 * timeWidth + 2 * COLUMN_GAP
  rc.hudRect(STRIP_LEFT, STRIP_TOP, right + PADDING - STRIP_LEFT, timesLineHeight(size),
    colors.background)
  drawLabeledTime(texts.realTime, times.realTime, left, left + timeWidth, STRIP_TOP, size)
  drawLabeledTime(texts.inGameTime, times.inGameTime, right - timeWidth, right, STRIP_TOP, size)
end

local function drawPanel(times, rows, chosenSize, side, top)
  local size = shrinkToFit(chosenSize, panelWidth, hudLayout.freeSideWidth(side))
  local width = panelWidth(size)
  local panelLeft = hudLayout.panelLeft(side, width)
  local left, right = panelLeft + PADDING, panelLeft + width - PADDING

  local timesHeight, rowHeight = timesLineHeight(size), lineHeight(size)
  local rowsTop = top + 2 * timesHeight + PADDING
  local rowsThatFit = math.max(0, (hudLayout.SIDE_BOTTOM - rowsTop - PADDING) // rowHeight)
  local firstRow = math.max(1, #rows - rowsThatFit + 1)
  local rowsHeight = (#rows - firstRow + 1) * rowHeight

  rc.hudRect(panelLeft, top, width, rowsTop - top + rowsHeight + PADDING, colors.background)
  drawLabeledTime(texts.realTime, times.realTime, left, right, top, size)
  drawLabeledTime(texts.inGameTime, times.inGameTime, left, right, top + timesHeight, size)
  for index = firstRow, #rows do
    drawRow(rows[index], left, right, rowsTop + (index - firstRow) * rowHeight, size)
  end
end

--- `times` has `realTime` and `inGameTime`; `rows` come from split_comparison.lua. Beside a race
--- the timer begins at `sideTop`.
function timerDisplay.draw(times, rows, size, side, sideTop)
  local screen = rc.screen()
  if screen.split then return end
  if hudLayout.freeSideWidth(side) then
    drawPanel(times, rows, size, side, sideTop)
  else
    drawStrip(times, size, screen.menu == "results" and STRIP_HEIGHT_OVER_RESULTS or STRIP_HEIGHT)
  end
end

return timerDisplay
