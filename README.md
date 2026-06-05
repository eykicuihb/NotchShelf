# NotchShelf

NotchShelf is a small macOS accessory app that turns the notch or top-center menu bar area into a lightweight resource shelf.

It gives you a quick view of system health and a few careful app controls without a Dock icon, network dependency, admin helper, or private macOS APIs.

## Features

- Hover the notch or top-center screen area to open the shelf.
- Click the menu bar metric to open the shelf.
- Toggle from anywhere with `Control-Option-Command-N`.
- Show live CPU, memory, disk, network, and battery cards.
- Show local Codex quota remaining when the Codex app-server is available.
- Highlight CPU and memory cards when they cross local warning thresholds.
- Show a short CPU and memory trend from recent local samples.
- Choose what the menu bar metric displays: Memory, CPU, Disk, Network, or Battery.
- Show top ordinary user apps with CPU and memory usage.
- Ignore expected-heavy apps from the top resource app list.
- Use compact shelf mode for a shorter app list and fewer secondary rows.
- Limit and restore eligible apps with macOS background scheduling policy.
- Pause and resume eligible same-user apps.
- Quit apps safely, with Force Quit behind a confirmation dialog.
- Close the shelf with the `x` button or by clicking outside the shelf.
- Stay local-only for resource data, with no telemetry. The optional Codex quota card delegates to the local Codex app-server.

## Name

The project name is **NotchShelf**.

The name is intentionally literal: it is a shelf that appears from the MacBook notch or the top-center menu bar area.

## Screens

NotchShelf runs as a macOS accessory app:

- A compact menu bar metric stays visible.
- A transparent top-center hot zone opens the shelf on hover.
- The shelf appears near the notch and shows live resource data plus app controls.

## Requirements

- macOS 13 or newer
- Swift Package Manager
- Xcode Command Line Tools or Xcode
- Node.js and npm, used only for convenience scripts
- Codex Desktop or Codex CLI, optional and only used for the Codex quota card

## Install And Run

Clone the repository:

```bash
git clone https://github.com/eykicuihb/NotchShelf.git
cd NotchShelf
```

Build and package the app bundle:

```bash
npm run package
```

Open the packaged app:

```bash
npm start
```

For development after code changes, rebuild and reopen in one step:

```bash
npm run dev
```

The app bundle is written to:

```text
dist/NotchShelf.app
```

The build script signs with `CODESIGN_IDENTITY` when that environment variable is set. Without a local Apple Development certificate, it falls back to ad-hoc signing, which is enough for local development.

## Usage

Move the pointer over the notch or top-center menu bar area to open the shelf.

You can also:

- Click the menu bar metric.
- Press `Control-Option-Command-N`.
- Click outside the shelf to close it.

To choose the menu bar metric, open the shelf and use the menu bar metric picker in the header. The selected value is saved in `UserDefaults`. If no setting exists, NotchShelf defaults to memory usage.

Open Cleanup Settings to tune CPU and memory warning thresholds, toggle compact shelf mode, or clear the ignored-app list. Click the eye-slash button on a top app row to hide expected-heavy apps from the cleanup list.

## Resource Data

NotchShelf uses public, local macOS data sources:

- CPU: aggregate host CPU ticks sampled once per second.
- Memory: host VM statistics using an Activity Monitor-style used-memory value, based on anonymous/app memory plus wired memory and excluding file-backed cache.
- Disk: root volume total and available capacity.
- Network: aggregate interface byte deltas excluding loopback interfaces.
- Battery: IOKit power source data when available.
- Codex usage: `account/rateLimits/read` from the local Codex app-server protocol by running `codex app-server --listen stdio://`; NotchShelf does not read Codex auth files or display raw protocol output.
- Top apps: `/bin/ps` samples grouped by `.app` bundle path and joined to `NSWorkspace.shared.runningApplications`.
- Warning thresholds, ignored apps, compact mode, and menu bar metric choice are local `UserDefaults` preferences.
- Short CPU, memory, and network trends are kept in memory only.
- Limit/Restore: macOS `taskpolicy` background scheduling policy for eligible same-user apps.
- Pause/Resume: `SIGSTOP` and `SIGCONT` for eligible same-user apps.

The shelf focuses on ordinary GUI/accessory apps. System processes, root-owned processes, non-app daemons, apps owned by another user, and NotchShelf itself are kept read-only or hidden from the primary app list.

## Permissions And Boundaries

P0 intentionally avoids:

- Accessibility permission
- Screen and System Audio Recording permission
- Admin helpers
- Private menu bar APIs
- Telemetry

NotchShelf does not enumerate or clone hidden third-party `NSStatusItem` icons. macOS does not expose a stable public API for recovering clipped menu bar item names, icons, or dynamic state. This app is now focused on resource awareness and lightweight controls.

GPU, temperature, fan speed, and richer sensor data are reserved for a future optional helper.

## Verify

Run the full local check:

```bash
npm test
```

That wraps:

```bash
swift build
swift run NotchShelfCoreChecks
npm run package
```

`swift test` is not the default check yet because this prototype currently uses a small executable check target instead of XCTest.

## Development

Useful scripts:

```bash
npm run build    # swift build
npm run check    # swift build && swift run NotchShelfCoreChecks
npm run package  # build dist/NotchShelf.app
npm start        # open existing dist/NotchShelf.app
npm run dev      # rebuild package and open it
npm test         # run checks and package
```

Project layout:

```text
Sources/NotchShelf/             AppKit and SwiftUI macOS app
Sources/NotchShelfCore/         Core formatting, policy, and resource models
Sources/NotchShelfCoreChecks/   Executable checks for core behavior
packaging/Info.plist            Accessory app bundle metadata
scripts/                        Build and launch helpers
docs/                           Product notes and implementation requirements
```

Optional sensor helper design lives in `docs/P2-Optional-Sensor-Helper-Design.md`. The helper is not enabled by default, and the app remains useful without it.

## Roadmap

- Optional helper implementation for GPU, temperature, fan, and richer power/thermal data.
- Launch-at-login support.
- Per-app resource history.
- Desktop notifications for sustained local warning thresholds.
- CI once the repository has a stable hosted workflow.

## Contributing

Issues and pull requests are welcome.

Please keep changes aligned with the current product boundary:

- Prefer public macOS APIs.
- Keep the app local-only unless a feature explicitly needs network behavior.
- Run `npm test` before opening a pull request.
- Document user-facing behavior changes.

## License

MIT. See [LICENSE](LICENSE).
