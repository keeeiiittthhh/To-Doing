# To-do(ing)

**A to-do list that stays in sight, and knows when to get out of the way.**

<img src="docs/panel.png" alt="The To-do(ing) panel: a Pinned card, a Design challenge card and a Home card stacked in the corner of the screen" width="300" align="right">

Productivity apps hide your tasks in a window you forget to open, and sticky notes fade into the background. To-do(ing) is a small glass panel that sits in a corner of your Mac's desktop. It stays visible on every Space and over full-screen apps, and it moves out of the way the moment it's covering something you need.

Built for the Palantir Product Design Show & Tell challenge.

## What it does

- **Always visible.** A floating panel in a screen corner, on every Space, without stealing focus from the app you're working in.
- **Groups as a stack of cards.** Tasks live in groups (Home, Follow-ups…) that rest as a neat pile and fan out when you hover.
- **Pinned tasks.** Pin the tasks that matter today and they show on a Pinned card at the front of the stack.
- **Shoo it.** Brush the cursor across the panel twice and it jumps to the opposite corner. Do it again and it comes back.
- **Drag to any corner.** Grab the header and flick it. The panel follows on a spring and snaps into the nearest corner.
- **Made to read on any wallpaper.** Liquid Glass on macOS 26, with a blur fallback on older versions. A light, dark or automatic appearance, an adjustable background fill, and support for Reduce Transparency and Increase Contrast.
- **Quietly saved.** Tasks are saved to `~/Library/Application Support/ToDoing/data.json`. Settings are in the menu-bar icon, and the app opens at login.

## Run it

Requires macOS 14 or later and Swift 5.9 (Xcode 15+).

```sh
swift run                 # run from source
./build-app.sh            # build To-Doing.app into build/
./build-app.sh install    # build, copy to /Applications and launch
swift test                # run the TaskStore tests
```

## How it's built

A Swift package with no dependencies, split in two:

| | |
|---|---|
| `Sources/ToDoingCore` | `TaskStore`: groups, tasks and pinning, saved as JSON. Kept free of UI so it can be unit-tested. |
| `Sources/ToDoing` | The app: an AppKit `NSPanel` (`FloatingPanel.swift`) that does the corner-pinning, spring physics and "shoo", hosting SwiftUI views for the cards (`Views/`). |
| `Tests/ToDoingCoreTests` | Tests for the store. |

The code comments explain the *why* behind the less obvious interaction decisions. Start with `FloatingPanel.swift` and `PanelView.swift`.
