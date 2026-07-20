import AppKit
import Carbon.HIToolbox

/// Modifier flags for a global hotkey, wrapping Carbon's bit masks in a type
/// that reads like `[.control, .option, .command]` instead of raw OR-ing.
struct HotKeyModifiers: OptionSet, Sendable {
    let rawValue: UInt32

    static let command = HotKeyModifiers(rawValue: UInt32(cmdKey))
    static let option = HotKeyModifiers(rawValue: UInt32(optionKey))
    static let control = HotKeyModifiers(rawValue: UInt32(controlKey))
    static let shift = HotKeyModifiers(rawValue: UInt32(shiftKey))
}

/// Registers system-wide hotkeys through Carbon's `RegisterEventHotKey`.
///
/// System-wide matters here: these fire even when another app (a browser, an
/// IDE) is focused, which is the whole point during a live demo. Unlike an
/// `NSEvent` monitor, this needs no Accessibility permission.
///
/// State is kept on the instance and the Carbon C callback reaches it through a
/// context pointer, so there is no global mutable dictionary. The single shared
/// instance lives for the app's lifetime, so `passUnretained` is safe.
final class GlobalHotKeyManager {
    static let shared = GlobalHotKeyManager()
    private init() {}

    private struct Registration {
        let ref: EventHotKeyRef?
        let action: () -> Void
    }

    private var registrations: [UInt32: Registration] = [:]
    private var nextID: UInt32 = 1
    private var handlerRef: EventHandlerRef?

    /// Four-char code identifying our hotkeys, 'GNTS'.
    private static let signature: OSType = 0x474E5453

    /// Register `action` to run when `key` + `modifiers` is pressed anywhere.
    /// Returns false if the OS refused the registration (for example a clash).
    @discardableResult
    func register(key: KeyCode,
                  modifiers: HotKeyModifiers,
                  action: @escaping () -> Void) -> Bool {
        installHandlerIfNeeded()

        let id = nextID
        nextID += 1

        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(key.carbon,
                                         modifiers.rawValue,
                                         hotKeyID,
                                         GetApplicationEventTarget(),
                                         0,
                                         &ref)

        guard status == noErr else {
            AppLog.hotkeys.error("RegisterEventHotKey failed for key \(key.rawValue) (status \(status))")
            return false
        }

        registrations[id] = Registration(ref: ref, action: action)
        return true
    }

    /// Called by the C event handler on the main thread. Runs the matching action.
    fileprivate func handle(id: UInt32) {
        registrations[id]?.action()
    }

    /// Install the one shared Carbon event handler the first time it is needed.
    private func installHandlerIfNeeded() {
        guard handlerRef == nil else { return }

        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))

        // Pass `self` to the C callback as an opaque pointer instead of leaning
        // on global state.
        let context = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(),
                            hotKeyEventHandler,
                            1,
                            &spec,
                            context,
                            &handlerRef)
    }
}

/// Top-level, non-capturing so it can bridge to a C function pointer.
/// Reads the manager back out of the context pointer and dispatches the event.
private let hotKeyEventHandler: EventHandlerUPP = { _, event, context in
    guard let event, let context else { return OSStatus(eventNotHandledErr) }

    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(event,
                                   EventParamName(kEventParamDirectObject),
                                   EventParamType(typeEventHotKeyID),
                                   nil,
                                   MemoryLayout<EventHotKeyID>.size,
                                   nil,
                                   &hotKeyID)
    guard status == noErr else { return status }

    let manager = Unmanaged<GlobalHotKeyManager>.fromOpaque(context).takeUnretainedValue()
    manager.handle(id: hotKeyID.id)
    return noErr
}
