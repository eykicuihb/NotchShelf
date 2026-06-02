import CoreGraphics
import Foundation
import NotchShelfCore

@discardableResult
func check(_ condition: @autoclosure () -> Bool, _ message: String) -> Bool {
    if condition() {
        return true
    }

    FileHandle.standardError.write(Data("Check failed: \(message)\n".utf8))
    exit(1)
}

let catalog = AppCatalog(ignoredBundleIdentifiers: ["dev.example.ignore"])

let apps = catalog.shelfApps(from: [
    RunningAppSnapshot(
        processIdentifier: 100,
        localizedName: "Finder",
        bundleIdentifier: "com.apple.finder",
        bundlePath: "/System/Library/CoreServices/Finder.app",
        activationKind: .regular,
        isActive: false
    ),
    RunningAppSnapshot(
        processIdentifier: 101,
        localizedName: "Menu Utility",
        bundleIdentifier: "dev.example.menu",
        bundlePath: "/Applications/Menu Utility.app",
        activationKind: .accessory,
        isActive: true
    ),
    RunningAppSnapshot(
        processIdentifier: 102,
        localizedName: "Daemon",
        bundleIdentifier: "dev.example.daemon",
        bundlePath: nil,
        activationKind: .prohibited,
        isActive: false
    ),
    RunningAppSnapshot(
        processIdentifier: 103,
        localizedName: "Ignored",
        bundleIdentifier: "dev.example.ignore",
        bundlePath: "/Applications/Ignored.app",
        activationKind: .regular,
        isActive: false
    ),
    RunningAppSnapshot(
        processIdentifier: 104,
        localizedName: "Duplicate Helper",
        bundleIdentifier: "dev.example.menu",
        bundlePath: "/Applications/Menu Utility.app",
        activationKind: .accessory,
        isActive: false
    )
])

check(apps.map(\.displayName) == ["Menu Utility", "Finder"], "catalog should filter, deduplicate, and sort P0 shelf apps")
check(apps[0].isActive, "active app should be preserved")
check(apps[0].activationKind == .accessory, "accessory app kind should be preserved")

let externalCollapsedSize = FloatingLauncherLayout.collapsedWindowSize(topObstructionHeight: 0)
check(externalCollapsedSize.width == 92, "external collapsed launcher should stay narrow")
check(externalCollapsedSize.height == 14, "external collapsed launcher should stay short")

let notchedTopObstruction: CGFloat = 28
let notchedCollapsedSize = FloatingLauncherLayout.collapsedWindowSize(
    topObstructionHeight: notchedTopObstruction
)
check(notchedCollapsedSize.width == 176, "notched collapsed launcher should cover the notch-width hot zone")
check(
    notchedCollapsedSize.height == 82,
    "notched collapsed launcher should extend below the top obstruction"
)

let expandedSize = FloatingLauncherLayout.expandedWindowSize(topObstructionHeight: notchedTopObstruction)
check(expandedSize.width == 176, "expanded launcher width should match the visible control width")
check(expandedSize.height == 106, "expanded launcher should keep controls below the obstruction")

let clippedObstruction = FloatingLauncherLayout.topObstructionHeight(frameMaxY: 900, visibleFrameMaxY: 940)
check(clippedObstruction == 0, "top obstruction should never be negative")

print("NotchShelfCoreChecks passed")
