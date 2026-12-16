-- Slonobass Перевод по жесту — скрипт для SandFly.
--
-- Переводит текст в фокусе по жесту (по умолчанию — двойное касание тремя
-- пальцами). Язык оригинала и язык перевода выбираются в настройках скрипта.
-- Если в фокусе текста нет, берётся последняя произнесённая фраза.
-- Перевод озвучивается (голосом языка перевода) и при желании копируется
-- в буфер обмена.
--
-- Перевод идёт через Google Перевод: основной путь — компактный JSON-ответ
-- translate.googleapis.com, запасной — страница translate.google.com/m
-- (как в скрипте для Jieshuo), последний запасной путь — sf.translate
-- (служба перевода из настроек SandFly). Длинный текст режется на куски.
--
-- В настройках скрипта: язык оригинала, язык перевода, копирование перевода.
-- В командах скрипта (назначаются на жест или клавиши): «Перевести текст
-- в фокусе» и «Перевести текст из буфера обмена».

local manifest = {
  id = 'slonobass.gesture-translator',
  name = 'Slonobass Перевод по жесту',
  version = '1.0',
  author = 'Алёшка',
  minApiVersion = 2,
  testedApiVersion = 8,
  description = 'Переводит текст в фокусе по жесту (по умолчанию — двойное касание тремя пальцами). В настройках выбираются язык оригинала (или определение автоматически) и язык перевода; перевод озвучивается и по желанию копируется в буфер обмена. Если в фокусе текста нет, берётся последняя произнесённая фраза. В командах есть перевод из буфера обмена.',
  permissions = { 'input', 'screen', 'speech', 'network', 'clipboard' },
  settings = {
    {
      key = 'from',
      type = 'list',
      title = 'Язык оригинала',
      options = {
        { value = 'auto', label = 'Определять автоматически' },
        { value = 'az', label = 'Азербайджанский' },
        { value = 'sq', label = 'Албанский' },
        { value = 'am', label = 'Амхарский' },
        { value = 'en', label = 'Английский' },
        { value = 'ar', label = 'Арабский' },
        { value = 'hy', label = 'Армянский' },
        { value = 'af', label = 'Африкаанс' },
        { value = 'be', label = 'Белорусский' },
        { value = 'bn', label = 'Бенгальский' },
        { value = 'my', label = 'Бирманский' },
        { value = 'bg', label = 'Болгарский' },
        { value = 'bs', label = 'Боснийский' },
        { value = 'cy', label = 'Валлийский' },
        { value = 'hu', label = 'Венгерский' },
        { value = 'vi', label = 'Вьетнамский' },
        { value = 'gl', label = 'Галисийский' },
        { value = 'el', label = 'Греческий' },
        { value = 'ka', label = 'Грузинский' },
        { value = 'da', label = 'Датский' },
        { value = 'he', label = 'Иврит' },
        { value = 'id', label = 'Индонезийский' },
        { value = 'ga', label = 'Ирландский' },
        { value = 'is', label = 'Исландский' },
        { value = 'es', label = 'Испанский' },
        { value = 'it', label = 'Итальянский' },
        { value = 'kk', label = 'Казахский' },
        { value = 'kn', label = 'Каннада' },
        { value = 'ca', label = 'Каталанский' },
        { value = 'ky', label = 'Киргизский' },
        { value = 'zh-TW', label = 'Китайский (традиционный)' },
        { value = 'zh-CN', label = 'Китайский (упрощённый)' },
        { value = 'ko', label = 'Корейский' },
        { value = 'km', label = 'Кхмерский' },
        { value = 'lo', label = 'Лаосский' },
        { value = 'lv', label = 'Латышский' },
        { value = 'lt', label = 'Литовский' },
        { value = 'mk', label = 'Македонский' },
        { value = 'ms', label = 'Малайский' },
        { value = 'ml', label = 'Малаялам' },
        { value = 'mt', label = 'Мальтийский' },
        { value = 'mr', label = 'Маратхи' },
        { value = 'mn', label = 'Монгольский' },
        { value = 'de', label = 'Немецкий' },
        { value = 'ne', label = 'Непальский' },
        { value = 'nl', label = 'Нидерландский' },
        { value = 'no', label = 'Норвежский' },
        { value = 'pa', label = 'Панджаби' },
        { value = 'fa', label = 'Персидский' },
        { value = 'pl', label = 'Польский' },
        { value = 'pt', label = 'Португальский' },
        { value = 'ro', label = 'Румынский' },
        { value = 'ru', label = 'Русский' },
        { value = 'sr', label = 'Сербский' },
        { value = 'si', label = 'Сингальский' },
        { value = 'sk', label = 'Словацкий' },
        { value = 'sl', label = 'Словенский' },
        { value = 'sw', label = 'Суахили' },
        { value = 'tg', label = 'Таджикский' },
        { value = 'th', label = 'Тайский' },
        { value = 'ta', label = 'Тамильский' },
        { value = 'tt', label = 'Татарский' },
        { value = 'te', label = 'Телугу' },
        { value = 'tr', label = 'Турецкий' },
        { value = 'uz', label = 'Узбекский' },
        { value = 'uk', label = 'Украинский' },
        { value = 'ur', label = 'Урду' },
        { value = 'fi', label = 'Финский' },
        { value = 'fr', label = 'Французский' },
        { value = 'hi', label = 'Хинди' },
        { value = 'hr', label = 'Хорватский' },
        { value = 'cs', label = 'Чешский' },
        { value = 'sv', label = 'Шведский' },
        { value = 'et', label = 'Эстонский' },
        { value = 'ja', label = 'Японский' },
      },
      default = 'auto',
    },
    {
      key = 'to',
      type = 'list',
      title = 'Язык перевода',
      options = {
        { value = 'az', label = 'Азербайджанский' },
        { value = 'sq', label = 'Албанский' },
        { value = 'am', label = 'Амхарский' },
        { value = 'en', label = 'Английский' },
        { value = 'ar', label = 'Арабский' },
        { value = 'hy', label = 'Армянский' },
        { value = 'af', label = 'Африкаанс' },
        { value = 'be', label = 'Белорусский' },
        { value = 'bn', label = 'Бенгальский' },
        { value = 'my', label = 'Бирманский' },
        { value = 'bg', label = 'Болгарский' },
        { value = 'bs', label = 'Боснийский' },
        { value = 'cy', label = 'Валлийский' },
        { value = 'hu', label = 'Венгерский' },
        { value = 'vi', label = 'Вьетнамский' },
        { value = 'gl', label = 'Галисийский' },
        { value = 'el', label = 'Греческий' },
        { value = 'ka', label = 'Грузинский' },
        { value = 'da', label = 'Датский' },
        { value = 'he', label = 'Иврит' },
        { value = 'id', label = 'Индонезийский' },
        { value = 'ga', label = 'Ирландский' },
        { value = 'is', label = 'Исландский' },
        { value = 'es', label = 'Испанский' },
        { value = 'it', label = 'Итальянский' },
        { value = 'kk', label = 'Казахский' },
        { value = 'kn', label = 'Каннада' },
        { value = 'ca', label = 'Каталанский' },
        { value = 'ky', label = 'Киргизский' },
        { value = 'zh-TW', label = 'Китайский (традиционный)' },
        { value = 'zh-CN', label = 'Китайский (упрощённый)' },
        { value = 'ko', label = 'Корейский' },
        { value = 'km', label = 'Кхмерский' },
        { value = 'lo', label = 'Лаосский' },
        { value = 'lv', label = 'Латышский' },
        { value = 'lt', label = 'Литовский' },
        { value = 'mk', label = 'Македонский' },
        { value = 'ms', label = 'Малайский' },
        { value = 'ml', label = 'Малаялам' },
        { value = 'mt', label = 'Мальтийский' },
        { value = 'mr', label = 'Маратхи' },
        { value = 'mn', label = 'Монгольский' },
        { value = 'de', label = 'Немецкий' },
        { value = 'ne', label = 'Непальский' },
        { value = 'nl', label = 'Нидерландский' },
        { value = 'no', label = 'Норвежский' },
        { value = 'pa', label = 'Панджаби' },
        { value = 'fa', label = 'Персидский' },
        { value = 'pl', label = 'Польский' },
        { value = 'pt', label = 'Португальский' },
        { value = 'ro', label = 'Румынский' },
        { value = 'ru', label = 'Русский' },
        { value = 'sr', label = 'Сербский' },
        { value = 'si', label = 'Сингальский' },
        { value = 'sk', label = 'Словацкий' },
        { value = 'sl', label = 'Словенский' },
        { value = 'sw', label = 'Суахили' },
        { value = 'tg', label = 'Таджикский' },
        { value = 'th', label = 'Тайский' },
        { value = 'ta', label = 'Тамильский' },
        { value = 'tt', label = 'Татарский' },
        { value = 'te', label = 'Телугу' },
        { value = 'tr', label = 'Турецкий' },
        { value = 'uz', label = 'Узбекский' },
        { value = 'uk', label = 'Украинский' },
        { value = 'ur', label = 'Урду' },
        { value = 'fi', label = 'Финский' },
        { value = 'fr', label = 'Французский' },
        { value = 'hi', label = 'Хинди' },
        { value = 'hr', label = 'Хорватский' },
        { value = 'cs', label = 'Чешский' },
        { value = 'sv', label = 'Шведский' },
        { value = 'et', label = 'Эстонский' },
        { value = 'ja', label = 'Японский' },
      },
      default = 'ru',
    },
    {
      key = 'copy',
      type = 'switch',
      title = 'Копировать перевод в буфер обмена',
      default = true,
    },
  },
  commands = {
    {
      id = 'translate',
      title = 'Перевести текст в фокусе',
      gesture = 'threeFingerDoubleTap',
    },
    {
      id = 'translate_clipboard',
      title = 'Перевести текст из буфера обмена',
    },
  },
}

