import SwiftUI

struct FloatingLauncherView: View {
    let openShelf: () -> Void
    let quitApp: () -> Void
    let hoverChanged: (Bool) -> Void

    @State private var isExpanded = false

    var body: some View {
        ZStack {
            if isExpanded {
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
        .frame(width: isExpanded ? 176 : 92, height: isExpanded ? 38 : 14)
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                isExpanded = hovering
            }
            hoverChanged(hovering)
        }
    }
}
