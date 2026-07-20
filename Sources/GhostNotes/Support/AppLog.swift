import Foundation
import os

/// Central logging. Using os.Logger means messages land in the unified log
/// with proper categories, cost almost nothing when unread, and never leak to
/// stdout in a release build. Prefer this over print() everywhere.
enum AppLog {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.ghostnotes.app"

    static let notes = Logger(subsystem: subsystem, category: "notes")
    static let mirror = Logger(subsystem: subsystem, category: "mirror")
    static let hotkeys = Logger(subsystem: subsystem, category: "hotkeys")
    static let window = Logger(subsystem: subsystem, category: "window")
}
