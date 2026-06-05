import NotchShelfCore
import SwiftUI

private enum ResourceShelfMetrics {
    static let toolbarIconButtonSize: CGFloat = 24
}

struct ResourceShelfView: View {
    @ObservedObject var systemProvider: SystemMetricsProvider
    @ObservedObject var processProvider: ProcessResourceProvider
    @ObservedObject var sensorProvider: SensorEnhancementProvider
    @ObservedObject var codexUsageProvider: CodexUsageProvider
    @ObservedObject var actionController: ResourceActionController
    let closeShelf: () -> Void
    let quitApp: () -> Void

    @AppStorage(StatusBarMetricPreference.storageKey) private var statusBarMetricRaw = StatusBarMetricKind.defaultKind.rawValue
    @AppStorage(ResourceThresholdPreference.cpuStorageKey) private var cpuWarningUsage = ResourceThresholds.defaultCPUWarningUsage
    @AppStorage(ResourceThresholdPreference.memoryStorageKey) private var memoryWarningUsage = ResourceThresholds.defaultMemoryWarningUsage
    @AppStorage(IgnoredAppPreference.storageKey) private var ignoredAppRaw = "[]"
    @AppStorage("notchShelf.compactMode") private var isCompactMode = false
    @State private var forceQuitCandidate: ProcessResourceSnapshot?
    @State private var isCleanupSettingsExpanded = false
    @State private var isSensorSectionExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            vitalsGrid
            codexUsageSection
            cleanupSettingsSection
            resourceAppSection
            if !isCompactMode {
                sensorSection
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(width: ResourceShelfLayout.panelWidth, height: ResourceShelfLayout.panelHeight)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
        )
        .confirmationDialog(
            "Force quit app?",
            isPresented: Binding(
                get: { forceQuitCandidate != nil },
                set: { if !$0 { forceQuitCandidate = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let forceQuitCandidate {
                Button("Force Quit \(forceQuitCandidate.displayName)", role: .destructive) {
                    let decision = processProvider.processes.first {
                        $0.snapshot.processIdentifier == forceQuitCandidate.processIdentifier
                    }?.action ?? .readOnly("Process state changed.")
                    actionController.forceQuit(forceQuitCandidate, decision: decision)
                    processProvider.refresh()
                    self.forceQuitCandidate = nil
                }
            }
            Button("Cancel", role: .cancel) {
                forceQuitCandidate = nil
            }
        }
        .onAppear {
            syncIgnoredApps()
        }
        .onChange(of: ignoredAppRaw) { newValue in
            syncIgnoredApps(newValue)
        }
    }
}

private extension ResourceShelfView {
    var statusBarMetricSelection: Binding<StatusBarMetricKind> {
        Binding(
            get: {
                StatusBarMetricKind(rawValue: statusBarMetricRaw) ?? StatusBarMetricKind.defaultKind
            },
            set: { newValue in
                statusBarMetricRaw = newValue.rawValue
            }
        )
    }

    var thresholds: ResourceThresholds {
        ResourceThresholds(cpuWarningUsage: cpuWarningUsage, memoryWarningUsage: memoryWarningUsage)
    }

    var ignoredAppKeys: Set<String> {
        IgnoredAppPreference.decode(ignoredAppRaw)
    }

    var displayedProcesses: [DisplayProcessResource] {
        if isCompactMode {
            return Array(processProvider.processes.prefix(4))
        }
        return processProvider.processes
    }

    var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "gauge.with.dots.needle.bottom.50percent")
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text("Resource Shelf")
                    .font(.headline)
                Text("Live system health")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            statusBarMetricPicker

            Button {
                systemProvider.refresh()
                processProvider.refresh()
                sensorProvider.start()
                codexUsageProvider.refresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .frame(width: ResourceShelfMetrics.toolbarIconButtonSize, height: ResourceShelfMetrics.toolbarIconButtonSize)
            }
            .buttonStyle(.borderless)
            .help("Refresh resource data")

            Button {
                closeShelf()
            } label: {
                Image(systemName: "xmark")
                    .frame(width: ResourceShelfMetrics.toolbarIconButtonSize, height: ResourceShelfMetrics.toolbarIconButtonSize)
            }
            .buttonStyle(.borderless)
            .help("Close Resource Shelf")

            Button {
                quitApp()
            } label: {
                Image(systemName: "power")
                    .frame(width: ResourceShelfMetrics.toolbarIconButtonSize, height: ResourceShelfMetrics.toolbarIconButtonSize)
            }
            .buttonStyle(.borderless)
            .help("Quit Resource Shelf")
        }
    }

    var statusBarMetricPicker: some View {
        HStack(spacing: 4) {
            Image(systemName: "menubar.rectangle")
                .foregroundStyle(.secondary)
            Picker("Menu Bar Metric", selection: statusBarMetricSelection) {
                ForEach(StatusBarMetricKind.allCases) { kind in
                    Label(kind.displayName, systemImage: kind.symbolName)
                        .tag(kind)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
        }
        .frame(width: 126)
        .help("Menu bar metric")
    }

    var vitalsGrid: some View {
        let snapshot = systemProvider.snapshot
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 10)], spacing: 10) {
            VitalCard(
                title: "CPU",
                symbolName: "cpu",
                value: ResourceFormat.percent(snapshot.cpuUsage),
                subtitle: snapshot.loadAverage.map { String(format: "load %.2f", $0) } ?? "load unavailable",
                progress: snapshot.cpuUsage,
                progressTone: .resourceUsage(progress: snapshot.cpuUsage),
                isWarning: thresholds.isCPUWarning(snapshot)
            )
            VitalCard(
                title: "Memory",
                symbolName: "memorychip",
                value: memoryValue(snapshot.memory),
                subtitle: snapshot.memory.pressure.rawValue,
                progress: ratio(used: snapshot.memory.usedBytes, total: snapshot.memory.totalBytes),
                progressTone: .resourceUsage(progress: ratio(used: snapshot.memory.usedBytes, total: snapshot.memory.totalBytes)),
                isWarning: thresholds.isMemoryWarning(snapshot)
            )
            VitalCard(
                title: "Disk",
                symbolName: "internaldrive",
                value: diskValue(snapshot.disk),
                subtitle: "main volume",
                progress: ratio(used: snapshot.disk.usedBytes, total: snapshot.disk.totalBytes),
                progressTone: .resourceUsage(progress: ratio(used: snapshot.disk.usedBytes, total: snapshot.disk.totalBytes)),
                isWarning: false
            )
            VitalCard(
                title: "Network",
                symbolName: "arrow.up.arrow.down",
                value: networkValue(snapshot.network),
                subtitle: "down / up",
                progress: nil,
                progressTone: .unavailable,
                isWarning: false
            )
            VitalCard(
                title: "Battery",
                symbolName: batterySymbol(snapshot.battery),
                value: ResourceFormat.percent(snapshot.battery.level),
                subtitle: batterySubtitle(snapshot.battery),
                progress: snapshot.battery.level,
                progressTone: .battery(level: snapshot.battery.level, isCharging: snapshot.battery.isCharging == true),
                isWarning: false
            )
            VitalCard(
                title: "Trend",
                symbolName: systemProvider.history.cpuTrend.symbolName,
                value: systemProvider.history.cpuTrend.displayName,
                subtitle: systemProvider.history.secondaryTrendSummary,
                progress: nil,
                progressTone: .unavailable,
                isWarning: false
            )
        }
    }

    var cleanupSettingsSection: some View {
        DisclosureGroup("Cleanup Settings", isExpanded: $isCleanupSettingsExpanded) {
            VStack(alignment: .leading, spacing: 10) {
                Toggle("Compact shelf", isOn: $isCompactMode)
                    .toggleStyle(.checkbox)
                    .help("Show a shorter app list and hide optional sensors")

                ThresholdSlider(
                    title: "CPU warning",
                    symbolName: "cpu",
                    value: Binding(
                        get: { cpuWarningUsage },
                        set: { cpuWarningUsage = ResourceThresholds.clampedUsage($0) }
                    )
                )

                ThresholdSlider(
                    title: "Memory warning",
                    symbolName: "memorychip",
                    value: Binding(
                        get: { memoryWarningUsage },
                        set: { memoryWarningUsage = ResourceThresholds.clampedUsage($0) }
                    )
                )

                if !ignoredAppKeys.isEmpty {
                    HStack(spacing: 8) {
                        Label("\(ignoredAppKeys.count) ignored", systemImage: "eye.slash")
                        Spacer()
                        Button {
                            ignoredAppRaw = IgnoredAppPreference.encode([])
                        } label: {
                            Image(systemName: "trash")
                                .frame(width: ResourceShelfMetrics.toolbarIconButtonSize, height: ResourceShelfMetrics.toolbarIconButtonSize)
                        }
                        .buttonStyle(.borderless)
                        .help("Clear ignored apps")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 8)
        }
    }

    var resourceAppSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "flame")
                    .font(.callout)
                Text("Top Resource Apps")
                    .font(.callout.weight(.semibold))
                Spacer()
                Button {
                    processProvider.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: ResourceShelfMetrics.toolbarIconButtonSize, height: ResourceShelfMetrics.toolbarIconButtonSize)
                }
                .buttonStyle(.borderless)
                .help("Refresh app resource usage")
            }

            if let lastError = processProvider.lastError {
                ResourceMessage(symbolName: "exclamationmark.triangle", message: lastError)
            } else if displayedProcesses.isEmpty {
                ResourceMessage(symbolName: "checkmark.circle", message: "No manageable user apps were found.")
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(displayedProcesses) { process in
                            HighUsageProcessRow(
                                process: process,
                                isLimited: actionController.isLimited(process.snapshot),
                                isPaused: actionController.isPaused(process.snapshot),
                                ignore: {
                                    ignoredAppRaw = IgnoredAppPreference.inserting(process.snapshot, into: ignoredAppRaw)
                                },
                                limit: {
                                    actionController.limit(process.snapshot, decision: process.action)
                                    processProvider.refresh()
                                },
                                restore: {
                                    actionController.restoreLimit(process.snapshot, decision: process.action)
                                    processProvider.refresh()
                                },
                                pause: {
                                    actionController.pause(process.snapshot, decision: process.action)
                                    processProvider.refresh()
                                },
                                resume: {
                                    actionController.resume(process.snapshot, decision: process.action)
                                    processProvider.refresh()
                                },
                                quit: {
                                    actionController.quit(process.snapshot, decision: process.action)
                                    processProvider.refresh()
                                },
                                requestForceQuit: {
                                    forceQuitCandidate = process.snapshot
                                }
                            )
                        }
                    }
                    .padding(.vertical, 1)
                }
                .frame(
                    minHeight: ResourceShelfLayout.topAppListMinimumHeight,
                    maxHeight: ResourceShelfLayout.topAppListMaximumHeight
                )
            }

            if let message = actionController.lastMessage {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                    Text(message)
                        .lineLimit(2)
                    Spacer()
                    Button {
                        actionController.clearMessage()
                    } label: {
                        Image(systemName: "xmark")
                            .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.borderless)
                    .help("Dismiss")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(8)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    var sensorSection: some View {
        DisclosureGroup("Optional Sensors", isExpanded: $isSensorSectionExpanded) {
            let snapshot = sensorProvider.snapshot
            VStack(alignment: .leading, spacing: 8) {
                SensorLine(label: "GPU", value: snapshot.gpu)
                SensorLine(label: "Temperature", value: snapshot.temperature)
                SensorLine(label: "Fans", value: snapshot.fans)
                Text(snapshot.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
            .padding(.top, 6)
        }
        .help("P0 uses public macOS resource data. Enhanced sensors are reserved for a future optional helper.")
    }

    var codexUsageSection: some View {
        let snapshot = codexUsageProvider.snapshot
        let progress = snapshot.primaryRemainingRatio ?? (snapshot.credits?.unlimited == true ? 1 : nil)
        let tone = VitalProgressTone.remainingQuota(remainingRatio: progress)

        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Label("Codex Remaining", systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                Spacer(minLength: 8)
                Text(CodexUsageFormatter.primaryValue(snapshot))
                    .font(.callout.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                Button {
                    codexUsageProvider.refresh()
                } label: {
                    Image(systemName: codexUsageProvider.isRefreshing ? "hourglass" : "arrow.clockwise")
                        .frame(width: ResourceShelfMetrics.toolbarIconButtonSize, height: ResourceShelfMetrics.toolbarIconButtonSize)
                }
                .buttonStyle(.borderless)
                .help("Refresh Codex usage")
            }

            UsageBar(progress: progress, tone: tone)

            Text(CodexUsageFormatter.detail(snapshot))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
        }
        .padding(10)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
        )
    }

    func memoryValue(_ memory: MemorySnapshot) -> String {
        guard let used = memory.usedBytes, let total = memory.totalBytes, total > 0 else {
            return "Unavailable"
        }
        return "\(ResourceFormat.bytes(used)) / \(ResourceFormat.bytes(total))"
    }

    func diskValue(_ disk: DiskSnapshot) -> String {
        guard let free = disk.freeBytes else { return "Unavailable" }
        return "\(ResourceFormat.bytes(free)) free"
    }

    func networkValue(_ network: NetworkSnapshot) -> String {
        "\(ResourceFormat.rate(bytesPerSecond: network.receiveBytesPerSecond)) / \(ResourceFormat.rate(bytesPerSecond: network.transmitBytesPerSecond))"
    }

    func ratio(used: Int64?, total: Int64?) -> Double? {
        guard let used, let total, total > 0 else { return nil }
        return min(1, max(0, Double(used) / Double(total)))
    }

    func batterySymbol(_ battery: BatterySnapshot) -> String {
        if battery.isCharging == true {
            return "battery.100percent.bolt"
        }
        return "battery.75percent"
    }

    func batterySubtitle(_ battery: BatterySnapshot) -> String {
        if battery.isCharging == true {
            return "charging"
        }
        return battery.powerSource ?? "power unknown"
    }

    func syncIgnoredApps(_ rawValue: String? = nil) {
        processProvider.setIgnoredAppKeys(IgnoredAppPreference.decode(rawValue ?? ignoredAppRaw))
    }
}

private struct VitalCard: View {
    let title: String
    let symbolName: String
    let value: String
    let subtitle: String
    let progress: Double?
    let progressTone: VitalProgressTone
    let isWarning: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: symbolName)
                    .frame(width: 16)
                Text(title)
                    .font(.caption.weight(.semibold))
                Spacer(minLength: 0)
            }
            Text(value)
                .font(.callout.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            UsageBar(progress: progress, tone: progressTone)
        }
        .padding(10)
        .frame(minHeight: 98, alignment: .topLeading)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isWarning ? Color.orange : Color(nsColor: .separatorColor), lineWidth: isWarning ? 1.5 : 1)
        )
    }
}

