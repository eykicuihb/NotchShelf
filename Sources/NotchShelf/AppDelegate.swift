import AppKit
import Carbon
import NotchShelfCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var popover: NSPopover?
    private var launcherWindow: NSPanel?
    private let systemMetricsProvider = SystemMetricsProvider()
    private let processResourceProvider = ProcessResourceProvider()
    private let sensorEnhancementProvider = SensorEnhancementProvider()
    private let resourceActionController = ResourceActionController()

    private var hotkeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configurePopover()
        configureFloatingLauncher()
        configureGlobalHotkey()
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
        guard let launcherView = launcherWindow?.contentView else { return }
        toggleShelfPopover(relativeTo: launcherView, edge: .minY)
    }

    private func configurePopover() {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentSize = NSSize(width: 480, height: 580)
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: ResourceShelfView(
                systemProvider: systemMetricsProvider,
                processProvider: processResourceProvider,
                sensorProvider: sensorEnhancementProvider,
                actionController: resourceActionController,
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
        let topObstruction = NSScreen.main.map(topObstructionHeight) ?? 0
        let launcherView = FloatingLauncherView(
            topObstructionHeight: topObstruction,
            openShelf: { [weak self] in
                self?.showShelfFromFloatingLauncher()
            }
        )
        let hostingView = NSHostingView(rootView: launcherView)
        hostingView.frame = NSRect(
            origin: .zero,
            size: FloatingLauncherLayout.collapsedWindowSize(topObstructionHeight: topObstruction)
        )

        let panel = NSPanel(
            contentRect: hostingView.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentView = hostingView
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isOpaque = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        positionFloatingLauncher(panel)
        panel.orderFrontRegardless()
        self.launcherWindow = panel
    }

    private func positionFloatingLauncher(_ panel: NSPanel) {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let panelSize = panel.frame.size
        let x = screenFrame.midX - panelSize.width / 2
        let y = screenFrame.maxY - panelSize.height - FloatingLauncherLayout.topInset
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func topObstructionHeight(for screen: NSScreen) -> CGFloat {
        FloatingLauncherLayout.topObstructionHeight(
            frameMaxY: screen.frame.maxY,
            visibleFrameMaxY: screen.visibleFrame.maxY
        )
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
        startResourceProviders()
        popover?.show(relativeTo: view.bounds, of: view, preferredEdge: edge)
    }

    private func startResourceProviders() {
        systemMetricsProvider.start()
        processResourceProvider.start()
        sensorEnhancementProvider.start()
    }

    private func stopResourceProviders() {
        systemMetricsProvider.stop()
        processResourceProvider.stop()
        sensorEnhancementProvider.stop()
    }

    func popoverDidClose(_ notification: Notification) {
        stopResourceProviders()
    }
}
