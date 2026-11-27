# Pomodoro Tracker Plasmoid

A lightweight KDE Plasma 6 Pomodoro timer widget (`dev.pomodoro.tracker`).

## Features

- **Panel icon mode**: Sits cleanly in your panel as a compact icon with an optional progress ring (plus an optional countdown label beside the icon).
- **Click to open**: Full popup UI with circular progress dial, tabular `MM:SS` clock, quick `-1m`/`+1m` adjustments, Start/Pause/Resume/Reset/Skip controls, phase switcher (`Focus`, `Short`, `Long`), cycle dots, and daily session count.
- **Middle-click shortcut**: Middle-click the panel icon to start or pause immediately.
- **Notifications & Sounds**: Native KDE Plasma desktop notifications (`org.kde.notification`) with quick action buttons, plus configurable completion sounds (`QtMultimedia`) with volume control, built-in Ocean/Freedesktop presets, custom audio file picker, and sound test buttons.
- **Wall-clock accurate**: Uses target timestamps (`Date.now()`) so the countdown does not drift.

## Install / Upgrade

### Option 1: Install from the `.plasmoid` file (Plasma GUI)
1. Right-click your Plasma panel → **Enter Edit Mode** → **Add Widgets...**
2. Click **Get New...** → **Install Widget from Local File...**
3. Select `pomodoro-tracker.plasmoid`.

### Option 2: Command line
```bash
kpackagetool6 --type Plasma/Applet --install pomodoro-tracker.plasmoid
# or run:
./install.sh
```

Then right-click your Plasma panel → **Enter Edit Mode** → **Add Widgets...** → search for **Pomodoro Tracker**.

## Uninstall

```bash
kpackagetool6 --type Plasma/Applet --remove dev.pomodoro.tracker
```
