import CoreGraphics

public enum FloatingLauncherLayout {
    public static let hoverZoneWidth: CGFloat = 92
    public static let notchedHoverZoneWidth: CGFloat = 176
    public static let hoverZoneHeight: CGFloat = 40
    public static let topInset: CGFloat = 3

    public static func topObstructionHeight(frameMaxY: CGFloat, visibleFrameMaxY: CGFloat) -> CGFloat {
        max(0, frameMaxY - visibleFrameMaxY)
    }

    public static func collapsedWindowSize(topObstructionHeight: CGFloat) -> CGSize {
        let obstruction = max(0, topObstructionHeight)
        return CGSize(
            width: obstruction > 0 ? notchedHoverZoneWidth : hoverZoneWidth,
            height: hoverZoneHeight + obstruction
        )
    }

    public static func expandedWindowSize(topObstructionHeight: CGFloat) -> CGSize {
        collapsedWindowSize(topObstructionHeight: topObstructionHeight)
    }
}