-- Список языков для проверки настроек (те же коды, что в options).
local LANGUAGES = [[
az=Азербайджанский
sq=Албанский
am=Амхарский
en=Английский
ar=Арабский
hy=Армянский
af=Африкаанс
be=Белорусский
bn=Бенгальский
my=Бирманский
bg=Болгарский
bs=Боснийский
cy=Валлийский
hu=Венгерский
vi=Вьетнамский
gl=Галисийский
el=Греческий
ka=Грузинский
da=Датский
he=Иврит
id=Индонезийский
ga=Ирландский
is=Исландский
es=Испанский
it=Итальянский
kk=Казахский
kn=Каннада
ca=Каталанский
ky=Киргизский
zh-TW=Китайский (традиционный)
zh-CN=Китайский (упрощённый)
ko=Корейский
km=Кхмерский
lo=Лаосский
lv=Латышский
lt=Литовский
mk=Македонский
ms=Малайский
ml=Малаялам
mt=Мальтийский
mr=Маратхи
mn=Монгольский
de=Немецкий
ne=Непальский
nl=Нидерландский
no=Норвежский
pa=Панджаби
fa=Персидский
pl=Польский
pt=Португальский
ro=Румынский
ru=Русский
sr=Сербский
si=Сингальский
sk=Словацкий
sl=Словенский
sw=Суахили
tg=Таджикский
th=Тайский
ta=Тамильский
tt=Татарский
te=Телугу
tr=Турецкий
uz=Узбекский
uk=Украинский
ur=Урду
fi=Финский
fr=Французский
hi=Хинди
hr=Хорватский
cs=Чешский
sv=Шведский
et=Эстонский
ja=Японский
]]

