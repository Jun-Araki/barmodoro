# Barmodoro

A small Pomodoro timer that lives in the macOS menu bar.

Free and open source. No account, no ads, no network access.

<img src="docs/images/menubar.png" alt="Barmodoro in the menu bar" width="79">

## Features

- Countdown in the menu bar, with 🍅 for work and ☕ for breaks
- Count of finished work sessions since you last started a new day
- Work, short break and long break lengths from 1 to 180 minutes
- Long break after every 2 to 10 work sessions, or no long break at all
- Optional auto-start of the next timer
- Alert sound with its own volume, repeated up to 10 times, or no sound at all
- Optional notification banner
- Optional icon-only menu bar item
- Launch at login
- Pauses on sleep, and keeps the timer across quit and shutdown

## Install

Barmodoro is built from source. It takes about a minute.

You need macOS 13 or later and the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Jun-Araki/barmodoro.git
cd barmodoro
./build.sh
cp -R build/Barmodoro.app /Applications/
open /Applications/Barmodoro.app
```

There is no prebuilt download. A downloaded app must be notarized by Apple to pass Gatekeeper, and this project is not. An app you build yourself runs without that step.

## Usage

Click the timer in the menu bar.

<img src="docs/images/menu.png" alt="Menu" width="317">

| Item | Shortcut | What it does |
|---|---|---|
| Start / Pause | ⌘S | Starts or pauses the current timer |
| Skip | ⌘K | Jumps to the next work session or break |
| Back | ⌘B | Goes back to the previous work session or break, from the start |
| Restart | ⌘R | Runs the current work session or break again from the start |
| New Day | ⇧⌘R | Clears the session count and starts the first work session |
| Settings… | ⌘, | Opens the settings window |
| Quit Barmodoro | ⌘Q | Quits the app |

The shortcuts work while the menu is open.

The line below New Day shows the current timer and Total, the work sessions that ran to the end since the last New Day.

When a timer ends, Barmodoro plays the alert sound and shows a notification. The next timer waits for you to press Start unless auto-start is on.

When the Mac goes to sleep, the timer pauses where it is. When you quit Barmodoro or shut down the Mac, it remembers the timer and the session count and brings them back paused. Press Start to carry on.

## Settings

<img src="docs/images/settings.png" alt="Settings window" width="420">

| Setting | Default | Notes |
|---|---|---|
| Work | 25 min | 1 to 180 minutes |
| Short break | 5 min | 1 to 180 minutes |
| Take a long break | On | Off makes every break a short break |
| Long break | 15 min | 1 to 180 minutes |
| Long break after | 4 sessions | 2 to 10 |
| Start the next timer automatically | Off | |
| Sound | Glass | Choose None for silence |
| Volume | 100% | Relative to the system volume |
| Repeat | 3 times | 1 to 10. Opening the menu stops it |
| Show a notification | On | macOS asks for permission on first launch |
| Show remaining time in the menu bar | On | Off shows the icon only |
| Launch at login | Off | |

A new timer length applies to the running timer from its next round.

### Custom sounds

Put an audio file (`.aiff`, `.wav`, `.mp3`, `.m4a` or `.caf`) in `~/Library/Sounds` and restart Barmodoro. It then appears in the Sound list.

### Notifications

If no banner appears, allow notifications for Barmodoro in System Settings > Notifications. The alert sound does not depend on that permission.

## Uninstall

Quit Barmodoro and delete `/Applications/Barmodoro.app`.

To remove the saved settings too:

```bash
defaults delete io.github.jun-araki.Barmodoro
```

## Development

The app is plain Swift (AppKit and SwiftUI) with no dependencies. `build.sh` compiles `Sources/` with `swiftc`.

| File | Role |
|---|---|
| `Sources/PomodoroTimer.swift` | The work and break cycle |
| `Sources/AppDelegate.swift` | Menu bar item, menu, notifications |
| `Sources/SettingsView.swift` | Settings window |
| `Sources/Settings.swift` | Saved settings and their defaults |
| `Sources/AlertSound.swift` | Sound list and playback |
| `Sources/Screenshots.swift` | Regenerates the README images |

To regenerate the images:

```bash
build/Barmodoro.app/Contents/MacOS/Barmodoro --capture docs/images
```

The images always show the default settings, whatever you have saved.

The menu and menu bar images are drawn by the app onto a plain dark backdrop, so they differ slightly from the live look.

## Background

Why and how it was built, in Japanese: [macOS のメニューバーに置くポモドーロタイマーを自作して OSS にした](https://zenn.dev/jaraki/articles/46a4450e96cb19)

## License

[MIT](LICENSE)
