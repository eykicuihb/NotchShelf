import Combine
import Foundation
import NotchShelfCore

@MainActor
final class CodexUsageProvider: ObservableObject {
    @Published private(set) var snapshot: CodexUsageSnapshot
    @Published private(set) var isRefreshing = false

    private let client: CodexUsageClient
    private var timer: Timer?

    init(client: CodexUsageClient = CodexUsageClient()) {
        self.client = client
        self.snapshot = .unavailable(reason: "Codex usage has not been refreshed yet")
    }

    func start() {
        refresh()

        guard timer == nil else { return }
        let timer = Timer(timeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true

        let client = client
        DispatchQueue.global(qos: .utility).async {
            let snapshot = client.fetch()
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.snapshot = snapshot
                self.isRefreshing = false
            }
        }
    }
}

struct CodexUsageClient: Sendable {
    let executablePath: String?
    let responseWaitSeconds: TimeInterval

    init(
        executablePath: String? = CodexUsageClient.resolveExecutablePath(),
        responseWaitSeconds: TimeInterval = 3
    ) {
        self.executablePath = executablePath
        self.responseWaitSeconds = responseWaitSeconds
    }

    func fetch(now: Date = Date()) -> CodexUsageSnapshot {
        guard let executablePath else {
            return .unavailable(reason: "Codex CLI not found", fetchedAt: now)
        }

        let process = Process()
        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = ["app-server", "--listen", "stdio://"]
        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        process.environment = ProcessInfo.processInfo.environment.merging(["NO_COLOR": "1"]) { _, new in new }

        do {
            try process.run()
        } catch {
            return .unavailable(reason: "Codex usage command failed", fetchedAt: now)
        }

        stdinPipe.fileHandleForWriting.write(Self.requestData)
        Thread.sleep(forTimeInterval: responseWaitSeconds)
        try? stdinPipe.fileHandleForWriting.close()

        if process.isRunning {
            process.terminate()
            process.waitUntilExit()
        }

        let outputData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = stderrPipe.fileHandleForReading.readDataToEndOfFile()

        if let snapshot = Self.decodeSnapshot(from: outputData, now: now) {
            return snapshot
        }

        if let errorMessage = Self.compactErrorMessage(from: errorData) {
            return .unavailable(reason: errorMessage, fetchedAt: now)
        }

        return .unavailable(reason: "Codex usage not returned", fetchedAt: now)
    }

    static func resolveExecutablePath(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        fileManager: FileManager = .default
    ) -> String? {
        var candidates: [String] = []
        if let overridePath = environment["CODEX_CLI_PATH"], !overridePath.isEmpty {
            candidates.append(overridePath)
        }
        candidates.append("/Applications/Codex.app/Contents/Resources/codex")
        candidates.append("/opt/homebrew/bin/codex")
        candidates.append("/usr/local/bin/codex")
        if let home = environment["HOME"], !home.isEmpty {
            candidates.append("\(home)/.codex/bin/codex")
        }
        if let path = environment["PATH"] {
            candidates.append(contentsOf: path.split(separator: ":").map { "\($0)/codex" })
        }
        return candidates.first { fileManager.isExecutableFile(atPath: $0) }
    }

    private static let requestData: Data = {
        let messages = [
            #"{"id":1,"method":"initialize","params":{"clientInfo":{"name":"notch-shelf","title":"NotchShelf","version":"0.1.0"},"capabilities":{"experimentalApi":true}}}"#,
            #"{"method":"initialized"}"#,
            #"{"id":2,"method":"account/rateLimits/read","params":null}"#
        ]
        return Data((messages.joined(separator: "\n") + "\n").utf8)
    }()

    private static func decodeSnapshot(from data: Data, now: Date) -> CodexUsageSnapshot? {
        guard let output = String(data: data, encoding: .utf8) else { return nil }
        var latestUnavailable: CodexUsageSnapshot?

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard line.hasPrefix("{") else { continue }

            do {
                let snapshot = try CodexUsageSnapshot.decodeAppServerResponseLine(
                    line,
                    fetchedAt: now,
                    source: "Codex app-server"
                )
                if snapshot.isAvailable {
                    return snapshot
                }
                latestUnavailable = snapshot
            } catch {
                continue
            }
        }

        return latestUnavailable
    }

    private static func compactErrorMessage(from data: Data) -> String? {
        guard let output = String(data: data, encoding: .utf8) else { return nil }
        let line = output
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty && !$0.localizedCaseInsensitiveContains("warning") }
        guard let line else { return nil }
        return String(line.prefix(120))
    }
}
