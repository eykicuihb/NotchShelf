import Foundation

public enum ResourceShelfLayout {
    public static let panelWidth: Double = 480
    public static let panelHeight: Double = 660
    public static let topAppRowApproximateHeight: Double = 56
    public static let topAppRowSpacing: Double = 8
    public static let topAppListMinimumVisibleRows = 3
    public static let topAppListMaximumVisibleRows = 4

    public static var topAppListMinimumHeight: Double {
        listHeight(visibleRows: topAppListMinimumVisibleRows)
    }

    public static var topAppListMaximumHeight: Double {
        listHeight(visibleRows: topAppListMaximumVisibleRows)
    }

    private static func listHeight(visibleRows: Int) -> Double {
        let rows = max(1, visibleRows)
        return topAppRowApproximateHeight * Double(rows)
            + topAppRowSpacing * Double(rows - 1)
    }
}
