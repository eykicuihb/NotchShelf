import Foundation

public struct ResourceThresholds: Equatable, Sendable {
    public static let defaultCPUWarningUsage = 0.85
    public static let defaultMemoryWarningUsage = 0.85

    public let cpuWarningUsage: Double
    public let memoryWarningUsage: Double

    public init(
        cpuWarningUsage: Double = ResourceThresholds.defaultCPUWarningUsage,
        memoryWarningUsage: Double = ResourceThresholds.defaultMemoryWarningUsage
    ) {
        self.cpuWarningUsage = Self.clampedUsage(cpuWarningUsage)
        self.memoryWarningUsage = Self.clampedUsage(memoryWarningUsage)
    }

    public func isCPUWarning(_ snapshot: SystemResourceSnapshot) -> Bool {
        guard let cpuUsage = snapshot.cpuUsage else { return false }
        return cpuUsage >= cpuWarningUsage
    }

    public func isMemoryWarning(_ snapshot: SystemResourceSnapshot) -> Bool {
        guard let usedBytes = snapshot.memory.usedBytes,
              let totalBytes = snapshot.memory.totalBytes,
              totalBytes > 0 else {
            return false
        }
        return Double(usedBytes) / Double(totalBytes) >= memoryWarningUsage
    }

    public static func clampedUsage(_ value: Double) -> Double {
        min(0.99, max(0.2, value))
    }
}

public enum ResourceThresholdPreference {
    public static let cpuStorageKey = "notchShelf.cpuWarningUsage"
    public static let memoryStorageKey = "notchShelf.memoryWarningUsage"

    public static func thresholds(defaults: UserDefaults = .standard) -> ResourceThresholds {
        let cpuValue = defaults.object(forKey: cpuStorageKey) as? Double
        let memoryValue = defaults.object(forKey: memoryStorageKey) as? Double
        return ResourceThresholds(
            cpuWarningUsage: cpuValue ?? ResourceThresholds.defaultCPUWarningUsage,
            memoryWarningUsage: memoryValue ?? ResourceThresholds.defaultMemoryWarningUsage
        )
    }
}
