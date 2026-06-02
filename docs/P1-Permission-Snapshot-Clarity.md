# Notch Shelf P1.2 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS accessory app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Keyboard shortcuts or menu commands.
- Accessibility-backed menu bar discovery.
- Favorites, ignored apps, persistent preferences, or launch-at-login.
- Private status item APIs.
- Any AutoDev framework change.

### 1. Permission and snapshot clarity

The current status bar snapshot strip can fail silently or ambiguously when macOS Screen & System Audio Recording permission is missing, when capture has not completed yet, or when a previous snapshot exists but a refresh fails.

Implement only the P1.2 slice for Notch Shelf: make the snapshot state explicit and actionable while preserving the current local-only visible-pixel snapshot behavior.

**Owned paths**: `Sources/NotchShelf/MenuBarSnapshotProvider.swift`, `Sources/NotchShelf/ShelfView.swift`, `Sources/NotchShelfCoreChecks/main.swift`, `README.md`

Required behavior:

- The snapshot section distinguishes waiting, captured, and unavailable states with concise user-facing text.
- When screen capture is unavailable, the UI gives an actionable hint to enable Screen & System Audio Recording permission for Notch Shelf in macOS Settings.
- A successful capture clears the unavailable state and shows the latest visible menu bar snapshot.
- A failed refresh must not misleadingly claim that hidden or clipped menu bar items can be shown.
- README explains the permission expectation and continues to say the snapshot mirrors only visible menu bar pixels.
- The implementation stays local-only and does not introduce Accessibility prompts or private menu bar APIs.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.2 behavior above.
