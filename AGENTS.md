# AGENTS.md

Guidance for AI coding agents working in the **ZattooWatcher** repository.

## Project Overview

**ZattooWatcher** is a Roku OS channel application written in **BrightScript** and **Roku SceneGraph (RSG)** for streaming live TV and browsing the Electronic Program Guide (EPG) via Zattoo's web/ZAPI endpoints.

- **Target platform:** Roku OS (`ui_resolutions=fhd`, 1920×1080)
- **Language / Framework:** BrightScript + Roku SceneGraph XML
- **Automated tests:** None; verification is done by packaging and sideloading onto a Roku device in Developer Mode.

---

## Repository Structure

```text
.
├── build.ps1                 # Windows PowerShell packaging & Roku sideloading script
├── makefile                  # GNU Make config (APPNAME=ZattooWatcher, includes app.mk)
├── app.mk                    # Roku SDK Makefile rules (zip, check, install, run, pkg)
├── out/                      # Local build output directory (gitignored)
└── source/                   # Roku channel package root
    ├── manifest              # Roku channel manifest (title, version, icons, fhd)
    ├── source/
    │   ├── main.brs          # App entry point, global state initialization, MainScene launch
    │   ├── HttpManager.brs   # roUrlTransfer, retries, cookie & session registry persistence (pure module)
    │   ├── ZattooApi.brs     # Zattoo API endpoints & multi-step auth flow (pure module)
    │   ├── ProfileManager.brs # Multi-profile CRUD, per-profile Favorites (cap 30), avatars & activeProfile sync
    │   ├── SettingsManager.brs # Global app settings persistence (ScreenSaver timeout & userActivityTick sync)
    │   └── Theme.brs         # Material 3 Dark Tonal color tokens, asset URIs, font helper & RSGPalette dialog theming
    ├── components/
    │   ├── MainScene.*       # Root Scene, startup/profile routing, stack-based screen router & inactivity ScreenSaver
    │   ├── ScreenSaverOverlay.* # OLED-safe pure-black ScreenSaver overlay with drifting logo & live clock
    │   ├── SelectProfileScreen.* # Startup/switch profile picker with lock badge & PIN verification
    │   ├── SelectProfileItemComponent.* # Item renderer for SelectProfileScreen profile MarkupGrid
    │   ├── WelcomeScreen.*   # Root menu (LIVE-TV, EPG, RECORDED TV, SETTINGS, SWITCH PROFILE), profile header, clock, login status
    │   ├── VideoScreen.*     # Fullscreen Video player (Live TV with channel RowList bar, EPG handoff adoption, or recording mode)
    │   ├── RecordingsScreen.* # Playlist of recorded & scheduled programs with playback and Delete confirmation flow
    │   ├── RecordingItemComponent.* # 220px item renderer for RecordingsScreen MarkupGrid (poster, title, subtitle, metadata, delete icon)
    │   ├── EpgScreen.*       # 6-row virtualized EPG timeline, live preview player, fullscreen transition handoff & recording dialog
    │   ├── SettingsScreen.*  # Coordinator for logged-out login panel or sidebar (Profile, Favorites, Account) & overlays
    │   ├── SidebarItemComponent.*  # Item renderer for WelcomeScreen & SettingsScreen sidebar MarkupGrids
    │   ├── RowListItems.xml  # Item renderer for VideoScreen RowList
    │   ├── settings/
    │   │   ├── SettingsLoginPanel.*     # Logged-out email/password login form & AuthTask trigger
    │   │   ├── SettingsProfilePanel.*   # Active profile avatar, name & PIN management
    │   │   ├── SettingsFavoritesPanel.* # Per-profile favorite channel MarkupGrid (cap 30)
    │   │   ├── FavoriteChannelItemComponent.* # Item renderer with channel logo & M3 toggle switch
    │   │   └── SettingsAccountPanel.*   # Profile management, ScreenSaver timeout selector, email & Log Out
    │   └── tasks/
    │       ├── AuthTask.xml                 # Runs ZattooApi_performLogin off the render thread
    │       ├── ChannelListTask.xml          # Loads all channels for SettingsFavoritesPanel
    │       ├── RowListContentTask.xml       # Loads channels & filters by Favorites for VideoScreen
    │       ├── EpgContentTask.xml           # Loads channels + 3h EPG window (or chunkOnly future window) & joins programs
    │       ├── ResolveStreamTask.xml        # Resolves a channelId to an HLS stream URL
    │       ├── RecordingsContentTask.xml    # Loads & normalizes playlist recordings (sorted newest-first)
    │       ├── ResolveRecordingStreamTask.xml # Resolves a recordingId to an HLS stream URL
    │       └── RecordingActionTask.xml      # Executes schedule (/zapi/playlist/program) or delete (/zapi/playlist/remove) actions
    ├── fonts/                # Custom TTF fonts (BitcountPropSingle-Regular.ttf, Roboto-Regular.ttf, Roboto-Bold.ttf)
    └── images/               # Channel/UI icons, poster, splash screen, Settings icons, m3/ 9-patch primitives & avatars (avatar_1..8)
```

