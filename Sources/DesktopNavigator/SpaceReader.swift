import CoreGraphics
import Foundation

// MARK: - Private CoreGraphics (SkyLight) API
//
// macOS has no public API for "which desktop (Space) is active". These read-only
// calls are the same ones used by long-standing menu bar utilities.

private typealias CGSConnectionID = Int32
private typealias CGSSpaceID = UInt64

@_silgen_name("CGSMainConnectionID")
private func CGSMainConnectionID() -> CGSConnectionID

@_silgen_name("CGSGetActiveSpace")
private func CGSGetActiveSpace(_ cid: CGSConnectionID) -> CGSSpaceID

@_silgen_name("CGSCopyManagedDisplaySpaces")
private func CGSCopyManagedDisplaySpaces(_ cid: CGSConnectionID) -> CFArray?

// MARK: - Model

struct SpaceSnapshot: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// A regular desktop. `index` is 1-based and counts desktops across all displays,
        /// in Mission Control order (full-screen app spaces are skipped).
        case desktop(index: Int)
        /// A full-screen app space.
        case fullScreen
        /// Could not determine the active space.
        case unknown
    }

    var kind: Kind
    /// Total number of regular desktops across all displays.
    var desktopCount: Int

    static let unknown = SpaceSnapshot(kind: .unknown, desktopCount: 0)
}

enum SpaceReader {
    /// Space `type` values as reported by the window server.
    private static let userDesktopType = 0

    static func read() -> SpaceSnapshot {
        let cid = CGSMainConnectionID()
        let active = CGSGetActiveSpace(cid)

        guard let displays = CGSCopyManagedDisplaySpaces(cid) as? [[String: Any]] else {
            return .unknown
        }

        var desktopIndex = 0
        var activeKind: SpaceSnapshot.Kind = .unknown

        for display in displays {
            guard let spaces = display["Spaces"] as? [[String: Any]] else { continue }
            for space in spaces {
                let type = (space["type"] as? Int) ?? userDesktopType
                let isDesktop = type == userDesktopType
                if isDesktop { desktopIndex += 1 }

                let id = (space["ManagedSpaceID"] as? UInt64) ?? (space["id64"] as? UInt64)
                if id == active {
                    activeKind = isDesktop ? .desktop(index: desktopIndex) : .fullScreen
                }
            }
        }

        return SpaceSnapshot(kind: activeKind, desktopCount: desktopIndex)
    }
}
