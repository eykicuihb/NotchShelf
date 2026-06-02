# Notch Shelf P1.1 Focused Requirement: Notch-safe Hover Launcher

## Goal

Implement only the first P1 slice for Notch Shelf: keep the collapsed hover target at the top-center of the active screen, but move the expanded floating launcher down far enough that it is not hidden by a MacBook notch or menu bar obstruction.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Permission and screen-capture messaging.
- Keyboard shortcuts or menu commands.
- Accessibility-backed menu bar discovery.
- Favorites, ignored apps, or persistent preferences.
- Any AutoDev framework change.

## Problem

The current expanded launcher can sit under the physical notch area on notched MacBook displays. When the user hovers at the top-center, the launcher appears but is partially or fully obstructed.

## Required Behavior

- Collapsed state remains a tiny top-center hover target.
- Expanded state appears below the menu bar/notch obstruction, using public AppKit screen geometry.
- Screens without a notch still get a natural top-center launcher position with conservative spacing.
- The popover still opens from the floating launcher and remains visually connected to it.
- The app stays local-only and does not introduce private status item APIs.

## Suggested Owned Paths

- `Sources/NotchShelf/AppDelegate.swift`
- `Sources/NotchShelf/FloatingLauncherView.swift`
- `Sources/NotchShelfCoreChecks/main.swift`
- `README.md`

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.1 behavior above.
