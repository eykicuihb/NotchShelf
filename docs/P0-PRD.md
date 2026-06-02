# Notch Shelf P0 PRD

## Problem

On macOS, many menu bar extras disappear when the active app has long menus, when the right-side status area is crowded, or when a MacBook notch splits the menu bar. Users lose access to important background apps without a native overflow drawer.

## Goal

Deliver a small menu bar utility that provides a second access surface for crowded menu bar apps without relying on private macOS APIs.

## Non-Goals

- Do not use private APIs.
- Do not claim to enumerate every hidden `NSStatusItem`.
- Do not require Accessibility permissions in P0.
- Do not claim a screenshot of the visible menu bar can reveal status items already clipped by macOS.
- Do not modify AutoDev core.

## P0 Scope

1. Add one Notch Shelf menu bar status item.
2. Add a notch-position hover launcher that remains collapsed until the pointer moves over the top-center hot zone.
3. Open a notch-adjacent popover from either entry point.
4. Show a live snapshot of the visible right-side status bar region.
5. List running app candidates with icon and name.
6. Activate an app when its icon is clicked.
7. Allow users to refresh and quit the utility.
8. Keep the app local-only and network-free.

## Acceptance Criteria

- `swift build` passes.
- `swift run NotchShelfCoreChecks` passes.
- `swift run NotchShelf` starts a menu bar app without a Dock icon.
- Opening `dist/NotchShelf.app` starts a normal accessory app bundle.
- Hovering the notch-position launcher expands it without permanently occupying screen space.
- Clicking the Notch Shelf menu bar item or expanded hover launcher opens a shelf popover.
- The shelf shows a live snapshot of currently visible status bar pixels when screen capture is available.
- The shelf shows running app icons and names.
- Clicking a listed app activates it when macOS allows activation.

## Risks

- macOS public APIs do not expose a complete list of hidden menu bar extras.
- Screenshot-based mirroring may require Screen & System Audio Recording permission and cannot show status items that are not currently visible on screen.
- Running apps are only a proxy for possible status bar apps.
- Some background helpers expose no useful app icon or cannot be activated.

## P1 Ideas

- User-managed favorites and ignored apps.
- Global hotkey.
- Optional Accessibility permission flow for richer detection.
- App-specific adapters for common menu bar utilities.
- `.app` bundle and launch-at-login support.
