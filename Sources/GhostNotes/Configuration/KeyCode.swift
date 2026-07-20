import Foundation

/// Hardware key codes, named once so no raw number like 126 is scattered
/// through the codebase. Values are the standard macOS virtual key codes.
///
/// `NSEvent.keyCode` is a `UInt16`, while Carbon's `RegisterEventHotKey` wants a
/// `UInt32`, so this exposes both without forcing casts at every call site.
enum KeyCode: UInt16 {
    case t = 17
    case n = 45
    case one = 18
    case two = 19

    case space = 49
    case home = 115
    case pageDown = 121
    case end = 119
    case pageUp = 116

    case arrowLeft = 123
    case arrowRight = 124
    case arrowDown = 125
    case arrowUp = 126

    /// The same code widened for Carbon's hotkey API.
    var carbon: UInt32 { UInt32(rawValue) }
}
