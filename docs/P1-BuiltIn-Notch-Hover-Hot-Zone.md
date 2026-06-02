# P1.5 Built-In Notch Hover Hot Zone

## Problem

On external displays, hovering the top-center launcher opens the shelf. On a built-in MacBook display with a notch, hovering at the notch area may not open the shelf because the collapsed launcher window is only a small top-center strip and can sit inside the menu bar/notch obstruction.

The previous hover-open behavior is correct once the pointer reaches the launcher. The failing part is the collapsed hit target geometry on notched built-in displays.

## Scope

Implement only the built-in notch hover hot-zone fix for Notch Shelf.

Owned paths:

- `Sources/NotchShelf/AppDelegate.swift`
- `Sources/NotchShelf/FloatingLauncherView.swift`
- `Sources/NotchShelfCoreChecks/main.swift`
- `README.md`

## Acceptance Criteria

- The collapsed floating launcher uses a hoverable transparent hot zone that extends below the top menu bar/notch obstruction when a top obstruction is present.
- Hovering the built-in notch/top-center area can trigger the existing hover-open path without requiring a click.
- The visible collapsed pill and expanded controls remain below the notch/menu bar obstruction instead of being hidden behind it.
- External displays without a notch keep a small unobtrusive top-center hover target.
- Repeated hover events do not spam shelf-open calls while the pointer remains inside the hot zone.
- The status item left-click toggle and `Control-Option-Command-N` shortcut keep working.
- The implementation uses public AppKit/SwiftUI APIs only.
- `npm test` passes.

## Notes

This does not expose macOS-hidden status items. The shelf still shows the visible menu bar snapshot plus running app icons.
