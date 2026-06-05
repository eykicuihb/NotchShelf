import CoreGraphics
import Foundation
import NotchShelfCore

@discardableResult
func check(_ condition: @autoclosure () -> Bool, _ message: String) -> Bool {
    if condition() {
        return true
    }

    FileHandle.standardError.write(Data("Check failed: \(message)\n".utf8))
    exit(1)
}

let externalCollapsedSize = FloatingLauncherLayout.collapsedWindowSize(topObstructionHeight: 0)
check(externalCollapsedSize.width == 92, "external hover-only launcher should stay narrow")
check(externalCollapsedSize.height == 40, "external hover-only launcher should expose a transparent top-center hot zone")

let notchedTopObstruction: CGFloat = 28
let notchedCollapsedSize = FloatingLauncherLayout.collapsedWindowSize(
    topObstructionHeight: notchedTopObstruction
)
check(notchedCollapsedSize.width == 176, "notched collapsed launcher should cover the notch-width hot zone")
check(
    notchedCollapsedSize.height == notchedTopObstruction,
    "notched hover-only launcher should stay inside the top obstruction"
)

let expandedSize = FloatingLauncherLayout.expandedWindowSize(topObstructionHeight: notchedTopObstruction)
check(expandedSize.width == 176, "expanded compatibility size should keep the notch-width hot zone")
check(expandedSize.height == notchedTopObstruction, "expanded compatibility size should stay inside the top obstruction")

let clippedObstruction = FloatingLauncherLayout.topObstructionHeight(frameMaxY: 900, visibleFrameMaxY: 940)
check(clippedObstruction == 0, "top obstruction should never be negative")

let displayFrame = CGRect(x: 0, y: 0, width: 1_512, height: 982)
let notchedHotZone = FloatingLauncherLayout.hotZoneFrame(
    in: displayFrame,
    topObstructionHeight: notchedTopObstruction
)
check(notchedHotZone.maxY == displayFrame.maxY, "hover hot zone should touch the physical top edge")
check(
    notchedHotZone.minY == displayFrame.maxY - notchedTopObstruction,
    "notched hover hot zone should not extend below the top obstruction"
)
check(
    notchedHotZone.contains(CGPoint(x: displayFrame.midX, y: displayFrame.maxY - 1)),
    "hover hot zone should include the notch-adjacent top center"
)
check(
    !notchedHotZone.contains(CGPoint(x: displayFrame.midX, y: displayFrame.maxY - notchedTopObstruction - 1)),
    "hover hot zone should not trigger below the notch/menu-bar obstruction"
)

var initiallyInsideHoverGate = FloatingLauncherHoverGate(initiallyInside: true)
check(
    !initiallyInsideHoverGate.update(isInside: true, isShelfVisible: false),
    "launcher should not auto-open when the pointer starts inside the hot zone"
)
check(
    !initiallyInsideHoverGate.update(isInside: false, isShelfVisible: false),
    "leaving the hot zone should only arm the launcher"
)
check(
    !initiallyInsideHoverGate.update(isInside: true, isShelfVisible: false),
    "re-entering the hot zone should wait for a real hover"
)
check(
    initiallyInsideHoverGate.update(isInside: true, isShelfVisible: false),
    "staying in the hot zone long enough should open the shelf"
)
check(
    !initiallyInsideHoverGate.update(isInside: true, isShelfVisible: false),
    "staying inside the hot zone should not repeatedly open the shelf"
)

check(ResourceFormat.percent(0.344) == "34%", "percent formatter should round fractional usage")
check(ResourceFormat.percent(nil) == "Unavailable", "percent formatter should render nil as unavailable")
check(ResourceFormat.bytes(1_073_741_824) == "1.0 GB", "byte formatter should render GiB values")
check(ResourceFormat.bytes(nil) == "Unavailable", "byte formatter should render nil as unavailable")
check(ResourceFormat.rate(bytesPerSecond: 1_250_000) == "1.3 MB/s", "rate formatter should render decimal MB/s")
check(
    VitalProgressTone.resourceUsage(progress: 0.95) == .critical,
    "high resource usage should be critical"
)
check(
    VitalProgressTone.battery(level: 0.82, isCharging: false) == .positive,
    "healthy battery level should be positive"
)
check(
    VitalProgressTone.battery(level: 0.24, isCharging: false) == .warning,
    "low battery level should warn before it is critical"
)
check(
    VitalProgressTone.battery(level: 0.3, isCharging: false) == .warning,
    "battery at the low threshold should still warn"
)
check(
    VitalProgressTone.battery(level: 0.1, isCharging: false) == .critical,
    "nearly empty battery should be critical"
)
check(
    VitalProgressTone.battery(level: 0.15, isCharging: false) == .critical,
    "battery at the empty threshold should be critical"
)
check(
    VitalProgressTone.battery(level: 0.1, isCharging: true) == .positive,
    "charging battery should not use the critical tone"
)
check(
    VitalProgressTone.remainingQuota(remainingRatio: 0.81) == .positive,
    "healthy Codex remaining quota should use a positive tone"
)
check(
    VitalProgressTone.remainingQuota(remainingRatio: 0.18) == .warning,
    "low Codex remaining quota should warn before it is exhausted"
)

