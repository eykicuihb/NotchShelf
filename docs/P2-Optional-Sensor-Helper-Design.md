# P2 Optional Sensor Helper Design

## Goal

NotchShelf should stay useful as a no-permission resource shelf while allowing a future, explicitly enabled helper to add GPU, temperature, fan, richer thermal, and richer power readings.

The helper is optional. It is disabled by default. The main app must continue to build, launch, and show CPU, memory, disk, network, battery, top apps, and safe app controls without the helper.

## Non-Goals

- Do not enable private or privileged sensor collection in the default app.
- Do not request administrator credentials on first launch.
- Do not collect telemetry or send sensor data over the network.
- Do not hide the source or freshness of helper-provided values.
- Do not make GPU, temperature, or fan values look available when the helper is disabled or stale.

## Architecture

The design has three layers:

1. Main app
   - Owns the shelf UI, status item, local preferences, and current public resource metrics.
   - Shows optional sensor values only when a helper snapshot is fresh and trusted.
   - Falls back to the existing "Not enabled" state otherwise.

2. Helper client
   - Lives inside the main app target as a small adapter.
   - Talks to the helper over XPC or a local Unix domain socket.
   - Validates helper identity, schema version, timestamp, and value units before updating UI state.

3. Optional helper
   - Installed only after explicit user consent.
   - Runs as the current user when possible.
   - Uses a privileged helper only for data sources that truly require elevated rights.
   - Reports data provenance for every reading.

## Data Model

Each helper snapshot should include:

```json
{
  "schemaVersion": 1,
  "capturedAt": "2026-06-04T12:00:00Z",
  "source": "powermetrics",
  "freshnessSeconds": 1.0,
  "gpu": {
    "utilizationPercent": 42.0,
    "source": "powermetrics",
    "confidence": "best-effort"
  },
  "thermal": {
    "state": "nominal",
    "cpuTemperatureCelsius": 58.4,
    "source": "helper"
  },
  "fans": [
    {
      "name": "Fan 0",
      "rpm": 2310,
      "source": "helper"
    }
  ],
  "power": {
    "adapterWatts": 68.0,
    "batteryWatts": -4.2,
    "source": "iokit"
  }
}
```

The UI must treat missing fields as unavailable, not zero.

## Data Provenance

Allowed future sources:

- Public app-side data
  - `ProcessInfo.thermalState` for coarse thermal pressure.
  - IOKit power-source APIs for battery level and charging state.
  - Existing host/network/process APIs already used by NotchShelf.

- Helper-side data
  - `powermetrics` output where the user explicitly accepts the admin or privileged-helper requirement.
  - Hardware sensor providers only when their API stability, license, permission model, and signing story are documented.

Rejected for default builds:

- Undocumented menu bar APIs.
- Private API paths that would make the app brittle or unsuitable for broad distribution.
- Screen capture as a substitute for real sensor data.
- Values scraped from unrelated apps.

## Permissions

Default main app:

- No Accessibility permission.
- No Screen and System Audio Recording permission.
- No administrator password.
- No network access.

User-level helper:

- Can run as a LaunchAgent under the current user.
- Should not require admin rights.
- Can expose only values available to the current user.

Privileged helper:

- Must be opt-in and disabled by default.
- Must be code-signed and installed through a standard privileged-helper flow such as `SMJobBless` or a future supported equivalent.
- Must show the exact reason for privilege escalation before install.
- Must support uninstall and stop flows.

## Install Flow

1. User opens Optional Sensors.
2. App shows the helper status, data categories, required permissions, and data sources.
3. User chooses Enable Helper.
4. App verifies code signature and helper version.
5. App installs either:
   - A user LaunchAgent for non-privileged sources, or
   - A privileged helper only after explicit admin approval.
6. App starts the helper.
7. App waits for the first fresh snapshot.
8. UI switches from "Not enabled" to live helper values only after validation succeeds.

## Uninstall Flow

1. User chooses Disable Helper.
2. App stops the helper.
3. App removes the LaunchAgent or privileged helper registration.
4. App deletes helper preferences and cached helper state.
5. UI returns to "Not enabled."
6. App keeps core metrics running.

## Failure States

The UI should distinguish these states:

- Disabled: user has not enabled the helper.
- Installing: helper setup is in progress.
- Permission required: admin approval or helper permission is missing.
- Permission denied: user declined or macOS blocked the helper.
- Helper unavailable: process is not running or cannot be reached.
- Source unavailable: helper is running but a specific data source is unsupported on this Mac.
- Stale data: last snapshot is older than the freshness threshold.
- Schema mismatch: helper and app versions are incompatible.
- Signature mismatch: helper identity cannot be trusted.
- Parse error: helper output could not be decoded.

None of these states should block CPU, memory, disk, network, battery, or app controls.

## Security Boundary

- The main app never executes arbitrary commands from user input.
- Helper messages are read-only sensor snapshots.
- The helper does not accept process-control commands.
- Local transport must authenticate the helper identity where possible.
- Helper logs should avoid sensitive paths and command lines.
- No network listener is allowed.

## UX Requirements

- Optional Sensors stays collapsed by default.
- When disabled, rows say "Not enabled" rather than "Unavailable" or "Permission missing."
- When enabled, each row should show value, source, and freshness in compact form.
- Stale or failed readings should degrade per row; one failed sensor should not hide all helper data.
- The user can disable the helper without quitting NotchShelf.

## Acceptance Criteria

- Main app remains useful and passes `npm test` without the helper.
- Helper is disabled by default.
- Required privileges, install flow, uninstall flow, failure states, and data provenance are documented.
- UI text does not imply GPU, temperature, or fan data exists until a fresh helper snapshot is validated.
- Future implementation can add a helper client without changing the P0 public-resource path.
