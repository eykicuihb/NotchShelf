# Notch Shelf

Notch Shelf is a small macOS resource shelf that appears from the notch/top-center area and shows live system health at a glance.

The product originally explored hidden menu bar status item recovery. That path is now explicitly out of the primary P0 experience: macOS does not provide a stable public API to enumerate or clone hidden third-party `NSStatusItem` icons, app names, or dynamic state. The current P0 is a resource shelf:

- an invisible notch-position hover zone that opens the shelf when the pointer moves over it
- a menu bar CPU readout fallback that opens the shelf when clicked
- a notch-adjacent shelf window
- live CPU, memory, disk, network, and battery metrics
- top ordinary apps with Limit, Restore, Pause, Resume, safe Quit, and confirmed Force Quit controls
- a reserved optional-sensor section for future GPU, temperature, and fan data
- a global keyboard shortcut to toggle the shelf
- local-only behavior with no network dependency

## Run

For normal local use, build once and run the signed app bundle:

```bash
npm run package
npm start
```

`npm start` closes any stale `NotchShelf` process and opens the existing `dist/NotchShelf.app` without rebuilding it.

For development after code changes, use `npm run dev` to rebuild, sign, and open the app bundle. The bundle uses the stable `dev.autodev.notchshelf` identity.

The build script signs with `CODESIGN_IDENTITY` when that environment variable is set. Without a local Apple Development certificate it falls back to ad-hoc signing; that is enough for local launch.

The app runs as a macOS accessory app with a small menu bar CPU readout plus an invisible hover target at the top center of the screen. Move the pointer over the notch/top-center area to open the shelf window directly, or click the menu bar readout. There is no persistent pill or expanded hover button on top of the screen.

On MacBook displays with a notch, the transparent hot zone is wider and reaches below the notch/menu bar obstruction, so hovering near the built-in notch can trigger the shelf. On non-notched displays, the app keeps a small conservative top-center hot zone.

**Keyboard shortcut**: Press `Control-Option-Command-N` to toggle the shelf from anywhere. If another app has registered the same shortcut, Notch Shelf's registration may fail silently; the shelf still works through the hover zone.

## Resource Data

P0 uses public, local macOS data sources:

- CPU: aggregate host CPU ticks sampled once per second.
- Memory: host VM statistics and physical memory.
- Disk: root volume total and available capacity.
- Network: interface byte deltas excluding loopback interfaces.
- Battery: IOKit power source data when available.
- Top apps: `/bin/ps` samples grouped by `.app` bundle path and joined to `NSWorkspace.shared.runningApplications`.
- Limit/Restore: macOS `taskpolicy` background scheduling policy for same-user eligible apps.
- Pause/Resume: `SIGSTOP` and `SIGCONT` for same-user eligible apps.

The shelf shows ordinary GUI/accessory apps only. System processes, root-owned processes, non-app daemons, apps owned by another user, and Notch Shelf itself are kept read-only or hidden from the primary app list. Force Quit is always behind a confirmation dialog.

GPU, temperature, fan speed, and richer sensor data are reserved behind a future optional helper. P0 does not request admin rights and does not use private sensor APIs.

For compile-only development, you can still run the executable directly from SwiftPM:

```bash
swift run NotchShelf
```

## Verify

```bash
swift build
swift run NotchShelfCoreChecks
```

`swift test` is intentionally not the default check in this prototype because the current machine only has Xcode Command Line Tools selected, and that environment does not expose Apple's test frameworks reliably. The core check executable keeps P0 logic verifiable until this repo grows a full Xcode project or CI toolchain.

## Product Boundary

This repository is an independent target application. It can be developed through AutoDev as a generic target repo, but it is not AutoDev framework code.

P0 intentionally avoids Accessibility permissions, Screen & System Audio Recording permission, admin helpers, and private APIs.

P0 does not expose hidden status items that macOS has already clipped or moved behind the notch. Showing and controlling hidden third-party status items requires a different design using Accessibility, app-specific adapters, or private APIs with explicit tradeoffs.
