import Combine
import Darwin
import Foundation
import IOKit.ps
import NotchShelfCore

@MainActor
final class SystemMetricsProvider: ObservableObject {
    @Published private(set) var snapshot: SystemResourceSnapshot = .unavailable()
    @Published private(set) var history = ResourceHistory()

    private var timer: Timer?
    private var previousCPU: CPUCounters?
    private var previousNetwork: NetworkCounters?
    private var previousNetworkTimestamp: Date?

    func start() {
        refresh()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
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
        let now = Date()
        let nextSnapshot = SystemResourceSnapshot(
            timestamp: now,
            cpuUsage: collectCPUUsage(),
            loadAverage: collectLoadAverage(),
            memory: collectMemory(),
            disk: collectDisk(),
            network: collectNetwork(now: now),
            battery: collectBattery()
        )
        snapshot = nextSnapshot
        history.record(nextSnapshot)
    }
}

private struct CPUCounters {
    let user: UInt64
    let system: UInt64
    let idle: UInt64
    let nice: UInt64

    var busy: UInt64 { user + system + nice }
    var total: UInt64 { busy + idle }
}

private struct NetworkCounters {
    let received: UInt64
    let transmitted: UInt64
}

private extension SystemMetricsProvider {
    func collectCPUUsage() -> Double? {
        guard let counters = readCPUCounters() else { return nil }
        defer { previousCPU = counters }
        guard let previousCPU else { return nil }

        let busyDelta = counters.busy > previousCPU.busy ? counters.busy - previousCPU.busy : 0
        let totalDelta = counters.total > previousCPU.total ? counters.total - previousCPU.total : 0
        guard totalDelta > 0 else { return nil }

        return min(1, max(0, Double(busyDelta) / Double(totalDelta)))
    }

    func readCPUCounters() -> CPUCounters? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }

        return CPUCounters(
            user: UInt64(info.cpu_ticks.0),
            system: UInt64(info.cpu_ticks.1),
            idle: UInt64(info.cpu_ticks.2),
            nice: UInt64(info.cpu_ticks.3)
        )
    }

    func collectLoadAverage() -> Double? {
        var loads = [Double](repeating: 0, count: 3)
        return getloadavg(&loads, 3) > 0 ? loads[0] : nil
    }

    func collectMemory() -> MemorySnapshot {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else {
            return MemorySnapshot(usedBytes: nil, totalBytes: nil, pressure: .unavailable)
        }

        let pageSize = Int64(getpagesize())
        let totalBytes = Int64(ProcessInfo.processInfo.physicalMemory)
        let usedBytes = MemoryUsageCalculator.activityMonitorUsedBytes(
            pageSize: pageSize,
            internalPageCount: UInt64(stats.internal_page_count),
            wiredPageCount: UInt64(stats.wire_count)
        ) ?? 0
        let usage = totalBytes > 0 ? Double(usedBytes) / Double(totalBytes) : 0
        let pressure: MemorySnapshot.Pressure

        if usage >= 0.9 {
            pressure = .critical
        } else if usage >= 0.75 {
            pressure = .warning
        } else {
            pressure = .nominal
        }

        return MemorySnapshot(usedBytes: usedBytes, totalBytes: totalBytes, pressure: pressure)
    }

    func collectDisk() -> DiskSnapshot {
        let root = URL(fileURLWithPath: "/")
        guard let values = try? root.resourceValues(forKeys: [
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeTotalCapacityKey
        ]) else {
            return DiskSnapshot(usedBytes: nil, totalBytes: nil, freeBytes: nil)
        }

        let total = values.volumeTotalCapacity.map(Int64.init)
        let free = values.volumeAvailableCapacityForImportantUsage
        let used = total.flatMap { totalBytes in
            free.map { max(0, totalBytes - $0) }
        }

        return DiskSnapshot(usedBytes: used, totalBytes: total, freeBytes: free)
    }

    func collectNetwork(now: Date) -> NetworkSnapshot {
        guard let counters = readNetworkCounters() else {
            return NetworkSnapshot(receiveBytesPerSecond: nil, transmitBytesPerSecond: nil)
        }
        defer {
            previousNetwork = counters
            previousNetworkTimestamp = now
        }
        guard let previousNetwork, let previousNetworkTimestamp else {
            return NetworkSnapshot(receiveBytesPerSecond: nil, transmitBytesPerSecond: nil)
        }

        let elapsed = now.timeIntervalSince(previousNetworkTimestamp)
        guard elapsed > 0 else {
            return NetworkSnapshot(receiveBytesPerSecond: nil, transmitBytesPerSecond: nil)
        }

        let receivedDelta = counters.received > previousNetwork.received ? counters.received - previousNetwork.received : 0
        let transmittedDelta = counters.transmitted > previousNetwork.transmitted
            ? counters.transmitted - previousNetwork.transmitted
            : 0

        return NetworkSnapshot(
            receiveBytesPerSecond: Int64(Double(receivedDelta) / elapsed),
            transmitBytesPerSecond: Int64(Double(transmittedDelta) / elapsed)
        )
    }

    func readNetworkCounters() -> NetworkCounters? {
        var interfacesPointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfacesPointer) == 0, let first = interfacesPointer else { return nil }
        defer { freeifaddrs(interfacesPointer) }

        var received: UInt64 = 0
        var transmitted: UInt64 = 0
        var pointer: UnsafeMutablePointer<ifaddrs>? = first

        while let current = pointer {
            let interface = current.pointee
            if interface.ifa_addr?.pointee.sa_family == UInt8(AF_LINK),
               let dataPointer = interface.ifa_data {
                let data = dataPointer.assumingMemoryBound(to: if_data.self).pointee
                let name = String(cString: interface.ifa_name)
                if !name.hasPrefix("lo") {
                    received += UInt64(data.ifi_ibytes)
                    transmitted += UInt64(data.ifi_obytes)
                }
            }
            pointer = interface.ifa_next
        }

        return NetworkCounters(received: received, transmitted: transmitted)
    }

    func collectBattery() -> BatterySnapshot {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sourceList = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef],
              let source = sourceList.first,
              let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue()
                as? [String: Any] else {
            return BatterySnapshot(level: nil, isCharging: nil, powerSource: nil)
        }

        let current = numericValue(description[kIOPSCurrentCapacityKey as String])
        let maximum = numericValue(description[kIOPSMaxCapacityKey as String])
        let level = current.flatMap { currentValue in
            maximum.map { maxValue in maxValue > 0 ? currentValue / maxValue : 0 }
        }
        let state = description[kIOPSPowerSourceStateKey as String] as? String
        let isCharging = description[kIOPSIsChargingKey as String] as? Bool

        return BatterySnapshot(level: level, isCharging: isCharging, powerSource: state)
    }

    func numericValue(_ value: Any?) -> Double? {
        if let value = value as? Double {
            return value
        }
        if let value = value as? Int {
            return Double(value)
        }
        if let value = value as? NSNumber {
            return value.doubleValue
        }
        return nil
    }
}
