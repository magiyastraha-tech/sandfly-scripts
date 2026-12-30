---
name: SandFly API
description: "Use when working with SandFly scripts in this repo (Slonobass .lua scripts): starting a session, checking or syncing the SandFly API reference (sandfly-chat-pack.txt against official docs/scripting.md), writing or editing a SandFly script, checking Lua syntax, or preparing a script update for publish."
---

# SandFly API и скрипты

Единый источник правды для работы со скриптами SandFly в этом репозитории.
Справка живёт в `sandfly-chat-pack.txt` (корень репозитория):

- Раздел 1 — правила для модели (как отвечать и писать скрипты).
- Раздел 2 — сжатый справочник API на русском (API v10).
- Раздел 3 — скелет скрипта.
- Раздел 4 — пример рабочего скрипта.
- Раздел 5 — чек-лист перед установкой.

Официальный первоисточник (прав, если расходится с пакетом):
`https://raw.githubusercontent.com/aaron-gh/SandFly/master/docs/scripting.md`
(ветка `master`, не `main`).

## 1. Сверка справки в начале сессии

Выполняй это при первой задаче сессии, до любой работы со скриптами:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .opencode/skills/sandfly-api/scripts/sync-api.ps1
```

Скрипт сам проверяет дату в `%LOCALAPPDATA%\sandfly-api\last-check.txt`
(порог — 3 дня). Если дата свежая, он ничего не скачивает и выводит
`SKIP <дата>`. Иначе скачивает официальный документ во временный файл,
сравнивает SHA256 с `%LOCALAPPDATA%\sandfly-api\synced.sha256` и печатает
итог. Разбор итога:

| Вывод (exit code) | Что делать |
|---|---|
| `SKIP <дата>` (0) | Сверка не нужна: последняя моложе 3 дней. Идти к задаче. |
| `FRESH <sha> <дата>` (0) | Документ не изменился. Скрипт уже записал сегодняшнюю дату в `last-check.txt`. Идти к задаче. |
| `CHANGED old=<sha> new=<sha> file=<путь>` (10) | Документ изменился. Прочитать ВЕСЬ скачанный файл из `file`, найти отличия от `sandfly-chat-pack.txt`, обновить раздел 2 (и версию/дату в шапке, строки 10–13) на русском. Затем выполнить `sync-api.ps1 -MarkSynced` — он запишет новый хеш и дату. Проверить, что вывел `SYNCED`. |
| `OFFLINE <причина>` (2) | Сети нет. Сказать пользователю, оставить отметки как есть и работать с текущим `sandfly-chat-pack.txt`. |

Подсказка, чтобы быстро понять, что поменялось: список коммитов по файлу —
`https://api.github.com/repos/aaron-gh/SandFly/commits?path=docs/scripting.md&per_page=20`;
в ответе у коммита есть `sha`, дата и сообщение, а у `.../commits/<sha>` —
`patch` изменений. Смотри коммиты новее даты из `last-check.txt` (до сверки).

`-MarkSynced` без предварительной правки пакета не запускать: он только
фиксирует факт сверки.

## 2. Как писать и менять скрипты

Правила репозитория (обязательны, даже если пользователь просит иначе):

- Один `.lua` на приложение, имя файла `Slonobass <Приложение>.lua`.
  **Никогда не переименовывать** файлы `Slonobass *.lua` и не менять `id`:
  SandFly ищет обновления по имени файла, а смена `id` плодит дубликаты.
- **Поднимать `version` в манифесте при каждой правке** (`1.9` -> `1.10`;
  сравнение числовое). Без подъёма версии пользователи не получат обновление.
- Автор `Алёшка`, префикс имени `Slonobass`, комментарии и весь текст
  интерфейса/речи — по-русски.
- Команды **без `menu = true`** (владелец не хочет команд в главном меню):
  вешать на `gesture`, `keys` или настройку.
- Любое автоматическое поведение — с переключателем в `manifest.settings`.
- Ручной запасной путь — через `commands` + `sf.onCommand`.
- Файл заканчивается коротким `print()` с названием и версией.
- Кодировка UTF-8 без BOM. Кириллические имена в PowerShell выглядят
  кракозябрами — читать через Read/Glob с точным именем или `git add *.lua`.
- `README.md` не синхронизируется с правками (так хочет владелец); истина —
  сам `.lua`.
- Коммитить и пушить в `main` (`magiyastraha-tech/sandfly-scripts`) только по
  явной просьбе пользователя.

Главные ловушки API (подробности в разделе 2 пакета):

- Поля `contentDescriptionContains` НЕТ. Часть описания — `textContains` или
  `{ contains = '...', field = 'description' }`.
- Только поля и функции из `sandfly-chat-pack.txt`: неизвестное поле правила,
  запроса, действия или навигации SandFly отвергает.
- `onFocus`/`onSpeech` отвечают за 30 мс, `onActions` — за 50 мс, ждать в них
  нельзя. Всё с `waitFor`/`sleep`/повторами — в `sf.run` или `sf.setTimeout`.
- Скрипт выключается после 5 ошибок за минуту: у каждого важного поиска
  должен быть запасной путь, действия — через `pcall` там, где они могут
  упасть.
- `minApiVersion` — по реально используемым функциям (многие скрипты — API 2,
  не задирать до 6 без нужды); `testedApiVersion` не ниже `minApiVersion`.
- Ответ пользователю: сначала результат, кратко; он незрячий.

## 3. Проверка перед отчётом о готовности

- Синтаксис Lua (парсер, не запуск на устройстве):

```powershell
$env:PYTHONPATH = "$env:LOCALAPPDATA\Temp\opencode\pylibs"
python -c "from luaparser import ast; import io; ast.parse(io.open(r'путь\к\файлу.lua', encoding='utf-8').read()); print('syntax ok')"
```

  Если каталога `pylibs` нет: `python -m pip install --target
  "$env:LOCALAPPDATA\Temp\opencode\pylibs" luaparser`.

- Пройтись по чек-листу из раздела 5 `sandfly-chat-pack.txt` (manifest — только
  простые значения; все функции есть в справочнике; запасные пути; настройка
  для авто-поведения; нет `menu = true`).
- Прочитать итоговый файл целиком и убедиться, что правка не задела лишнее.
- Скрипты не запускаются вне устройства: **не заявлять**, что проверено на
  телефоне. Говорить «синтаксис проверен парсером, на устройстве не
  проверялось».
