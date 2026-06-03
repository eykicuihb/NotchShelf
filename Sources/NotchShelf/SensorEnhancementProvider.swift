import Combine
import Foundation

struct SensorEnhancementSnapshot: Equatable {
    let gpu: String
    let temperature: String
    let fans: String
    let detail: String

    static let notEnabled = SensorEnhancementSnapshot(
        gpu: "Not enabled",
        temperature: "Not enabled",
        fans: "Not enabled",
        detail: "Enhanced sensors need a future optional helper. Core resource data works without it."
    )
}

@MainActor
final class SensorEnhancementProvider: ObservableObject {
    @Published private(set) var snapshot: SensorEnhancementSnapshot = .notEnabled

    func start() {
        snapshot = .notEnabled
    }

    func stop() {}
}
