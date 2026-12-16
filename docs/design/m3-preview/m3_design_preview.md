# ZattooWatcher — Material 3 for TV Design Preview (v2.0.0)

Approved visual reference for the **`Material3Redesign (v2.0.0)`** milestone: **Google Material 3 for TV (Dark Tonal Theme — Cool Midnight Slate & Sky Blue)**, designed to stay fast and lightweight on Roku SceneGraph using tiny white 9-patch PNGs + `Poster.blendColor`.

---

## Color Tokens (`source/source/Theme.brs`)

| Token | Hex | Usage |
| :--- | :--- | :--- |
| `surface` | `#111318` | Root screen canvas |
| `surfaceContainerLow` | `#191C22` | Floating navigation drawer, Welcome hero card, EPG header/details |
| `surfaceContainer` | `#1D2026` | Primary content cards (Settings, Profile Picker, Recordings, EPG tiles) |
| `surfaceContainerHigh` | `#252932` | Elevated list rows, input fields, chips, circular action buttons |
| `primary` | `#A8C7FA` | Focused item pill fill, active toggle track, primary CTA, focus ring |
| `onPrimary` | `#062E6F` | Text & icons on focused `primary` surfaces |
| `primaryContainer` | `#284777` | Active (unfocused) sidebar item, counter pills (`2 / 30`, `3 recordings`), focused Live TV tile fill |
| `onPrimaryContainer` | `#D3E3FD` | Text & icons on `primaryContainer` |
| `onSurface` | `#E2E2E9` | Primary headings, clock, active labels |
| `onSurfaceVariant` | `#C4C6D0` | Secondary text, subtitles, unfocused nav items |
| `outlineVariant` | `#353942` | Subtle dividers, outlined chips, inactive toggle tracks |
| `destructiveContainer` | `#3B2326` | Tonal destructive button background (`Log Out`) |
| `onDestructiveContainer` | `#F2B8B5` | Text on destructive container |
| `live` / `error` | `#E53935` | LIVE pill badge, EPG now-line, destructive/error accents |
| `success` | `#6DD58C` | Logged-in status dot |

## Lightweight 9-Patch & Font Primitives

- **9-patches (`source/images/m3/`):** `m3_card_24.9.png`, `m3_row_16.9.png`, `m3_row_16_outline.9.png`, `m3_pill.9.png`, `m3_pill_outline.9.png`, `m3_circle.png`, `m3_corner_mask_16.9.png`
- **Fonts (`source/fonts/`):** `Roboto-Regular.ttf`, `Roboto-Bold.ttf` (UI typography) + `BitcountPropSingle-Regular.ttf` (signature dot-matrix clock)
- **Built-in Dialogs:** Global `RSGPalette` applied on `MainScene`

---

## Approved Screen Mockups

### 1. SelectProfileScreen (`Who is watching?`)
![SelectProfileScreen](./01_select_profile.jpg)

### 2. WelcomeScreen (`Material 3 Dark Tonal Hub`)
![WelcomeScreen](./02_welcome.jpg)

### 3. VideoScreen (`Live TV Channel Switcher Dock`)
![VideoScreen](./03_live_tv_overlay.jpg)

### 4. EpgScreen (`Electronic Program Guide`)
![EpgScreen](./04_epg.jpg)

### 5. RecordingsScreen (`Recorded TV`)
![RecordingsScreen](./05_recordings.jpg)

### 6. SettingsScreen — Profile Panel
![Settings Profile Panel](./06_settings_profile.jpg)

### 7. SettingsScreen — Favorites Panel
![Settings Favorites Panel](./07_settings_favorites.jpg)

### 8. SettingsScreen — Account Panel
![Settings Account Panel](./08_settings_account.jpg)
