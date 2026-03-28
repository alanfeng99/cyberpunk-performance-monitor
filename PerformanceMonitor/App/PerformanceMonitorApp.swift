import SwiftUI

@main
struct PerformanceMonitorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private let viewModel = MonitorViewModel()
    private var pendingShowPopover = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = item.button {
            button.image = NSImage(
                systemSymbolName: "speedometer",
                accessibilityDescription: "Cyberpunk Performance Monitor"
            )
            button.action = #selector(togglePopover)
            button.target = self
        }

        let pop = NSPopover()
        pop.contentSize = NSSize(width: 360, height: 480)
        pop.behavior = .transient
        pop.appearance = NSAppearance(named: .darkAqua)

        let hostingController = NSHostingController(
            rootView: MenuBarPopoverView(viewModel: viewModel)
                .frame(width: 360, height: 480)
                .background(Theme.deepSpace)
        )
        hostingController.view.wantsLayer = true
        hostingController.view.layer?.backgroundColor = NSColor(red: 0.039, green: 0.055, blue: 0.090, alpha: 1).cgColor

        pop.contentViewController = hostingController

        statusItem = item
        popover = pop

        if pendingShowPopover {
            pendingShowPopover = false
            showPopover()
        }
    }

    // MARK: - URL Handling (widget tap)

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where DeepLinkValidator.shouldHandle(url) {
            showPopover()
            break
        }
    }

    @objc func showPopover() {
        guard let popover, let button = statusItem?.button else {
            pendingShowPopover = true
            return
        }
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
        NSApp.activate()
    }

    @objc private func togglePopover() {
        guard let popover, let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate()
        }
    }
}
