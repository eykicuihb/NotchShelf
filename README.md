# Notch Shelf

Notch Shelf is a small macOS menu bar utility for people who lose status bar icons when the menu bar gets crowded or split by a MacBook notch.

The P0 app does not try to scrape or clone hidden third-party `NSStatusItem` instances. macOS does not provide a stable public API for that. Instead, Notch Shelf gives crowded menu bar apps a second, trustworthy access surface:

- a single compact menu bar button
- a notch-position hover launcher that stays collapsed until the pointer moves over it
- a notch-safe expanded position: the hover target stays at top-center, but visible controls shift below the notch/menu bar obstruction
- a notch-adjacent popover shelf
- a live snapshot of the visible right-side status bar area
- running app icons, names, and quick activation
- a global keyboard shortcut to toggle the shelf without reaching for the pointer
- local-only behavior with no network dependency

## Run

For normal local use, build and open the app bundle:

```bash
./scripts/build-app.sh
open dist/NotchShelf.app
```

The app runs as a macOS accessory app. It shows a menu bar item plus a tiny collapsed hover target at the top center of the screen. Move the pointer over the notch/top-center area to reveal the launcher and open the shelf popover directly, showing the status bar snapshot and running app icons. The expanded launcher includes a `Notch Shelf` button for explicit open actions.

On MacBook displays with a notch, the collapsed launcher uses a wider transparent hot zone that reaches below the notch/menu bar obstruction, so hovering near the built-in notch can trigger the shelf even when the tiny visible pill would otherwise sit in the blocked top-center area. The expanded launcher automatically positions below the obstruction while keeping a transparent hover zone anchored at the original top-center position for smooth hover transitions. On non-notched displays, the launcher keeps a small conservative top-center target.

**Keyboard shortcut**: Press `Control-Option-Command-N` to toggle the shelf from anywhere. The shortcut refreshes the running app list and status bar snapshot before opening, matching the mouse-open behavior. If another app has registered the same shortcut, Notch Shelf's registration may fail silently; the shelf still works through the menu bar item and hover launcher.

Click `Notch Shelf`, then look at the top of the popover for `Status bar snapshot`. That strip mirrors the currently visible right side of the menu bar.

The shelf header includes a refresh button that refreshes both the running app list and the status bar snapshot. The snapshot strip has its own refresh button for refreshing just the snapshot.

**Screen & System Audio Recording Permission**: The snapshot requires macOS Screen & System Audio Recording permission. If the snapshot shows "Screen capture unavailable", open System Settings → Privacy & Security → Screen & System Audio Recording and enable Notch Shelf. After granting permission, click the refresh button in the snapshot strip.

The snapshot mirrors only visible menu bar pixels. It does not reveal hidden or clipped status items. macOS does not provide a public API to access status items that have been moved behind the notch or clipped by menu bar crowding.

For development, you can still run it directly from SwiftPM:

```bash
swift run NotchShelf
```

Keep the terminal process alive when using `swift run`; closing it quits the app.

## Verify

```bash
swift build
swift run NotchShelfCoreChecks
```

`swift test` is intentionally not the default check in this prototype because the current machine only has Xcode Command Line Tools selected, and that environment does not expose Apple's test frameworks reliably. The core check executable keeps P0 logic verifiable until this repo grows a full Xcode project or CI toolchain.

## Product Boundary

This repository is an independent target application. It can be developed through AutoDev as a generic target repo, but it is not AutoDev framework code.

P0 intentionally avoids Accessibility permissions. Later phases may add optional Accessibility-powered detection, but only behind explicit user consent.

P0 does not expose hidden status items that macOS has already clipped or moved behind the notch. The live snapshot only mirrors visible menu bar pixels. Showing and controlling hidden third-party status items requires a later design using Accessibility, app-specific adapters, or private APIs with explicit tradeoffs.
