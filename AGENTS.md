# AGENTS.md

## What this repo is
- Standalone SandFly scripts (Android screen reader), one `.lua` file per app. Lua 5.4 run via LuaJava.
- No build, test, lint, package manager, or CI. Verification is by reading the code; scripts cannot run off-device.
- References: `sandfly-chat-pack.txt` (condensed API v8 + rules + skeleton + checklist) and `README.md` (per-script Russian descriptions). Upstream truth: `github.com/aaron-gh/SandFly` -> `docs/scripting.md` (API v8, branch `master`).

## Update and publish rules (easy to get wrong)
- SandFly uses this repo as a script source and checks once a day **by file name**. Never rename `Slonobass *.lua` files and keep each manifest `id` unchanged: the same `id` replaces the installed script, a new name/id duplicates it.
- **Bump `version` in the manifest on every change.** Versions compare numerically (`1.10` > `1.9`). Editing without raising `version` means installed users never receive the update.
- Publish by committing and pushing to `main` (`magiyastraha-tech/sandfly-scripts`). Do not commit unless asked.
- `README.md` is not kept in sync with script edits (owner preference). Treat the `.lua` file as the source of truth.

## Script conventions (differ from defaults)
- Author `Алёшка`, name prefix `Slonobass`; comments and all UI/speech text in Russian.
- Commands must **not** set `menu = true`: the owner does not want script commands in SandFly's main menu. Keep them reachable via settings toggles, gestures, or keys.
- Any automatic behavior needs a switch in `manifest.settings` so it can be turned off.
- Provide a manual fallback via `commands` + `sf.onCommand`. End the file with a short `print()` naming the script and version.
- Preserve UTF-8. Cyrillic filenames may look like mojibake in the PowerShell console; use Glob/Read with exact names, or `git add *.lua`.

## API gotchas
- `contentDescriptionContains` does NOT exist. Use `textContains`, or `contains` + `field = 'description'`.
- Use only fields/functions documented in `sandfly-chat-pack.txt`; unknown fields are rejected.
- `onFocus`/`onSpeech` must answer in 30 ms, `onActions` in 50 ms — no waiting. Defer `waitFor`/`sleep`/retries to `sf.run` or `sf.setTimeout`.
- A script is disabled after 5 errors per minute. Every important lookup needs a fallback path.
- `minApiVersion` varies per script (some target API 1–2; see README "Требования"). Do not bump to 6 without checking which APIs the script actually uses.

## Keeping the API reference fresh (automatic, every 3 days)
- Source: `https://raw.githubusercontent.com/aaron-gh/SandFly/master/docs/scripting.md` (branch `master`, not `main`). Condensed Russian copy: `sandfly-chat-pack.txt`.
- At the start of a session (first task), check `%LOCALAPPDATA%\sandfly-api\last-check.txt`. If it is missing or its date is 3+ days old:
  1. Download the source to a temp file; compute SHA256.
  2. Compare with `%LOCALAPPDATA%\sandfly-api\synced.sha256`.
  3. If the hash differs (or the file is missing), read the whole doc, update `sandfly-chat-pack.txt` (section 2 and API version references) in Russian, and write the new hash to `synced.sha256`.
  4. Write today's date (`YYYY-MM-DD`) to `last-check.txt`.
- If there is no network: tell the user, leave the marker unchanged, and keep using the current `sandfly-chat-pack.txt`.
- Known v7–v8 additions already covered: `files` permission and `sf.files`, `sf.system.shizuku()`, command settings (`type = 'command'`), `overKeyboard`, windows in an activity (`activity = true`).