let codexUsageResponseLine = """
{"id":2,"result":{"rateLimits":{"limitId":"codex","limitName":null,"primary":{"usedPercent":19,"windowDurationMins":300,"resetsAt":1780568663},"secondary":{"usedPercent":3,"windowDurationMins":10080,"resetsAt":1781155463},"credits":{"hasCredits":false,"unlimited":false,"balance":"0"},"planType":"plus","rateLimitReachedType":null},"rateLimitsByLimitId":{"codex":{"limitId":"codex","limitName":null,"primary":{"usedPercent":19,"windowDurationMins":300,"resetsAt":1780568663},"secondary":{"usedPercent":3,"windowDurationMins":10080,"resetsAt":1781155463},"credits":{"hasCredits":false,"unlimited":false,"balance":"0"},"planType":"plus","rateLimitReachedType":null}}}}
"""
let codexUsage = try CodexUsageSnapshot.decodeAppServerResponseLine(
    codexUsageResponseLine,
    fetchedAt: Date(timeIntervalSince1970: 1_780_568_000),
    source: "test"
)
check(
    abs((codexUsage.primaryRemainingRatio ?? 0) - 0.81) < 0.0001,
    "Codex primary remaining ratio should invert usedPercent"
)
check(
    abs((codexUsage.secondaryRemainingRatio ?? 0) - 0.97) < 0.0001,
    "Codex secondary remaining ratio should invert usedPercent"
)
check(
    CodexUsageFormatter.primaryValue(codexUsage) == "81% left",
    "Codex usage formatter should render remaining quota"
)
check(
    CodexUsageFormatter.windowLabel(minutes: 300) == "5h window",
    "Codex usage formatter should describe 5-hour quota windows"
)
check(
    CodexUsageFormatter.windowLabel(minutes: 10_080) == "7d window",
    "Codex usage formatter should describe weekly quota windows"
)
check(
    ResourceShelfLayout.topAppListMinimumVisibleRows >= 3,
    "resource shelf should reserve room for at least three top app rows"
)
check(
    ResourceShelfLayout.topAppListMinimumHeight >= (
        ResourceShelfLayout.topAppRowApproximateHeight * Double(ResourceShelfLayout.topAppListMinimumVisibleRows)
            + ResourceShelfLayout.topAppRowSpacing * Double(ResourceShelfLayout.topAppListMinimumVisibleRows - 1)
    ),
    "resource shelf list minimum height should match its visible-row target"
)
check(
    MemoryUsageCalculator.activityMonitorUsedBytes(
        pageSize: 16_384,
        internalPageCount: 1_980_635,
        wiredPageCount: 421_045
    ) == 39_349_125_120,
    "memory used should match Activity Monitor-style anonymous plus wired pages"
)

let metricSnapshot = SystemResourceSnapshot.unavailable(now: Date(timeIntervalSince1970: 1_000))
check(metricSnapshot.cpuUsage == nil, "unavailable snapshot should not fake CPU usage")
check(metricSnapshot.memory.usedBytes == nil, "unavailable snapshot should not fake memory usage")
check(metricSnapshot.timestamp.timeIntervalSince1970 == 1_000, "unavailable snapshot should preserve timestamp")

