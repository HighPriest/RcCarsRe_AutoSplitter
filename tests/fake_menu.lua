-- Stands in for the game's menu pages (Lua API 1.30): checks what the mod passes with the game's
-- own limits, and does what a player does with keys and mouse.

local MAX_ITEMS, MAX_BUTTONS, MAX_ROWS, MAX_COLUMNS, MAX_OPEN_PAGES = 8, 8, 100, 6, 8
local MAX_CHOICES, MAX_SLIDER_STEPS = 32, 1000
local MAX_LABEL, MAX_CELL, MAX_BUTTON_TEXT, MAX_TEXT = 63, 63, 127, 255
local MAX_MENU_NAME_BYTES = 63
local LANGUAGES = {"en", "hu", "ru", "pl"}

local FakeMenu = {}
FakeMenu.__index = FakeMenu

function FakeMenu.new(game)
  return setmetatable({game = game, pages = {}, open = {}, entries = {}}, FakeMenu)
end

local function checkText(text, limit)
  if type(text) == "string" then text = {en = text, hu = text, ru = text, pl = text} end
  for _, language in ipairs(LANGUAGES) do
    local translation = assert(text[language], "no text in " .. language)
    assert(utf8.len(translation) <= limit, "too long: " .. translation)
  end
end

local function checkRow(row, columnCount)
  assert(#row.cells <= columnCount)
  for _, cell in ipairs(row.cells) do
    assert(type(cell) == "string")
    checkText(cell, MAX_CELL)
  end
end

local function clamp(value, min, max)
  return math.max(min, math.min(value, max))
end

local checksByType = {}

function checksByType.text(item) checkText(item.text, MAX_TEXT) end

function checksByType.button(item) checkText(item.text, MAX_BUTTON_TEXT) end

function checksByType.choice(item)
  checkText(item.text, MAX_LABEL)
  assert(#item.values >= 1 and #item.values <= MAX_CHOICES)
  for _, value in ipairs(item.values) do checkText(value, MAX_LABEL) end
  item.value = clamp(item.value or 1, 1, #item.values)
end

function checksByType.slider(item)
  checkText(item.text, MAX_LABEL)
  assert(item.min < item.max and item.max - item.min <= MAX_SLIDER_STEPS)
  assert(math.type(item.value or 0) == "integer")
  item.value = clamp(item.value or item.min, item.min, item.max)
end

function checksByType.list(item)
  assert(#item.columns >= 1 and #item.columns <= MAX_COLUMNS)
  item.rows = item.rows or {}
  assert(#item.rows <= MAX_ROWS)
  for _, row in ipairs(item.rows) do checkRow(row, #item.columns) end
  item.selected = #item.rows == 0 and 0 or clamp(item.selected or 1, 1, #item.rows)
end

local function addItems(page, definitions, itemType)
  for _, definition in ipairs(definitions or {}) do
    local item = {type = itemType}
    for field, value in pairs(definition) do item[field] = value end
    assert(not page.items[item.id], "duplicate id " .. item.id)
    checksByType[item.type](item)
    page.items[item.id] = item
  end
end

function FakeMenu:registerPage(definition)
  assert(#definition.items <= MAX_ITEMS and #(definition.buttons or {}) <= MAX_BUTTONS)
  checkText(definition.title, MAX_LABEL)
  local page = {callbacks = definition, items = {}}
  addItems(page, definition.items)
  addItems(page, definition.buttons, "button")
  self.pages[definition.id] = page
  return true
end

function FakeMenu:updatePage(pageId, itemId, fields)
  local item = assert(self.pages[pageId].items[itemId], "no item " .. itemId)
  for field, value in pairs(fields) do item[field] = value end
  checksByType[item.type](item)
  return true
end

function FakeMenu:registerMenu(entry)
  for _, language in ipairs(LANGUAGES) do assert(#entry.name[language] <= MAX_MENU_NAME_BYTES) end
  local screen = entry.screen or "main"
  if screen == "championship" and self.game.isChampionshipButtonTaken then return false end
  self.entries[screen] = entry
  return true
end

function FakeMenu:openPage(pageId)
  assert(self.pages[pageId] and #self.open < MAX_OPEN_PAGES)
  for _, openId in ipairs(self.open) do
    if openId == pageId then return false end
  end
  table.insert(self.open, pageId)
  self.game:showScreen("modpage")
  return true
end

function FakeMenu:addFunctionsTo(rc)
  for _, name in ipairs({"registerPage", "updatePage", "registerMenu", "openPage"}) do
    rc[name] = function(...) return self[name](self, ...) end
  end
  rc.messageBox = function(box)
    checkText(box.text, MAX_TEXT)
    self.box = box
    return true
  end
end

function FakeMenu:chooseEntry(screen)
  self.game:showScreen(screen)
  self.screenBelow = screen
  self.entries[screen].onSelect()
end

function FakeMenu:topPage()
  return assert(self.pages[self.open[#self.open]], "no page is open")
end

function FakeMenu:item(itemId)
  return assert(self:topPage().items[itemId], "no item " .. itemId)
end

function FakeMenu:press(itemId)
  assert(not self:item(itemId).disabled, itemId .. " is disabled")
  self:topPage().callbacks.onPress(itemId)
end

function FakeMenu:selectRow(itemId, row)
  self:item(itemId).selected = row
  self:topPage().callbacks.onSelect(itemId, row)
end

function FakeMenu:change(itemId, value)
  local item = self:item(itemId)
  assert(not item.disabled, itemId .. " is disabled")
  item.value = value
  checksByType[item.type](item)
  assert(item.value == value, itemId .. " cannot be " .. value)
  self:topPage().callbacks.onChange(itemId, value)
end

function FakeMenu:answer(isConfirmed)
  local box = self.box
  self.box = nil
  box.onAnswer(isConfirmed)
end

function FakeMenu:goBack()
  local page = self:topPage()
  if page.callbacks.onBack and page.callbacks.onBack() == true then return end
  table.remove(self.open)
  if #self.open == 0 then self.game:showScreen(self.screenBelow) end
end

function FakeMenu:textOf(itemId)
  return self.game.scripts.rc.text(self:item(itemId).text)
end

--- The cells of a list, one string for each row.
function FakeMenu:rows(itemId)
  local lines = {}
  for number, row in ipairs(self:item(itemId).rows) do
    lines[number] = table.concat(row.cells, "|")
  end
  return lines
end

return FakeMenu
