import Foundation

public struct ResourceActionDecision: Equatable, Sendable {
    public let allowsQuit: Bool
    public let allowsForceQuit: Bool
    public let allowsLimit: Bool
    public let allowsPause: Bool
    public let reason: String?

    public init(
        allowsQuit: Bool,
        allowsForceQuit: Bool,
        allowsLimit: Bool,
        allowsPause: Bool,
        reason: String?
    ) {
        self.allowsQuit = allowsQuit
        self.allowsForceQuit = allowsForceQuit
        self.allowsLimit = allowsLimit
        self.allowsPause = allowsPause
        self.reason = reason
    }

    public static let quitAllowed = ResourceActionDecision(
        allowsQuit: true,
        allowsForceQuit: true,
        allowsLimit: true,
        allowsPause: true,
        reason: nil
    )

    public static func readOnly(_ reason: String) -> ResourceActionDecision {
        ResourceActionDecision(
            allowsQuit: false,
            allowsForceQuit: false,
            allowsLimit: false,
            allowsPause: false,
            reason: reason
        )
    }
}

public struct ResourceActionPolicy: Sendable {
    public let currentProcessIdentifier: Int32
    public let currentUserIdentifier: UInt32

    public init(currentProcessIdentifier: Int32, currentUserIdentifier: UInt32) {
        self.currentProcessIdentifier = currentProcessIdentifier
        self.currentUserIdentifier = currentUserIdentifier
    }

    public func action(for process: ProcessResourceSnapshot) -> ResourceActionDecision {
        if process.processIdentifier == currentProcessIdentifier || process.isCurrentApp {
            return .readOnly("This is Notch Shelf.")
        }
        if process.userIdentifier == 0 {
            return .readOnly("Protected system process.")
        }
        if process.userIdentifier != currentUserIdentifier {
            return .readOnly("Owned by another user.")
        }
        if process.activationKind != .regular && process.activationKind != .accessory {
            return .readOnly("Not an ordinary app.")
        }
        guard process.bundleIdentifier != nil || process.command.contains(".app/") else {
            return .readOnly("No app bundle was found.")
        }
        return .quitAllowed
    }
}
