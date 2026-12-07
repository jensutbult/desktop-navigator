import Foundation
import Observation

/// Persistent mapping: desktop number (1-based) -> name.
///
/// Stored in UserDefaults as a string array under `desktopNames`, where element 0 is
/// desktop 1. Can also be set from the shell, e.g.:
///
///     defaults write app.desktopnavigator.DesktopNavigator desktopNames -array "Mail & Stuff" "Webbing" "Garmin"
@MainActor
@Observable
final class DesktopNames {
    static let defaultsKey = "desktopNames"

    private(set) var names: [String]
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.names = defaults.stringArray(forKey: Self.defaultsKey) ?? []
    }

    /// The raw (possibly empty) text stored for a desktop, for editing.
    func rawName(for index: Int) -> String {
        names.indices.contains(index - 1) ? names[index - 1] : ""
    }

    /// The trimmed name for a desktop, or nil if none is set.
    func name(for index: Int) -> String? {
        let trimmed = rawName(for: index).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func setName(_ name: String, for index: Int) {
        guard index >= 1 else { return }
        var updated = names
        while updated.count < index { updated.append("") }
        updated[index - 1] = name
        while let last = updated.last, last.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            updated.removeLast()
        }
        names = updated
        defaults.set(updated, forKey: Self.defaultsKey)
    }

    /// Highest desktop number that has a name.
    var highestNamedIndex: Int { names.count }
}
