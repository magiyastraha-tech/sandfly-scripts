-- TG Accessible: голосовое сообщение и статус контакта.
--
-- Клиент Telegram com.tgaccessible.messenger (активити
-- org.telegram.ui.LaunchActivity). Скрипт вырос из скрипта Nekogram:
-- оставлены отправка текста из поля ввода, запись и отправка голосового
-- сообщения и чтение статуса контакта. Меню действий сообщения и фокус на
-- список чатов и непрочитанные убраны.
--
-- Голосовое и текст: жест «два пальца, дважды». Если в поле ввода есть
-- текст, микрофон сменён кнопкой «Отправить» — жест отправляет текст.
-- Иначе первый жест начинает запись и удерживает её: палец ведут от
-- микрофона вверх, до замка, чтобы запись продолжалась после того, как палец
-- отпущен. Второй жест находит появившуюся кнопку отправки и нажимает её.
-- Если кнопки записи не нашлось, команда говорит об этом вслух, а не молчит.
--
-- Версия 1.1: возвращена отправка текста из поля ввода: если в редакторе
-- есть текст, жест отправляет его, а голосовое начинает только тогда, когда
-- кнопки отправки текста на экране нет.
--
-- Статус: жест «три пальца с удержанием» читает статус контакта в открытом
-- чате: «онлайн», «был(а) в 16:25». Статус ищется только в шапке, выше ленты
-- сообщений, — поэтому «был в сети» из текста сообщения за статус не сойдёт.
-- Скрипт ничего не нажимает, только проговаривает. Если статуса нет
-- (группа, канал, скрытая активность), он так и говорит: «Статус не найден».
--
-- Надписи кнопок и статусов взяты из Nekogram: оба клиента — форки
-- Telegram, дерево и подписи у них общие. Поиск идёт по нескольким
-- вариантам на русском и английском, поэтому небольшая разница в надписи
-- его не сломает.

local manifest = {
  id = 'slonobass.tgaccessible-voice',
  name = 'Slonobass TG Accessible',
  version = '1.1',
  author = 'Алёшка',
  minApiVersion = 2,
  testedApiVersion = 5,
  description = 'Жест «два пальца, дважды»: если в поле ввода есть текст — отправляет его, иначе записывает голосовое сообщение, он же его отправляет. Жест «три пальца с удержанием» читает статус контакта в открытом чате: «онлайн» или «был(а) в 16:25».',
  apps = {
    {
      package = 'com.tgaccessible.messenger',
      activity = 'org.telegram.ui.LaunchActivity',
    },
  },
  permissions = { 'screen', 'speech', 'actions', 'input' },
  commands = {
    {
      id = 'voice_toggle',
      title = 'Голосовое: записать или отправить',
      gesture = 'twoFingerDoubleTap',
    },
    {
      id = 'chat_status',
      title = 'Статус контакта',
      gesture = 'threeFingerTapAndHold',
    },
  },
}

-- ── Общее ──

-- Площадь элемента по границам: из нескольких совпадений берём самое
-- маленькое — это сама кнопка, а не контейнер вокруг неё.
local function areaOf(item)
  local b = item and item.bounds
  if not b then
    return 0
  end
  local w = b.right - b.left
  local h = b.bottom - b.top
  if w <= 0 or h <= 0 then
    return 0
  end
  return w * h
end

-- Кнопка «Назад» вверху — признак того, что открыт чат, а не список чатов
-- или настройки. По нему статус отличает открытый чат от остальных экранов.
local function insideSubScreen()
  local queries = {
    { contentDescription = 'Назад' },
    { contentDescription = 'Back' },
    { className = 'ImageButton', textContains = 'назад' },
    { className = 'ImageButton', textContains = 'back' },
    { text = 'Назад' },
  }
  for _, query in ipairs(queries) do
    if sf.screen.find(query) then
      return true
    end
  end
  return false
end

-- ── Статус контакта по жесту ──

-- Шапка чата показывает присутствие: «онлайн», «печатает…», а для тех, кого
-- нет в сети, — «был(а) недавно» или «был(а) в 16:25». Ищем по обрывкам
-- подписи, в русском и английском. textContains проверяет и текст, и
-- contentDescription.
local STATUS_MARKERS = {
  'онлайн',
  'в сети',
  'печатает',
  'записывает',
  -- Nekogram пишет «был(а)» без зависимости от пола, но бывает и «был»/«была».
  'был(а)',
  'был ',
  'была ',
  'были ',
  'online',
  'last seen',
  'typing',
  'recording',
}

-- Верх ленты сообщений: самый крупный видимый прокручиваемый список. Всё, что
-- выше него, — шапка чата.
local function messageListTop()
  local lists = sf.screen.findAll({ scrollable = true }, 20)
  if not lists then
    return nil
  end
  local best, bestArea = nil, 0
  for _, item in ipairs(lists) do
    if item.visible ~= false then
      local a = areaOf(item)
      if a > bestArea then
        best, bestArea = item, a
      end
    end
  end
  local b = best and best.bounds
  if b and b.top > 0 then
    return b.top
  end
  return nil
