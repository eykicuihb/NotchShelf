# Notch Shelf P1/P2 AutoDev Requirements

## Context

Notch Shelf is a macOS accessory app that opens a resource shelf from the notch/top-center area. P0 provides a menu bar CPU readout, a transparent hover zone, a shelf window, live CPU/memory/disk/network/battery metrics, top ordinary app rows, Limit/Restore, Pause/Resume, safe Quit, confirmed Force Quit, optional-sensor placeholders, and local-only behavior.

This repo is an AutoDev target application. It is not AutoDev framework code.

## P1 Scope

### P1.1 Notch-safe resource shelf entry

Problem: on notched MacBook displays, a visible hover launcher can sit too close to the top-center notch and become visually awkward or obscured.

Acceptance:
- The top-center entry point is an invisible hover target, not a persistent pill or expanded button.
- Hovering the notch/top-center target opens the shelf directly.
- Positioning works on screens with and without a notch by using public screen geometry and conservative fallback spacing.
- The shelf window opens below the transparent hot zone so it is not hidden by the notch/menu bar obstruction.
- Resource providers start on launch so the menu bar readout and shelf stay live.
- `npm test` passes.

Suggested owned paths:
- `Sources/NotchShelf/AppDelegate.swift`
- `Sources/NotchShelf/FloatingLauncherView.swift`
- `Sources/NotchShelfCoreChecks/main.swift`
- `README.md`

### P1.2 Resource-state clarity

Problem: live metrics may be temporarily unavailable, first-sample network/CPU deltas can be empty, and optional sensors are intentionally not enabled in P0.

Acceptance:
- CPU and network cards distinguish first-sample unavailable states from real zero values.
- Battery unavailable state is clear on desktops or external power setups.
- Optional GPU/temperature/fan rows say they require a future helper and do not imply broken permissions.
- README documents public data sources and sensor limitations.
- `npm test` passes.

Suggested owned paths:
- `Sources/NotchShelf/ResourceShelfView.swift`
- `Sources/NotchShelf/SystemMetricsProvider.swift`
- `Sources/NotchShelf/SensorEnhancementProvider.swift`
- `README.md`

### P1.3 Thresholds and cleanup ergonomics

Problem: a resource shelf should help the user act quickly when a machine feels slow, without encouraging unsafe process killing.

Acceptance:
- Let users configure local warning thresholds for CPU and memory.
- Allow an ignored-app list so expected heavy apps can be hidden from the top resource app section.
- Preserve clear limited/paused state across app-list refreshes when the pid is still alive.
- Keep Limit/Restore and Pause/Resume disabled for Notch Shelf itself, system processes, root-owned processes, other-user processes, and unknown non-app rows.
- Keep Force Quit behind confirmation.
- Never enable Quit or Force Quit for Notch Shelf itself, system processes, root-owned processes, or unknown non-app rows.
- `npm test` passes.

Suggested owned paths:
- `Sources/NotchShelfCore/ResourceActionPolicy.swift`
- `Sources/NotchShelfCore/ProcessResource.swift`
- `Sources/NotchShelf/ResourceShelfView.swift`
- `README.md`

## P2 Scope

### P2.1 Optional sensor helper

Explore, but do not ship by default, a helper-backed design for GPU, temperature, fan speed, thermal pressure, and richer power data.

Acceptance:
- Document required privileges, installation/uninstallation flow, failure states, and data provenance.
- Keep the helper optional and disabled by default.
- The main app remains useful without the helper.

Status:
- Design documented in `docs/P2-Optional-Sensor-Helper-Design.md`.
- Runtime helper implementation remains intentionally out of scope for the default build.

### P2.2 History and compact mode

Add short local history for CPU/memory/network and a compact glanceable mode.

Acceptance:
- Preferences are local-only.
- Defaults preserve the current P0 behavior.
- Core threshold/filtering behavior remains covered by `NotchShelfCoreChecks` or a successor check target.

Status:
- Short CPU, memory, and network history is kept in memory.
- Compact mode is local-only and disabled by default.
- Core history, threshold, filtering, and hover behavior are covered by `NotchShelfCoreChecks`.

## Verification

AutoDev and humans should use:

```bash
npm test
```

This runs:

```bash
swift build
swift run NotchShelfCoreChecks
./scripts/build-app.sh
```

For manual bundle verification, use:

```bash
npm run package
npm start
```
