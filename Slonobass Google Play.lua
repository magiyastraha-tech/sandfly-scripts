-- Google Play: фокус на обновления.
-- На экране «Управление устройством и приложениями» состояние обновлений —
-- строка со счётом: «Доступные обновления (1)» или «Все приложения обновлены».
-- Если обновления есть, фокус встаёт на первое приложение в списке; если их
-- нет — на кнопку проверки обновлений. Своего id у строки нет, поэтому ищем её
-- по подписи.
--
-- Логика «поставить фокус один раз после входа» построена на generation /
-- handledGeneration, как в рабочем примере SandFly: смена окна/содержимого
-- поднимает generation, а успешная установка фокуса помечает поколение
-- обработанным. Так фокус ставится один раз и не отбирается при каждом
-- изменении экрана.

local manifest = {
  id = 'wam.google-play-updates-focus',
  name = 'Slonobass Google Play',
  author = 'Алёшка',
  version = '1.4',
  minApiVersion = 2,
  testedApiVersion = 5,
  description = 'При открытии экрана обновлений Google Play фокус встаёт на первое приложение в списке обновлений; когда обновлений нет — на кнопку проверки обновлений. Работает на экране «Управление устройством и приложениями». Ручной переход доступен как команда «Перейти к обновлениям».',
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
      summary = 'При открытии экрана фокус встаёт на первое приложение в списке обновлений или на кнопку проверки',
      default = true,
    },
  },
}

-- Подписи строки обновлений. Точные варианты идут первыми, дальше — похожие
-- состояния на случай другой версии Play и другой формулировки счёта.
local TITLE_QUERIES = {
  { text = 'Все приложения обновлены' },
  { textContains = 'приложения обновлены' },
  { text = 'Доступны обновления' },
  { textContains = 'Доступные обновления' },
  { textContains = 'Доступно обновление' },
  { textContains = 'Доступн' },
  { textContains = 'Обновление приложений' },
  { textContains = 'хотят обновит' },
  { textContains = 'приложения обновятся' },
  { textContains = 'Загрузка обновлений' },
}

-- Вторая строка блока: счёт обновлений или время последнего.
local SUBTITLE_QUERIES = {
  { textContains = 'ожидают скачивания' },
  { textContains = 'ожидает скачивания' },
  { textContains = 'Последнее обновление' },
  { textContains = 'скачива' },
  { textContains = 'загружа' },
}

-- «Все приложения обновлены»: обновлений нет — фокус на кнопку проверки.
local NO_UPDATES_QUERIES = {
  { textContains = 'Все приложения обновлены' },
  { textContains = 'приложения обновлены' },
  { textContains = 'All apps are up to date' },
}

-- Кнопка проверки обновлений. Сначала «Проверить...», точное «Обновить» — в
-- конце, чтобы не спутать с кнопкой «Обновить все».
local CHECK_QUERIES = {
  { textContains = 'Проверить наличие обновлен' },
  { textContains = 'Проверить обновлен' },
  { textContains = 'Check for updates' },
  { contentDescription = 'Проверить наличие обновлений' },
  { textContains = 'Проверить' },
}

-- Сколько ждём строку: при входе дольше, при появлении на уже открытом экране
-- меньше — экран к этому времени обычно дорисован.
local ENTER_TIMEOUT = 12000
local APPEAR_TIMEOUT = 5000

local FOCUS_TRIES = 3
local FOCUS_STEP = 350

local function parentOf(node)
  local ok, parent = pcall(function() return node:parent() end)
  if ok then return parent end
  return nil
end

-- Лежит ли item внутри ancestor.
local function isInside(ancestor, item)
  local cur = item
  for _ = 1, 40 do
    if not cur then return false end
    if cur == ancestor then return true end
    cur = parentOf(cur)
  end
  return false
end

-- Совпадает ли текущий фокус с узлом (сам узел или что-то внутри него).
local function onNode(node, cur)
  if not node or not cur then return false end
  if cur == node then return true end
  return isInside(node, cur)
end

-- Совпадение текста с запросом. Регистр не трогаем: подписи Play в одном виде,
-- а string.lower не понижает кириллицу.
local function matches(text, query)
  if type(text) ~= 'string' or text == '' then return false end
  if query.text then return text == query.text end
  if query.textContains then
    return text:find(query.textContains, 1, true) ~= nil
  end
  return false
