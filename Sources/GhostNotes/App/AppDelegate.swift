import AppKit

/// App lifecycle: registers global hotkeys at launch, flushes notes on quit,
/// and keeps the app alive with its window closed so hotkeys keep working.
final class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerGlobalHotKeys()
    }

    func applicationWillTerminate(_ notification: Notification) {
        NotesStore.shared.flush()
    }

    /// Reopen the window when the Dock icon is clicked and nothing is visible.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            Task { @MainActor in WindowController.shared.showWindow() }
        }
        return true
    }

    /// Closing the window should not quit the app: the global hotkeys need the
    /// process alive to keep listening. Quit with Cmd+Q.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Hotkeys

    private func registerGlobalHotKeys() {
        let manager = GlobalHotKeyManager.shared
        let modifiers = AppConfiguration.presenterModifiers

        manager.register(key: .t, modifiers: modifiers) {
            Task { @MainActor in WindowController.shared.toggleFloating() }
        }
        manager.register(key: .n, modifiers: modifiers) {
            Task { @MainActor in WindowController.shared.showWindow() }
        }

        // Jump straight to a presenting app. Deterministic, no cycling.
        for target in AppConfiguration.presenterTargets {
            manager.register(key: target.hotKey, modifiers: modifiers) {
                AppActivator.activate(bundleID: target.bundleID)
            }
        }

        // Scroll the notes without stealing focus from the app being demoed.
        manager.register(key: .arrowDown, modifiers: modifiers) {
            Task { @MainActor in ScrollCommander.shared.scroll(by: AppConfiguration.scrollStep) }
        }
        manager.register(key: .arrowUp, modifiers: modifiers) {
            Task { @MainActor in ScrollCommander.shared.scroll(by: -AppConfiguration.scrollStep) }
        }
    }
}
