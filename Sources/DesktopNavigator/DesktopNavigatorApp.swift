import ApplicationServices
import SwiftUI

@main
struct DesktopNavigatorApp: App {
    @State private var monitor = SpaceMonitor()
    @State private var names = DesktopNames()
    @AppStorage("showDesktopNumber") private var showDesktopNumber = false

    init() {
        // `DesktopNavigator --print` reports what the app detects, then exits.
        if CommandLine.arguments.contains("--print") {
            print(SpaceReader.read())
            exit(0)
        }
        // `open -n DesktopNavigator.app --stdout <file> --args --diagnose` checks switching
        // prerequisites as the app itself (running the binary from a terminal would check
        // the terminal's permissions instead).
        if CommandLine.arguments.contains("--diagnose") {
            print("postEventAccess:", DesktopSwitcher.hasPermission)
            print("axTrusted:", AXIsProcessTrusted())
            for index in 1...9 {
                print("desktop \(index):", DesktopSwitcher.shortcut(for: index).map { "keyCode \($0.keyCode) flags \($0.flags.rawValue)" } ?? "nil")
            }
            exit(0)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(monitor: monitor, names: names)
        } label: {
            Text(MenuTitle.make(monitor: monitor, names: names, showNumber: showDesktopNumber))
        }
        .menuBarExtraStyle(.menu)

        Window("Desktop Names", id: SettingsView.windowID) {
            SettingsView(monitor: monitor, names: names)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
    }
}

enum MenuTitle {
    @MainActor
    static func make(monitor: SpaceMonitor, names: DesktopNames, showNumber: Bool) -> String {
        switch monitor.snapshot.kind {
        case .desktop(let index):
            guard let name = names.name(for: index) else { return "Desktop \(index)" }
            return showNumber ? "\(index) · \(name)" : name
        case .fullScreen:
            return monitor.fullScreenAppName ?? "Full Screen"
        case .unknown:
            return "Desktop"
        }
    }
}
