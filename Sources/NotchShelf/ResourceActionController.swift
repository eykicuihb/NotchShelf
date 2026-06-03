import AppKit
import Darwin
import Foundation
import NotchShelfCore

@MainActor
final class ResourceActionController: ObservableObject {
    @Published private(set) var lastMessage: String?
    @Published private(set) var limitedProcessIdentifiers: Set<Int32> = []
    @Published private(set) var pausedProcessIdentifiers: Set<Int32> = []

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

    func limit(_ process: ProcessResourceSnapshot, decision: ResourceActionDecision) {
        guard decision.allowsLimit else {
            lastMessage = decision.reason ?? "This process cannot be limited from Notch Shelf."
            return
        }

        do {
            try runTaskPolicy(arguments: ["-b", "-p", "\(process.processIdentifier)"])
            limitedProcessIdentifiers.insert(process.processIdentifier)
            lastMessage = "\(process.displayName) moved to background resource policy."
        } catch {
            lastMessage = "Limit failed for \(process.displayName): \(error.localizedDescription)"
        }
    }

    func restoreLimit(_ process: ProcessResourceSnapshot, decision: ResourceActionDecision) {
        guard decision.allowsLimit else {
            lastMessage = decision.reason ?? "This process cannot be restored from Notch Shelf."
            return
        }

        do {
            try runTaskPolicy(arguments: ["-B", "-p", "\(process.processIdentifier)"])
            limitedProcessIdentifiers.remove(process.processIdentifier)
            lastMessage = "\(process.displayName) restored from background resource policy."
        } catch {
            lastMessage = "Restore failed for \(process.displayName): \(error.localizedDescription)"
        }
    }

    func pause(_ process: ProcessResourceSnapshot, decision: ResourceActionDecision) {
        guard decision.allowsPause else {
            lastMessage = decision.reason ?? "This process cannot be paused from Notch Shelf."
            return
        }

        guard Darwin.kill(process.processIdentifier, SIGSTOP) == 0 else {
            lastMessage = "Pause failed for \(process.displayName): \(Self.currentErrnoMessage())"
            return
        }

        pausedProcessIdentifiers.insert(process.processIdentifier)
        lastMessage = "\(process.displayName) paused."
    }

    func resume(_ process: ProcessResourceSnapshot, decision: ResourceActionDecision) {
        guard decision.allowsPause else {
            lastMessage = decision.reason ?? "This process cannot be resumed from Notch Shelf."
            return
        }

        guard Darwin.kill(process.processIdentifier, SIGCONT) == 0 else {
            lastMessage = "Resume failed for \(process.displayName): \(Self.currentErrnoMessage())"
            return
        }

        pausedProcessIdentifiers.remove(process.processIdentifier)
        lastMessage = "\(process.displayName) resumed."
    }

    func isLimited(_ process: ProcessResourceSnapshot) -> Bool {
        limitedProcessIdentifiers.contains(process.processIdentifier)
    }

    func isPaused(_ process: ProcessResourceSnapshot) -> Bool {
        pausedProcessIdentifiers.contains(process.processIdentifier)
    }

    func clearMessage() {
        lastMessage = nil
    }
}

private enum ResourceActionError: LocalizedError {
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let detail):
            return detail
        }
    }
}

private extension ResourceActionController {
    func runTaskPolicy(arguments: [String]) throws {
        guard let executablePath = Self.taskPolicyExecutablePath() else {
            throw ResourceActionError.commandFailed("taskpolicy is not available on this Mac.")
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let output = String(data: data, encoding: .utf8) ?? ""
            let detail = output.trimmingCharacters(in: .whitespacesAndNewlines)
            let message = detail.isEmpty ? "taskpolicy exited with status \(process.terminationStatus)." : detail
            throw ResourceActionError.commandFailed(message)
        }
    }

    static func currentErrnoMessage() -> String {
        String(cString: strerror(errno))
    }

    static func taskPolicyExecutablePath() -> String? {
        ["/usr/sbin/taskpolicy", "/usr/bin/taskpolicy"].first {
            FileManager.default.isExecutableFile(atPath: $0)
        }
    }
}
