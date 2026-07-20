import Foundation

/// A single app you can jump to with a global hotkey while presenting.
/// Bundle ID is used rather than a name because it is stable across locales
/// and versions. Find one with: `osascript -e 'id of app "App Name"'`.
struct PresenterTarget: Sendable {
    let name: String
    let bundleID: String
    let hotKey: KeyCode
}

/// All user-tunable values live here so behavior can be changed without
/// hunting through the code. Edit the presenter targets to match the apps you
/// demo with.
enum AppConfiguration {

    /// Modifier combination for every global hotkey. Control+Option+Command is
    /// used on purpose: no common app claims it, so nothing gets shadowed.
    static let presenterModifiers: HotKeyModifiers = [.control, .option, .command]

    /// Apps reachable by hotkey during a talk. Order is cosmetic.
    static let presenterTargets: [PresenterTarget] = [
        PresenterTarget(name: "Chrome", bundleID: "com.google.Chrome", hotKey: .one),
        PresenterTarget(name: "Android Studio", bundleID: "com.google.android.studio", hotKey: .two),
    ]

    /// How many anchor stops one arrow-key press moves the notes preview.
    /// Larger is a bigger jump per press.
    static let scrollStep = 3

    /// How long after the last edit the notes are written to disk. Coalescing
    /// writes avoids hitting the disk on every keystroke.
    static let saveDebounce: TimeInterval = 0.5

    /// Minimum window sizes.
    static let mainWindowMinSize = CGSize(width: 640, height: 420)
    static let mirrorWindowMinSize = CGSize(width: 480, height: 320)
}
