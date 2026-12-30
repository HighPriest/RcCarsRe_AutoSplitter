-- Draws the timer: beside a race both times and the events, on other screens only the times.
-- Positions and sizes are in the game's HUD units, 800 x 600 for any picture.

local texts = rc.include("scripts/lib/texts.lua")
local timeText = rc.include("scripts/lib/time_text.lua")

-- Between the racer list or the map at the top and the dials at the bottom.
local SIDE_TOP, SIDE_BOTTOM, SIDE_MARGIN = 200, 450, 6
-- The screens that leave a side free, and how wide it is before their own texts begin.
local FREE_SIDE_WIDTHS = {
  race = {left = 186, right = 186},
  pause = {left = 95, right = 186},
  champwin = {left = 95, right = 186},
}
-- Every other screen has a free strip to the right of its title.
local STRIP_LEFT, STRIP_TOP, STRIP_HEIGHT, STRIP_HEIGHT_OVER_RESULTS = 258, 22, 40, 25

local PADDING, COLUMN_GAP = 5, 8
local TIMES_SCALE = 1.4
local SMALLEST_SIZE, SIZE_STEP = 0.25, 0.05
local LONGEST_CLOCK, LONGEST_DIFFERENCE = "0:00:00.00", "+0:00.00"
local LINE_HEIGHT_IN_DIGIT_WIDTHS = 3.4

local BACKGROUND = 0xA0000000
local WHITE, GRAY, YELLOW = 0xFFFFFFFF, 0xFFB8B8B8, 0xFFFFD040
local GREEN, RED = 0xFF70E070, 0xFFFF7060

local timerDisplay = {}

-- Text keeps its shape on every screen, but the HUD's units are stretched with the picture.
local function lineHeight(size)
  local screen = rc.screen()
  local unitWidth, unitHeight = screen.w / 800, screen.h / 600
  return rc.textWidth("0", size) * LINE_HEIGHT_IN_DIGIT_WIDTHS * unitWidth / unitHeight
end

local function shrinkToFit(size, measure, limit)
  while measure(size) > limit and size > SMALLEST_SIZE do size = size - SIZE_STEP end
  return size
end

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
  rc.hudText(left, y + labelDrop, rc.text(label), GRAY, size)
  rc.hudText(right, y, timeText.clock(seconds), WHITE, size * TIMES_SCALE, "right")
end

local function drawRow(row, left, right, y, size)
  local clockRight = right - rc.textWidth(LONGEST_DIFFERENCE, size) - COLUMN_GAP
  rc.hudText(left, y, texts.eventNames[row.event], row.isCurrent and YELLOW or WHITE, size)
  if row.time then
    rc.hudText(clockRight, y, timeText.clock(row.time), WHITE, size, "right")
  elseif row.bestTime then
    rc.hudText(clockRight, y, timeText.clock(row.bestTime), GRAY, size, "right")
  end
  if row.difference then
    local color = row.difference <= 0 and GREEN or RED
    rc.hudText(right, y, timeText.difference(row.difference), color, size, "right")
  end
end

local function drawStrip(times, chosenSize, height)
  local size = shrinkToFit(chosenSize, timesLineHeight, height)
  local timeWidth = labeledTimeWidth(size)
  local left = STRIP_LEFT + PADDING
  local right = left + 2 * timeWidth + 2 * COLUMN_GAP
  rc.hudRect(STRIP_LEFT, STRIP_TOP, right + PADDING - STRIP_LEFT, timesLineHeight(size), BACKGROUND)
  drawLabeledTime(texts.realTime, times.realTime, left, left + timeWidth, STRIP_TOP, size)
  drawLabeledTime(texts.inGameTime, times.inGameTime, right - timeWidth, right, STRIP_TOP, size)
end

local function drawPanel(times, rows, chosenSize, side, freeWidth)
  local size = shrinkToFit(chosenSize, panelWidth, freeWidth)
  local width = panelWidth(size)
  local panelLeft = side == "left" and SIDE_MARGIN or 800 - SIDE_MARGIN - width
  local left, right = panelLeft + PADDING, panelLeft + width - PADDING

  local timesHeight, rowHeight = timesLineHeight(size), lineHeight(size)
  local rowsTop = SIDE_TOP + 2 * timesHeight + PADDING
  local rowsThatFit = math.max(0, (SIDE_BOTTOM - rowsTop - PADDING) // rowHeight)
  local firstRow = math.max(1, #rows - rowsThatFit + 1)
  local rowsHeight = (#rows - firstRow + 1) * rowHeight

  rc.hudRect(panelLeft, SIDE_TOP, width, rowsTop - SIDE_TOP + rowsHeight + PADDING, BACKGROUND)
  drawLabeledTime(texts.realTime, times.realTime, left, right, SIDE_TOP, size)
  drawLabeledTime(texts.inGameTime, times.inGameTime, left, right, SIDE_TOP + timesHeight, size)
  for index = firstRow, #rows do
    drawRow(rows[index], left, right, rowsTop + (index - firstRow) * rowHeight, size)
  end
end

--- `times` has `realTime` and `inGameTime`; `rows` come from split_comparison.lua.
function timerDisplay.draw(times, rows, size, side)
  local screen = rc.screen()
  if screen.split then return end
  local freeWidths = FREE_SIDE_WIDTHS[screen.menu]
  if freeWidths then
    drawPanel(times, rows, size, side, freeWidths[side])
  else
    drawStrip(times, size, screen.menu == "results" and STRIP_HEIGHT_OVER_RESULTS or STRIP_HEIGHT)
  end
end

return timerDisplay
