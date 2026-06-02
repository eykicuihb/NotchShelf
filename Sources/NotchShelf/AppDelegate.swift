import AppKit
import Carbon
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private enum FloatingLauncherMetrics {
        static let collapsedSize = NSSize(width: 92, height: 14)
        static let expandedControlSize = NSSize(width: 176, height: 38)
        static let hoverZoneHeight: CGFloat = 40
        static let topInset: CGFloat = 3

        static func topObstructionHeight(for screen: NSScreen) -> CGFloat {
            screen.frame.maxY - screen.visibleFrame.maxY
        }
    }

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var launcherWindow: NSPanel?
    private let appProvider = WorkspaceAppProvider()
    private let menuBarSnapshotProvider = MenuBarSnapshotProvider()

    private var hotkeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        configurePopover()
        configureFloatingLauncher()
        configureGlobalHotkey()
        menuBarSnapshotProvider.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        unregisterGlobalHotkey()
    }

    private func configureGlobalHotkey() {
        // Control-Option-Command-N (keyCode 45 = 'N')
        let modifiers: UInt32 = UInt32(controlKey) | UInt32(optionKey) | UInt32(cmdKey)
        let keyCode: UInt32 = 45

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )

        let handlerCallback: EventHandlerUPP = { _, event, userData -> OSStatus in
            guard let userData else { return OSStatus(eventNotHandledErr) }
            let delegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
            Task { @MainActor in
                delegate.handleGlobalHotkey()
            }
            return noErr
        }

        let eventTarget = GetApplicationEventTarget()
        guard eventTarget != nil else { return }

        var handler: EventHandlerRef?
        let installStatus = InstallEventHandler(
            eventTarget,
            handlerCallback,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handler
        )

        guard installStatus == noErr, handler != nil else { return }
        eventHandler = handler

        var hotkey: EventHotKeyRef?
        let registerStatus = RegisterEventHotKey(
            keyCode,
            modifiers,
            EventHotKeyID(signature: OSType(0x4E534846), id: 1), // "NSHF"
            eventTarget,
            0,
            &hotkey
        )

        guard registerStatus == noErr, hotkey != nil else {
            RemoveEventHandler(handler)
            eventHandler = nil
            return
        }
        hotkeyRef = hotkey
    }

    private func unregisterGlobalHotkey() {
        if let hotkeyRef {
            UnregisterEventHotKey(hotkeyRef)
            self.hotkeyRef = nil
        }
        if let eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
    }

    private func handleGlobalHotkey() {
        toggleShelfFromHotkey()
    }

    private func toggleShelfFromHotkey() {
        guard let statusItem, let button = statusItem.button, popover != nil else { return }
        toggleShelfPopover(relativeTo: button, edge: .minY)
    }

    private func configureStatusItem() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let image = NSImage(systemSymbolName: "rectangle.grid.2x2", accessibilityDescription: "Notch Shelf")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.title = " Shelf"
        statusItem.button?.toolTip = "Notch Shelf"
        statusItem.button?.target = self
        statusItem.button?.action = #selector(toggleShelf)
        self.statusItem = statusItem
    }

    private func configurePopover() {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentSize = NSSize(width: 420, height: 520)
        popover.contentViewController = NSHostingController(
            rootView: ShelfView(
                appProvider: appProvider,
                menuBarSnapshotProvider: menuBarSnapshotProvider,
                activateApp: { [weak self] processIdentifier in
                    Task { @MainActor in
                        self?.appProvider.activate(processIdentifier: processIdentifier)
                        self?.popover?.performClose(nil)
                    }
                },
                quitApp: {
                    Task { @MainActor in
                        NSApplication.shared.terminate(nil)
                    }
                }
            )
        )
        self.popover = popover
    }

    private func configureFloatingLauncher() {
        let topObstruction = NSScreen.main.map(FloatingLauncherMetrics.topObstructionHeight) ?? 0
        let launcherView = FloatingLauncherView(
            topObstructionHeight: topObstruction,
            openShelf: { [weak self] in
                self?.showShelfFromFloatingLauncher()
            },
            quitApp: {
                NSApplication.shared.terminate(nil)
            },
            hoverChanged: { [weak self] isExpanded in
                self?.setFloatingLauncherExpanded(isExpanded)
            }
        )
        let hostingView = NSHostingView(rootView: launcherView)
        hostingView.frame = NSRect(origin: .zero, size: FloatingLauncherMetrics.collapsedSize)

        let panel = NSPanel(
            contentRect: hostingView.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentView = hostingView
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isOpaque = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        positionFloatingLauncher(panel, isExpanded: false)
        panel.orderFrontRegardless()
        self.launcherWindow = panel
    }

    private func setFloatingLauncherExpanded(_ isExpanded: Bool) {
        guard let panel = launcherWindow, let screen = NSScreen.main else { return }
        let topObstruction = FloatingLauncherMetrics.topObstructionHeight(for: screen)
        let size = isExpanded
            ? NSSize(width: FloatingLauncherMetrics.expandedControlSize.width,
                     height: FloatingLauncherMetrics.hoverZoneHeight + topObstruction + FloatingLauncherMetrics.expandedControlSize.height)
            : FloatingLauncherMetrics.collapsedSize
        panel.setContentSize(size)
        panel.contentView?.frame = NSRect(origin: .zero, size: size)
        positionFloatingLauncher(panel, isExpanded: isExpanded)
    }

    private func positionFloatingLauncher(_ panel: NSPanel, isExpanded: Bool) {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let panelSize = panel.frame.size
        let x = screenFrame.midX - panelSize.width / 2
        let y = screenFrame.maxY - panelSize.height - FloatingLauncherMetrics.topInset
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    @objc private func toggleShelf() {
        guard let button = statusItem?.button, popover != nil else { return }
        toggleShelfPopover(relativeTo: button, edge: .minY)
    }

    private func showShelfFromFloatingLauncher() {
        guard let view = launcherWindow?.contentView else { return }
        showShelf(relativeTo: view, edge: .minY)
    }

    private func toggleShelfPopover(relativeTo view: NSView, edge: NSRectEdge) {
        guard let popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showShelf(relativeTo: view, edge: edge)
        }
    }

    private func showShelf(relativeTo view: NSView, edge: NSRectEdge) {
        appProvider.refresh()
        menuBarSnapshotProvider.captureNow()
        popover?.show(relativeTo: view.bounds, of: view, preferredEdge: edge)
    }
}
