import Foundation

public enum StatusBarMetricKind: String, CaseIterable, Identifiable, Sendable {
    case memory
    case cpu
    case disk
    case network
    case battery

    public static let defaultKind: StatusBarMetricKind = .memory

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .memory:
            return "Memory"
        case .cpu:
            return "CPU"
        case .disk:
            return "Disk"
        case .network:
            return "Network"
        case .battery:
            return "Battery"
        }
    }

    public var symbolName: String {
        switch self {
        case .memory:
            return "memorychip"
        case .cpu:
            return "cpu"
        case .disk:
            return "internaldrive"
        case .network:
            return "arrow.down.circle"
        case .battery:
            return "battery.75percent"
        }
    }
}

public enum StatusBarMetricPreference {
    public static let storageKey = "notchShelf.statusBarMetricKind"

    public static func selectedKind(defaults: UserDefaults = .standard) -> StatusBarMetricKind {
        guard let rawValue = defaults.string(forKey: storageKey) else {
            return StatusBarMetricKind.defaultKind
        }
        return StatusBarMetricKind(rawValue: rawValue) ?? StatusBarMetricKind.defaultKind
    }

    public static func save(_ kind: StatusBarMetricKind, defaults: UserDefaults = .standard) {
        defaults.set(kind.rawValue, forKey: storageKey)
    }
}

public enum StatusBarMetricFormatter {
    public static func title(for snapshot: SystemResourceSnapshot, kind: StatusBarMetricKind) -> String {
        switch kind {
        case .memory:
            return percent(value: snapshot.memory.usedBytes, total: snapshot.memory.totalBytes)
        case .cpu:
            return compactPercent(snapshot.cpuUsage)
        case .disk:
            return percent(value: snapshot.disk.freeBytes, total: snapshot.disk.totalBytes)
        case .network:
            return compactRate(snapshot.network.receiveBytesPerSecond)
        case .battery:
            return compactPercent(snapshot.battery.level)
        }
    }

    public static func tooltip(for snapshot: SystemResourceSnapshot, kind: StatusBarMetricKind) -> String {
        "\(kind.displayName) \(title(for: snapshot, kind: kind))"
    }

    private static func percent(value: Int64?, total: Int64?) -> String {
        guard let value, let total, total > 0 else { return "--" }
        return compactPercent(Double(value) / Double(total))
    }

    private static func compactPercent(_ value: Double?) -> String {
        guard let value else { return "--" }
        return "\(Int((value * 100).rounded()))%"
    }

    private static func compactRate(_ value: Int64?) -> String {
        guard value != nil else { return "--" }
        return ResourceFormat.rate(bytesPerSecond: value)
    }
}