end

local function trim(text)
  if type(text) ~= 'string' then return '' end
  return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- Длина в символах, а не в байтах: кириллица занимает по два байта на букву.
local function charLen(text)
  if type(text) ~= 'string' then return 0 end
  if utf8 and utf8.len then
    local ok, count = pcall(utf8.len, text)
    if ok and count then return count end
  end
  return #text
end

local function withoutDot(text)
  return (text:gsub('%.%s*$', ''))
end

-- Подпись строки внутри item (или сам item).
local function titleText(item)
  if not item then return nil end
  local own = item.text
  if type(own) == 'string' and charLen(own) > 0 and charLen(own) <= 40 then
    for _, query in ipairs(TITLE_QUERIES) do
      if matches(own, query) then return own end
    end
  end
  for _, query in ipairs(TITLE_QUERIES) do
    local ok, found = pcall(function() return item:find(query) end)
    if ok and found and type(found.text) == 'string' and found.text ~= '' then
      return found.text
    end
  end
  return nil
end

-- Вторая строка блока — внутри строки или у родителя.
local function subtitleText(item)
  local cur = item
  for _ = 1, 2 do
    if not cur then return nil end
    local own = cur.text
    if type(own) == 'string' and charLen(own) > 0 and charLen(own) <= 80 then
      for _, query in ipairs(SUBTITLE_QUERIES) do
        if matches(own, query) then return own end
      end
    end
    for _, query in ipairs(SUBTITLE_QUERIES) do
      local ok, found = pcall(function() return cur:find(query) end)
      if ok and found and type(found.text) == 'string' and found.text ~= '' then
        return found.text
      end
    end
    cur = parentOf(cur)
  end
  return nil
end

-- Что сказать про строку обновлений: подпись и счёт одной фразой.
local function describe(item)
  local title = trim(titleText(item))
  if title == '' then return nil end
  local sub = trim(subtitleText(item))
  if sub == '' or sub == title then return title end
  return withoutDot(title) .. '. ' .. withoutDot(sub)
end

-- Есть ли по тексту подписи, что обновлений нет (а не «Доступны обновления»).
local function isNoUpdatesText(text)
  if type(text) ~= 'string' or text == '' then return false end
  for _, query in ipairs(NO_UPDATES_QUERIES) do
    if matches(text, query) then return true end
  end
  return false
end

-- Строка состояния обновлений на экране прямо сейчас. Из всех совпадений
-- берём самый короткий текст — это сама подпись, а не контейнер со склейкой.
local function findTitle()
  for _, query in ipairs(TITLE_QUERIES) do
    local ok, items = pcall(function() return sf.screen.findAll(query, 20) end)
    if ok and type(items) == 'table' then
      local best, bestLen
      for _, item in ipairs(items) do
        if item.visible ~= false then
          local own = item.text or ''
          local len = charLen(own)
          if len > 0 and (not bestLen or len < bestLen) then
            best, bestLen = item, len
          end
        end
      end
      if best then return best end
    end
  end
  return nil
end

-- Ждём строку состояния. Только из задачи (sf.run, команда): здесь можно спать.
local function findUpdates(timeout)
  local step = 300
  local rounds = math.max(1, math.floor((timeout or 0) / step))
  for round = 1, rounds do
    local label = findTitle()
    if label then return label end
    if round < rounds then sf.sleep(step) end
  end
  return nil
end

-- Фокусируемая строка вокруг подписи. Если такой нет, отдаём саму подпись.
local function rowOf(label)
  local cur = label
  for _ = 1, 4 do
    if not cur then break end
    if cur.focusable then return cur end
    cur = parentOf(cur)
  end
  return label
end

-- Ставит фокус на узел и проверяет, что фокус там оказался.
local function focusItemOnce(node)
  if not node then return false end
  pcall(function() node:showOnScreen() end)
  pcall(function() node:focus() end)
  sf.sleep(FOCUS_STEP)
  return onNode(node, sf.screen.focused())
end

