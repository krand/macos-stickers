import AppKit

// Checks real WindowServer behavior using only an invisible, temporary window
// owned by this executable. Doesn't load or change saved stickers.
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let service = DesktopSpaces.shared
guard service.isAvailable else {
    print("FAIL: Required SkyLight symbols are unavailable")
    exit(1)
}
let desktops = service.desktops()
for desktop in desktops { print("\(desktop.title): id=\(desktop.id), display=\(desktop.displayName)") }
guard !desktops.isEmpty else {
    print("FAIL: Cannot enumerate desktop Spaces in this session")
    exit(1)
}
guard CommandLine.arguments.contains("--move") else { exit(0) }

let window = NSWindow(contentRect: NSRect(x: 20, y: 20, width: 30, height: 30),
                      styleMask: [.borderless], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
window.alphaValue = 0
window.orderFrontRegardless()
RunLoop.main.run(until: Date().addingTimeInterval(0.2))
guard let original = service.spaces(for: window),
      let source = desktops.first(where: { original.contains($0.id) }),
      let destination = desktops.first(where: { !original.contains($0.id) }) else {
    print("SKIP: Moving requires two regular desktop Spaces and window membership access")
    window.close()
    exit(2)
}
func checkedMove(to desktop: DesktopSpaces.Desktop) -> Bool {
    var result: Bool?
    service.move(window, to: desktop) { result = $0 }
    let deadline = Date().addingTimeInterval(3)
    while result == nil && Date() < deadline {
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
    }
    return result == true
}
var passed = true
for level: NSWindow.Level in [.normal, .floating] {
    window.level = level
    let moved = checkedMove(to: destination)
    let restored = checkedMove(to: source)
    print("\(level == .normal ? "Normal" : "Floating") window: move=\(moved), restore=\(restored)")
    passed = passed && moved && restored
}
window.close()
print(passed ? "PASS: Own windows moved between numbered desktops and back" : "FAIL: WindowServer did not confirm desktop moves")
exit(passed ? 0 : 1)
