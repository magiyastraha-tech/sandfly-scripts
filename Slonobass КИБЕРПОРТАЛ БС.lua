-- КИБЕРПОРТАЛ БС (com.cybportal.bs): доступный главный экран.
--
-- Версия 2.1 — уточнения после сборки 2.0:
--   * кнопка поддержки и трафик скрываются только по своим id, а не по слову
--     на всём экране: иначе «Поддержать» пропадала бы и на экране поддержки;
--   * режимы выбора сервера получили явные правила — читаются строкой целиком
--     и с ролью кнопки, даже если в новой сборке строка не фокусируется;
--   * выбранный сервер называется вместе с режимом, а заголовок панели — ещё
--     и с пингом;
--   * команда «перейти к выбору сервера» умеет найти панель и тогда, когда
--     заголовок в дереве отсутствует.
--
-- Версия 2.0 — переписано под новую сборку приложения:
--   * переключатель ВПН остаётся главным: при открытии фокус встаёт на него,
--     он сам называет состояние и сообщает о подключении/отключении;
--   * панель выбора сервера читается по-человечески: режим/узел, пинг, список
--     стран и серверов — целыми строками;
--   * нижние вкладки не переименовываются в «вкладки», а называются просто
--     «VPN» и «Настройки»;
--   * декоративные надписи, трафик и кнопка поддержки убраны из обхода.

local manifest = {
  id = 'cyberportal-vpn',
  name = 'Slonobass КИБЕРПОРТАЛ БС',
  version = '2.1',
  author = 'Алёшка',
  minApiVersion = 5,
  testedApiVersion = 5,
  description = 'Один переключатель ВПН: при открытии фокус встаёт на него, он сам называет состояние и сообщает о подключении и отключении. Панель выбора сервера читается по-человечески: режим, узел, пинг, страны и серверы — целыми строками. Декоративные надписи, трафик и кнопка поддержки убраны из обхода. Нижние вкладки называются «VPN» и «Настройки».',
  apps = { 'com.cybportal.bs' },
  permissions = { 'screen', 'actions', 'speech', 'input' },
  settings = {
    {
      key = 'jump',
      type = 'switch',
      title = 'При открытии ставить фокус на переключатель ВПН',
      default = true,
    },
    {
      key = 'announce',
      type = 'switch',
      title = 'Говорить о подключении и отключении',
      default = true,
    },
  },
  rules = {
    -- Декоративные надписи: в обходе они только мешают.
    { match = { text = 'КИБЕРПОРТАЛ // БС' }, hide = true },
    { match = { text = 'CYBERPORTAL // BS' }, hide = true },
    { match = { text = 'КИБЕРПОРТАЛ' }, hide = true },
    { match = { text = 'УЗЕЛ' }, hide = true },
    { id = 'action_panel_label', hide = true },
    { match = { text = 'N' }, hide = true },

    -- Трафик: строка со значениями и её подпись. Скрываем по id и по точному
    -- тексту подписи, а не по слову «трафик» на всём экране.
    { id = 'traffic_stats_text', hide = true },
    { match = { text = 'ТРАФИК' }, hide = true },
    { match = { text = 'Трафик' }, hide = true },

    -- Номера режимов: «01» перед названием ничего не добавляет.
    { match = { text = '01' }, hide = true },
    { match = { text = '02' }, hide = true },
    { match = { text = '03' }, hide = true },
    { match = { text = '04' }, hide = true },

    -- Лампочка внутри переключателя дублирует его отдельной остановкой.
    { id = 'power_icon', hide = true },

    -- Состояние живёт на самом переключателе, отдельная строка лишняя.
    { id = 'status_text', hide = true },

    -- Сам переключатель: одно имя, один элемент, одно нажатие.
    {
      id = 'vpn_toggle',
      label = 'ВПН',
      role = 'button',
      group = true,
      hint = 'Двойное касание включает или отключает ВПН',
    },

    -- Кнопка поддержки вверху: только по своему id. По слову «Поддерж» её
    -- скрывать нельзя — на экране поддержки есть своя, нужная кнопка.
    { id = 'btn_coffee_tip', hide = true },

    -- Режимы выбора сервера: строка читается целиком, режим — кнопка.
    { id = 'mode_automatic', group = true, role = 'button' },
    { id = 'mode_performance', group = true, role = 'button' },
    { id = 'mode_reliability', group = true, role = 'button' },
    { id = 'mode_whitelist_ru', group = true, role = 'button' },

    -- Панель выбора сервера: контейнеру даём имя, чтобы не читалась склейка
    -- всего содержимого; заголовок читается своим голосом из onFocus.
    { id = 'bottom_sheet', label = 'Панель выбора сервера' },
    { id = 'bottom_sheet_header', label = 'Выбор сервера', group = true },

    -- Заголовки списков — заголовки, чтобы по ним можно было прыгать.
    { match = { text = 'Режим выбора сервера' }, heading = true },
    { id = 'countries_header', heading = true },
    { id = 'servers_header', heading = true },

    -- Строки режимов, стран и серверов: читаем строку целиком, одним элементом,
    -- а не четырьмя кусками без контекста.
    {
      activity = 'MainActivity',
      match = {
        className = 'LinearLayout',
        clickable = true,
        focusable = true,
        inside = { className = 'ScrollView' },
      },
      group = true,
    },

    -- Сам список: без подписи это была бы остановка без единого слова.
    {
      activity = 'MainActivity',
      match = { className = 'ScrollView' },
      label = 'Список стран и серверов',
      hint = 'Проведите двумя пальцами, чтобы прокрутить',
    },

    -- Нижние вкладки: просто «VPN» и «Настройки», без слова «вкладка».
    { id = 'land_nav_vpn', label = 'VPN', group = true },
    { id = 'land_nav_settings', label = 'Настройки', group = true },
  },
  commands = {
    { id = 'vpn-toggle', title = 'ВПН: включить или отключить' },
    { id = 'vpn-status', title = 'ВПН: сообщить состояние' },
    { id = 'vpn-focus', title = 'ВПН: перейти к переключателю' },
    { id = 'vpn-server', title = 'ВПН: перейти к выбору сервера' },
  },
  navigation = {
    { title = 'ВПН: переключатель', id = 'vpn_toggle' },
    { title = 'ВПН: выбор сервера', id = 'bottom_sheet_header' },
    { title = 'ВПН: страны', id = 'countries_header' },
    { title = 'ВПН: серверы', id = 'servers_header' },
  },
}

