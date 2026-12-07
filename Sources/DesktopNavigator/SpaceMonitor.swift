import AppKit
import Observation

/// Tracks the active desktop and publishes changes.
@MainActor
@Observable
final class SpaceMonitor {
    private(set) var snapshot: SpaceSnapshot = .unknown
    /// Name of the frontmost app, used as the title when a full-screen app space is active.
    private(set) var fullScreenAppName: String?

    @ObservationIgnored private var tokens: [NSObjectProtocol] = []

    init() {
        refresh()

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        observe(workspaceCenter, NSWorkspace.activeSpaceDidChangeNotification)
        // The frontmost app often updates just after the space switch; also catches
        // desktops being added, removed or reordered while switching apps.
        observe(workspaceCenter, NSWorkspace.didActivateApplicationNotification)
        observe(workspaceCenter, NSWorkspace.didWakeNotification)
        observe(NotificationCenter.default, NSApplication.didChangeScreenParametersNotification)
    }

    func refresh() {
        let new = SpaceReader.read()
        if new != snapshot { snapshot = new }

        let appName: String? = if case .fullScreen = new.kind {
            NSWorkspace.shared.frontmostApplication?.localizedName
        } else {
            nil
        }
        if appName != fullScreenAppName { fullScreenAppName = appName }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        tokens.append(token)
    }
}
