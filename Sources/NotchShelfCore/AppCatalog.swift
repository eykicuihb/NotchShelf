import Foundation

public struct AppCatalog: Sendable {
    public var ignoredBundleIdentifiers: Set<String>

    public init(ignoredBundleIdentifiers: Set<String> = []) {
        self.ignoredBundleIdentifiers = ignoredBundleIdentifiers
    }

    public func shelfApps(from snapshots: [RunningAppSnapshot]) -> [ShelfApp] {
        var seen = Set<String>()

        let candidates = snapshots.compactMap { snapshot -> ShelfApp? in
            let name = snapshot.localizedName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }

            if let bundleIdentifier = snapshot.bundleIdentifier,
               ignoredBundleIdentifiers.contains(bundleIdentifier) {
                return nil
            }

            guard snapshot.activationKind == .regular || snapshot.activationKind == .accessory else {
                return nil
            }

            let stableID = snapshot.bundleIdentifier ?? "\(name)-\(snapshot.processIdentifier)"
            guard !seen.contains(stableID) else { return nil }
            seen.insert(stableID)

            return ShelfApp(
                id: stableID,
                processIdentifier: snapshot.processIdentifier,
                displayName: name,
                bundleIdentifier: snapshot.bundleIdentifier,
                bundlePath: snapshot.bundlePath,
                activationKind: snapshot.activationKind,
                isActive: snapshot.isActive
            )
        }

        return candidates.sorted { lhs, rhs in
            if lhs.isActive != rhs.isActive {
                return lhs.isActive && !rhs.isActive
            }
            if lhs.activationKind != rhs.activationKind {
                return lhs.activationKind == .accessory
            }
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }
    }
}
