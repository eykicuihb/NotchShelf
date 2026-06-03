# Notch Shelf P1.2 Focused Requirement

## Context

Notch Shelf is a Swift Package macOS accessory app. This document is a single-wave AutoDev input and must produce exactly one implementation task.

## Hard Scope Boundary

This wave must not implement or refactor these later requirements:

- Keyboard shortcuts or menu commands.
- Favorites, ignored apps, persistent preferences, or launch-at-login.
- Private status item APIs.
- Optional helper installation.
- Any AutoDev framework change.

### 1. Resource-state clarity

The resource shelf can show temporarily unavailable values on first sample or on hardware that does not expose a metric. This should feel intentional, not broken.

Implement only the P1.2 slice for Notch Shelf: make unavailable resource states explicit while preserving the no-permission P0 model.

**Owned paths**: `Sources/NotchShelf/ResourceShelfView.swift`, `Sources/NotchShelf/SystemMetricsProvider.swift`, `Sources/NotchShelf/SensorEnhancementProvider.swift`, `Sources/NotchShelfCoreChecks/main.swift`, `README.md`

Required behavior:

- First-sample CPU and network states distinguish "waiting for next sample" from real zero usage.
- Battery state is clear when no battery data is available.
- Optional GPU, temperature, and fan rows explain that a future helper is required.
- Refresh updates system metrics, process rows, and optional sensor state.
- README documents that P0 does not need Screen & System Audio Recording, Accessibility, admin rights, or private APIs.
- The implementation stays local-only and does not introduce new permissions.

## Acceptance

Run this command from the repository root:

```bash
npm test
```

The wave is complete only when the command passes and the final diff is limited to the P1.2 behavior above.