private struct ThresholdSlider: View {
    let title: String
    let symbolName: String
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Label(title, systemImage: symbolName)
                Spacer()
                Text("\(Int((value * 100).rounded()))%")
                    .monospacedDigit()
            }
            .font(.caption)
            Slider(value: $value, in: 0.2...0.99, step: 0.01)
                .help(title)
        }
    }
}

private struct UsageBar: View {
    let progress: Double?
    let tone: VitalProgressTone

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(nsColor: .separatorColor).opacity(0.45))
                if let progress {
                    Capsule()
                        .fill(barColor(for: tone))
                        .frame(width: proxy.size.width * min(1, max(0, progress)))
                }
            }
        }
        .frame(height: 5)
    }

    func barColor(for tone: VitalProgressTone) -> Color {
        switch tone {
        case .critical:
            return .red
        case .warning:
            return .orange
        case .positive:
            return .green
        case .normal, .unavailable:
            return .accentColor
        }
    }
}

private struct HighUsageProcessRow: View {
    let process: DisplayProcessResource
    let isLimited: Bool
    let isPaused: Bool
    let ignore: () -> Void
    let limit: () -> Void
    let restore: () -> Void
    let pause: () -> Void
    let resume: () -> Void
    let quit: () -> Void
    let requestForceQuit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: process.icon)
                .resizable()
                .interpolation(.high)
                .frame(width: 32, height: 32)
                .clipShape(RoundedRectangle(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(process.snapshot.displayName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if isLimited {
                        Text("Limited")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                            .lineLimit(1)
                    }
                    if isPaused {
                        Text("Paused")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.red)
                            .lineLimit(1)
                    }
                    if !process.action.allowsQuit, let reason = process.action.reason {
                        Text(reason)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                HStack(spacing: 10) {
                    Label(String(format: "%.1f%% CPU", process.snapshot.cpuPercent), systemImage: "cpu")
                    Label(ResourceFormat.bytes(process.snapshot.residentMemoryBytes), systemImage: "memorychip")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            Button(action: ignore) {
                Image(systemName: "eye.slash")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .help("Ignore \(process.snapshot.displayName)")

            Button(action: isLimited ? restore : limit) {
                Image(systemName: isLimited ? "arrow.uturn.up.circle" : "arrow.down.circle")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .disabled(!process.action.allowsLimit)
            .help(
                process.action.allowsLimit
                    ? (isLimited ? "Restore \(process.snapshot.displayName)" : "Limit \(process.snapshot.displayName)")
                    : process.action.reason ?? "Read-only"
            )

            Button(action: isPaused ? resume : pause) {
                Image(systemName: isPaused ? "play.circle" : "pause.circle")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .disabled(!process.action.allowsPause)
            .help(
                process.action.allowsPause
                    ? (isPaused ? "Resume \(process.snapshot.displayName)" : "Pause \(process.snapshot.displayName)")
                    : process.action.reason ?? "Read-only"
            )

            Button(action: quit) {
                Image(systemName: "power")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .disabled(!process.action.allowsQuit)
            .help(process.action.allowsQuit ? "Quit \(process.snapshot.displayName)" : process.action.reason ?? "Read-only")

            Button(action: requestForceQuit) {
                Image(systemName: "exclamationmark.octagon")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .disabled(!process.action.allowsForceQuit)
            .help(
                process.action.allowsForceQuit
                    ? "Force quit \(process.snapshot.displayName)"
                    : process.action.reason ?? "Read-only"
            )
        }
        .padding(9)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct ResourceMessage: View {
    let symbolName: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbolName)
                .frame(width: 16)
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct SensorLine: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
            Spacer()
            Text(value)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}
