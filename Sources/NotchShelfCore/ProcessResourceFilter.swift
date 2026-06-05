import Foundation

public struct ProcessResourceFilter: Equatable, Sendable {
    public let ignoredAppKeys: Set<String>

    public init(ignoredAppKeys: Set<String>) {
        self.ignoredAppKeys = Set(ignoredAppKeys.map(Self.normalizeKey).filter { !$0.isEmpty })
    }

    public func visible(from snapshots: [ProcessResourceSnapshot], limit: Int) -> [ProcessResourceSnapshot] {
        ProcessResourceSnapshot.rankedUsage(
            from: snapshots.filter { !isIgnored($0) },
            limit: limit
        )
    }

    public func isIgnored(_ snapshot: ProcessResourceSnapshot) -> Bool {
        !ignoredAppKeys.isDisjoint(with: snapshot.ignoreKeys)
    }

    public static func normalizeKey(_ key: String) -> String {
        key.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

public enum IgnoredAppPreference {
    public static let storageKey = "notchShelf.ignoredAppKeys"

    public static func decode(_ rawValue: String) -> Set<String> {
        guard let data = rawValue.data(using: .utf8),
              let values = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }

        return Set(values.map(ProcessResourceFilter.normalizeKey).filter { !$0.isEmpty })
    }

    public static func encode(_ keys: Set<String>) -> String {
        let normalized = keys.map(ProcessResourceFilter.normalizeKey)
            .filter { !$0.isEmpty }
            .sorted()
        guard let data = try? JSONEncoder().encode(normalized),
              let value = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return value
    }

    public static func inserting(_ snapshot: ProcessResourceSnapshot, into rawValue: String) -> String {
        var keys = decode(rawValue)
        keys.insert(snapshot.preferredIgnoreKey)
        return encode(keys)
    }

    public static func removing(_ snapshot: ProcessResourceSnapshot, from rawValue: String) -> String {
        var keys = decode(rawValue)
        snapshot.ignoreKeys.forEach { keys.remove($0) }
        return encode(keys)
    }
}

public extension ProcessResourceSnapshot {
    var preferredIgnoreKey: String {
        ProcessResourceFilter.normalizeKey(bundleIdentifier ?? iconKey ?? displayName)
    }

    var ignoreKeys: Set<String> {
        Set(
            [
                bundleIdentifier,
                iconKey,
                displayName,
                commandAppBundleName
            ]
            .compactMap { $0 }
            .map(ProcessResourceFilter.normalizeKey)
            .filter { !$0.isEmpty }
        )
    }

    private var commandAppBundleName: String? {
        guard let range = command.range(of: ".app", options: [.caseInsensitive]) else {
            return nil
        }
        let path = String(command[..<range.upperBound])
        return URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
    }
}
