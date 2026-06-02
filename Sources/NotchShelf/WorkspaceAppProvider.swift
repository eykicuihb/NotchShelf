import AppKit
import Combine
import NotchShelfCore

@MainActor
final class WorkspaceAppProvider: ObservableObject {
    @Published private(set) var apps: [DisplayApp] = []

    private let catalog = AppCatalog(
        ignoredBundleIdentifiers: [
            Bundle.main.bundleIdentifier
        ].compactMap { $0 }.reduce(into: Set<String>()) { $0.insert($1) }
    )

    init() {
        refresh()
    }

    func refresh() {
        let runningApplications = NSWorkspace.shared.runningApplications
        let snapshots = runningApplications.map { application in
            RunningAppSnapshot(
                processIdentifier: application.processIdentifier,
                localizedName: application.localizedName ?? "",
                bundleIdentifier: application.bundleIdentifier,
                bundlePath: application.bundleURL?.path,
                activationKind: application.activationPolicy.snapshotKind,
                isActive: application.isActive
            )
        }

        apps = catalog.shelfApps(from: snapshots).map { shelfApp in
            let runningApplication = NSRunningApplication(processIdentifier: shelfApp.processIdentifier)
            let icon = runningApplication?.icon
                ?? shelfApp.bundlePath.map { NSWorkspace.shared.icon(forFile: $0) }
                ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil)
                ?? NSImage()

            return DisplayApp(app: shelfApp, icon: icon)
        }
    }

    func activate(processIdentifier: Int32) {
        guard let application = NSRunningApplication(processIdentifier: processIdentifier) else { return }
        application.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
    }
}

struct DisplayApp: Identifiable {
    let app: ShelfApp
    let icon: NSImage

    var id: String { app.id }
}

private extension NSApplication.ActivationPolicy {
    var snapshotKind: RunningAppSnapshot.ActivationKind {
        switch self {
        case .regular:
            return .regular
        case .accessory:
            return .accessory
        case .prohibited:
            return .prohibited
        @unknown default:
            return .unknown
        }
    }
}