end

-- Граница шапки по вертикали. Обычно это верх ленты сообщений; если списка
-- почему-то нет — верхняя четверть экрана. За границей статус не ищем, иначе
-- «был в сети» поймается из текста сообщения.
local function headerLimit()
  local limit = nil
  local root = sf.screen.root()
  local b = root and root.bounds
  if b and b.bottom > b.top then
    limit = b.top + math.floor((b.bottom - b.top) / 4)
  end
  local top = messageListTop()
  if top and (limit == nil or top < limit) then
    limit = top
  end
  return limit
end

-- Из совпадений в шапке берём самое маленькое — это сама подпись статуса, а не
-- контейнер вокруг неё. При равной площади — то, что выше.
local function statusOnScreen()
  local limit = headerLimit()
  local best, bestTop, bestArea = nil, nil, nil
  for _, marker in ipairs(STATUS_MARKERS) do
    local ok, list = pcall(sf.screen.findAll, { textContains = marker }, 30)
    if ok and list then
      for _, item in ipairs(list) do
        local b = item.bounds
        if item.visible ~= false and b and (limit == nil or b.top < limit) then
          local a = areaOf(item)
          if bestArea == nil or a < bestArea or (a == bestArea and b.top < bestTop) then
            best, bestTop, bestArea = item, b.top, a
          end
        end
      end
    end
  end
  return best
end

local function hasStatusMarker(s)
  local low = string.lower(s)
  for _, marker in ipairs(STATUS_MARKERS) do
    if low:find(marker, 1, true) then
      return true
    end
  end
  return false
end

-- В шапке статус часто склеен с именем в одной подписи:
-- «Ромашка\nбыл(а) в 16:25». Тогда проговариваем только строку со статусом,
-- имя и так известно — чат открыт. Если подпись однострочная, читаем её целиком.
local function statusText(item)
  local text = item.text
  if text == nil or text == '' then
    text = item.contentDescription
  end
  if text == nil or text == '' then
    return nil
  end
  if not text:find('\n', 1, true) then
    return text
  end
  for line in (text .. '\n'):gmatch('(.-)\n') do
    local trimmed = line:match('^%s*(.-)%s*$')
    if trimmed ~= '' and hasStatusMarker(trimmed) then
      return trimmed
    end
  end
  return text
end

-- Только проговаривает статус: никаких нажатий, чтобы не открыть профиль
-- вместо чтения.
sf.onCommand('chat_status', function()
  if not insideSubScreen() then
    sf.speak('Чат не открыт')
    return
  end
  local status = statusOnScreen()
  local text = status and statusText(status)
  if text == nil or text == '' then
    sf.speak('Статус не найден')
    return
  end
  sf.speak(text, { interrupt = true })
end)

-- ── Голосовое сообщение по жесту ──

-- Микрофон в поле ввода: пока поле пустое, там кнопка записи.
local MIC_QUERIES = {
  { contentDescription = 'Голосовое сообщение' },
  { contentDescription = 'Записать голосовое сообщение' },
  { contentDescription = 'Voice message' },
  { contentDescription = 'Record voice message' },
  { textContains = 'олосовое сообщение' },
  { textContains = 'oice message' },
}

-- Отправка во время записи. В Telegram-клиентах это View с текстом
-- «Отправить», а не кнопка с описанием, — поэтому ищем прежде всего по тексту.
-- Поиск по описанию идёт следом: такое же описание бывает у обычной кнопки
-- отправки в поле ввода.
local SEND_TEXTS = {
  { text = 'Отправить' },
  { text = 'Send' },
}

local SEND_QUERIES = {
  { text = 'Отправить' },
  { text = 'Send' },
  { contentDescription = 'Отправить' },
  { contentDescription = 'Send' },
}

-- Кнопка отправки текста из поля ввода. Когда в редакторе есть текст, микрофон
-- сменяется этой кнопкой: у неё нет текста, только описание «Отправить», class
-- View, role none. Проверяем её ПЕРВОЙ: если она есть, жест отправляет текст,
-- а не ищет микрофон.
local TEXT_SEND_QUERIES = {
  { contentDescription = 'Отправить' },
  { contentDescription = 'Send' },
}

-- Признаки идущей записи: «Пауза» и «Отмена» — они есть на экране только во
-- время записи. Микрофон при этом из дерева не пропадает (он лишь уезжает за
-- экран), поэтому по нему состояние не определить — второй жест начинал
-- вторую запись вместо отправки.
local RECORDING_MARKERS = {
  { text = 'Пауза' },
  { text = 'Отмена' },
  { contentDescription = 'Пауза' },
  { contentDescription = 'Отмена' },
}

-- Из всех совпадений берём самое маленькое: у большого контейнера центр может
-- оказаться между кнопками, а нам нужна сама кнопка. Элемент без границ
-- отдаётся, только если других нет вовсе.
local function smallestMatch(queries)
  for _, query in ipairs(queries) do
    local ok, list = pcall(sf.screen.findAll, query, 20)
    if ok and list then
      local best, bestArea, fallback
      for _, item in ipairs(list) do
        if item.visible ~= false then
          if not fallback then
            fallback = item
          end
          local area = areaOf(item)
          if area > 0 and (bestArea == nil or area < bestArea) then
            best, bestArea = item, area
          end
        end
      end
      if best or fallback then
        return best or fallback
      end
    end
  end
  return nil
