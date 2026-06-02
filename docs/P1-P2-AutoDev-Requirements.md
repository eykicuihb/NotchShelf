# Notch Shelf P1/P2 AutoDev Requirements

## Context

Notch Shelf is a macOS accessory app for crowded menu bars and MacBook notch displays. P0 already provides a menu bar item, a top-center hover launcher, a popover shelf, a visible status bar snapshot, running app tiles, and local-only behavior.

This repo is an AutoDev target application. It is not AutoDev framework code.

## P1 Scope

### P1.1 Notch-safe hover launcher

Problem: on notched MacBook displays, the expanded hover launcher currently sits too close to the top-center notch and can be visually obscured.

Acceptance:
- Collapsed state remains a tiny top-center hover target so the user can reveal the launcher naturally.
- Expanded state is positioned below the notch/menu bar obstruction instead of being hidden by it.
- Positioning works on screens with and without a notch by using public screen geometry and conservative fallback spacing.
- The popover still opens from the floating launcher and remains visually connected to it.
- `npm test` passes.

Suggested owned paths:
- `Sources/NotchShelf/AppDelegate.swift`
- `Sources/NotchShelf/FloatingLauncherView.swift`
- `Sources/NotchShelfCoreChecks/main.swift`
- `README.md`

### P1.2 Permission and snapshot clarity

Problem: the status bar snapshot may fail silently when Screen & System Audio Recording permission is missing.

Acceptance:
- The snapshot section distinguishes waiting, captured, and unavailable states with concise operator-facing text.
- The user gets an actionable hint when screen capture is unavailable.
- README explains the permission expectation without claiming hidden menu bar item access.
- `npm test` passes.

Suggested owned paths:
- `Sources/NotchShelf/MenuBarSnapshotProvider.swift`
- `Sources/NotchShelf/ShelfView.swift`
- `README.md`

### P1.3 Keyboard and refresh ergonomics

Problem: the shelf is useful only when the mouse can reach the launcher/menu bar.

Acceptance:
- Add a low-risk local keyboard shortcut or menu command for opening the shelf, if feasible with public AppKit APIs.
- Refresh actions remain discoverable and do not resize the shelf layout.
- `npm test` passes.

Suggested owned paths:
- `Sources/NotchShelf/AppDelegate.swift`
- `Sources/NotchShelf/ShelfView.swift`
- `README.md`

## P2 Scope

### P2.1 Optional accessibility exploration

Explore, but do not ship by default, an Accessibility-backed design for discovering visible menu bar extras or related owner apps.

Acceptance:
- Document what public Accessibility can and cannot reveal.
- Do not request Accessibility permission in the app unless the implementation includes clear opt-in UI.
- Do not claim to control hidden third-party status items unless the mechanism is proven.

### P2.2 Favorites and ignored apps

Add persistent local preferences for favorite apps and ignored apps only after P1 launcher/snapshot behavior is stable.

Acceptance:
- Preferences are local-only.
- Defaults preserve the current P0 behavior.
- Core filtering behavior remains covered by `NotchShelfCoreChecks` or a successor check target.

## Verification

AutoDev and humans should use:

```bash
npm test
```

This runs:

```bash
swift build
swift run NotchShelfCoreChecks
./scripts/build-app.sh
```
