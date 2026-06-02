import Foundation

public struct RunningAppSnapshot: Equatable, Sendable {
    public enum ActivationKind: String, Equatable, Sendable {
        case regular
        case accessory
        case prohibited
        case unknown
    }

    public let processIdentifier: Int32
    public let localizedName: String
    public let bundleIdentifier: String?
    public let bundlePath: String?
    public let activationKind: ActivationKind
    public let isActive: Bool

    public init(
        processIdentifier: Int32,
        localizedName: String,
        bundleIdentifier: String?,
        bundlePath: String?,
        activationKind: ActivationKind,
        isActive: Bool
    ) {
        self.processIdentifier = processIdentifier
        self.localizedName = localizedName
        self.bundleIdentifier = bundleIdentifier
        self.bundlePath = bundlePath
        self.activationKind = activationKind
        self.isActive = isActive
    }
}
