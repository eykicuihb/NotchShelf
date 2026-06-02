import AppKit
import Combine
import CoreGraphics

enum SnapshotState {
    case waiting
    case captured(NSImage)
    case unavailable
}

@MainActor
final class MenuBarSnapshotProvider: ObservableObject {
    @Published private(set) var state: SnapshotState = .waiting

    private var timer: Timer?

    func start() {
        captureNow()
        guard timer == nil else { return }

        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.captureNow()
            }
        }
    }

    func captureNow() {
        guard let image = captureRightSideMenuBar() else {
            state = .unavailable
            return
        }

        state = .captured(image)
    }

    private func captureRightSideMenuBar() -> NSImage? {
        let displayID = CGMainDisplayID()
        let displayBounds = CGDisplayBounds(displayID)
        let menuBarHeight = resolvedMenuBarHeight(displayBounds: displayBounds)
        let captureWidth = min(displayBounds.width, 680)
        let captureRect = CGRect(
            x: displayBounds.maxX - captureWidth,
            y: displayBounds.minY,
            width: captureWidth,
            height: menuBarHeight
        )

        guard let cgImage = CGWindowListCreateImage(
            captureRect,
            .optionOnScreenOnly,
            kCGNullWindowID,
            [.bestResolution]
        ) else {
            return nil
        }

        return NSImage(
            cgImage: cgImage,
            size: NSSize(width: cgImage.width, height: cgImage.height)
        )
    }

    private func resolvedMenuBarHeight(displayBounds: CGRect) -> CGFloat {
        guard let screen = NSScreen.main else {
            return 32
        }

        let appKitMenuBarHeight = screen.frame.maxY - screen.visibleFrame.maxY
        return min(max(appKitMenuBarHeight, 28), min(displayBounds.height, 64))
    }
}
