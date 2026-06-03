# P1.5 Built-In Notch Hover Hot Zone

## Problem

On external displays, hovering the top-center zone opens the shelf. On a built-in MacBook display with a notch, hovering at the notch area may not open the shelf if the hover window is only a small top-center strip and sits inside the menu bar/notch obstruction.

The previous hover-open behavior is correct once the pointer reaches the hot zone. The failing part is the hit target geometry on notched built-in displays.

## Scope

Implement only the built-in notch hover hot-zone fix for Notch Shelf.

Owned paths:

- `Sources/NotchShelf/AppDelegate.swift`
- `Sources/NotchShelf/FloatingLauncherView.swift`
- `Sources/NotchShelfCoreChecks/main.swift`
- `README.md`

## Acceptance Criteria

- The floating entry point uses a hoverable transparent hot zone that extends below the top menu bar/notch obstruction when a top obstruction is present.
- Hovering the built-in notch/top-center area can trigger the existing hover-open path without requiring a click.
- The app does not render a visible collapsed pill or expanded hover controls.
- External displays without a notch keep a small unobtrusive top-center hover target.
- Repeated hover events do not spam shelf-open calls while the pointer remains inside the hot zone.
- The `Control-Option-Command-N` shortcut keeps working.
- The implementation uses public AppKit/SwiftUI APIs only.
- `npm test` passes.

## Notes

This opens the resource shelf. It does not expose macOS-hidden status items or request screen capture permissions.
