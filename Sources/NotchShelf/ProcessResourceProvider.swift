import AppKit
import Combine
import Foundation
import NotchShelfCore

struct DisplayProcessResource: Identifiable {
    let snapshot: ProcessResourceSnapshot
    let icon: NSImage
    let action: ResourceActionDecision

    var id: Int32 { snapshot.processIdentifier }
}

@MainActor
final class ProcessResourceProvider: ObservableObject {
    @Published private(set) var processes: [DisplayProcessResource] = []
    @Published private(set) var lastError: String?

    private var timer: Timer?
    private var ignoredAppKeys: Set<String> = []
    private let policy = ResourceActionPolicy(
        currentProcessIdentifier: ProcessInfo.processInfo.processIdentifier,
        currentUserIdentifier: UInt32(getuid())
    )

    func start() {
        refresh()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        do {
            let samples = try Self.readPSSamples()
            let runningApplications = NSWorkspace.shared.runningApplications.filter(Self.isDisplayableApp)
            let samplesByPID = Dictionary(uniqueKeysWithValues: samples.map { ($0.processIdentifier, $0) })
            let totalsByBundlePath = Self.aggregate(samples: samples)
            let snapshots = runningApplications.compactMap { application in
                Self.snapshot(
                    from: application,
                    mainSample: samplesByPID[application.processIdentifier],
                    bundleTotals: application.bundleURL.map { totalsByBundlePath[$0.path] } ?? nil
                )
            }

            let visibleSnapshots = ProcessResourceFilter(ignoredAppKeys: ignoredAppKeys)
                .visible(from: snapshots, limit: 8)
            processes = visibleSnapshots.map { snapshot in
                let icon = NSRunningApplication(processIdentifier: snapshot.processIdentifier)?.icon
                    ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil)
                    ?? NSImage()
                return DisplayProcessResource(
                    snapshot: snapshot,
                    icon: icon,
                    action: policy.action(for: snapshot)
                )
            }
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    func setIgnoredAppKeys(_ keys: Set<String>) {
        let normalizedKeys = ProcessResourceFilter(ignoredAppKeys: keys).ignoredAppKeys
        guard ignoredAppKeys != normalizedKeys else { return }
        ignoredAppKeys = normalizedKeys
        refresh()
    }
}

private struct AppResourceTotals {
    var cpuPercent: Double = 0
    var residentMemoryBytes: Int64 = 0
    var representativeUserIdentifier: UInt32?
    var representativeCommand: String?

    mutating func add(_ sample: ProcessUsageSample) {
        cpuPercent += sample.cpuPercent
        residentMemoryBytes += sample.residentMemoryBytes
        representativeUserIdentifier = representativeUserIdentifier ?? sample.userIdentifier
        representativeCommand = representativeCommand ?? sample.command
    }
}

private extension ProcessResourceProvider {
    static func readPSSamples() throws -> [ProcessUsageSample] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-axo", "pid=,uid=,pcpu=,rss=,comm="]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let output = String(data: data, encoding: .utf8) ?? ""
        return output.split(separator: "\n").compactMap { ProcessUsageSample.parsePSRow(String($0)) }
    }

    static func aggregate(samples: [ProcessUsageSample]) -> [String: AppResourceTotals] {
        samples.reduce(into: [String: AppResourceTotals]()) { partialResult, sample in
            guard let bundlePath = appBundlePath(from: sample.command) else { return }
            partialResult[bundlePath, default: AppResourceTotals()].add(sample)
        }
    }

    static func snapshot(
        from application: NSRunningApplication,
        mainSample: ProcessUsageSample?,
        bundleTotals: AppResourceTotals?
    ) -> ProcessResourceSnapshot? {
        guard let displayName = application.localizedName, !displayName.isEmpty else { return nil }

        let cpuPercent = bundleTotals?.cpuPercent ?? mainSample?.cpuPercent ?? 0
        let residentMemoryBytes = bundleTotals?.residentMemoryBytes ?? mainSample?.residentMemoryBytes ?? 0
        let userIdentifier = mainSample?.userIdentifier
            ?? bundleTotals?.representativeUserIdentifier
            ?? UInt32(getuid())
        let command = bundleTotals?.representativeCommand
            ?? mainSample?.command
            ?? application.bundleURL?.path
            ?? displayName

        return ProcessResourceSnapshot(
            processIdentifier: application.processIdentifier,
            userIdentifier: userIdentifier,
            displayName: displayName,
            bundleIdentifier: application.bundleIdentifier,
            command: command,
            cpuPercent: cpuPercent,
            residentMemoryBytes: residentMemoryBytes,
            activationKind: application.activationPolicy.snapshotKind,
            isCurrentApp: application.processIdentifier == ProcessInfo.processInfo.processIdentifier,
            iconKey: application.bundleIdentifier ?? application.bundleURL?.path
        )
    }

    static func appBundlePath(from command: String) -> String? {
        guard let range = command.range(of: ".app", options: [.caseInsensitive]) else { return nil }
        return String(command[..<range.upperBound])
    }

    static func isDisplayableApp(_ application: NSRunningApplication) -> Bool {
        guard application.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return false }
        guard application.bundleURL != nil else { return false }
        switch application.activationPolicy {
        case .regular, .accessory:
            return true
        case .prohibited:
            return false
        @unknown default:
            return false
        }
    }
}

private extension NSApplication.ActivationPolicy {
    var snapshotKind: RunningAppSnapshot.ActivationKind {
        switch self {
        case .regular:
            return .regular
        case .accessory:
            return .accessory
        case .prohibited:
            return .prohibited
        @unknown default:
            return .unknown
        }
    }
}