-- Первая строка приложения в списке обновлений. Приоритет — фокусируемый
-- элемент с текстом/описанием и не кнопка; если таких нет, берём первый
-- фокусируемый.
local function firstAppRow(list)
  local ok, rows = pcall(function() return list:findAll({ focusable = true }, 100) end)
  if not ok or type(rows) ~= 'table' then return nil end
  local fallback
  for _, row in ipairs(rows) do
    if row ~= list and row.visible ~= false and row.role ~= 'button' then
      local name = row.contentDescription or row.text or ''
      if type(name) == 'string' and name ~= '' then
        if not isNoUpdatesText(name) then return row end
      elseif not fallback then
        fallback = row
      end
    end
  end
  return fallback
end

-- Первое приложение в списке обновлений. Подпись «Доступные обновления» — это
-- отдельный TextView рядом со списком, а не его родитель, поэтому от подписи
-- поднимаемся к общим родителям и там ищем список (role = list).
local function firstUpdateApp(label)
  local node = label
  for _ = 1, 6 do
    node = parentOf(node)
    if not node then break end
    local ok, list = pcall(function() return node:find({ role = 'list' }) end)
    if ok and list then
      local row = firstAppRow(list)
      if row then return row end
    end
  end
  -- Запасной путь: первый список на экране с подходящей строкой.
  local ok, lists = pcall(function() return sf.screen.findAll({ role = 'list' }, 12) end)
  if ok and type(lists) == 'table' then
    for _, list in ipairs(lists) do
      local row = firstAppRow(list)
      if row then return row end
    end
  end
  return nil
end

-- Кнопка проверки обновлений. Когда обновлений нет, фокус ставится на неё.
local function focusCheckButton()
  for _, query in ipairs(CHECK_QUERIES) do
    local ok, items = pcall(function() return sf.screen.findAll(query, 10) end)
    if ok and type(items) == 'table' then
      for _, btn in ipairs(items) do
        if btn.visible ~= false and btn.role ~= 'list' then
          if focusItemOnce(btn) then return true end
        end
      end
    end
  end
  return false
end

-- Фокус на первое приложение. Список может дорисоваться чуть позже подписи,
-- поэтому несколько попыток со свежим снимком экрана.
local function focusFirstApp(label)
  for _ = 1, FOCUS_TRIES do
    local first = firstUpdateApp(label)
    if first then
      pcall(function() first:showOnScreen() end)
      pcall(function() first:focus() end)
      sf.sleep(FOCUS_STEP)
      if onNode(first, sf.screen.focused()) then return true end
    end
    sf.sleep(FOCUS_STEP)
    local fresh = findTitle()
    if not fresh then return false end
    if isNoUpdatesText(fresh.text) then return false end
    label = fresh
  end
  return false
end

-- Фокус на строку состояния (запасной путь для случая «нет обновлений»).
local function focusHeadingOnce(label)
  local row = rowOf(label)
  for _ = 1, FOCUS_TRIES do
    if focusItemOnce(row) then return true end
    if row ~= label and focusItemOnce(label) then return true end
    local fresh = findTitle()
    if not fresh then return false end
    label = fresh
    row = rowOf(label)
  end
  return false
end

-- Основная установка фокуса. Вызывается только из задачи (sf.run, команда).
local function placeFocus(force)
  local label = findUpdates(force and ENTER_TIMEOUT or APPEAR_TIMEOUT)
  if not label then return false end
  if isNoUpdatesText(label.text) then
    if focusCheckButton() then return true end
    return focusHeadingOnce(label)
  end
  if focusFirstApp(label) then return true end
  return focusHeadingOnce(label)
end

-- Состояние «поставить фокус один раз на это поколение экрана».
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

-- Повторяем, только пока фокус этого поколения ещё не поставлен.
sf.onContentChange(function()
  if handledGeneration ~= generation then
    maybeFocus(false)
  end
end)

-- Своя подача строки: только подпись и счёт, без кнопок «Обновить все» и
-- «Подробнее» в конце. Если не успели за отведённое время, SandFly прочитает
-- строку как обычно — это не ошибка.
sf.onFocus(function(item)
  if not item then return nil end
  local own = item.text
  if type(own) == 'string' and charLen(own) > 80 then return nil end
  local text = describe(item)
  if text then return { speak = text } end
  return nil
end)

-- Ручной переход: SandFly → Команды → «Перейти к обновлениям».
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

print('Google Play: фокус на обновления, версия 1.4 загружена')
