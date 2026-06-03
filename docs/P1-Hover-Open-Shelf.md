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

The notch-position entry point should not leave a visible capsule or require a second click. Hovering the notch/top-center zone should reveal the live resource shelf directly.

Implement only the P1.4 slice for Notch Shelf: hovering the notch/top-center zone opens the shelf popover directly without a visible launcher pill or extra click.

**Owned paths**: `Sources/NotchShelf/AppDelegate.swift`, `Sources/NotchShelf/FloatingLauncherView.swift`, `README.md`

Required behavior:

- When the pointer enters the transparent notch/top-center hover zone, open the shelf popover directly.
- Opening from hover starts or refreshes system and process resource providers, matching the keyboard-open behavior.
- Do not render a persistent top-screen pill or expanded hover button.
- Do not close the popover immediately when the pointer leaves the hover zone; the popover should remain usable and keep the existing transient popover dismissal behavior.
- Avoid repeated or jittery popover open calls while the pointer remains inside the hover zone.
- Preserve the notch-safe transparent hover zone.
- Preserve the `Control-Option-Command-N` keyboard toggle.
- Do not assign `statusItem.menu`.
- README documents that hovering over the notch/top-center target opens the resource shelf directly.
- The implementation stays local-only and does not introduce Accessibility prompts, event taps, private status item APIs, or third-party dependencies.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.4 behavior above.
