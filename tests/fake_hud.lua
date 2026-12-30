-- Stands in for the game's screen: keeps what the mod drew in the last frame.

-- A digit of the game's text at a HudScale of 1 in a picture 1280 pixels wide, and a line of it.
local CHARACTER_PIXELS = 7.5
local LINE_PIXELS = 25.5
local PIXELS_AT_FULL_UI_SCALE = {width = 1280, height = 720}
local SAME_LINE = 1

local FakeHud = {}
FakeHud.__index = FakeHud

function FakeHud.new()
  return setmetatable({
    screen = {w = 1280, h = 720, menu = "players", split = false},
    scale = 1,
    language = "en",
    texts = {},
    rectangles = {},
  }, FakeHud)
end

function FakeHud:clear()
  self.texts, self.rectangles = {}, {}
end

function FakeHud:addFunctionsTo(rc)
  rc.screen = function() return self.screen end
  rc.text = function(text)
    return type(text) == "table" and (text[self.language] or text.en) or text
  end
  rc.textWidth = function(text, size) return self:textWidth(text, size) end
  rc.hudText = function(x, y, text, color, size, align)
    local left = align == "right" and x - rc.textWidth(text, size) or x
    local bottom = y + LINE_PIXELS * size * self:pixelScale() * 600 / self.screen.h
    table.insert(self.texts, {text = text, left = left, bottom = bottom, color = color})
  end
  rc.hudRect = function(x, y, width, height)
    table.insert(self.rectangles, {left = x, top = y, right = x + width, bottom = y + height})
  end
end

function FakeHud:pixelScale()
  return self.scale * math.min(self.screen.w / PIXELS_AT_FULL_UI_SCALE.width,
    self.screen.h / PIXELS_AT_FULL_UI_SCALE.height)
end

function FakeHud:textWidth(text, size)
  return utf8.len(text) * CHARACTER_PIXELS * size * self:pixelScale() * 800 / self.screen.w
end

--- The drawn texts, one string for each line, with the parts of a line from left to right.
function FakeHud:lines()
  local parts = {table.unpack(self.texts)}
  table.sort(parts, function(a, b)
    if math.abs(a.bottom - b.bottom) > SAME_LINE then return a.bottom < b.bottom end
    return a.left < b.left
  end)

  local lines, previousBottom = {}, -math.huge
  for _, part in ipairs(parts) do
    if math.abs(part.bottom - previousBottom) <= SAME_LINE then
      lines[#lines] = lines[#lines] .. " " .. part.text
    else
      table.insert(lines, part.text)
    end
    previousBottom = part.bottom
  end
  return lines
end

function FakeHud:colorOf(text)
  for _, part in ipairs(self.texts) do
    if part.text == text then return part.color end
  end
end

return FakeHud
