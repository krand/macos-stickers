import AppKit
import Darwin

/// Private WindowServer API, isolated here so unsupported systems fail gracefully.
/// Only operates on windows created by this process. Never injects into other apps.
final class DesktopSpaces {
    struct Desktop {
        let id: UInt64
        let number: Int
        let displayID: String
        let displayName: String
        var title: String { "Desktop \(number)" }
    }

    static let shared = DesktopSpaces()
    private typealias Connection = @convention(c) () -> Int32
    private typealias CopyDisplays = @convention(c) (Int32) -> Unmanaged<CFArray>?
    private typealias CopyWindowSpaces = @convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?
    private typealias MoveWindows = @convention(c) (Int32, CFArray, UInt64) -> Void
    private let handle: UnsafeMutableRawPointer?
    private let connection: Connection?
    private let copyDisplays: CopyDisplays?
    private let copyWindowSpaces: CopyWindowSpaces?
    private let moveWindows: MoveWindows?

    private init() {
        let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY | RTLD_LOCAL)
        handle = library
        func symbol<T>(_ name: String, _: T.Type) -> T? {
            guard let library, let address = dlsym(library, name) else { return nil }
            return unsafeBitCast(address, to: T.self)
        }
        connection = symbol("SLSMainConnectionID", Connection.self)
        copyDisplays = symbol("SLSCopyManagedDisplaySpaces", CopyDisplays.self)
        copyWindowSpaces = symbol("SLSCopySpacesForWindows", CopyWindowSpaces.self)
        moveWindows = symbol("SLSMoveWindowsToManagedSpace", MoveWindows.self)
    }

    var isAvailable: Bool {
        connection != nil && copyDisplays != nil && copyWindowSpaces != nil && moveWindows != nil
    }

    func desktops() -> [Desktop] {
        guard let connection, let copyDisplays,
              let array = copyDisplays(connection())?.takeRetainedValue() else { return [] }
        let displays = array as NSArray
        var result: [Desktop] = []
        for case let display as NSDictionary in displays {
            guard let identifier = display["Display Identifier"] as? String,
                  let spaces = display["Spaces"] as? [NSDictionary] else { continue }
            let name = screen(for: identifier)?.localizedName ?? "Display \(result.count + 1)"
            for space in spaces {
                // Type 0 is a regular desktop; full-screen app Spaces are excluded.
                guard (space["type"] as? NSNumber)?.intValue == 0,
                      let id = space["ManagedSpaceID"] as? NSNumber else { continue }
                result.append(Desktop(id: id.uint64Value, number: result.count + 1,
                                      displayID: identifier, displayName: name))
            }
        }
        return result
    }

    func screen(for identifier: String) -> NSScreen? {
        if identifier == "Main" { return NSScreen.screens.first }
        return NSScreen.screens.first { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
                  let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue() else { return false }
            return (CFUUIDCreateString(nil, uuid) as String).caseInsensitiveCompare(identifier) == .orderedSame
        }
    }

    func spaces(for window: NSWindow) -> Set<UInt64>? {
        guard window.windowNumber > 0, let connection, let copyWindowSpaces,
              let array = copyWindowSpaces(connection(), 0x7, [NSNumber(value: window.windowNumber)] as CFArray)?.takeRetainedValue()
        else { return nil }
        return Set((array as NSArray).compactMap { ($0 as? NSNumber)?.uint64Value })
    }

    func move(_ window: NSWindow, to desktop: Desktop, completion: @escaping (Bool) -> Void) {
        guard isAvailable, let connection, let moveWindows, window.windowNumber > 0,
              desktops().contains(where: { $0.id == desktop.id }) else {
            completion(false)
            return
        }
        moveWindows(connection(), [NSNumber(value: window.windowNumber)] as CFArray, desktop.id)
        // WindowServer applies changes asynchronously. Confirm exclusive membership;
        // returning from an undocumented call doesn't prove the move succeeded.
        func verify(_ remaining: Int) {
            if spaces(for: window) == Set([desktop.id]) { completion(true); return }
            guard remaining > 0 else { completion(false); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { verify(remaining - 1) }
        }
        verify(12)
    }
}
