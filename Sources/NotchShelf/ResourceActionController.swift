import AppKit
import Foundation
import NotchShelfCore

@MainActor
final class ResourceActionController: ObservableObject {
    @Published private(set) var lastMessage: String?

    func quit(_ process: ProcessResourceSnapshot, decision: ResourceActionDecision) {
        guard decision.allowsQuit else {
            lastMessage = decision.reason ?? "This process cannot be quit from Notch Shelf."
            return
        }
        guard let application = NSRunningApplication(processIdentifier: process.processIdentifier) else {
            lastMessage = "\(process.displayName) is no longer running."
            return
        }

        let requested = application.terminate()
        lastMessage = requested ? "Quit requested for \(process.displayName)." : "Quit failed for \(process.displayName)."
    }

    func forceQuit(_ process: ProcessResourceSnapshot, decision: ResourceActionDecision) {
        guard decision.allowsForceQuit else {
            lastMessage = decision.reason ?? "This process cannot be force quit from Notch Shelf."
            return
        }
        guard let application = NSRunningApplication(processIdentifier: process.processIdentifier) else {
            lastMessage = "\(process.displayName) is no longer running."
            return
        }

        let requested = application.forceTerminate()
        lastMessage = requested
            ? "Force quit requested for \(process.displayName)."
            : "Force quit failed for \(process.displayName)."
    }

    func clearMessage() {
        lastMessage = nil
    }
}