> **Note:** `source/mocks/` is gitignored and optional. When `m.global.useMocks = true`, `HttpManager` reads `pkg://mocks/getChannelList.json`, `pkg://mocks/getEpgData.json`, `pkg://mocks/getRecordings.json`, and `pkg://mocks/getRecordingUrl.json`.

---

## Build, Package & Deploy

### PowerShell (`build.ps1` — Windows)
- **Create ZIP** (`source/dist/apps/ZattooWatcher.zip`):
  ```powershell
  .\build.ps1
  ```
- **Build & Sideload to Roku**:
  ```powershell
  .\build.ps1 -Action Install -Target <ROKU_IP> -Password <DEV_PASSWORD>
  ```
  Defaults to `$env:ROKU_DEV_TARGET` and `$env:DEVPASSWORD` if omitted. Packages `source/` while excluding `dist/`, `out/`, `storeassets*`, `keys*`, dotfiles, `*.pkg`, `*~`, and `makefile`, with `.png` files stored uncompressed.

### Make (`makefile` + `app.mk` — Linux/macOS)
- `ROKU_DEV_TARGET` (device IP) and optionally `DEVPASSWORD` environment variables are used by `install`, `run`, and `remove` targets (`curl` digest auth to `http://$ROKU_DEV_TARGET/plugin_install`).
- Note that `app.mk` defines `SOURCEDIR := ./source` while the default target `$(APPNAME): manifest` expects `manifest` in the working directory; check paths before running `make` directly from the repo root.

---

## Architecture & Key Patterns

### 1. Global State (`source/source/main.brs`)
`m.global` (from `screen.getGlobalNode()`) holds shared state:
- `Model` (`int`): Set to `1` if `roDeviceInfo.GetModel()` prefix `< 4`, else `0`.
- `Options` (`int`): Toggles `VideoScreen` bottom channel bar visibility (`0` = shown, `1` = hidden, initialized to `2`).
- `loggedIn` (`boolean`): Updated on startup (`WelcomeScreen`) and login/logout (`SettingsScreen`).
- `useMocks` (`boolean`): Switches channel/EPG/recording loading to `pkg://mocks/*.json` when `true`.
- `selectedChannelId` (`string`): Set by `EpgScreen` when pressing `OK` on a live program so `VideoScreen` jumps to and plays that channel.
- `epgHandoffVideo` (`node`): Set by `EpgScreen` after the fullscreen expand animation finishes (when the preview `Video` node is `playing` or `buffering`) and adopted by `VideoScreen` without reloading the stream.
- `selectedRecording` (`assocarray`): Set by `RecordingsScreen` when pressing `OK` on a playable recording so `VideoScreen` launches in Recording playback mode (consumed and cleared on `VideoScreen` init).
- `activeProfile` (`assocarray`): Initialized via `ProfileManager_syncGlobalActiveProfile(m.global)` and updated by `ProfileManager` (`id`, `name`, `avatarId`, `pin`, `isMainProfile`).
- `screenSaverTimeout` (`int`): Initialized via `SettingsManager_syncGlobalSettings(m.global)` (`60` default, `300`, or `0` for Off).
- `userActivityTick` (`boolean`): Toggled by screens on user keypresses to reset `MainScene`'s inactivity timer.

### 2. Screen Navigation (`MainScene.brs`)
- `MainScene` manages an explicit `m.screenStack` inside `screenContainer` and routes on startup based on profile count and PIN state (`> 1` profile → `SelectProfileScreen`; `1` profile with PIN → `SelectProfileScreen` with `autoPromptPin = true`; `1` profile without PIN → `WelcomeScreen`).
- Child screens expose `<field id="navigationRequest" type="string" value="" alwaysNotify="true" />`.
  - Setting `navigationRequest` to `"VideoScreen"`, `"EpgScreen"`, `"RecordingsScreen"`, or `"SettingsScreen"` pushes the new screen and focuses it.
  - Setting `navigationRequest` to `"switchProfile"` (from `WelcomeScreen`) or `"WelcomeScreen"` (from `SelectProfileScreen`) resets the screen stack root cleanly.
  - Setting `navigationRequest` to `"pop"` pops back to the previous screen.
- `MainScene.onKeyEvent` handles `"back"` globally when `m.screenStack.count() > 1` (except `WelcomeScreen`, which consumes `"back"` itself, `EpgScreen`, which stops timers/tasks/preview video before setting `navigationRequest = "pop"`, and `SettingsScreen`, which handles `"back"` internally for dialogs, `AvatarPickerOverlay`, returning from a content panel to the sidebar, or popping when on the sidebar/login form).

### 3. Zattoo API & Persistence (`HttpManager.brs`, `ZattooApi.brs`)
- **Multi-step auth (`performLogin`):**
  1. `GET https://www.zattoo.com/token.json` → `session_token`
  2. `POST https://zattoo.com/zapi/v3/session/hello` (UUIDv4, `client_app_token`, `app_version="3.2120.1"`, `lang=de`)
  3. `POST https://zattoo.com/zapi/v3/account/login` → `power_guide_hash` and asset base URLs
