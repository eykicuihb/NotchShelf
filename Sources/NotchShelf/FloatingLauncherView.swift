import NotchShelfCore
import SwiftUI

struct FloatingLauncherView: View {
    let topObstructionHeight: CGFloat
    let openShelf: () -> Void

    @State private var openedDuringCurrentHover = false

    private var hotZoneSize: CGSize {
        FloatingLauncherLayout.collapsedWindowSize(topObstructionHeight: topObstructionHeight)
    }

    var body: some View {
        Color.clear
            .frame(width: hotZoneSize.width, height: hotZoneSize.height)
            .help("Hover to reveal Notch Shelf")
            .contentShape(Rectangle())
            .onHover(perform: handleHover)
    }

    private func handleHover(_ hovering: Bool) {
        if hovering {
            if !openedDuringCurrentHover {
                openedDuringCurrentHover = true
                openShelf()
            }
        } else {
            openedDuringCurrentHover = false
        }
    }
}
