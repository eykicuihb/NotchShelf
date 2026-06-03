# Notch Shelf P0 PRD

## Problem

On macOS, users often want quick resource awareness without opening a full dashboard. When the machine feels slow or hot, the most useful first question is: which system resource is under pressure, and which ordinary apps can be quit safely?

## Goal

Deliver a small notch/top-center shelf that shows live system resource health and lightweight app-level controls without relying on private macOS APIs or admin helpers.

## Non-Goals

- Do not use private APIs.
- Do not claim to enumerate or clone hidden third-party `NSStatusItem` icons.
- Do not require Accessibility, Screen & System Audio Recording, or admin permissions in P0.
- Do not collect network data or send telemetry.
- Do not expose Force Quit without confirmation.
- Do not modify AutoDev core.

## P0 Scope

1. Add an invisible notch-position hover zone that opens the shelf when the pointer moves over the top-center hot zone.
2. Open a notch-adjacent popover from the hover zone or global shortcut.
3. Show live CPU, memory, disk, network, and battery metrics.
4. Show high-usage ordinary apps, with helper processes grouped by `.app` bundle when possible.
5. Allow safe Quit for eligible ordinary GUI/accessory apps.
6. Require confirmation before Force Quit.
7. Keep GPU, temperature, fan, and richer sensor data as unavailable optional enhancements for a future helper.
8. Keep the app local-only and network-free.

## Acceptance Criteria

- `swift build` passes.
- `swift run NotchShelfCoreChecks` passes.
- `npm run package && npm start` starts the signed menu bar app bundle without a Dock icon.
- Opening `dist/NotchShelf.app` starts a normal accessory app bundle.
- Hovering the notch-position zone opens the shelf without permanently occupying screen space.
- The shelf shows live resource cards for CPU, memory, disk, network, and battery.
- High-usage ordinary apps appear with CPU and memory figures.
- Quit is disabled for protected/system/non-app/self rows.
- Force Quit requires confirmation before calling `forceTerminate()`.
- Optional sensors clearly show that enhanced GPU/temperature/fan data is not enabled in P0.

## Risks

- CPU/memory aggregation by `.app` bundle path is best-effort; some helper processes may not sit under a visible app bundle.
- IOKit battery data may be unavailable on desktops or external power configurations.
- Network counters are aggregate interface deltas, not per-process traffic.
- Sensor data needs a future helper or explicit integration; P0 should not pretend this data is available.

## P1 Ideas

- Optional helper for GPU, temperature, fan, and richer power/thermal data.
- User-managed app ignore list.
- Launch-at-login support.
- Per-app resource history.
- Compact mode and alert thresholds.