- **Channels:** `GET https://zattoo.com/zapi/v2/cached/channels/<powerGuideHash>?details=False`
- **EPG:** `GET https://zattoo.com/zapi/v3/cached/<powerGuideHash>/guide?start=<ts>&end=<ts>`
- **Stream URL:** `POST https://zattoo.com/zapi/watch` (`https_watch_urls=true&stream_type=hls7&cid=<channelId>`)
- **Recordings:**
  - List: `GET https://zattoo.com/zapi/v2/playlist`
  - Recording Stream URL: `POST https://zattoo.com/zapi/watch/recording/<recordingId>` (`https_watch_urls=true&stream_type=hls7`)
  - Delete: `POST https://zattoo.com/zapi/playlist/remove` (`recording_id=<recordingId>`)
  - Schedule: `POST https://zattoo.com/zapi/playlist/program` (`program_id=<programId>&series_force=false&series=false`)
- **Retries:** `HttpManager_makeRequestWithRetry` retries up to 3 times (`maxRetries = 3`) on HTTP `>= 500` or negative error codes.
- **Registry Sections (`roRegistrySection`):**
  - `"Auth"`: `email`, `password`
  - `"Session"`: `deviceToken`, `powerGuideHash`
  - `"Cookies"`: persisted cookie name/value pairs (cleared together with `"Session"` by `HttpManager_clearSession()`)
  - `"Favorites_<profileId>"`: `channelId` → `"true"` (max 30 favorites per profile; legacy `"Favorites"` auto-migrates to `"Favorites_main"`)
  - `"Profiles"`: `data` (JSON `{ activeProfileId, profiles }`, managed by `ProfileManager.brs`)
  - `"Settings"`: `screenSaverTimeout` (`"60"`, `"300"`, or `"0"`, managed by `SettingsManager.brs`)

### 4. Background Tasks (`source/components/tasks/`)
- Always run network fetches, auth, and data joins inside `Task` nodes (`AuthTask`, `ChannelListTask`, `RowListContentTask`, `EpgContentTask`, `ResolveStreamTask`, `RecordingsContentTask`, `ResolveRecordingStreamTask`, `RecordingActionTask`) and observe their output fields (`content`, `epgData`, `recordings`, `state`) from the UI component.
- `EpgContentTask` accepts `startTs`, `endTs`, and `chunkOnly` (clamped to a max 3-hour window per fetch) so `EpgScreen` can lazily append future 3h EPG chunks on demand up to a 48h horizon (`m.appendTask`).
- Clean up in-flight `Task` nodes (`unobserveField`, `control = "STOP"`) and `Timer` nodes before navigating away or starting a replacement task (see `EpgScreen.brs`, `VideoScreen.brs`, and `RecordingsScreen.brs`).

---

## Coding Conventions

- **Resolution & Coordinates:** All XML layouts target `1920x1080` (`fhd`).
- **Cross-Screen Layout Consistency:** Shared chrome across `WelcomeScreen` and `SettingsScreen` (floating `420x984` drawer at `[48, 48]`, `sidebarProfileHeader` at `[48, 44]`, `sidebarDivider` at `[48, 148]`, `sidebarMenu` at `x = 50`) must use identical coordinates and dimensions so screen transitions do not shift elements.
- **Fixed `MarkupGrid` Menus:** For short navigation lists where all items should remain visible without scrolling/spinning, set `vertFocusAnimationStyle="floatingFocus"` and an explicit `numRows` matching the max item count (do not set `height` or `itemSpacings` on `MarkupGrid`; use `itemSpacing`).
- **Theme Palette (Material 3 Dark Tonal — Cool Midnight Slate & Sky Blue, defined in `Theme.brs`):**
  - Surface / background: `#111318` (OLED ScreenSaver: `#000000`)
  - Tonal containers: `#191C22` (low), `#1D2026` (default), `#252932` (high)
  - Primary focus / onPrimary: `#A8C7FA` / `#062E6F`
  - Primary container / onPrimaryContainer: `#284777` / `#D3E3FD`
  - Text: `#E2E2E9` (onSurface), `#C4C6D0` (onSurfaceVariant)
  - Live / error / success / destructive: `#E53935` / `#6DD58C` / `#3B2326` & `#F2B8B5`
- **BrightScript Linter Directives:** `<!-- bs:disable: 1067 ... -->` is used in `SidebarItemComponent.xml` and `RowListItems.xml` for `onChange` interface callbacks.
- **Channel IDs:** Zattoo responses distinguish `channel.id` (used for Favorites registry keys) and `channel.cid` (used for `/zapi/watch` stream resolution and EPG program lookup). Preserve both when handling channel objects.
- **Documentation Language:** All updates to `README.md` must be written in German.

---

## Development Workflow

This repository uses a phased planning and review workflow defined in the workspace skill [project-workflow](.agents/skills/project-workflow/SKILL.md).

- On startup, load the `project-workflow` skill and inspect the active GitHub Milestone and its Issues via `gh`.
- Never stage or commit git changes; always branch off `main` (from a clean working tree) before starting a new task and pause for user review after each step.
