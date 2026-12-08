-- Google Play: фокус на строку обновлений.
-- На экране «Управление устройством и приложениями» строка состояния обновлений
-- показывает счёт: «Доступны обновления» / «3 обновления ожидают скачивания.»
-- или, когда обновлений нет, «Нет доступных обновлений». Текст лежит во
-- вложенном TextView, а фокус берёт строка-контейнер (focusable), поэтому ищем
-- текст и поднимаемся к ближайшему фокусируемому родителю.

local manifest = {
  id = 'wam.google-play-updates-focus',
  name = 'Slonobass Google Play',
  author = 'Алёшка',
  version = '1.6',
  minApiVersion = 2,
  testedApiVersion = 5,
  description = 'При открытии экрана обновлений Google Play фокус встаёт на строку со счётом обновлений (например, «3 обновления ожидают скачивания»); когда обновлений нет — на строку «Нет доступных обновлений» или на кнопку проверки. Ручной переход — команда «Перейти к обновлениям».',
  apps = { 'com.android.vending' },
  permissions = { 'screen', 'actions', 'speech', 'input' },
  commands = {
    { id = 'focus_updates', title = 'Перейти к обновлениям' },
  },
  settings = {
    {
      key = 'focusUpdates',
      type = 'switch',
      title = 'Фокус на обновления',
      summary = 'При открытии экрана фокус встаёт на строку со счётом обновлений',
      default = true,
    },
  },
}

-- Подписи строки состояния обновлений. Разные регистры — из-за кириллицы
-- string.lower не работает, поэтому варианты добавляем вручную.
local TITLE_QUERIES = {
  { textContains = 'Доступны обновления' },
  { textContains = 'Доступные обновления' },
  { textContains = 'Доступно обновление' },
  { textContains = 'ожидают скачивания' },
  { textContains = 'ожидает скачивания' },
  { textContains = 'Все приложения обновлены' },
  { textContains = 'приложения обновлены' },
  { textContains = 'Нет доступных обновлений' },
  { textContains = 'нет доступных обновлений' },
  { textContains = 'Загрузка обновлений' },
  { textContains = 'хотят обновиться' },
  { textContains = 'приложений хотят' },
}

local NO_UPDATES_QUERIES = {
  { textContains = 'Все приложения обновлены' },
  { textContains = 'приложения обновлены' },
  { textContains = 'Нет доступных обновлений' },
  { textContains = 'нет доступных обновлений' },
  { textContains = 'обновлений нет' },
  { textContains = 'All apps are up to date' },
}

local CHECK_QUERIES = {
  { textContains = 'Проверить наличие обновлений' },
  { textContains = 'Проверить обновления' },
  { textContains = 'Check for updates' },
}

local ENTER_TIMEOUT = 12000
local APPEAR_TIMEOUT = 6000
local FOCUS_STEP = 300

local function parentOf(node)
  local ok, parent = pcall(function() return node:parent() end)
  if ok then return parent end
  return nil
end

local function isInside(ancestor, item)
  local cur = item
  for _ = 1, 40 do
    if not cur then return false end
    if cur == ancestor then return true end
    cur = parentOf(cur)
  end
  return false
end

local function onNode(node, cur)
  if not node or not cur then return false end
  if cur == node then return true end
  return isInside(node, cur)
end

local function matches(text, query)
  if type(text) ~= 'string' or text == '' then return false end
  if query.text then return text == query.text end
  if query.textContains then
    return text:find(query.textContains, 1, true) ~= nil
  end
  return false
end

local function isNoUpdatesText(text)
  if type(text) ~= 'string' or text == '' then return false end
  for _, query in ipairs(NO_UPDATES_QUERIES) do
    if matches(text, query) then return true end
  end
  return false
end

-- Ближайший фокусируемый родитель (или сам узел).
local function rowOf(node)
  local cur = node
  for _ = 1, 6 do
    if not cur then break end
    if cur.focusable then return cur end
    cur = parentOf(cur)
  end
  return node
end

-- Найти узел строки обновлений на экране прямо сейчас.
local function findStateNode()
  for _, query in ipairs(TITLE_QUERIES) do
    local ok, node = pcall(function() return sf.screen.find(query) end)
    if ok and node and node.visible ~= false then
      return node
    end
  end
  return nil
end

-- Подождать строку обновлений (только из задачи).
local function findState(timeout)
  local step = 300
  local rounds = math.max(1, math.floor((timeout or 0) / step))
  for round = 1, rounds do
    local node = findStateNode()
    if node then return node end
    if round < rounds then sf.sleep(step) end
  end
  return nil
end

local function focusOnce(node)
  if not node then return false end
  pcall(function() node:showOnScreen() end)
  pcall(function() node:focus() end)
  sf.sleep(FOCUS_STEP)
  return onNode(node, sf.screen.focused())
end

local function focusCheckButton()
  for _, query in ipairs(CHECK_QUERIES) do
    local ok, btn = pcall(function() return sf.screen.find(query) end)
    if ok and btn and btn.visible ~= false then
      local row = rowOf(btn)
      if focusOnce(row) then return true end
      if row ~= btn and focusOnce(btn) then return true end
    end
  end
  return false
end

-- Основная установка фокуса.
local function placeFocus(force)
  local node = findState(force and ENTER_TIMEOUT or APPEAR_TIMEOUT)
  if not node then return false end
  local text = node.text or ''
  if isNoUpdatesText(text) then
    if focusCheckButton() then return true end
  end
  local row = rowOf(node)
  if onNode(row, sf.screen.focused()) then return true end
  if focusOnce(row) then return true end
  if row ~= node and focusOnce(node) then return true end
  return false
end

local generation = 0
local handledGeneration = -1
local attemptRunning = false

local function maybeFocus(force)
  if sf.settings.get('focusUpdates') == false then return end
  if handledGeneration == generation then return end
  local myGeneration = generation
  sf.run(function()
    if attemptRunning then return end
    attemptRunning = true
    local ok, err = pcall(placeFocus, force)
    if ok and myGeneration == generation then
      handledGeneration = myGeneration
    end
    attemptRunning = false
    if not ok then print('Google Play: фокус — ' .. tostring(err)) end
  end)
end

sf.onAppEnter(function()
  generation = generation + 1
  maybeFocus(true)
end)

sf.onWindowChange(function()
  generation = generation + 1
  maybeFocus(false)
end)

sf.onContentChange(function()
  if handledGeneration ~= generation then
    maybeFocus(false)
  end
end)

sf.onCommand('focus_updates', function()
  generation = generation + 1
  local myGeneration = generation
  local ok, err = pcall(placeFocus, true)
  if ok and myGeneration == generation then
    handledGeneration = myGeneration
  end
  if not ok then
    print('Google Play: фокус — ' .. tostring(err))
    sf.speak('Не удалось перейти к обновлениям')
    return
  end
  if handledGeneration ~= myGeneration then
    sf.speak('Строка обновлений не найдена')
  end
end)

print('Google Play: фокус на обновления, версия 1.6 загружена')