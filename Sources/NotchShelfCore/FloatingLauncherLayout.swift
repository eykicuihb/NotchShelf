import CoreGraphics

public enum FloatingLauncherLayout {
    public static let collapsedSize = CGSize(width: 92, height: 14)
    public static let notchedCollapsedSizeWidth: CGFloat = 176
    public static let expandedControlSize = CGSize(width: 176, height: 38)
    public static let hoverZoneHeight: CGFloat = 40
    public static let topInset: CGFloat = 3

    public static func topObstructionHeight(frameMaxY: CGFloat, visibleFrameMaxY: CGFloat) -> CGFloat {
        max(0, frameMaxY - visibleFrameMaxY)
    }

    public static func collapsedWindowSize(topObstructionHeight: CGFloat) -> CGSize {
        let obstruction = max(0, topObstructionHeight)
        guard obstruction > 0 else {
            return collapsedSize
        }

        return CGSize(
            width: notchedCollapsedSizeWidth,
            height: hoverZoneHeight + obstruction + collapsedSize.height
        )
    }

    public static func expandedWindowSize(topObstructionHeight: CGFloat) -> CGSize {
        let obstruction = max(0, topObstructionHeight)
        return CGSize(
            width: expandedControlSize.width,
            height: hoverZoneHeight + obstruction + expandedControlSize.height
        )
    }
}