local KNOWN = {}
for line in LANGUAGES:gmatch('[^\r\n]+') do
  local code, name = line:match('^%s*([^=]+)%s*=%s*(.+)$')
  if code then KNOWN[code] = name end
end

local HEADERS = {
  ['User-Agent'] = 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36',
  ['Accept-Language'] = 'ru,en;q=0.8',
}

-- Длина одного куска запроса: адрес с кириллицей в GET не должен быть слишком
-- длинным, а перевод в фокусе почти всегда короче.
local MAX_CHARS = 800
local MAX_CHUNKS = 12

local function trim(s)
  if type(s) ~= 'string' then return '' end
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function urlencode(s)
  return (s:gsub('[^A-Za-z0-9%-_%.~]', function(c)
    return string.format('%%%02X', string.byte(c))
  end))
end

local function fetchBody(url)
  local ok, resp = pcall(sf.fetch, url, { headers = HEADERS, timeout = 12000 })
  if not ok then return nil, tostring(resp) end
  if type(resp) ~= 'table' then return nil, 'пустой ответ' end
  if not resp.ok then return nil, 'HTTP ' .. tostring(resp.status) end
  local body = resp.body
  if type(body) ~= 'string' then
    local okText, text = pcall(function() return resp:text() end)
    if okText and type(text) == 'string' then body = text else body = '' end
  end
  return body
