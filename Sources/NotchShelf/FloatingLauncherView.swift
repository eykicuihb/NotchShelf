import SwiftUI

struct FloatingLauncherView: View {
    let topObstructionHeight: CGFloat
    let openShelf: () -> Void
    let quitApp: () -> Void
    let hoverChanged: (Bool) -> Void

    private enum Metrics {
        static let hoverZoneHeight: CGFloat = 40
        static let expandedControlWidth: CGFloat = 176
        static let expandedControlHeight: CGFloat = 38
        static let collapsedWidth: CGFloat = 92
        static let collapsedHeight: CGFloat = 14
    }

    @State private var isExpanded = false

    private var expandedTotalHeight: CGFloat {
        Metrics.hoverZoneHeight + topObstructionHeight + Metrics.expandedControlHeight
    }

    var body: some View {
        ZStack {
            if isExpanded {
                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: Metrics.hoverZoneHeight + topObstructionHeight)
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
                Capsule()
                    .fill(.regularMaterial)
                    .overlay(
                        Capsule()
                            .stroke(Color.primary.opacity(0.16), lineWidth: 1)
                    )
                    .frame(width: 64, height: 7)
                    .opacity(0.38)
                    .help("Hover to reveal Notch Shelf")
            }
        }
        .frame(
            width: isExpanded ? Metrics.expandedControlWidth : Metrics.collapsedWidth,
            height: isExpanded ? expandedTotalHeight : Metrics.collapsedHeight
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                isExpanded = hovering
            }
            hoverChanged(hovering)
            if hovering {
                openShelf()
            }
        }
    }
}
