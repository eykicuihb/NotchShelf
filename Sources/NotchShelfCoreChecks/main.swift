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
    notchedCollapsedSize.height == 68,
    "notched hover-only launcher should extend below the top obstruction without a visible pill"
)

let expandedSize = FloatingLauncherLayout.expandedWindowSize(topObstructionHeight: notchedTopObstruction)
check(expandedSize.width == 176, "expanded compatibility size should keep the notch-width hot zone")
check(expandedSize.height == 68, "expanded compatibility size should not reserve visible controls")

let clippedObstruction = FloatingLauncherLayout.topObstructionHeight(frameMaxY: 900, visibleFrameMaxY: 940)
check(clippedObstruction == 0, "top obstruction should never be negative")

check(ResourceFormat.percent(0.344) == "34%", "percent formatter should round fractional usage")
check(ResourceFormat.percent(nil) == "Unavailable", "percent formatter should render nil as unavailable")
check(ResourceFormat.bytes(1_073_741_824) == "1.0 GB", "byte formatter should render GiB values")
check(ResourceFormat.bytes(nil) == "Unavailable", "byte formatter should render nil as unavailable")
check(ResourceFormat.rate(bytesPerSecond: 1_250_000) == "1.3 MB/s", "rate formatter should render decimal MB/s")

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
