import Foundation

public struct CodexUsageWindow: Equatable, Sendable {
    public let usedPercent: Double
    public let windowDurationMinutes: Int?
    public let resetsAt: Date?

    public init(usedPercent: Double, windowDurationMinutes: Int?, resetsAt: Date?) {
        self.usedPercent = min(100, max(0, usedPercent))
        self.windowDurationMinutes = windowDurationMinutes
        self.resetsAt = resetsAt
    }

    public var remainingRatio: Double {
        (100 - usedPercent) / 100
    }
}

public struct CodexCreditsSnapshot: Equatable, Sendable {
    public let hasCredits: Bool
    public let unlimited: Bool
    public let balance: String?

    public init(hasCredits: Bool, unlimited: Bool, balance: String?) {
        self.hasCredits = hasCredits
        self.unlimited = unlimited
        self.balance = balance
    }
}

public struct CodexUsageSnapshot: Equatable, Sendable {
    public let fetchedAt: Date
    public let source: String
    public let limitId: String?
    public let planType: String?
    public let primary: CodexUsageWindow?
    public let secondary: CodexUsageWindow?
    public let credits: CodexCreditsSnapshot?
    public let errorMessage: String?

    public init(
        fetchedAt: Date,
        source: String,
        limitId: String?,
        planType: String?,
        primary: CodexUsageWindow?,
        secondary: CodexUsageWindow?,
        credits: CodexCreditsSnapshot?,
        errorMessage: String?
    ) {
        self.fetchedAt = fetchedAt
        self.source = source
        self.limitId = limitId
        self.planType = planType
        self.primary = primary
        self.secondary = secondary
        self.credits = credits
        self.errorMessage = errorMessage
    }

    public static func unavailable(
        reason: String,
        fetchedAt: Date = Date(),
        source: String = "Codex app-server"
    ) -> CodexUsageSnapshot {
        CodexUsageSnapshot(
            fetchedAt: fetchedAt,
            source: source,
            limitId: nil,
            planType: nil,
            primary: nil,
            secondary: nil,
            credits: nil,
            errorMessage: reason
        )
    }

    public var isAvailable: Bool {
        primary != nil || secondary != nil || credits?.unlimited == true
    }

    public var primaryRemainingRatio: Double? {
        primary?.remainingRatio
    }

    public var secondaryRemainingRatio: Double? {
        secondary?.remainingRatio
    }

    public static func decodeAppServerResponseLine(
        _ line: String,
        fetchedAt: Date = Date(),
        source: String = "Codex app-server"
    ) throws -> CodexUsageSnapshot {
        let data = Data(line.utf8)
        let response = try JSONDecoder().decode(AppServerRateLimitResponse.self, from: data)

        if let error = response.error {
            return .unavailable(reason: error.message, fetchedAt: fetchedAt, source: source)
        }

        guard let result = response.result else {
            throw CodexUsageDecodeError.missingResult
        }

        let selectedRateLimits = result.rateLimitsByLimitId?["codex"] ?? result.rateLimits
        return selectedRateLimits.snapshot(fetchedAt: fetchedAt, source: source)
    }
}

public enum CodexUsageFormatter {
    public static func primaryValue(_ snapshot: CodexUsageSnapshot) -> String {
        guard snapshot.credits?.unlimited != true else { return "Unlimited" }
        guard let remainingRatio = snapshot.primaryRemainingRatio else { return "Unavailable" }
        return "\(percent(remainingRatio)) left"
    }

    public static func secondaryValue(_ snapshot: CodexUsageSnapshot) -> String? {
        guard let remainingRatio = snapshot.secondaryRemainingRatio else { return nil }
        return "\(percent(remainingRatio)) weekly"
    }

    public static func detail(_ snapshot: CodexUsageSnapshot, now: Date = Date()) -> String {
        if let errorMessage = snapshot.errorMessage, !snapshot.isAvailable {
            return errorMessage
        }

        guard let primary = snapshot.primary else {
            if snapshot.credits?.unlimited == true {
                return "Codex usage limit is unlimited"
            }
            return "Codex usage unavailable"
        }

        var parts: [String] = []
        if let minutes = primary.windowDurationMinutes {
            parts.append(windowLabel(minutes: minutes))
        }
        if let resetsAt = primary.resetsAt {
            parts.append("resets in \(relativeResetLabel(resetsAt: resetsAt, now: now))")
        }
        if let secondary = secondaryValue(snapshot) {
            parts.append(secondary)
        }
        if parts.isEmpty {
            parts.append("Codex local rate-limit snapshot")
        }
        return parts.joined(separator: " · ")
    }

    public static func windowLabel(minutes: Int?) -> String {
        guard let minutes, minutes > 0 else { return "usage window" }
        if minutes % 10_080 == 0 {
            return "\(minutes / 10_080 * 7)d window"
        }
        if minutes % 1_440 == 0 {
            return "\(minutes / 1_440)d window"
        }
        if minutes % 60 == 0 {
            return "\(minutes / 60)h window"
        }
        return "\(minutes)m window"
    }

    public static func percent(_ ratio: Double) -> String {
        let clampedRatio = min(1, max(0, ratio))
        return "\(Int((clampedRatio * 100).rounded()))%"
    }

    private static func relativeResetLabel(resetsAt: Date, now: Date) -> String {
        let seconds = max(0, Int(resetsAt.timeIntervalSince(now).rounded()))
        if seconds < 60 {
            return "<1m"
        }
        let minutes = seconds / 60
        if minutes < 60 {
            return "\(minutes)m"
        }
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if hours < 24 {
            return remainingMinutes == 0 ? "\(hours)h" : "\(hours)h \(remainingMinutes)m"
        }
        let days = hours / 24
        let remainingHours = hours % 24
        return remainingHours == 0 ? "\(days)d" : "\(days)d \(remainingHours)h"
    }
}

public enum CodexUsageDecodeError: Error, Equatable {
    case missingResult
}

private struct AppServerRateLimitResponse: Decodable {
    let result: AppServerRateLimitResult?
    let error: AppServerError?
}

private struct AppServerError: Decodable {
    let message: String
}

private struct AppServerRateLimitResult: Decodable {
    let rateLimits: AppServerRateLimits
    let rateLimitsByLimitId: [String: AppServerRateLimits]?
}

private struct AppServerRateLimits: Decodable {
    let limitId: String?
    let planType: String?
    let primary: AppServerRateLimitWindow?
    let secondary: AppServerRateLimitWindow?
    let credits: AppServerCredits?

    func snapshot(fetchedAt: Date, source: String) -> CodexUsageSnapshot {
        CodexUsageSnapshot(
            fetchedAt: fetchedAt,
            source: source,
            limitId: limitId,
            planType: planType,
            primary: primary?.window,
            secondary: secondary?.window,
            credits: credits?.snapshot,
            errorMessage: nil
        )
    }
}

private struct AppServerRateLimitWindow: Decodable {
    let usedPercent: Double
    let windowDurationMins: Int?
    let resetsAt: Int?

    var window: CodexUsageWindow {
        CodexUsageWindow(
            usedPercent: usedPercent,
            windowDurationMinutes: windowDurationMins,
            resetsAt: resetsAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
        )
    }
}

private struct AppServerCredits: Decodable {
    let hasCredits: Bool
    let unlimited: Bool
    let balance: String?

    var snapshot: CodexCreditsSnapshot {
        CodexCreditsSnapshot(hasCredits: hasCredits, unlimited: unlimited, balance: balance)
    }
}
