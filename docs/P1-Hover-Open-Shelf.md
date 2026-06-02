# Notch Shelf P1.4 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS accessory app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Accessibility-backed menu bar discovery.
- Private status item APIs.
- Favorites, ignored apps, persistent preferences, or launch-at-login.
- AutoDev framework changes.

### 1. Hover opens shelf content

The current notch-position hover launcher only expands into a `Notch Shelf` button. The user must click that button before seeing the shelf content, including the status bar snapshot and running app icons. That makes the hover affordance feel broken because moving the pointer over the notch does not reveal the icon shelf itself.

Implement only the P1.4 slice for Notch Shelf: hovering the notch/top-center launcher opens the shelf popover directly so the user can see the status bar snapshot and running app icons without an extra click.

**Owned paths**: `Sources/NotchShelf/AppDelegate.swift`, `Sources/NotchShelf/FloatingLauncherView.swift`, `README.md`

Required behavior:

- When the pointer enters the collapsed or expanded notch launcher hover zone, open the shelf popover directly.
- Opening from hover refreshes the running app list and status bar snapshot, matching the status item and keyboard-open behavior.
- The existing `Notch Shelf` button in the expanded launcher may remain as an explicit open action, but hover itself must be enough to reveal shelf content.
- Do not close the popover immediately when the pointer leaves the hover launcher; the popover should remain usable and keep the existing transient popover dismissal behavior.
- Avoid repeated or jittery popover open calls while the pointer remains inside the hover zone.
- Preserve the notch-safe hover positioning and transparent hover zone.
- Preserve status item left-click direct toggle and the `Control-Option-Command-N` keyboard toggle.
- Do not assign `statusItem.menu`.
- README documents that hovering over the notch/top-center target opens the shelf directly.
- The implementation stays local-only and does not introduce Accessibility prompts, event taps, private status item APIs, or third-party dependencies.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.4 behavior above.