local TOGGLE_ID = 'vpn_toggle'
local POWER_ID = 'power_icon'
local STATUS_ID = 'status_text'
local HEADER_ID = 'bottom_sheet_header'
local SERVER_NAME_ID = 'selected_server_name'
local SERVER_COUNT_ID = 'selected_server_count'
local PING_ID = 'exit_node_ping'
local EXIT_HINT_ID = 'connection_instruction'

-- Состояние ВПН, последнее прочитанное с экрана: «Подключено», «Отключено»
-- или промежуточное. В onFocus искать нельзя — на ответ тридцать миллисекунд,
-- поэтому состояние берётся из кэша.
local state = nil

-- Что уже объявлено голосом: чтобы одно и то же не звучало дважды.
local announced = nil

local serverName = nil
local serverCount = nil
local ping = nil
local country = nil

-- Сколько ждём, пока приложение поменяет состояние на экране.
local STEP_MS = 300
local STEPS = 12

local function trim(text)
  if not text then return '' end
  return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function hasId(item, name)
  local id = item and item.id
  return id ~= nil and id:find(name, 1, true) ~= nil
end

local function parentOf(item)
  local ok, parent = pcall(function() return item:parent() end)
  if ok then return parent end
  return nil
end

local function findById(id)
  local ok, item = pcall(function() return sf.screen.find({ id = id }) end)
  if ok then return item end
  return nil
end

