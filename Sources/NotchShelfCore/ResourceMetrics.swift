import Foundation

public struct SystemResourceSnapshot: Equatable, Sendable {
    public let timestamp: Date
    public let cpuUsage: Double?
    public let loadAverage: Double?
    public let memory: MemorySnapshot
    public let disk: DiskSnapshot
    public let network: NetworkSnapshot
    public let battery: BatterySnapshot

    public init(
        timestamp: Date,
        cpuUsage: Double?,
        loadAverage: Double?,
        memory: MemorySnapshot,
        disk: DiskSnapshot,
        network: NetworkSnapshot,
        battery: BatterySnapshot
    ) {
        self.timestamp = timestamp
        self.cpuUsage = cpuUsage
        self.loadAverage = loadAverage
        self.memory = memory
        self.disk = disk
        self.network = network
        self.battery = battery
    }

    public static func unavailable(now: Date = Date()) -> SystemResourceSnapshot {
        SystemResourceSnapshot(
            timestamp: now,
            cpuUsage: nil,
            loadAverage: nil,
            memory: MemorySnapshot(usedBytes: nil, totalBytes: nil, pressure: .unavailable),
            disk: DiskSnapshot(usedBytes: nil, totalBytes: nil, freeBytes: nil),
            network: NetworkSnapshot(receiveBytesPerSecond: nil, transmitBytesPerSecond: nil),
            battery: BatterySnapshot(level: nil, isCharging: nil, powerSource: nil)
        )
    }
}

public struct MemorySnapshot: Equatable, Sendable {
    public enum Pressure: String, Equatable, Sendable {
        case nominal
        case warning
        case critical
        case unavailable
    }

    public let usedBytes: Int64?
    public let totalBytes: Int64?
    public let pressure: Pressure

    public init(usedBytes: Int64?, totalBytes: Int64?, pressure: Pressure) {
        self.usedBytes = usedBytes
        self.totalBytes = totalBytes
        self.pressure = pressure
    }
}

public struct DiskSnapshot: Equatable, Sendable {
    public let usedBytes: Int64?
    public let totalBytes: Int64?
    public let freeBytes: Int64?

    public init(usedBytes: Int64?, totalBytes: Int64?, freeBytes: Int64?) {
        self.usedBytes = usedBytes
        self.totalBytes = totalBytes
        self.freeBytes = freeBytes
    }
}

public struct NetworkSnapshot: Equatable, Sendable {
    public let receiveBytesPerSecond: Int64?
    public let transmitBytesPerSecond: Int64?

    public init(receiveBytesPerSecond: Int64?, transmitBytesPerSecond: Int64?) {
        self.receiveBytesPerSecond = receiveBytesPerSecond
        self.transmitBytesPerSecond = transmitBytesPerSecond
    }
}

public struct BatterySnapshot: Equatable, Sendable {
    public let level: Double?
    public let isCharging: Bool?
    public let powerSource: String?

    public init(level: Double?, isCharging: Bool?, powerSource: String?) {
        self.level = level
        self.isCharging = isCharging
        self.powerSource = powerSource
    }
}

public enum ResourceFormat {
    public static func percent(_ value: Double?) -> String {
        guard let value else { return "Unavailable" }
        return "\(Int((value * 100).rounded()))%"
    }

    public static func bytes(_ value: Int64?) -> String {
        formatBytes(value, step: 1024, units: ["B", "KB", "MB", "GB", "TB"])
    }

    public static func rate(bytesPerSecond value: Int64?) -> String {
        guard let value else { return "Unavailable" }
        return "\(formatBytes(value, step: 1000, units: ["B", "KB", "MB", "GB", "TB"]))/s"
    }

    private static func formatBytes(_ value: Int64?, step: Double, units: [String]) -> String {
        guard let value else { return "Unavailable" }
        let sign = value < 0 ? "-" : ""
        var scaled = Double(abs(value))
        var unitIndex = 0

        while scaled >= step, unitIndex < units.count - 1 {
            scaled /= step
            unitIndex += 1
        }

        if unitIndex == 0 {
            return "\(sign)\(Int(scaled)) \(units[unitIndex])"
        }

        let rounded = (scaled * 10).rounded(.toNearestOrAwayFromZero) / 10
        return "\(sign)\(String(format: "%.1f", rounded)) \(units[unitIndex])"
    }
}
