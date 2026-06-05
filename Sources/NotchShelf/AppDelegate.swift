import AppKit
import Carbon
import Combine
import NotchShelfCore
import SwiftUI

private final class ResourceShelfPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

private final class ShelfDismissalShieldPanel: NSPanel {
    private let closeShelf: () -> Void

    init(contentRect: NSRect, closeShelf: @escaping () -> Void) {
        self.closeShelf = closeShelf
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            closeShelf()
        default:
            super.sendEvent(event)
        }
    }
}

private final class ShelfDismissalShieldView: NSView {
    private let closeShelf: () -> Void

    init(frame: NSRect, closeShelf: @escaping () -> Void) {
        self.closeShelf = closeShelf
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.001).cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        self
    }

    override func mouseDown(with event: NSEvent) {
        closeShelf()
    }

    override func rightMouseDown(with event: NSEvent) {
        closeShelf()
    }

    override func otherMouseDown(with event: NSEvent) {
        closeShelf()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var shelfWindow: NSPanel?
    private var launcherWindow: NSPanel?
    private var statusItem: NSStatusItem?
    private let systemMetricsProvider = SystemMetricsProvider()
    private let processResourceProvider = ProcessResourceProvider()
    private let sensorEnhancementProvider = SensorEnhancementProvider()
    private let codexUsageProvider = CodexUsageProvider()
    private let resourceActionController = ResourceActionController()
    private var cancellables: Set<AnyCancellable> = []
    private var dismissalShieldWindows: [NSPanel] = []
    private var statusBarMetricKind = StatusBarMetricPreference.selectedKind()
    private var launcherHoverGate = FloatingLauncherHoverGate(initiallyInside: false)
    private var launcherHoverTimer: Timer?

    private var hotkeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureShelfWindow()
        configureFloatingLauncher()
        configureStatusItem()
        configureGlobalHotkey()
        bindStatusItem()
        systemMetricsProvider.start()
        startFloatingLauncherHoverPolling()
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopFloatingLauncherHoverPolling()
        unregisterGlobalHotkey()
        hideDismissalShieldWindows()
        stopResourceProviders()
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
        toggleShelfWindow()
    }

    private func configureShelfWindow() {
        let contentView = NSHostingView(
            rootView: ResourceShelfView(
                systemProvider: systemMetricsProvider,
                processProvider: processResourceProvider,
                sensorProvider: sensorEnhancementProvider,
                codexUsageProvider: codexUsageProvider,
                actionController: resourceActionController,
                closeShelf: { [weak self] in
                    self?.closeShelfWindow()
                },
                quitApp: {
                    Task { @MainActor in
                        NSApplication.shared.terminate(nil)
                    }
                }
            )
        )
        contentView.frame = NSRect(
            x: 0,
            y: 0,
            width: ResourceShelfLayout.panelWidth,
            height: ResourceShelfLayout.panelHeight
        )

        let panel = ResourceShelfPanel(
            contentRect: contentView.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentView = contentView
        panel.title = "Resource Shelf"
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        self.shelfWindow = panel
    }

    private func configureStatusItem() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: statusBarMetricKind.symbolName,
                accessibilityDescription: "Resource Shelf"
            )
            button.imagePosition = .imageLeading
            button.title = " --"
            button.target = self
            button.action = #selector(toggleShelfFromStatusItem)
            button.toolTip = "Resource Shelf"
        }
        self.statusItem = statusItem
    }

    private func bindStatusItem() {
        systemMetricsProvider.$snapshot
            .sink { [weak self] snapshot in
                self?.updateStatusItem(snapshot)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    self.statusBarMetricKind = StatusBarMetricPreference.selectedKind()
                    self.updateStatusItem(self.systemMetricsProvider.snapshot)
                }
            }
            .store(in: &cancellables)
    }

    private func updateStatusItem(_ snapshot: SystemResourceSnapshot) {
        guard let button = statusItem?.button else { return }
        statusBarMetricKind = StatusBarMetricPreference.selectedKind()
        button.image = NSImage(
            systemSymbolName: statusBarMetricKind.symbolName,
            accessibilityDescription: statusBarMetricKind.displayName
        )
        button.title = " \(StatusBarMetricFormatter.title(for: snapshot, kind: statusBarMetricKind))"
        button.toolTip = "Resource Shelf - \(StatusBarMetricFormatter.tooltip(for: snapshot, kind: statusBarMetricKind))"
    }

    @objc private func toggleShelfFromStatusItem() {
        toggleShelfWindow()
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
        panel.setFrame(
            FloatingLauncherLayout.hotZoneFrame(
                in: screen.frame,
                topObstructionHeight: topObstructionHeight(for: screen)
            ),
            display: true
        )
    }

    private func topObstructionHeight(for screen: NSScreen) -> CGFloat {
        FloatingLauncherLayout.topObstructionHeight(
            frameMaxY: screen.frame.maxY,
            visibleFrameMaxY: screen.visibleFrame.maxY
        )
    }

    private func startFloatingLauncherHoverPolling() {
        stopFloatingLauncherHoverPolling()
        launcherHoverGate = FloatingLauncherHoverGate(initiallyInside: isPointerInsideFloatingLauncherHotZone())

        let timer = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollFloatingLauncherHover()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        launcherHoverTimer = timer
    }

    private func stopFloatingLauncherHoverPolling() {
        launcherHoverTimer?.invalidate()
        launcherHoverTimer = nil
    }

    private func pollFloatingLauncherHover() {
        let shouldOpen = launcherHoverGate.update(
            isInside: isPointerInsideFloatingLauncherHotZone(),
            isShelfVisible: shelfWindow?.isVisible == true
        )
        if shouldOpen {
            showShelfWindow()
        }
    }

    private func isPointerInsideFloatingLauncherHotZone() -> Bool {
        let location = NSEvent.mouseLocation
        return NSScreen.screens.contains { screen in
            FloatingLauncherLayout.hotZoneFrame(
                in: screen.frame,
                topObstructionHeight: topObstructionHeight(for: screen)
            )
            .contains(location)
        }
    }

    private func showShelfFromFloatingLauncher() {
        let shouldOpen = launcherHoverGate.update(
            isInside: isPointerInsideFloatingLauncherHotZone(),
            isShelfVisible: shelfWindow?.isVisible == true
        )
        if shouldOpen {
            showShelfWindow()
        }
    }

    private func toggleShelfWindow() {
        if shelfWindow?.isVisible == true {
            closeShelfWindow()
        } else {
            showShelfWindow()
        }
    }

    private func showShelfWindow() {
        guard let shelfWindow else { return }
        positionShelfWindow(shelfWindow)
        showDismissalShieldWindows()
        shelfWindow.orderFrontRegardless()
        shelfWindow.makeKeyAndOrderFront(nil)
        startResourceProviders()
    }

    private func closeShelfWindow() {
        shelfWindow?.orderOut(nil)
        hideDismissalShieldWindows()
        launcherHoverGate = FloatingLauncherHoverGate(initiallyInside: isPointerInsideFloatingLauncherHotZone())
    }

    private func showDismissalShieldWindows() {
        hideDismissalShieldWindows()
        dismissalShieldWindows = NSScreen.screens.map { screen in
            let shieldView = ShelfDismissalShieldView(
                frame: NSRect(origin: .zero, size: screen.frame.size)
            ) { [weak self] in
                Task { @MainActor in
                    self?.closeShelfFromDismissalShield()
                }
            }
            shieldView.autoresizingMask = [.width, .height]
            let panel = ShelfDismissalShieldPanel(contentRect: screen.frame) { [weak self] in
                Task { @MainActor in
                    self?.closeShelfFromDismissalShield()
                }
            }
            panel.contentView = shieldView
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.isOpaque = false
            panel.ignoresMouseEvents = false
            panel.level = .statusBar
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.orderFrontRegardless()
            return panel
        }
    }

    private func hideDismissalShieldWindows() {
        dismissalShieldWindows.forEach { $0.orderOut(nil) }
        dismissalShieldWindows.removeAll()
    }

    private func closeShelfFromDismissalShield() {
        let shouldClose = ShelfClickDismissalPolicy.shouldCloseShelf(
            isShelfVisible: shelfWindow?.isVisible == true,
            clickIsInsideShelf: false
        )
        if shouldClose {
            closeShelfWindow()
        }
    }

    private func positionShelfWindow(_ panel: NSPanel) {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame
        let panelSize = panel.frame.size
        let x = screenFrame.midX - panelSize.width / 2
        let y = visibleFrame.maxY - panelSize.height - 8
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func startResourceProviders() {
        systemMetricsProvider.start()
        processResourceProvider.start()
        sensorEnhancementProvider.start()
        codexUsageProvider.start()
    }

    private func stopResourceProviders() {
        systemMetricsProvider.stop()
        processResourceProvider.stop()
        sensorEnhancementProvider.stop()
        codexUsageProvider.stop()
    }

    func windowWillClose(_ notification: Notification) {
        hideDismissalShieldWindows()
        sensorEnhancementProvider.stop()
    }
}
