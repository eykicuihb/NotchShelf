import Foundation

public struct ShelfApp: Identifiable, Equatable, Sendable {
    public let id: String
    public let processIdentifier: Int32
    public let displayName: String
    public let bundleIdentifier: String?
    public let bundlePath: String?
    public let activationKind: RunningAppSnapshot.ActivationKind
    public let isActive: Bool

    public init(
        id: String,
        processIdentifier: Int32,
        displayName: String,
        bundleIdentifier: String?,
        bundlePath: String?,
        activationKind: RunningAppSnapshot.ActivationKind,
        isActive: Bool
    ) {
        self.id = id
        self.processIdentifier = processIdentifier
        self.displayName = displayName
        self.bundleIdentifier = bundleIdentifier
        self.bundlePath = bundlePath
        self.activationKind = activationKind
        self.isActive = isActive
    }
}
