> [!WARNING]
> **me-shell is still under active development and is not stable yet.** Expect bugs, missing features, and breaking changes between updates. There is still a lot left to do. I don't recommend using it as your daily driver for now.

<div align="center">

# me-shell

A calm Hyprland desktop shell written in [Quickshell](https://quickshell.org): one quiet bar, one panel per task, and a radio tuner scale along the bar that shows where the day, the song, or the timer is.

[![Stars](https://img.shields.io/github/stars/Adomancer/me-shell?style=for-the-badge&labelColor=18120c&color=f8bb71)](https://github.com/Adomancer/me-shell/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/Adomancer/me-shell?style=for-the-badge&labelColor=18120c&color=f8bb71)](https://github.com/Adomancer/me-shell/commits/main)
[![Repo size](https://img.shields.io/github/repo-size/Adomancer/me-shell?style=for-the-badge&labelColor=18120c&color=f8bb71)](https://github.com/Adomancer/me-shell)
[![License](https://img.shields.io/github/license/Adomancer/me-shell?style=for-the-badge&labelColor=18120c&color=f8bb71)](LICENSE)

[Screenshots](#screenshots) · [Features](#features) · [Install](#install) · [Keybinds](#keybinds) · [Configuration](#configuration) · [Credits](#credits) · [License](#license)

![Today panel](.github/screenshots/hero.webp)

</div>

## About

me-shell replaces the bar, notification daemon, launcher, lockscreen, idle daemon, and polkit agent of a Hyprland setup with one Quickshell config.

The bar stays almost empty: your workspaces with the apps in them, the clock, and status icons. Everything else is one key away, in a panel that does one job and grows out of the bar as part of the same shape. That structure comes from [Caelestia](https://github.com/caelestia-dots/shell).

The look borrows from old hi-fi gear: a flip clock, level meters, needle gauges, tape deck keys, and a cassette that winds as the song plays. The bottom of the bar is a tuner scale with a needle at the current time. While a song plays the scale is the song, during a focus session it is the timer, and for a moment it is the volume or brightness you just changed. The clock names what it is showing, then goes back to being a clock. There is no separate OSD.

![The bar with its tuner scale](.github/screenshots/bar.webp)

Colors come from your wallpaper: warm neutrals and a single accent, which only marks what is active or clickable.

> [!NOTE]
> Tested on Fedora 44 with Hyprland 0.57 and a Lua config, Quickshell 0.3, and matugen 4. Arch, the older `hyprland.conf` format, and multi-monitor setups have had little testing, so expect rough edges. Everything comes in English and Indonesian; the installer asks which one you want.

## Screenshots

<table>
  <tr>
    <td><img src=".github/screenshots/launcher.webp" alt="Launcher"></td>
    <td><img src=".github/screenshots/lockscreen.webp" alt="Lockscreen"></td>
  </tr>
  <tr>
    <td align="center">Launcher</td>
    <td align="center">Lockscreen</td>
  </tr>
  <tr>
    <td><img src=".github/screenshots/lock-editor.webp" alt="Lockscreen editor with a live preview and a list of elements"></td>
    <td><img src=".github/screenshots/session.webp" alt="Power menu"></td>
  </tr>
  <tr>
    <td align="center">Lockscreen editor</td>
    <td align="center">Power menu</td>
  </tr>
  <tr>
    <td><img src=".github/screenshots/media.webp" alt="Music as a cassette, with synced lyrics"></td>
    <td><img src=".github/screenshots/focus.webp" alt="Focus timer, tasks, and app usage"></td>
  </tr>
  <tr>
    <td align="center">Music with synced lyrics</td>
    <td align="center">Focus timer, tasks, and app usage</td>
  </tr>
  <tr>
    <td><img src=".github/screenshots/system.webp" alt="System panel"></td>
    <td><img src=".github/screenshots/notifs.webp" alt="Notifications"></td>
  </tr>
  <tr>
    <td align="center">System panel</td>
    <td align="center">Notifications</td>
  </tr>
  <tr>
    <td><img src=".github/screenshots/wallpapers.webp" alt="Wallpaper picker"></td>
    <td><img src=".github/screenshots/terminal.webp" alt="kitty and starship, themed from the wallpaper"></td>
  </tr>
  <tr>
    <td align="center">Wallpaper picker</td>
    <td align="center">kitty and starship, themed from the wallpaper</td>
  </tr>
</table>

## Features

**Bar**

- Workspaces with their app icons and the title of the focused window (or plain dots), date and clock, tray, and status icons. The cover of the current song, a running timer, or a recording shows up next to the clock only while there is one
- Popouts under the icons, on hover or by keybind: Wi-Fi (with a password field), Bluetooth pairing, audio output and per-app volume, battery and power profiles, media controls
- `SUPER + A` hides the bar; panels still open

**Panels**

- Today: calendar, weather, and your next tasks
- Music: a cassette with the cover as its label, controls, synced lyrics, and a cava visualizer that doubles as the song position. Words light up as they are sung when the song has word timing. Lyrics come from [lrclib.net](https://lrclib.net), and YouTube titles like "Artist - Song (Official Video)" are cleaned up before searching. Word timing comes from NetEase, shifted to match the recording you are playing, so it also fits music videos with a long intro. Many songs, Indonesian ones included, only have line timing. Lyrics in Japanese, Korean, Chinese, Cyrillic, and other scripts are shown in Latin letters. The song position is measured to a fraction of a second, because Firefox only reports whole seconds. Click a line to jump to it; hover the lyrics to shift them when a video starts late
- System: volume, brightness, toggles (mic, do not disturb, night light, keep awake, game mode, VPN), CPU, memory, disk, power profiles, and processes
- Notifications: grouped by app
- Focus: pomodoro timer, stopwatch, to-do list, and app usage for today, with the full history one click away
- Workspace overview with live window previews; drag a window onto another workspace to move it

**Launcher**

- No window: the screen dims and the best match finishes what you type in huge letters, above a single row of icons, most used first; arrow keys, `PgUp`/`PgDn`, or the wheel go through all of them
- Type `?` to list the other modes: `/` shell actions, `;` clipboard history, `.` emoji, `:` wallpapers, `=` calculator, `>` run a command. `Tab` cycles through them
- App icons are monochrome until selected (can be turned off)

**Lockscreen and session**

- A lockscreen you arrange yourself. Pick from 15 elements (clock, date, password, greeting, music, visualizer, notifications, weather, calendar, tasks, focus timer, system, battery, power buttons, and a note), drag them onto a dot grid, and change their style and size. Six ready-made layouts to start from; optional CRT shader
- Power menu: log out, restart, and power off only run after you hold them
- Built-in idle handling (lock, screen off, suspend), so hypridle is not needed
- Optional [me-mote](https://github.com/Adomancer/me-mote): control the laptop from an Android phone. Pick **Phone remote** in the installer or run `me-shell remote`, and its switches show up in the System panel and Settings
- Built-in polkit agent, so hyprpolkitagent or polkit-gnome are not needed

**Desktop widgets**

- Off by default. 14 kinds: clock, date, lyrics, music, visualizer, weather, calendar, tasks, focus timer, system, battery, greeting, picture, and note. Place any of them more than once. The clock comes as dots, a lit dot board, a dial, or large numbers; lyrics come alive word by word, as ink splashes, a neon sign, a wave, label tape, or a split-flap board; music can be a round cover ringed by the spectrum and the song position
- Drag to move, pull the corner to resize, and set the style, opacity, and background of each. Six ready-made layouts to start from
- Buttons, lyric lines, and tasks can be clicked on the desktop. Right-click a widget to edit it

**Everything else**

- Screenshots, recording, color picking, and OCR with an area picker: hover a window to pick it, or drag a region. Screenshots can open straight in [satty](https://github.com/gabm/satty) for drawing on
- A wallpaper picker that shows the whole folder as a color spectrum: one dot per picture, sorted by hue. The full screen turns into whichever dot you point at, through a wave of halftone dots. Type to filter by file name, `Tab` for a random one
- Wallpaper rendering, with colors generated from it by matugen for the shell, kitty, and the starship prompt
- A settings window for everything, including keybinds
- Indonesian and English, switched in settings without a restart
- Off by default, in settings: a frame around the screen

Resting on the clock opens Today. Turn hover off in settings if it gets in the way.

## Install

One line, on Arch or Fedora:

```sh
curl -fsSL https://raw.githubusercontent.com/Adomancer/me-shell/main/scripts/install.sh | bash
```

The installer asks for your language (English or Indonesian), then opens with a checklist of what to install, then runs without further questions, apart from your sudo password. Full output goes to `~/.local/state/me-shell/setup.log`. Then log in to Hyprland and the shell starts by itself.

<details>
<summary>What the installer does</summary>

- Installs Hyprland (if missing), Quickshell, matugen, kitty, starship, and the rest: grim, satty, wf-recorder, cliphist, hyprpicker, hyprsunset, cava, MeCab and ICU (lyrics in Latin letters), and friends. On Fedora, Hyprland, Quickshell, and starship come from COPR.
- Downloads Material Symbols, Space Grotesk, and Space Mono to `~/.local/share/fonts/me-shell`.
- Clones the repo to `~/.local/share/me-shell` and adds the `me-shell` command to `~/.local/bin`.
- Creates `~/.config/me-shell/hypr/` and adds one line to your `hyprland.lua` or `hyprland.conf`, with a backup. If you have neither, it writes a minimal one.
- Adds the me-shell style to `kitty.conf` and turns on starship in your `.bashrc`, `.zshrc`, or `config.fish`, with backups.
- Offers to disable Waybar, swaync, mako, dunst, hypridle, serpantinum, and other polkit agents if it finds them in your config, since they clash.
- Starts the shell and reports any error Hyprland has with the new config.

</details>

If you install from a live USB, run `passwd` first. The live user has no password, so the lockscreen cannot be unlocked otherwise.

Run `me-shell` on its own for a menu, or use a command directly:

```
me-shell update      pull the latest version, install packages it newly needs, and restart
me-shell restart     restart the shell
me-shell log         run in the terminal and save a log (for bug reports)
me-shell remote      install me-mote, to control the laptop from an Android phone
me-shell off         go back to the shell you had before, keep me-shell installed
me-shell uninstall   detach from Hyprland and restore what was disabled
```

## Keybinds

Hyprland files are split like this. With a Lua config the same files end in `.lua`:

```
~/.config/me-shell/hypr/
  me-shell.conf    the file your hyprland.conf sources
  keybinds.conf    shell keybinds, written from the settings window
  user.conf        yours, never overwritten
```

<details open>
<summary>Default keybinds</summary>

| Keys | Action |
|---|---|
| `SUPER + D` | Launcher |
| `SUPER + C` | Clipboard history |
| `SUPER + W` | Wallpapers |
| `SUPER + .` | Emoji |
| `SUPER + S` | Today: calendar, weather, tasks |
| `SUPER + M` | Music |
| `SUPER + B` | System and quick toggles |
| `SUPER + T` | Focus: timer, tasks, app usage |
| `SUPER + SHIFT + N` | Notifications |
| `SUPER + N` | Network |
| `SUPER + V` | Audio |
| `SUPER + A` | Hide or show the bar |
| `SUPER + Tab` | Workspace overview |
| `SUPER + H` | Settings |
| `SUPER + /` | List of keybinds |
| `Print` | Screenshot a window or area; add `SHIFT` to edit it |
| `SUPER + Print` | Screenshot the whole screen; add `SHIFT` to edit it |
| `SUPER + SHIFT + R` | Start or stop recording |
| `SUPER + SHIFT + C` | Pick a color from the screen |
| `SUPER + SHIFT + T` | Copy text from the screen (OCR) |
| `CTRL + ALT + P` | Power menu |
| `SUPER + L` | Lock |
| `SUPER + R` | Restart the shell |
| `SUPER + 1` to `0` | Go to a workspace; add `SHIFT` to move the window there |

</details>

Volume, mic, media, and brightness keys work out of the box. Every bind can be changed in Settings, Keybind page, then "Apply keybinds". While me-shell is active its binds replace yours on the same keys; `me-shell off` gives them back.

Screenshots go to `~/Pictures/Screenshots` and are copied to the clipboard; recordings go to `~/Videos/Recordings`.

> [!IMPORTANT]
> Keep `allow_session_lock_restore = true` in `me-shell.conf`. If the shell ever crashes while the screen is locked, that option is what lets the lockscreen come back.

## Configuration

The easiest way is the settings window (`SUPER + H`). Changes are saved to `~/.config/me-shell/config.json` and apply right away. You can also edit the file by hand:

```json
{
  "language": "en",
  "clockFormat": "hh:mm",
  "workspaces": 5,
  "wallpaperDir": "~/Pictures/Wallpapers",
  "renderWallpaper": true,
  "monoIcons": true,
  "crtShader": false,
  "weatherLocation": "Jakarta"
}
```

Every option is listed in [`utils/Config.qml`](utils/Config.qml).

- To change the language, open Settings (`SUPER + H`); it is the first option on the first page (**Umum**, or **General**). In the config file, `language` is `id` or `en`; without it, the shell is in Indonesian. The `me-shell` command follows the same setting. The names in this README are the English ones.
- To arrange the lockscreen, open Settings, Lockscreen page, then "Edit", or run `qs -c me-shell ipc call lock edit`. Changes save as you go and `Ctrl+Z` undoes them. The password field can be moved but not removed, and typing works even if the layout in the config is broken. The keys behind it are `lockLayout`, `lockBlur`, `lockDim`, and `lockWallpaper`.
- To arrange the desktop widgets, open Settings, Desktop page, then "Edit", or run `qs -c me-shell ipc call widgets edit`. Arrow keys move the selected widget, `+` and `-` resize it, `Ctrl+D` duplicates it, `Delete` removes it, and `Ctrl+Z` / `Ctrl+Shift+Z` undo and redo. The layout is the same on every monitor. The visualizer, lyrics, and system readings pause while tiled windows cover the desktop; set `desktopPause` to `false` if your windows are transparent and you want to keep seeing them move. The keys behind it are `desktopWidgets` and `desktopLayout`; the desktop clock, visualizer, and lyrics settings from 2.0 are converted on first start.
- Lyrics send the song title and artist to lrclib.net and NetEase (music.163.com). Lyrics in other scripts are spelled in Latin letters on your computer, by `mecab` with the ipadic dictionary (Japanese) and `uconv` from ICU (everything else); without them the original script is shown. Set `lyricsWords` to `false` to skip NetEase, `lyricsRomanize` to `false` to keep the original script, or `lyricsEnabled` to `false` to turn lyrics off.
- The profile picture comes from `~/.face`.
- Weather comes from wttr.in. If `weatherLocation` is empty, it guesses from your IP.
- If swww or hyprpaper already draws your wallpaper, set `renderWallpaper` to `false`.
- The lockscreen CRT shader needs `scripts/build-shaders.sh` once before `crtShader` works.
- Your own kitty settings go below the `include` line in `kitty.conf`, so they win over the me-shell style.

### App usage

Open Focus (`SUPER + T`) and choose **History**, or run:

```sh
qs -c me-shell ipc call drawers toggle usage
```

Usage counts the globally focused application, not background processes or every visible window. The period selector offers today, this week, last week, this month, and last month, with previous-period totals and ranked app/category lists. Today's chart covers the trailing seven days; weekly charts run Monday–Sunday. History begins when tracking first runs; missing days are shown as zero, not reconstructed.

Monthly views show the month's total, average per calendar day (including zero-usage days), a bar for each date, and app/category totals. Hover a daily bar to see its date and duration; future dates are dimmed. This month includes today, so today's partial usage can still grow. Comparisons use the first N days of both months, where N is the smaller of elapsed days and the previous month's length. For example, March 31 compares March 1–28 with February 1–28 in a non-leap year, while the displayed March total still includes all 31 days. A zero previous total has no percentage baseline rather than an infinite increase. Last month compares against the month before it using the same rule.

Monthly totals use retained history only. Empty days may mean no recorded activity, tracking was off, or history was not yet available; they are not proof the computer was unused. The view warns when retention excludes part of the selected/comparison month. The default 90-day retention covers these month ranges, but cannot recover activity before tracking began or after history was cleared. No CSV or other export is added.

Switch between **Apps** and **Categories** to see apps or category totals. Categories are detected from installed desktop entries: development, entertainment, communication, productivity, browsing, and other. Each app row has a category selector; click it to cycle through the categories and override detection; the step after the last category goes back to detection. Overrides are saved in configuration and immediately reclassify all retained history without changing recorded durations. Unknown/uninstalled apps fall back to other unless overridden. These are app-level categories, not website or document classifications.

Tracking is enabled by default while me-shell is running. It stops while locked, paused, idle (two minutes without input by default), or using a focus-taking shell panel. Existing configured idle thresholds are unchanged. The idle grace period is still counted as active, including the final minute before the system becomes idle, so reported usage can be slightly higher than actual active use. Hover panels do not interrupt tracking. Keep awake never overrides usage idle detection.

**Media-aware tracking is optional and off by default.** Enable **Count active media** in Settings → Services → Usage time to keep counting the focused app past the idle threshold while a matching MPRIS player is playing. Background music from another app does not keep the focused app active. Pausing/stopping playback, switching to a different app, locking, pausing tracking, disabling tracking, or exclusions still stop idle-time counting. A player must expose a matching desktop-entry ID; missing or unresolvable IDs fall back to normal idle handling. Matching is app-level, so this cannot distinguish browser tabs or separate windows of the same app. Even matching playback stops bypassing idle after 60 minutes without user input; new input resets that limit. No track metadata is stored.

In **Settings → Services → Usage time**, you can disable tracking, change the idle threshold, exclude comma-separated application IDs, set retention (21–365 days, default 90), or clear all history with confirmation. Exclusions affect future tracking, not existing history. The usage panel's pause lasts until resumed or the shell process restarts; it survives hot reloads.

Only app IDs, display names, icons, and daily accumulated durations are saved in `~/.local/state/me-shell/usage.json` (or the corresponding `XDG_STATE_HOME` directory). No window titles, URLs, document names, or event timeline are recorded or uploaded.

Accounting uses Quickshell's monotonic `ElapsedTimer`, checkpoints every five seconds and on focus/state transitions, and saves atomically every 30 seconds and when tracking stops. Long timer gaps and clock corrections are discarded rather than backfilled. Sleep and shell downtime are not reconstructed; reloads may lose the final five seconds, and an abrupt stop may lose roughly 30 seconds of unsaved usage with healthy storage. Invalid history is left untouched until explicitly cleared. This is a focused-app estimate, not a complete measure of human attention.

Configuration keys: `usageEnabled`, `usageIdleMinutes`, `usageRetentionDays`, `usageExcludedApps` (an array of app IDs, e.g. `["firefox", "kitty"]`), `usageMediaAware` (default `false`), and `usageAppCategories` (an app-ID-to-category object).

For example:

```json
{
  "usageMediaAware": true,
  "usageAppCategories": {
    "dev.zed.Zed": "development",
    "firefox": "productivity"
  }
}
```

Supported category IDs: `development`, `entertainment`, `communication`, `productivity`, `browsing`, and `other`. Remove an override to restore detection. Node is only needed to run the developer tests, not to use tracking.

## Development

Run straight from the repo with `qs -p ~/me-shell`. Every save reloads the shell and errors show up in the terminal. All colors, sizes, and animation timings live in [`utils/Appearance.qml`](utils/Appearance.qml).

Interface text is written in Indonesian in the code and wrapped in `I18n.tr("...")`; the Indonesian text is the key for its translation in [`utils/translations/en.js`](utils/translations/en.js). To add a language, copy that file and register it in [`utils/I18n.qml`](utils/I18n.qml). The `me-shell` command works the same way, with its translations in [`scripts/en.sh`](scripts/en.sh). The tests fail when a text has no English translation.

Usage accounting and tracker regression tests can run without Quickshell using Node.js:

```sh
node --test tests/*.test.cjs
TZ=America/New_York node --test tests/*.test.cjs
```

The tests cover calendar boundaries, DST, retention, summaries (including leap years and matched monthly comparisons), state transitions, persistence, category detection/overrides, focused-player media-aware idle handling, the dot-matrix font and its transitions, the lockscreen and desktop layout rules, when windows cover the desktop, how the song position is polled, lyric matching, timing, and romanization, and the completeness of the English translation. QML signals, compositor behavior, and rendering still need a live Hyprland session.

Testing in VirtualBox, Qt can crash on the virtual GPU driver. Add `env = LIBGL_ALWAYS_SOFTWARE,1` and `env = MESA_LOADER_DRIVER_OVERRIDE,llvmpipe` to `~/.config/me-shell/hypr/user.conf` (`hl.env(...)` in `user.lua`). Animations look choppier because the CPU draws them; real hardware is smooth.

## Credits

me-shell is written from scratch, but a lot of it is borrowed from people who did it first.

**Projects this is based on**

- [caelestia-dots/shell](https://github.com/caelestia-dots/shell): the drawer structure (bar, panels, and screen frame drawn as one shape), and the hover popouts under the bar
- [caelestia-dots/caelestia](https://github.com/caelestia-dots/caelestia): the starship prompt is adapted from its `starship.toml`, and the kitty look (padding, translucency, thin beam cursor) follows its foot config
- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland): the floating settings window with a category sidebar, and proof of how far a Quickshell setup can go
- [JaKooLit/Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots): the split `me-shell.conf` / `keybinds.conf` / `user.conf` layout
- [ilyamiro/serpantinum](https://github.com/ilyamiro/serpantinum): the default keybinds (`SUPER` plus one letter per panel), and the idea of getting word-by-word lyrics from NetEase. Only the ideas, not its code, which is under AGPL-3.0
- [Material Design 3](https://m3.material.io): the color roles behind `Appearance.qml`
- Nothing and Teenage Engineering: the dot-matrix numbers. me-shell is not affiliated with either company.

**Built with**

- [Hyprland](https://hyprland.org) and [Quickshell](https://quickshell.org)
- [matugen](https://github.com/InioX/matugen) for wallpaper colors
- [kitty](https://sw.kovidgoyal.net/kitty) and [starship](https://starship.rs) for the terminal
- [cava](https://github.com/karlstav/cava), [cliphist](https://github.com/sentriz/cliphist), [grim](https://sr.ht/~emersion/grim), [wf-recorder](https://github.com/ammen99/wf-recorder), [hyprpicker](https://github.com/hyprwm/hyprpicker), and [hyprsunset](https://github.com/hyprwm/hyprsunset)
- [wttr.in](https://wttr.in) for weather
- Emoji names from the [Unicode emoji data](https://unicode.org/emoji)

**Fonts**

- [Space Grotesk](https://fonts.google.com/specimen/Space+Grotesk), [Space Mono](https://fonts.google.com/specimen/Space+Mono), and [JetBrains Mono](https://www.jetbrains.com/lp/mono), all under the SIL Open Font License
- [Material Symbols](https://fonts.google.com/icons) under the Apache License 2.0

## License

[GPL-3.0](LICENSE), the same license as Caelestia, end-4, and JaKooLit, whose work this builds on.
