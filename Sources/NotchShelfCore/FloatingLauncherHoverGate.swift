public struct FloatingLauncherHoverGate: Sendable {
    private let requiredInsideSamples: Int
    private var wasInside: Bool
    private var isArmed: Bool
    private var insideSampleCount: Int

    public init(initiallyInside: Bool, requiredInsideSamples: Int = 2) {
        self.requiredInsideSamples = max(1, requiredInsideSamples)
        self.wasInside = initiallyInside
        self.isArmed = !initiallyInside
        self.insideSampleCount = initiallyInside ? self.requiredInsideSamples : 0
    }

    public mutating func update(isInside: Bool, isShelfVisible: Bool) -> Bool {
        guard isInside else {
            wasInside = false
            insideSampleCount = 0
            isArmed = true
            return false
        }

        insideSampleCount = wasInside ? insideSampleCount + 1 : 1
        wasInside = true

        if isShelfVisible {
            isArmed = false
            return false
        }

        guard isArmed, insideSampleCount >= requiredInsideSamples else { return false }
        isArmed = false
        return true
    }
}
