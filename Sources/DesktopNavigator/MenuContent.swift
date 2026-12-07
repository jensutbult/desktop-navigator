import SwiftUI

struct MenuContent: View {
    let monitor: SpaceMonitor
    let names: DesktopNames

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Section("Desktops") {
            ForEach(1...max(monitor.snapshot.desktopCount, 1), id: \.self) { index in
                Toggle(isOn: Binding(
                    get: { isCurrent(index) },
                    set: { _ in switchTo(index) }
                )) {
                    Text(names.name(for: index) ?? "Desktop \(index)")
                }
                // While the menu is open, press 1–9 to pick a desktop.
                .keyboardShortcut(index <= 9 ? KeyboardShortcut(KeyEquivalent(Character("\(index)")), modifiers: []) : nil)
            }
        }

        Divider()

        Button("Rename Desktops…") {
            openSettings()
        }
        .keyboardShortcut(",")

        Divider()

        Button("Quit Desktop Navigator") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private func isCurrent(_ index: Int) -> Bool {
        monitor.snapshot.kind == .desktop(index: index)
    }

    private func switchTo(_ index: Int) {
        guard !isCurrent(index) else { return }
        if DesktopSwitcher.switchTo(index) != nil {
            // Switching isn't set up yet; the settings window explains what's missing.
            openSettings()
        }
    }

    private func openSettings() {
        NSApp.activate()
        openWindow(id: SettingsView.windowID)
    }
}
