# Notch Shelf P1.1 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Permission and screen-capture messaging.
- Keyboard shortcuts or menu commands.
- Accessibility-backed menu bar discovery.
- Favorites, ignored apps, or persistent preferences.
- Any AutoDev framework change.

### 1. Notch-safe hover launcher

The current expanded launcher can sit under the physical notch area on notched MacBook displays. When the user hovers at the top-center, the launcher appears but is partially or fully obstructed.

Implement only the first P1 slice for Notch Shelf: keep the collapsed hover target at the top-center of the active screen, but move the expanded floating launcher down far enough that it is not hidden by a MacBook notch or menu bar obstruction.

**Owned paths**: `Sources/NotchShelf/AppDelegate.swift`, `Sources/NotchShelf/FloatingLauncherView.swift`, `Sources/NotchShelfCoreChecks/main.swift`, `README.md`

Required behavior:

- Collapsed state remains a tiny top-center hover target.
- Expanded state keeps a transparent hover hit area anchored over the original top-center hover target so the launcher does not instantly collapse or flicker when the pointer stays near the top edge.
- Only the visible expanded controls move below the menu bar/notch obstruction, using public AppKit screen geometry.
- Screens without a notch still get a natural top-center launcher position with conservative spacing.
- The popover still opens from the floating launcher and remains visually connected to it.
- The app stays local-only and does not introduce private status item APIs.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.1 behavior above.
