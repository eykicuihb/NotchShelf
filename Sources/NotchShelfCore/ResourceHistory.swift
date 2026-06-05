import Foundation

public enum ResourceTrend: String, Equatable, Sendable {
    case unavailable
    case steady
    case rising
    case falling

    public var displayName: String {
        switch self {
        case .unavailable:
            return "Collecting"
        case .steady:
            return "Steady"
        case .rising:
            return "Rising"
        case .falling:
            return "Falling"
        }
    }

    public var symbolName: String {
        switch self {
        case .unavailable:
            return "ellipsis"
        case .steady:
            return "equal"
        case .rising:
            return "arrow.up.right"
        case .falling:
            return "arrow.down.right"
        }
    }
}

public struct ResourceHistory: Equatable, Sendable {
    public private(set) var samples: [SystemResourceSnapshot] = []
    public let capacity: Int

    public init(capacity: Int = 24) {
        self.capacity = max(2, capacity)
    }

    public mutating func record(_ snapshot: SystemResourceSnapshot) {
        samples.append(snapshot)
        if samples.count > capacity {
            samples.removeFirst(samples.count - capacity)
        }
    }

    public var cpuTrend: ResourceTrend {
        trend(for: samples.compactMap(\.cpuUsage), meaningfulDelta: 0.04)
    }

    public var memoryTrend: ResourceTrend {
        trend(
            for: samples.compactMap { snapshot in
                guard let usedBytes = snapshot.memory.usedBytes,
                      let totalBytes = snapshot.memory.totalBytes,
                      totalBytes > 0 else {
                    return nil
                }
                return Double(usedBytes) / Double(totalBytes)
            },
            meaningfulDelta: 0.04
        )
    }

    public var networkReceiveTrend: ResourceTrend {
        trend(
            for: samples.compactMap { snapshot in
                snapshot.network.receiveBytesPerSecond.map(Double.init)
            },
            meaningfulDelta: 50_000
        )
    }

    public var secondaryTrendSummary: String {
        "memory \(memoryTrend.displayName.lowercased()), network \(networkReceiveTrend.displayName.lowercased())"
    }

    private func trend(for values: [Double], meaningfulDelta: Double) -> ResourceTrend {
        guard values.count >= 2,
              let first = values.first,
              let last = values.last else {
            return .unavailable
        }

        let delta = last - first
        if abs(delta) < meaningfulDelta {
            return .steady
        }
        return delta > 0 ? .rising : .falling
    }
}
