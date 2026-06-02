# Notch Shelf P1.3 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS accessory app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Accessibility-backed menu bar discovery.
- Favorites, ignored apps, persistent preferences, or launch-at-login.
- Private status item APIs.
- AutoDev framework changes.

### 1. Keyboard and refresh ergonomics

The current shelf works well when the pointer can reach the notch hover target or the menu bar item, but it has no keyboard-first entry point. The refresh affordances are also split: the app list refresh button does not refresh the status bar snapshot.

Implement only the P1.3 slice for Notch Shelf: add a low-risk keyboard/menu command for opening or toggling the shelf, and make refresh behavior clearer without changing the shelf layout size.

**Owned paths**: `Sources/NotchShelf/AppDelegate.swift`, `Sources/NotchShelf/ShelfView.swift`, `README.md`

Required behavior:

- Add a public-API keyboard/menu command for opening or toggling Notch Shelf. Prefer `Control-Option-Command-N` so it avoids common Spotlight shortcuts.
- The command refreshes the running app list and status bar snapshot before showing the shelf, matching the existing mouse-open behavior.
- If a global hotkey is implemented, use public macOS APIs only, unregister it on termination, and keep failure silent/non-fatal so the app still works through the status item and hover launcher.
- The shelf header refresh button refreshes both the running app list and the status bar snapshot.
- Refresh buttons keep stable icon-sized frames and tooltips so the shelf does not resize or jitter.
- README documents the new keyboard/menu command and keeps the status bar snapshot limitations accurate.
- The implementation stays local-only and does not introduce Accessibility prompts, event taps, private status item APIs, or third-party dependencies.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.3 behavior above.
