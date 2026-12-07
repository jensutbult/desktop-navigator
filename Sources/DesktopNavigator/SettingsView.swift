import ServiceManagement
import SwiftUI

struct SettingsView: View {
    static let windowID = "settings"

    let monitor: SpaceMonitor
    let names: DesktopNames

    @AppStorage("showDesktopNumber") private var showDesktopNumber = false
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchAtLoginError: String?

    private var rowCount: Int {
        max(monitor.snapshot.desktopCount, names.highestNamedIndex, 1)
    }

    private var currentIndex: Int? {
        if case .desktop(let index) = monitor.snapshot.kind { index } else { nil }
    }

    var body: some View {
        Form {
            Section {
                ForEach(1...rowCount, id: \.self) { index in
                    DesktopNameRow(
                        index: index,
                        isCurrent: index == currentIndex,
                        exists: index <= monitor.snapshot.desktopCount,
                        text: Binding(
                            get: { names.rawName(for: index) },
                            set: { names.setName($0, for: index) }
                        )
                    )
                }
            } header: {
                Text("Desktop Names")
            } footer: {
                Text("Desktops are numbered in Mission Control order, across all displays. Full-screen apps are skipped.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            SwitchingSetupSection(desktopCount: monitor.snapshot.desktopCount)

            Section {
                Toggle("Show desktop number in menu bar", isOn: $showDesktopNumber)
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        setLaunchAtLogin(enabled)
                    }
                if let launchAtLoginError {
                    Text(launchAtLoginError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            monitor.refresh()
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        do {
            if enabled, service.status != .enabled {
                try service.register()
            } else if !enabled, service.status == .enabled {
                try service.unregister()
            }
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
            launchAtLogin = service.status == .enabled
        }
    }
}

private struct DesktopNameRow: View {
    let index: Int
    let isCurrent: Bool
    let exists: Bool
    @Binding var text: String

    var body: some View {
        LabeledContent {
            TextField("Desktop \(index)", text: $text, prompt: Text("Desktop \(index)"))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
        } label: {
            HStack(spacing: 6) {
                Text("Desktop \(index)")
                    .foregroundStyle(exists ? .primary : .secondary)
                if isCurrent {
                    Text("Current")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(.tint.opacity(0.2), in: Capsule())
                        .foregroundStyle(.tint)
                }
            }
        }
    }
}

/// Shows whether menu-based desktop switching is ready, and how to fix it if not.
private struct SwitchingSetupSection: View {
    let desktopCount: Int

    @State private var hasPermission = DesktopSwitcher.hasPermission
    @State private var disabledShortcuts: [Int] = []

    private var switchable: Int { min(desktopCount, DesktopSwitcher.maxSwitchableDesktop) }

    var body: some View {
        Section {
            if hasPermission && disabledShortcuts.isEmpty {
                Label("Click a desktop in the menu to switch to it.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                if !hasPermission {
                    LabeledContent {
                        Button("Open Settings") {
                            DesktopSwitcher.openAccessibilitySettings()
                        }
                    } label: {
                        Label("Allow Desktop Navigator under Accessibility", systemImage: "1.circle")
                        Text("Privacy & Security › Accessibility")
                    }
                }
                if !disabledShortcuts.isEmpty {
                    LabeledContent {
                        Button("Open Settings") {
                            DesktopSwitcher.openKeyboardShortcutSettings()
                        }
                    } label: {
                        Label("Turn on “Switch to Desktop” shortcuts", systemImage: hasPermission ? "1.circle" : "2.circle")
                        Text("Keyboard › Keyboard Shortcuts… › Mission Control. Off for desktop \(disabledShortcuts.map(String.init).formatted(.list(type: .and))).")
                    }
                }
            }
            if desktopCount > DesktopSwitcher.maxSwitchableDesktop {
                Text("macOS only has switching shortcuts for desktops 1–\(DesktopSwitcher.maxSwitchableDesktop).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Switching Desktops")
        }
        // Re-check while the window is open, so steps tick off as they're done in System Settings.
        .task(id: desktopCount) {
            while !Task.isCancelled {
                hasPermission = DesktopSwitcher.hasPermission
                disabledShortcuts = switchable < 1 ? [] : (1...switchable).filter { DesktopSwitcher.shortcut(for: $0) == nil }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}
