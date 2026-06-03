# Resource Shelf Design

Date: 2026-06-03

## Summary

Notch Shelf will pivot from a hidden status item viewer into a dynamic macOS resource shelf. The shelf opens from the existing notch hover zone, menu bar CPU readout, or global shortcut and shows live system health, top resource apps, and safe app actions.

The P0 product direction is "Vitals First": show the most useful resource signals at the top, then list the apps that are currently consuming resources, then reserve a compact sensor area for future enhanced data. The first implementation must be useful without administrator privileges or private APIs.

## Goals

- Show live CPU, memory, disk, network, battery, and process usage inside the shelf.
- Refresh dynamically while the shelf is open.
- Surface top ordinary apps with `Limit`, `Restore`, `Pause`, `Resume`, safe `Quit`, and confirmed `Force Quit` actions.
- Offer `Force Quit` only after a normal quit fails or when the user explicitly escalates through confirmation.
- Keep system and critical background processes read-only.
- Reserve interfaces for optional enhanced sensors such as temperature, fans, and GPU without making them P0 blockers.
- Remove the failed hidden status item behavior from the primary experience.

## Non-Goals

- P0 will not clone, reveal, or identify hidden third-party status bar icons.
- P0 will not require an administrator password, privileged helper, private API, or kernel/system extension.
- P0 will not enforce hard CPU, memory, or network limits.
- P0 will not implement full helper installation, uninstall, code signing, or permission flows.
- P0 will not attempt to manage system daemons, login items, agents, or macOS protected processes.

## User Experience

The shelf remains a short-lived utility surface. It should open quickly, be readable at a glance, and avoid behaving like a full Activity Monitor replacement.

The layout is:

1. Header with app name, live update status, refresh, and quit controls.
2. Vitals row for CPU, memory, disk, network, and battery.
3. High-usage app list with CPU, memory, and optional energy/network hints.
4. Safe action controls for ordinary apps.
5. Sensor preview area showing enhanced sensor availability and future helper status.

The first screen should answer two questions:

- "Is my Mac under pressure right now?"
- "Which ordinary app can I safely quit to reduce pressure?"

## Architecture

### `SystemMetricsProvider`

Collects aggregate system metrics on a timer. It owns public, no-admin data collection for:

- CPU usage and load average
- memory used, free, compressed, and pressure when available
- disk free/used for the main volume
- network transmit/receive deltas
- battery level, charging state, and power source

It publishes a single snapshot model so SwiftUI can render stable state without partial updates.

### `ProcessResourceProvider`

Collects top process and app snapshots on a slower timer than system vitals. It should prefer ordinary GUI apps and de-emphasize anonymous helper processes unless they are clearly associated with an app.

The provider records:

- process id
- display name
- bundle identifier when available
- CPU percentage
- memory footprint
- whether the process appears user-actionable
- action eligibility reason when it is not actionable

### `ResourceActionPolicy`

Centralizes safety rules for process actions. It decides whether a process can show:

- no action
- `Limit` / `Restore`
- `Pause` / `Resume`
- `Quit`
- `Force Quit` with confirmation

System processes, root-owned services, launch daemons, login agents, Notch Shelf itself, and unknown critical processes are read-only by default. The policy should favor false negatives over unsafe actions.

### `ResourceActionController`

Performs user actions. It can move eligible same-user apps into or out of macOS background scheduling policy with `taskpolicy`, pause and resume eligible same-user apps with `SIGSTOP`/`SIGCONT`, and send ordinary app termination through `NSRunningApplication.terminate()` when the process maps to a running app. Force Quit stays behind confirmation.

The controller returns explicit outcomes:

- succeeded
- still running
- not eligible
- failed with reason

### `ResourceShelfView`

Replaces the current hidden-status-item-first shelf content with the Vitals First resource layout. It subscribes to providers, shows live snapshots, and keeps action state local enough that a refresh cannot leave stale destructive controls visible.

### `SensorEnhancementProvider`

P0 includes the interface and an unavailable implementation only. It reports optional categories:

- GPU
- temperature
- fans
- extra power and thermal data

The view can render these as "Not enabled" or "Unavailable on this build." Future P1 work may add a helper-backed implementation behind explicit user consent.

## Data Refresh

- Start providers when the shelf opens.
- Stop or reduce refresh when the shelf closes.
- Update system vitals every 1 second while visible.
- Update top process data every 2 to 3 seconds while the app is running.
- Refresh immediately after a process action completes.
- Keep timers on the main actor only for publishing; heavy collection should run off the main actor when needed.

## Error Handling

- Missing metrics render as `Unavailable`, not zero.
- Optional sensor data renders as `Not enabled` until a future helper exists.
- Process action failures show a short reason and preserve the latest process state until the next refresh.
- If a process exits between render and action, report that it is already gone.
- If an app cannot be quit safely, show the reason instead of a disabled mystery button.

## Testing

Core checks should cover:

- resource snapshot formatting
- unavailable metric rendering states
- process action policy for ordinary apps, system processes, Notch Shelf itself, and unknown processes
- top resource app ranking and safety filtering
- force-quit confirmation state

Manual verification should cover:

- opening the shelf from hover and global shortcut
- live vitals changing while the shelf is open
- top resource app rows updating
- quitting a normal test app
- system processes showing no destructive action
- sensor section showing a clear unavailable state

## Migration From Hidden Status Item Work

The hidden status item diagnostics should be removed from the primary shelf flow. Code that exists only to inspect clipped status item windows can be deleted or moved behind an internal diagnostic if it remains useful during development.

The product copy should stop promising hidden status icon recovery. New copy should describe the app as a lightweight resource shelf for quick system health and safe app cleanup.

## P0 Completion Criteria

- The shelf opens from the existing hover zone and global shortcut.
- The first screen uses the Vitals First layout.
- CPU, memory, disk, network, battery, and top resource app data update dynamically.
- Eligible app rows expose real Limit/Restore and Pause/Resume actions, not only Quit controls.
- Ordinary GUI apps can be quit from the shelf.
- Force Quit is gated by confirmation and is not shown for protected processes.
- Sensor data is clearly marked as unavailable or not enabled without blocking the rest of the app.
- `npm test` passes.

## Risks

- CPU and process metrics can be noisy across sampling intervals, so P0 should prefer understandable trends over false precision.
- Some app/helper ownership relationships are ambiguous. P0 should act only on ordinary GUI app processes that map cleanly to `NSRunningApplication`.
- GPU, temperature, and fan data are not reliably available through stable public APIs. P0 treats them as future helper-backed enhancements.
- A resource shelf can become cluttered quickly. P0 should keep the first screen focused and move deeper diagnostics behind collapsed sections.
