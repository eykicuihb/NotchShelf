# Notch Shelf P1.1 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Permission and screen-capture messaging.
- Keyboard shortcuts or menu commands.
- Favorites, ignored apps, or persistent preferences.
- Any AutoDev framework change.

### 1. Notch-safe hover zone

The hover entry point can sit under the physical notch area on notched MacBook displays. When the user hovers at the top-center, the shelf should open from a notch-safe transparent hot zone instead of rendering a visible control that can be obstructed.

Implement only the first P1 slice for Notch Shelf: keep a transparent hover target at the top-center of the active screen and size it so the shelf opens below a MacBook notch or menu bar obstruction.

**Owned paths**: `Sources/NotchShelf/AppDelegate.swift`, `Sources/NotchShelf/FloatingLauncherView.swift`, `Sources/NotchShelfCoreChecks/main.swift`, `README.md`

Required behavior:

- The entry point remains a transparent top-center hover target.
- The app does not render a persistent top-screen pill or expanded hover controls.
- The shelf window opens below the menu bar/notch obstruction, using public AppKit screen geometry.
- Screens without a notch still get a natural top-center launcher position with conservative spacing.
- The shelf window still opens from the floating hot zone.
- The app stays local-only and does not introduce private status item APIs.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.1 behavior above.
