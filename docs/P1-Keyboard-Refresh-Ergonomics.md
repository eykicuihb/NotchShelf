# Notch Shelf P1.3 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS accessory app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Favorites, ignored apps, persistent preferences, or launch-at-login.
- Private status item APIs.
- AutoDev framework changes.

### 1. Keyboard and refresh ergonomics

The resource shelf works well when the pointer can reach the notch hover target, but it also needs a keyboard-first entry point. Refresh affordances should update the resource providers without resizing the shelf.

Implement only the P1.3 slice for Notch Shelf: keep a low-risk keyboard command for opening or toggling the shelf, and make refresh behavior clearer without changing the shelf layout size.

**Owned paths**: `Sources/NotchShelf/AppDelegate.swift`, `Sources/NotchShelf/ResourceShelfView.swift`, `README.md`

Required behavior:

- Keep a public-API keyboard/menu command for opening or toggling Notch Shelf. Prefer `Control-Option-Command-N` so it avoids common Spotlight shortcuts.
- The command starts or refreshes system/process resource providers before showing the shelf, matching the hover-open behavior.
- If a global hotkey is implemented, use public macOS APIs only, unregister it on termination, remove any installed event handler on termination, and keep failure silent/non-fatal so the app still works through the hover zone.
- If Carbon hotkey APIs are used, pass the delegate through `Unmanaged.passUnretained(self).toOpaque()` and recover it with `Unmanaged<AppDelegate>.fromOpaque(...).takeUnretainedValue()` instead of unsafe class bitcasts.
- If Carbon hotkey APIs are used, install the hotkey event handler on a concrete non-nil event target and register the hotkey with the same concrete target, such as `GetApplicationEventTarget()` or `GetEventDispatcherTarget()`.
- The shelf header refresh button refreshes system metrics, process resource rows, and optional sensor state.
- Refresh buttons keep stable icon-sized frames and tooltips so the shelf does not resize or jitter.
- README documents the keyboard command and resource data limitations.
- The implementation stays local-only and does not introduce Accessibility prompts, event taps, private status item APIs, or third-party dependencies.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.3 behavior above.