end

local function pointIn(item)
  local b = item and item.bounds
  if not b then
    return nil
  end
  if b.right - b.left <= 0 or b.bottom - b.top <= 0 then
    return nil
  end
  return math.floor((b.left + b.right) / 2), math.floor((b.top + b.bottom) / 2), b
end

-- Отправка по тексту: такое совпадение бывает только во время записи.
local function textSendOnScreen()
  for _, query in ipairs(SEND_TEXTS) do
    if smallestMatch({ query }) then
      return true
    end
  end
  return false
end

local function recordingUi()
  return smallestMatch(RECORDING_MARKERS) ~= nil or textSendOnScreen()
end

-- Ждём, пока признаки записи уйдут с экрана: значит, отправка сработала.
local function waitGone(timeout)
  local left = timeout
  while left > 0 do
    if not recordingUi() then
      return true
    end
    sf.sleep(150)
    left = left - 150
  end
  return not recordingUi()
end

local function waitRecording(timeout)
  local left = timeout
  while left > 0 do
    if recordingUi() then
      return true
    end
    sf.sleep(150)
    left = left - 150
  end
  return recordingUi()
end

-- Нажатие на «Отправить» по очереди разными способами: это обычный View, у
-- которого нет действия клика, и попасть в него можно только касанием по
-- центру. Если ни один способ не сработал, команда говорит об ошибке.
local function pressSend(send)
  pcall(function()
    send:click()
  end)
  if waitGone(600) then
    return true
  end

  local x, y = pointIn(send)
  if x then
    pcall(function()
      sf.touch.tap(x, y)
    end)
    if waitGone(900) then
      return true
    end
  end

  if x then
    pcall(function()
      sf.touch.gesture({
        { points = { { x = x, y = y } }, start = 0, duration = 60 },
      })
    end)
    if waitGone(900) then
      return true
    end
  end

  if send.text then
    pcall(function()
      sf.screen.click({ text = send.text })
    end)
    if waitGone(900) then
      return true
    end
  end

  return false
end

-- Отправка текста: у кнопки в поле ввода есть действие клика, но после него
-- проверяем, что она ушла с экрана; если нет — пробуем касание по центру.
local function pressTextSend(send)
  local function gone()
    return smallestMatch(TEXT_SEND_QUERIES) == nil
  end
  pcall(function()
    send:click()
  end)
  for _ = 1, 6 do
    if gone() then
      return true
    end
    sf.sleep(100)
  end
  local x, y = pointIn(send)
  if not x then
    return false
  end
  pcall(function()
    sf.touch.tap(x, y)
  end)
  for _ = 1, 8 do
    if gone() then
      return true
    end
    sf.sleep(100)
  end
  return gone()
end

-- Запись в Telegram начинается с нажатия на микрофон, а чтобы палец можно
-- было отпустить и запись продолжалась, палец ведут вверх до замка. Здесь то
-- же самое одним касанием: пауза на микрофоне и подъём вверх.
local function startRecording(mic)
  pcall(function()
    mic:showOnScreen()
  end)
  local x, y, b = pointIn(mic)
  if not x then
    return false
  end
  local up = (b.bottom - b.top) * 4
  if y - up < 80 then
    up = y - 80
  end
  if up < 40 then
    return false
  end
  return sf.touch.gesture({
    {
      points = { { x = x, y = y }, { x = x, y = y - up } },
      start = 0,
      duration = 900,
    },
  })
end

-- Одно и то же сочетание: есть текст — отправить его, идёт запись — отправить
-- голосовое, иначе — начать запись.
sf.onCommand('voice_toggle', function()
  -- 1. Текст в редакторе: микрофон уже сменён кнопкой «Отправить».
  local textSend = smallestMatch(TEXT_SEND_QUERIES)
  if textSend then
    if not pressTextSend(textSend) then
      sf.speak('Отправить не получилось')
    end
    return
  end

  -- 2. Голосовое: запись идёт — отправить, не идёт — начать её.
  if recordingUi() then
    local send = smallestMatch(SEND_QUERIES)
    if not send then
      sf.speak('Кнопка отправки не найдена')
    elseif not pressSend(send) then
      sf.speak('Отправить не получилось')
    end
    return
  end

  local mic = smallestMatch(MIC_QUERIES)
  if not mic then
    sf.speak('Кнопка записи не найдена')
    return
  end
  if not startRecording(mic) then
    sf.speak('Не получилось начать запись')
    return
  end
  -- Замок срабатывает не всегда: если отправки не появилось, запись уже
  -- ушла коротким сообщением либо не началась.
  if not waitRecording(2500) then
    sf.speak('Запись не началась')
  end
end)

print('TG Accessible: голосовое, текст и статус, версия 1.1 загружена')