let statusSnapshot = SystemResourceSnapshot(
    timestamp: Date(timeIntervalSince1970: 2_000),
    cpuUsage: 0.34,
    loadAverage: 1.2,
    memory: MemorySnapshot(usedBytes: 6, totalBytes: 10, pressure: .nominal),
    disk: DiskSnapshot(usedBytes: 3, totalBytes: 10, freeBytes: 7),
    network: NetworkSnapshot(receiveBytesPerSecond: 1_250_000, transmitBytesPerSecond: 640_000),
    battery: BatterySnapshot(level: 0.82, isCharging: false, powerSource: "Battery")
)
check(StatusBarMetricKind.defaultKind == .memory, "status bar should default to memory usage")
check(
    StatusBarMetricKind(rawValue: "not-a-real-metric") == nil,
    "unknown persisted status metric should not decode"
)
check(
    StatusBarMetricFormatter.title(for: statusSnapshot, kind: .memory) == "60%",
    "memory status metric should render used memory percentage"
)
check(
    StatusBarMetricFormatter.title(for: statusSnapshot, kind: .cpu) == "34%",
    "cpu status metric should render cpu percentage"
)
check(
    StatusBarMetricFormatter.title(for: statusSnapshot, kind: .disk) == "70%",
    "disk status metric should render free disk percentage"
)
check(
    StatusBarMetricFormatter.title(for: statusSnapshot, kind: .network) == "1.3 MB/s",
    "network status metric should render receive rate"
)
check(
    StatusBarMetricFormatter.title(for: SystemResourceSnapshot.unavailable(), kind: .memory) == "--",
    "unavailable status metric should stay compact"
)

let thresholds = ResourceThresholds(cpuWarningUsage: 0.3, memoryWarningUsage: 0.8)
check(thresholds.isCPUWarning(statusSnapshot), "cpu threshold should flag high CPU usage")
check(!thresholds.isMemoryWarning(statusSnapshot), "memory threshold should not flag memory below threshold")
let clampedThresholds = ResourceThresholds(cpuWarningUsage: 2, memoryWarningUsage: 0.01)
check(clampedThresholds.cpuWarningUsage == 0.99, "cpu threshold should clamp high values")
check(clampedThresholds.memoryWarningUsage == 0.2, "memory threshold should clamp low values")

let psRow = ProcessUsageSample.parsePSRow("  123  501  12.5  204800 /Applications/Foo.app/Contents/MacOS/Foo")
check(psRow?.processIdentifier == 123, "ps parser should read pid")
check(psRow?.userIdentifier == 501, "ps parser should read uid")
check(psRow?.cpuPercent == 12.5, "ps parser should read cpu percent")
check(psRow?.residentMemoryBytes == 204800 * 1024, "ps parser should convert RSS KiB to bytes")
check(psRow?.command == "/Applications/Foo.app/Contents/MacOS/Foo", "ps parser should preserve command path")

let processRows = [
    ProcessResourceSnapshot(
        processIdentifier: 1,
        userIdentifier: 0,
        displayName: "launchd",
        bundleIdentifier: nil,
        command: "/sbin/launchd",
        cpuPercent: 90,
        residentMemoryBytes: 10,
        activationKind: .prohibited,
        isCurrentApp: false,
        iconKey: nil
    ),
    ProcessResourceSnapshot(
        processIdentifier: 200,
        userIdentifier: 501,
        displayName: "Preview",
        bundleIdentifier: "com.apple.Preview",
        command: "/Applications/Preview.app/Contents/MacOS/Preview",
        cpuPercent: 20,
        residentMemoryBytes: 100,
        activationKind: .regular,
        isCurrentApp: false,
        iconKey: "com.apple.Preview"
    ),
    ProcessResourceSnapshot(
        processIdentifier: 201,
        userIdentifier: 501,
        displayName: "Tiny",
        bundleIdentifier: "dev.example.Tiny",
        command: "/Applications/Tiny.app/Contents/MacOS/Tiny",
        cpuPercent: 0.1,
        residentMemoryBytes: 5,
        activationKind: .regular,
        isCurrentApp: false,
        iconKey: "dev.example.Tiny"
    )
]

check(
    ProcessResourceSnapshot.highUsage(from: processRows, limit: 2).map(\.displayName) == ["launchd", "Preview"],
    "high usage sorting should rank rows by resource pressure"
)
check(
    ProcessResourceSnapshot.rankedUsage(from: processRows, limit: 3).map(\.displayName) == ["launchd", "Preview", "Tiny"],
    "ranked usage should keep low-usage apps visible so the shelf always has controls"
)
let filteredRows = ProcessResourceFilter(ignoredAppKeys: ["com.apple.preview"])
    .visible(from: processRows, limit: 3)
