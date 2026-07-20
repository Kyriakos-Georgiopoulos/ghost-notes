import AppKit

/// Brings another app to the front by bundle identifier.
///
/// Uses NSWorkspace.openApplication rather than NSRunningApplication.activate:
/// the latter is deprecated and unreliable when triggered from a background app
/// on recent macOS, while openApplication also launches the target if it is not
/// already running.
enum AppActivator {
    static func activate(bundleID: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            AppLog.hotkeys.error("No installed app found for bundle id \(bundleID)")
            return
        }

        let config = NSWorkspace.OpenConfiguration()
        config.activates = true

        NSWorkspace.shared.openApplication(at: url, configuration: config) { _, error in
            if let error {
                AppLog.hotkeys.error("Failed to activate \(bundleID): \(error.localizedDescription)")
            }
        }
    }
}
