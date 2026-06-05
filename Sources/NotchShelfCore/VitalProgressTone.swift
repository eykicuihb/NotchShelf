import Foundation

public enum VitalProgressTone: Equatable, Sendable {
    case unavailable
    case normal
    case warning
    case critical
    case positive

    public static func resourceUsage(progress: Double?) -> VitalProgressTone {
        guard let progress else { return .unavailable }
        let clampedProgress = min(1, max(0, progress))
        if clampedProgress >= 0.9 {
            return .critical
        }
        if clampedProgress >= 0.75 {
            return .warning
        }
        return .normal
    }

    public static func battery(level: Double?, isCharging: Bool) -> VitalProgressTone {
        guard let level else { return .unavailable }
        if isCharging {
            return .positive
        }
        let clampedLevel = min(1, max(0, level))
        if clampedLevel <= 0.15 {
            return .critical
        }
        if clampedLevel <= 0.3 {
            return .warning
        }
        return .positive
    }

    public static func remainingQuota(remainingRatio: Double?) -> VitalProgressTone {
        guard let remainingRatio else { return .unavailable }
        let clampedRatio = min(1, max(0, remainingRatio))
        if clampedRatio <= 0.1 {
            return .critical
        }
        if clampedRatio <= 0.25 {
            return .warning
        }
        return .positive
    }
}
