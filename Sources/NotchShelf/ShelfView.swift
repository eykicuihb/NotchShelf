import SwiftUI

private enum ShelfMetrics {
    static let toolbarIconButtonSize: CGFloat = 24
}

struct ShelfView: View {
    @ObservedObject var appProvider: WorkspaceAppProvider
    @ObservedObject var menuBarSnapshotProvider: MenuBarSnapshotProvider
    let activateApp: (Int32) -> Void
    let quitApp: () -> Void

    @State private var query = ""

    private let columns = [
        GridItem(.adaptive(minimum: 78), spacing: 12)
    ]

    private var filteredApps: [DisplayApp] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return appProvider.apps }

        return appProvider.apps.filter { app in
            app.app.displayName.localizedCaseInsensitiveContains(trimmedQuery)
                || app.app.bundleIdentifier?.localizedCaseInsensitiveContains(trimmedQuery) == true
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.grid.2x2")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Notch Shelf")
                        .font(.headline)
                    Text("\(filteredApps.count) running apps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    appProvider.refresh()
                    menuBarSnapshotProvider.captureNow()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: ShelfMetrics.toolbarIconButtonSize, height: ShelfMetrics.toolbarIconButtonSize)
                }
                .buttonStyle(.borderless)
                .frame(width: ShelfMetrics.toolbarIconButtonSize, height: ShelfMetrics.toolbarIconButtonSize)
                .help("Refresh apps and status bar snapshot")

                Button {
                    quitApp()
                } label: {
                    Image(systemName: "power")
                        .frame(width: ShelfMetrics.toolbarIconButtonSize, height: ShelfMetrics.toolbarIconButtonSize)
                }
                .buttonStyle(.borderless)
                .frame(width: ShelfMetrics.toolbarIconButtonSize, height: ShelfMetrics.toolbarIconButtonSize)
                .help("Quit Notch Shelf")
            }

            MenuBarSnapshotStrip(provider: menuBarSnapshotProvider)

            TextField("Search apps", text: $query)
                .textFieldStyle(.roundedBorder)

            ScrollView {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                    ForEach(filteredApps) { displayApp in
                        AppTile(displayApp: displayApp) {
                            activateApp(displayApp.app.processIdentifier)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(16)
        .frame(width: 420, height: 520)
    }
}

private struct AppTile: View {
    let displayApp: DisplayApp
    let activate: () -> Void

    var body: some View {
        Button(action: activate) {
            VStack(spacing: 7) {
                Image(nsImage: displayApp.icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(alignment: .topTrailing) {
                        if displayApp.app.isActive {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 9, height: 9)
                                .offset(x: 2, y: -2)
                        }
                    }

                Text(displayApp.app.displayName)
                    .font(.caption)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(width: 72, height: 28, alignment: .top)
            }
            .frame(width: 78, height: 78)
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .help(displayApp.app.bundleIdentifier ?? displayApp.app.displayName)
    }
}

private struct MenuBarSnapshotStrip: View {
    @ObservedObject var provider: MenuBarSnapshotProvider

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "menubar.rectangle")
                    .font(.caption)
                Text("Status bar snapshot")
                    .font(.caption.weight(.semibold))
                Spacer()
                Button {
                    provider.captureNow()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: ShelfMetrics.toolbarIconButtonSize, height: ShelfMetrics.toolbarIconButtonSize)
                }
                .buttonStyle(.borderless)
                .frame(width: ShelfMetrics.toolbarIconButtonSize, height: ShelfMetrics.toolbarIconButtonSize)
                .help("Refresh status bar snapshot")
            }

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(nsColor: .controlBackgroundColor))

                switch provider.state {
                case .waiting:
                    HStack(spacing: 8) {
                        Image(systemName: "camera.metering.unknown")
                        Text("Waiting for snapshot")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                case .captured(let image):
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .padding(.horizontal, 6)
                        .padding(.vertical, 5)

                case .unavailable:
                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            Image(systemName: "camera.metering.unknown")
                            Text("Screen capture unavailable")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Button("Open Screen & System Audio Settings") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.caption2)
                        .buttonStyle(.link)
                    }
                    .padding(.vertical, 4)
                }
            }
            .frame(height: 52)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
            )
        }
    }
}
