import Foundation

public enum MemoryUsageCalculator {
    public static func activityMonitorUsedBytes(
        pageSize: Int64,
        internalPageCount: UInt64,
        wiredPageCount: UInt64
    ) -> Int64? {
        guard pageSize > 0 else { return nil }

        let (usedPages, pageOverflow) = internalPageCount.addingReportingOverflow(wiredPageCount)
        guard !pageOverflow else { return nil }

        let (usedBytes, byteOverflow) = usedPages.multipliedReportingOverflow(by: UInt64(pageSize))
        guard !byteOverflow, usedBytes <= UInt64(Int64.max) else { return nil }

        return Int64(usedBytes)
    }
}