local function textOf(id)
  local item = findById(id)
  if item and item.text and item.text ~= '' then return item.text end
  return nil
end

-- Нажимает элемент: обычное нажатие, затем касание средствами доступности,
-- в конце — тычок пальцем по центру. Самодельный переключатель может понимать
-- не всякий способ, поэтому пробуем по очереди.
local function press(item)
  local ok, clicked = pcall(function() return item:click() end)
  if ok and clicked then return true end
  local tapOk, tapped = pcall(function() return item:tap() end)
  if tapOk and tapped == true then return true end
  local bounds = item.bounds
  if bounds then
    local x = math.floor(((bounds.left or 0) + (bounds.right or 0)) / 2)
    local y = math.floor(((bounds.top or 0) + (bounds.bottom or 0)) / 2)
    if x > 0 and y > 0 then
      local touchOk = pcall(function() return sf.touch.tap(x, y) end)
      if touchOk then return true end
    end
  end
  return false
end

-- Стрелки «◀» и «▶» в UTF-8 занимают по три байта и читаются как «треугольник».
local ARROW_LEFT = '\226\151\128'
local ARROW_RIGHT = '\226\150\184'

local function stripArrows(value)
  value = value:gsub('^' .. ARROW_LEFT .. '%s*', '')
  value = value:gsub('^' .. ARROW_RIGHT .. '%s*', '')
  return value
end

-- Флаг страны — два regional indicator подряд, восемь байт в UTF-8. Убираем.
local function countryOf(text)
  if not text then return nil end
  local value = text
  if value:sub(1, 2) == '\240\159' and value:sub(5, 6) == '\240\159' then
    value = value:sub(9)
  end
  value = trim(stripArrows(value))
  if value == '' then return nil end
  return value
end

-- connection_instruction двуликий: при подключении в нём страна выхода, при
-- отключении — подсказка «Нажми кнопку слева». Подсказку читаем как есть.
local function isHint(value)
  if not value then return false end
  return value:find('ажми', 1, true) ~= nil
      or value:find('ыбер', 1, true) ~= nil
      or value:find('ыбери', 1, true) ~= nil
end

-- Код сервера вроде «RU017» или «FI1»: рядом с названием он лишний.
local function looksLikeCode(value)
  if not value or value == '' then return false end
  return value:match('^[%u%d%.%-]+$') ~= nil
end

-- Состояние словами. Промежуточные надписи тоже переводим: пока идёт
-- подключение, полезно слышать, что оно идёт, а не молчание.
local function msgFor(text)
  if not text or text == '' then return nil end
  if text:find('Отключено', 1, true) then return 'ВПН отключён' end
  if text:find('Ошибк', 1, true) then return 'ВПН: ошибка подключения' end
  if text:find('Отключ', 1, true) then return 'ВПН отключается' end
  if text:find('Подключено', 1, true) then return 'ВПН подключён' end
  if text:find('Подключ', 1, true) then return 'ВПН подключается' end
  return nil
end

local function stateSpeech()
  local message = msgFor(state)
  if message then return message end
  if state and state ~= '' then return 'ВПН: ' .. state end
  return 'ВПН'
end