end

local function decodeEntities(s)
  s = s:gsub('&#x(%x+);', function(h)
    local n = tonumber(h, 16)
    if n and n > 0 and n <= 0x10FFFF then return utf8.char(n) end
    return ''
  end)
  s = s:gsub('&#(%d+);', function(d)
    local n = tonumber(d)
    if n and n > 0 and n <= 0x10FFFF then return utf8.char(n) end
    return ''
  end)
  s = s:gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&quot;', '"')
       :gsub('&#39;', "'"):gsub('&apos;', "'")
  s = s:gsub('&amp;', '&')
  return s
end

-- Основной путь: JSON-ответ translate.googleapis.com (тот же Google, но текст
-- чистый, без HTML-разметки).
local function viaGoogleJson(text, from, to)
  local url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl='
    .. urlencode(from) .. '&tl=' .. urlencode(to)
    .. '&dt=t&q=' .. urlencode(text)
  local body, err = fetchBody(url)
  if not body then return nil, err end
  local ok, data = pcall(json.decode, body)
  if ok and type(data) == 'table' and type(data[1]) == 'table' then
    local parts = {}
    for _, segment in ipairs(data[1]) do
      if type(segment) == 'table' and type(segment[1]) == 'string' then
        parts[#parts + 1] = segment[1]
      end
    end
    if #parts > 0 then
      local result = trim(table.concat(parts))
      if result ~= '' then return result end
    end
  end
  return nil, 'неожиданный ответ'
end

-- Запасной путь — мобильная страница перевода, как в скрипте для Jieshuo.
local function viaGoogleMobile(text, from, to)
  local url = 'https://translate.google.com/m?sl=' .. urlencode(from)
    .. '&tl=' .. urlencode(to) .. '&hl=ru&q=' .. urlencode(text)
  local body, err = fetchBody(url)
  if not body then return nil, err end
  local raw = body:match('class="result%-container"[^>]*>(.-)</div>')
    or body:match('result%-container[^>]*>(.-)</div>')
  if not raw then return nil, 'не удалось найти перевод на странице' end
  raw = raw:gsub('<[^>]->', '')
  raw = trim(decodeEntities(raw))
  if raw == '' then return nil, 'пустой перевод' end
  return raw
end

-- Последний запасной путь — служба перевода из настроек SandFly.
local function viaSandfly(text, from, to)
  local options = { to = to }
  if from ~= 'auto' then options.from = from end
  local ok, result = pcall(sf.translate, text, options)
  if ok and type(result) == 'table' and type(result.text) == 'string' then
    local value = trim(result.text)
    if value ~= '' then return value end
  end
  return nil, ok and 'служба перевода ничего не вернула' or tostring(result)
end

local function translateChunk(text, from, to)
  local reasons = {}
  local value, err = viaGoogleJson(text, from, to)
  if value then return value end
  reasons[#reasons + 1] = 'google json: ' .. tostring(err)

  value, err = viaGoogleMobile(text, from, to)
  if value then return value end
  reasons[#reasons + 1] = 'google/m: ' .. tostring(err)

  value, err = viaSandfly(text, from, to)
  if value then return value end
  reasons[#reasons + 1] = 'sf.translate: ' .. tostring(err)

  return nil, table.concat(reasons, '; ')
end

-- Режем длинный текст по границе абзаца, предложения или слова.
local function takeChunk(text)
  local len = utf8.len(text)
  if not len then return text, '' end
  if len <= MAX_CHARS then return text, '' end
  local cut = utf8.offset(text, MAX_CHARS + 1) - 1
  local head = text:sub(1, cut)
  local pos = head:match('.*\n()')
    or head:match('.*[%.%!%?]()%s')
    or head:match('.*()%s')
  if pos and pos > 1 then
    return text:sub(1, pos - 1), text:sub(pos)
  end
  return text:sub(1, cut), text:sub(cut + 1)
end

local function translateText(text, from, to)
  local parts, rest, count = {}, text, 0
  while rest ~= '' do
    count = count + 1
    if count > MAX_CHUNKS then break end
    local chunk
    chunk, rest = takeChunk(rest)
    chunk = trim(chunk)
    if chunk ~= '' then
      local translated, err = translateChunk(chunk, from, to)
      if not translated then return nil, err end
      parts[#parts + 1] = translated
    end
  end
  if #parts == 0 then return nil, 'пустой текст' end
  return table.concat(parts, '\n')
end

local function itemText(item)
  if not item then return nil end
  for _, field in ipairs({ 'text', 'contentDescription' }) do
    local value = item[field]
    if type(value) == 'string' then
      value = trim(value)
      if value ~= '' then return value end
    end
  end
  return nil
end

-- Текст для перевода: сначала элемент в фокусе (тот, что дал onCommand,
-- или sf.screen.focused), потом последняя произнесённая фраза.
local function focusedText(node)
  local value = itemText(node)
  if value then return value end

  local ok, item = pcall(sf.screen.focused)
  if ok then
    value = itemText(item)
    if value then return value end
  end

  local okSpeech, spoken = pcall(sf.speech.last)
  if okSpeech and type(spoken) == 'string' then
    spoken = trim(spoken)
    if spoken ~= '' then return spoken end
  end
  return nil
end

local function settingCode(key, fallback, allowAuto)
  local value = sf.settings.get(key)
  if type(value) == 'string' and (KNOWN[value] or (allowAuto and value == 'auto')) then
    return value
  end
  return fallback
end

-- Защита от повторного запуска, пока идёт предыдущий перевод.
local busy = false

local function performTranslate(getSource, emptyMessage)
  if busy then
    sf.speak('Перевод ещё идёт', { interrupt = true })
    return
  end
  busy = true
  local ok, err = pcall(function()
    local text = getSource()
    text = trim(text or '')
    if text == '' then
      sf.speak(emptyMessage, { interrupt = true })
      return
    end

    local from = settingCode('from', 'auto', true)
    local to = settingCode('to', 'ru', false)
    if from ~= 'auto' and from == to then
      sf.speak('Язык оригинала и язык перевода совпадают. Выберите разные языки в настройках скрипта.', { interrupt = true })
      return
    end

    sf.speak('Перевожу', { interrupt = true })
    local result, why = translateText(text, from, to)
    if not result then
      print('Перевод по жесту: не удалось перевести: ' .. tostring(why))
      sf.speak('Не удалось перевести. Проверьте подключение к интернету.', { interrupt = true })
      return
    end

    if sf.settings.get('copy') ~= false then
      pcall(sf.clipboard.set, result)
    end

    -- «Перевод:» — по-русски, сам перевод — голосом языка перевода,
    -- чтобы английский или китайский текст не читался русскими правилами.
    sf.speak('Перевод:', { interrupt = true })
    sf.speak(result, { language = to })
  end)
  busy = false
  if not ok then
    print('Перевод по жесту: ошибка: ' .. tostring(err))
    pcall(sf.speak, 'Ошибка перевода. Подробности в журнале скрипта.', { interrupt = true })
  end
end

sf.onCommand('translate', function(event)
  local node = event and event.node
  performTranslate(function()
    return focusedText(node)
  end, 'В фокусе нет текста для перевода')
end)

sf.onCommand('translate_clipboard', function()
  performTranslate(function()
    local ok, text = pcall(sf.clipboard.get)
    if ok and type(text) == 'string' then return trim(text) end
    return nil
  end, 'Буфер обмена пуст')
end)

print('Перевод по жесту: Google Перевод по жесту, версия 1.0 загружена')
