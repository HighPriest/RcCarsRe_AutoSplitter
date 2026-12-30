-- Where the mod can draw without covering the game's own texts, and how large its texts are.
-- Positions and sizes are in the game's HUD units, 800 x 600 for any picture.

local SMALLEST_SIZE, SIZE_STEP = 0.25, 0.05
local LINE_HEIGHT_IN_DIGIT_WIDTHS = 3.4
local SIDE_MARGIN = 6
-- The screens that leave a side free, and how wide it is before their own texts begin.
local FREE_SIDE_WIDTHS = {
  race = {left = 186, right = 186},
  pause = {left = 95, right = 186},
  champwin = {left = 95, right = 186},
}

local hudLayout = {
  PADDING = 5,
  -- Between the racer list or the map at the top and the dials at the bottom.
  SIDE_TOP = 200,
  SIDE_BOTTOM = 450,
  -- Screens without a free side have a free strip to the right of their title.
  STRIP_LEFT = 258,
  colors = {
    background = 0xA0000000,
    white = 0xFFFFFFFF, gray = 0xFFB8B8B8, yellow = 0xFFFFD040,
    green = 0xFF70E070, red = 0xFFFF7060,
  },
}

--- nil on a screen that leaves no side free.
function hudLayout.freeSideWidth(side)
  local widths = FREE_SIDE_WIDTHS[rc.screen().menu]
  return widths and widths[side]
end

function hudLayout.panelLeft(side, width)
  return side == "left" and SIDE_MARGIN or 800 - SIDE_MARGIN - width
end

--- Text keeps its shape on every screen, but the HUD's units are stretched with the picture.
function hudLayout.lineHeight(size)
  local screen = rc.screen()
  local unitWidth, unitHeight = screen.w / 800, screen.h / 600
  return rc.textWidth("0", size) * LINE_HEIGHT_IN_DIGIT_WIDTHS * unitWidth / unitHeight
end

function hudLayout.shrinkToFit(size, measure, limit)
  while measure(size) > limit and size > SMALLEST_SIZE do size = size - SIZE_STEP end
  return size
end

return hudLayout