-- Заголовок панели называет выбранный режим или узел: «Автоматически, лучший
-- сервер, пинг 56 мс». Код сервера не повторяем — название уже сказано.
local function headerSpeech()
  local parts = {}
  if serverName and serverName ~= '' then
    parts[#parts + 1] = serverName
  end
  if serverCount and serverCount ~= '' and serverCount ~= serverName
      and not looksLikeCode(serverCount) then
    parts[#parts + 1] = serverCount
  end
  if ping then
    parts[#parts + 1] = 'пинг ' .. ping
  end
  if #parts == 0 then return nil end
  return 'Выбор сервера: ' .. table.concat(parts, ', ')
end

local function announce(text)
  local message = msgFor(text)
  if not message or message == announced then return end
  announced = message
  if sf.settings.get('announce') == false then return end
  -- После подключения называем режим/узел и страну выхода, если они известны.
  if message == 'ВПН подключён' then
    local parts = {}
    if serverName and serverName ~= '' then parts[#parts + 1] = serverName end
    if country and country ~= '' and country ~= serverName then
      parts[#parts + 1] = country
    end
    if #parts > 0 then
      message = message .. ', ' .. table.concat(parts, ', ')
    end
  end
  sf.speak(message, { interrupt = false })
end

local function noteState(text)
  if not text or text == '' or text == state then return end
  state = text
  announce(text)
end

local function noteExit(text)
  local value = countryOf(text)
  if value and not isHint(value) then country = value end
end

-- Перечитывает всё, что живёт на экране, и запоминает без озвучивания:
-- при открытии приложения пересказывать состояние незачем.
local function refresh()
  local status = textOf(STATUS_ID)
  if status then
    state = status
    announced = msgFor(status)
  end

  local name = countryOf(textOf(SERVER_NAME_ID))
  if name and not isHint(name) then serverName = name end

  local count = trim(textOf(SERVER_COUNT_ID))
  if count ~= '' then serverCount = count end

  local latency = trim(textOf(PING_ID))
  if latency ~= '' and latency ~= '—' then
    ping = latency
  else
    ping = nil
  end

  noteExit(textOf(EXIT_HINT_ID))
end

-- Переключение ВПН. Нажатие идёт сразу, а результат ловится отдельно: пока
-- приложение не поменяло надпись, говорить «включено» нельзя.
local function toggleVpn()
  refresh()

  local toggle = findById(TOGGLE_ID) or findById(POWER_ID)
  if not toggle then
    sf.speak('Переключатель ВПН не найден')
    return
  end

  local before = state
  local beforeAnnounced = announced

  local lead
  if before and before:find('Отключено', 1, true) then
    lead = 'Включаю ВПН'
  elseif before and before:find('Подключено', 1, true) then
    lead = 'Отключаю ВПН'
  else
    lead = 'Переключаю ВПН'
  end
  sf.speak(lead)

  if not press(toggle) then
    sf.speak('Переключатель ВПН не нажался')
    return
  end

  local steps = 0
  local function look()
    sf.setTimeout(function()
      local now = textOf(STATUS_ID)
      if now and now ~= before then
        state = now
        -- Если onContentChange уже объявил, второй раз не повторяем.
        if announced == beforeAnnounced then
          announce(now)
        end
        return
      end
      steps = steps + 1
      if steps < STEPS then
        look()
      else
        sf.speak('Состояние ВПН не изменилось')
      end
    end, STEP_MS)
  end
  look()
end

-- Лежит ли элемент внутри прокручиваемого списка серверов.
local function inScrollView(item)
  local cur = item
  for _ = 1, 12 do
    if not cur then return false end
    local cn = cur.className
    if type(cn) == 'string' and cn:find('ScrollView', 1, true) then return true end
    cur = parentOf(cur)
  end
  return false
end

-- При открытии приложение может оставить фокус на заголовке панели или нигде.
-- Переводим на переключатель, но не отбираем фокус, если человек уже листает
-- список серверов.
local function focusToggle()
  if sf.settings.get('jump') == false then return end

  local toggle = findById(TOGGLE_ID)
  if not toggle then return end

  local focused = sf.screen.focused()
  if focused and hasId(focused, TOGGLE_ID) then return end
  if focused and inScrollView(focused) then return end

  pcall(function() toggle:showOnScreen() end)
  pcall(function() toggle:focus() end)
end

-- Голос элемента в фокусе: всё нужное уже в переменных.
sf.onFocus(function(item, text)
  if hasId(item, TOGGLE_ID) or hasId(item, POWER_ID) then
    return { speak = stateSpeech() .. ', кнопка' }
  end

  if hasId(item, STATUS_ID) then
    return { speak = stateSpeech() }
  end

  if hasId(item, HEADER_ID) then
    local speech = headerSpeech()
    if speech then return { speak = speech } end
    return nil
  end

  if hasId(item, SERVER_NAME_ID) then
    local name = countryOf(item.text) or serverName
    if not name then return nil end
    if serverCount and serverCount ~= '' and serverCount ~= name
        and not looksLikeCode(serverCount) then
      return { speak = name .. ', ' .. serverCount }
    end
    return { speak = name }
  end

  if hasId(item, PING_ID) then
    local value = trim(item.text)
    if value ~= '' and value ~= '—' then
      return { speak = 'Пинг: ' .. value }
    end
    return nil
  end

  if hasId(item, EXIT_HINT_ID) then
    local value = countryOf(item.text) or country
    if not value then return nil end
    if isHint(value) then return { speak = value } end
    return { speak = 'Страна: ' .. value }
  end

  return nil
end)

-- Приложение меняет надпись состояния само — ловим здесь, независимо от того,
-- нажали мы переключатель, коснулись его или приложение подключилось само.
sf.onContentChange(function(event)
  local node = event and event.node
  if not node then return end

  if hasId(node, STATUS_ID) then
    if node.text then noteState(node.text) end
  elseif hasId(node, SERVER_NAME_ID) then
    local name = countryOf(node.text)
    if name and not isHint(name) then serverName = name end
  elseif hasId(node, SERVER_COUNT_ID) then
    local count = trim(node.text)
    if count ~= '' then serverCount = count end
  elseif hasId(node, PING_ID) then
    local latency = trim(node.text)
    if latency ~= '' and latency ~= '—' then
      ping = latency
    else
      ping = nil
    end
  elseif hasId(node, EXIT_HINT_ID) then
    noteExit(node.text)
  end
end)

-- Действие в меню переключателя: одно, с честным названием по состоянию.
sf.onActions(function(item)
  if not (hasId(item, TOGGLE_ID) or hasId(item, POWER_ID)) then return nil end
  refresh()

  local title
  if state and state:find('Отключено', 1, true) then
    title = 'Включить ВПН'
  elseif state and state:find('Подключено', 1, true) then
    title = 'Отключить ВПН'
  else
    title = 'Переключить ВПН'
  end

  return {
    { title = title, first = true, run = toggleVpn },
  }
end)

sf.onCommand('vpn-toggle', function()
  toggleVpn()
end)

sf.onCommand('vpn-status', function()
  refresh()
  local message = stateSpeech()
  if message == 'ВПН подключён' and serverName and serverName ~= '' then
    message = message .. ', ' .. serverName
  end
  sf.speak(message)
end)

sf.onCommand('vpn-focus', function()
  local toggle = findById(TOGGLE_ID)
  if not toggle then
    sf.speak('Переключатель ВПН не найден')
    return
  end
  pcall(function() toggle:showOnScreen() end)
  pcall(function() toggle:focus() end)
end)

sf.onCommand('vpn-server', function()
  -- Обычно панель уже в дереве: у неё есть заголовок. Если заголовка нет,
  -- идём к выбранному серверу на главном экране — это та же панель.
  local header = findById(HEADER_ID)
    or findById(SERVER_NAME_ID)
    or findById('bottom_sheet')
  if not header then
    sf.speak('Выбор сервера не найден')
    return
  end
  pcall(function() header:showOnScreen() end)
  pcall(function() header:focus() end)
end)

-- Приложение на переднем плане: читаем состояние сразу и ещё раз чуть позже,
-- если экран дорисовывался, и переводим фокус на переключатель.
sf.onAppEnter(function(event)
  if event and event.package and event.package ~= 'com.cybportal.bs' then return end

  refresh()
  sf.setTimeout(function()
    refresh()
  end, 400)
  sf.setTimeout(function()
    refresh()
    focusToggle()
  end, 800)
  sf.setTimeout(function()
    focusToggle()
  end, 1600)
end)

print('КИБЕРПОРТАЛ БС: доступный главный экран, версия 2.1 загружена')
