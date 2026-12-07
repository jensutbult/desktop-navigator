import AppKit
import ApplicationServices
import CoreGraphics

/// Switches desktops by posting the system's "Switch to Desktop N" keyboard shortcut
/// (System Settings › Keyboard › Keyboard Shortcuts › Mission Control).
///
/// This goes through Mission Control, so it behaves exactly like pressing the shortcut:
/// normal animation, windows and focus behave as usual. It requires:
///   1. The "Switch to Desktop N" shortcuts to be enabled (they are off by default).
///   2. Permission to post keyboard events (Privacy & Security › Accessibility).
enum DesktopSwitcher {
    /// macOS offers "Switch to Desktop N" shortcuts for desktops 1–16.
    static let maxSwitchableDesktop = 16

    struct Shortcut: Equatable {
        var keyCode: CGKeyCode
        var flags: CGEventFlags
    }

    enum Problem: Equatable {
        case noPermission
        case shortcutDisabled(desktop: Int)
        case unsupportedDesktop(desktop: Int)
    }

    // MARK: Checks

    /// `CGPreflightPostEventAccess()` keeps answering "no" for the life of the process when
    /// the app was launched before access was granted, so also ask Accessibility directly
    /// (which is re-checked on every call, and covers posting events).
    static var hasPermission: Bool { CGPreflightPostEventAccess() || AXIsProcessTrusted() }

    /// The enabled shortcut for "Switch to Desktop `index`", or nil if it is off.
    static func shortcut(for index: Int) -> Shortcut? {
        guard (1...maxSwitchableDesktop).contains(index) else { return nil }
        // Symbolic hot key IDs 118…133 are "Switch to Desktop 1…16".
        let id = String(117 + index)

        let domain = "com.apple.symbolichotkeys" as CFString
        CFPreferencesAppSynchronize(domain)
        guard
            let hotKeys = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, domain) as? [String: Any],
            let entry = hotKeys[id] as? [String: Any],
            (entry["enabled"] as? Bool) == true,
            let value = entry["value"] as? [String: Any],
            let parameters = value["parameters"] as? [Int],
            parameters.count >= 3,
            parameters[1] != 0xFFFF
        else { return nil }

        // Modifier bits are stored with the same values as CGEventFlags.
        let known: CGEventFlags = [.maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn]
        let flags = CGEventFlags(rawValue: UInt64(parameters[2])).intersection(known)
        return Shortcut(keyCode: CGKeyCode(parameters[1]), flags: flags)
    }

    /// The first thing preventing switching to any of desktops 1…`count`, if anything.
    static func problem(forDesktopCount count: Int) -> Problem? {
        if !hasPermission { return .noPermission }
        for index in 1...max(1, min(count, maxSwitchableDesktop)) where shortcut(for: index) == nil {
            return .shortcutDisabled(desktop: index)
        }
        return nil
    }

    // MARK: Switching

    /// Switches to desktop `index`, or returns why it can't.
    @discardableResult
    static func switchTo(_ index: Int) -> Problem? {
        guard index <= maxSwitchableDesktop else { return .unsupportedDesktop(desktop: index) }
        guard hasPermission else {
            CGRequestPostEventAccess()
            return .noPermission
        }
        guard let shortcut = shortcut(for: index) else { return .shortcutDisabled(desktop: index) }

        // Give the menu a moment to close so the keystroke isn't swallowed by menu tracking.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            post(shortcut)
        }
        return nil
    }

    private static func post(_ shortcut: Shortcut) {
        let source = CGEventSource(stateID: .hidSystemState)
        for keyDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: keyDown) else { continue }
            event.flags = shortcut.flags
            event.post(tap: .cghidEventTap)
        }
    }

    // MARK: System Settings

    static func openAccessibilitySettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    static func openKeyboardShortcutSettings() {
        open("x-apple.systempreferences:com.apple.Keyboard-Settings.extension")
    }

    private static func open(_ string: String) {
        if let url = URL(string: string) { NSWorkspace.shared.open(url) }
    }
}
