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

print("NotchShelfCoreChecks passed")
