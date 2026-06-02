import NotchShelfCore
import SwiftUI

struct FloatingLauncherView: View {
    let topObstructionHeight: CGFloat
    let openShelf: () -> Void
    let quitApp: () -> Void
    let hoverChanged: (Bool) -> Void

    @State private var isExpanded = false
    @State private var openedDuringCurrentHover = false

    private var expandedTotalHeight: CGFloat {
        FloatingLauncherLayout.expandedWindowSize(topObstructionHeight: topObstructionHeight).height
    }

    private var collapsedWindowSize: CGSize {
        FloatingLauncherLayout.collapsedWindowSize(topObstructionHeight: topObstructionHeight)
    }

    private var shouldExtendCollapsedHotZone: Bool {
        topObstructionHeight > 0
    }

    var body: some View {
        ZStack {
            if isExpanded {
                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: FloatingLauncherLayout.hoverZoneHeight + topObstructionHeight)
                    HStack(spacing: 8) {
                        Button(action: openShelf) {
                            HStack(spacing: 7) {
                                Image(systemName: "rectangle.grid.2x2")
                                Text("Notch Shelf")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .frame(height: 28)
                            .padding(.horizontal, 10)
                        }
                        .buttonStyle(.plain)
                        .help("Open Notch Shelf")

                        Divider()
                            .frame(height: 18)

                        Button(action: quitApp) {
                            Image(systemName: "xmark")
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.plain)
                        .help("Quit Notch Shelf")
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(.regularMaterial)
                    .clipShape(Capsule())
                    .transition(.scale(scale: 0.82).combined(with: .opacity))
                }
            } else {
                VStack(spacing: 0) {
                    if shouldExtendCollapsedHotZone {
                        Color.clear
                            .frame(height: FloatingLauncherLayout.hoverZoneHeight + topObstructionHeight)
                    }
                    Capsule()
                        .fill(.regularMaterial)
                        .overlay(
                            Capsule()
                                .stroke(Color.primary.opacity(0.16), lineWidth: 1)
                        )
                        .frame(width: 64, height: 7)
                        .opacity(0.38)
                        .help("Hover to reveal Notch Shelf")
                        .frame(height: FloatingLauncherLayout.collapsedSize.height)
                }
            }
        }
        .frame(
            width: isExpanded ? FloatingLauncherLayout.expandedControlSize.width : collapsedWindowSize.width,
            height: isExpanded ? expandedTotalHeight : collapsedWindowSize.height
        )
        .contentShape(Rectangle())
        .onHover(perform: handleHover)
    }

    private func handleHover(_ hovering: Bool) {
        if hovering {
            if !isExpanded {
                withAnimation(.easeOut(duration: 0.14)) {
                    isExpanded = true
                }
                hoverChanged(true)
            }

            if !openedDuringCurrentHover {
                openedDuringCurrentHover = true
                openShelf()
            }
        } else {
            openedDuringCurrentHover = false
            guard isExpanded else { return }
            withAnimation(.easeOut(duration: 0.14)) {
                isExpanded = false
            }
            hoverChanged(false)
        }
    }
}