check(
    filteredRows.map(\.displayName) == ["launchd", "Tiny"],
    "ignored app filter should hide matching bundle identifiers before ranking"
)
let displayNameFilteredRows = ProcessResourceFilter(ignoredAppKeys: ["tiny"])
    .visible(from: processRows, limit: 3)
check(
    displayNameFilteredRows.map(\.displayName) == ["launchd", "Preview"],
    "ignored app filter should also match display names"
)

var history = ResourceHistory(capacity: 2)
history.record(
    SystemResourceSnapshot(
        timestamp: Date(timeIntervalSince1970: 3_000),
        cpuUsage: 0.1,
        loadAverage: nil,
        memory: MemorySnapshot(usedBytes: 4, totalBytes: 10, pressure: .nominal),
        disk: DiskSnapshot(usedBytes: nil, totalBytes: nil, freeBytes: nil),
        network: NetworkSnapshot(receiveBytesPerSecond: 100, transmitBytesPerSecond: 50),
        battery: BatterySnapshot(level: nil, isCharging: nil, powerSource: nil)
    )
)
history.record(statusSnapshot)
history.record(
    SystemResourceSnapshot(
        timestamp: Date(timeIntervalSince1970: 4_000),
        cpuUsage: 0.5,
        loadAverage: nil,
        memory: MemorySnapshot(usedBytes: 8, totalBytes: 10, pressure: .warning),
        disk: DiskSnapshot(usedBytes: nil, totalBytes: nil, freeBytes: nil),
        network: NetworkSnapshot(receiveBytesPerSecond: 200, transmitBytesPerSecond: 150),
        battery: BatterySnapshot(level: nil, isCharging: nil, powerSource: nil)
    )
)
check(history.samples.count == 2, "resource history should keep only its capacity")
check(history.cpuTrend == .rising, "resource history should report rising CPU trend")
check(history.memoryTrend == .rising, "resource history should report rising memory trend")
check(history.networkReceiveTrend == .falling, "resource history should report falling network trend")
check(
    history.secondaryTrendSummary == "memory rising, network falling",
    "resource history summary should include memory and network trends"
)
check(
    ShelfClickDismissalPolicy.shouldCloseShelf(isShelfVisible: true, clickIsInsideShelf: false),
    "visible shelf should close on outside click"
)
check(
    !ShelfClickDismissalPolicy.shouldCloseShelf(isShelfVisible: true, clickIsInsideShelf: true),
    "visible shelf should stay open on inside click"
)
check(
    !ShelfClickDismissalPolicy.shouldCloseShelf(isShelfVisible: false, clickIsInsideShelf: false),
    "hidden shelf should ignore outside clicks"
)

let policy = ResourceActionPolicy(currentProcessIdentifier: 999, currentUserIdentifier: 501)
check(policy.action(for: processRows[1]).allowsQuit, "ordinary user GUI app should allow quit")
check(policy.action(for: processRows[1]).allowsLimit, "ordinary user GUI app should allow resource limiting")
check(policy.action(for: processRows[1]).allowsPause, "ordinary user GUI app should allow pause controls")
check(!policy.action(for: processRows[0]).allowsQuit, "root system process should not allow quit")
check(!policy.action(for: processRows[0]).allowsLimit, "root system process should not allow resource limiting")
check(policy.action(for: processRows[0]).reason?.contains("system") == true, "system process should explain read-only state")
let selfAction = policy.action(
        for: ProcessResourceSnapshot(
            processIdentifier: 999,
            userIdentifier: 501,
            displayName: "Notch Shelf",
            bundleIdentifier: "dev.autodev.notchshelf",
            command: "/Applications/NotchShelf.app/Contents/MacOS/NotchShelf",
            cpuPercent: 10,
            residentMemoryBytes: 100,
            activationKind: .accessory,
            isCurrentApp: true,
            iconKey: "dev.autodev.notchshelf"
        )
)
check(
    !selfAction.allowsQuit,
    "current app should not allow self-quit through resource row"
)
check(!selfAction.allowsLimit, "current app should not allow limiting itself")
check(!selfAction.allowsPause, "current app should not allow pausing itself")

print("NotchShelfCoreChecks passed")
