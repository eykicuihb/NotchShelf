import Foundation

public struct ProcessUsageSample: Equatable, Sendable {
    public let processIdentifier: Int32
    public let userIdentifier: UInt32
    public let cpuPercent: Double
    public let residentMemoryBytes: Int64
    public let command: String

    public init(
        processIdentifier: Int32,
        userIdentifier: UInt32,
        cpuPercent: Double,
        residentMemoryBytes: Int64,
        command: String
    ) {
        self.processIdentifier = processIdentifier
        self.userIdentifier = userIdentifier
        self.cpuPercent = cpuPercent
        self.residentMemoryBytes = residentMemoryBytes
        self.command = command
    }

    public static func parsePSRow(_ row: String) -> ProcessUsageSample? {
        let trimmed = row.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let fields = trimmed.split(separator: " ", maxSplits: 4, omittingEmptySubsequences: true)
        guard fields.count == 5,
              let pid = Int32(fields[0]),
              let uid = UInt32(fields[1]),
              let cpu = Double(fields[2]),
              let rssKiB = Int64(fields[3]) else {
            return nil
        }

        return ProcessUsageSample(
            processIdentifier: pid,
            userIdentifier: uid,
            cpuPercent: cpu,
            residentMemoryBytes: rssKiB * 1024,
            command: String(fields[4])
        )
    }
}

public struct ProcessResourceSnapshot: Identifiable, Equatable, Sendable {
    public let processIdentifier: Int32
    public let userIdentifier: UInt32
    public let displayName: String
    public let bundleIdentifier: String?
    public let command: String
    public let cpuPercent: Double
    public let residentMemoryBytes: Int64
    public let activationKind: RunningAppSnapshot.ActivationKind
    public let isCurrentApp: Bool
    public let iconKey: String?

    public var id: Int32 { processIdentifier }

    public init(
        processIdentifier: Int32,
        userIdentifier: UInt32,
        displayName: String,
        bundleIdentifier: String?,
        command: String,
        cpuPercent: Double,
        residentMemoryBytes: Int64,
        activationKind: RunningAppSnapshot.ActivationKind,
        isCurrentApp: Bool,
        iconKey: String?
    ) {
        self.processIdentifier = processIdentifier
        self.userIdentifier = userIdentifier
        self.displayName = displayName
        self.bundleIdentifier = bundleIdentifier
        self.command = command
        self.cpuPercent = cpuPercent
        self.residentMemoryBytes = residentMemoryBytes
        self.activationKind = activationKind
        self.isCurrentApp = isCurrentApp
        self.iconKey = iconKey
    }

    public static func highUsage(from snapshots: [ProcessResourceSnapshot], limit: Int) -> [ProcessResourceSnapshot] {
        rankedUsage(from: snapshots, limit: snapshots.count)
            .filter { $0.cpuPercent >= 1 || $0.residentMemoryBytes >= 100 * 1024 * 1024 }
            .prefix(max(0, limit))
            .map { $0 }
    }

    public static func rankedUsage(from snapshots: [ProcessResourceSnapshot], limit: Int) -> [ProcessResourceSnapshot] {
        snapshots
            .sorted { lhs, rhs in
                let lhsScore = lhs.cpuPercent + Double(lhs.residentMemoryBytes) / Double(1024 * 1024 * 1024)
                let rhsScore = rhs.cpuPercent + Double(rhs.residentMemoryBytes) / Double(1024 * 1024 * 1024)
                if lhsScore != rhsScore {
                    return lhsScore > rhsScore
                }
                return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
            }
            .prefix(max(0, limit))
            .map { $0 }
    }
}
