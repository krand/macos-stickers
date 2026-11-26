import AppKit

struct Sticker: Codable {
    var id = UUID()
    var text = ""
    var color = "Butter"
    var fontSize: Double = 14
    var onTop = false
    var allDesktops = false
    var x: Double = 200
    var y: Double = 200
    var width: Double = 200
    var height: Double = 150
    var frame: NSRect { NSRect(x: x, y: y, width: width, height: height) }
}

enum Palette {
    static let colors: [(String, NSColor)] = [
        ("Butter", NSColor(srgbRed: 1, green: 0.92, blue: 0.60, alpha: 1)),
        ("Rose", NSColor(srgbRed: 1, green: 0.78, blue: 0.81, alpha: 1)),
        ("Mint", NSColor(srgbRed: 0.74, green: 0.91, blue: 0.78, alpha: 1)),
        ("Sky", NSColor(srgbRed: 0.73, green: 0.86, blue: 0.98, alpha: 1)),
        ("Lilac", NSColor(srgbRed: 0.85, green: 0.78, blue: 0.96, alpha: 1)),
        ("Paper", NSColor(srgbRed: 0.96, green: 0.94, blue: 0.88, alpha: 1))
    ]
    static func color(_ name: String) -> NSColor {
        colors.first { $0.0 == name }?.1 ?? colors[0].1
    }
}

final class NotePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class DragBar: NSView {
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
}

final class StickerController: NSObject, NSWindowDelegate, NSTextViewDelegate {
    var note: Sticker
    let panel: NotePanel
    let editor = StickerTextView()
    let more = NSButton()
    var onChange: (() -> Void)?
    var onDelete: (() -> Void)?
    private var actions: [Int: () -> Void] = [:]
    private var moving = false

    init(note: Sticker) {
        self.note = note
        panel = NotePanel(contentRect: note.frame,
                         styleMask: [.borderless, .resizable, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        super.init()
        panel.delegate = self
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.hasShadow = true
        panel.isOpaque = false
        panel.minSize = NSSize(width: 100, height: 80)
        panel.title = "Sticker"
        panel.isExcludedFromWindowsMenu = true
        panel.becomesKeyOnlyIfNeeded = false

        let root = NSView()
        root.wantsLayer = true
        root.layer?.cornerRadius = 14
        root.layer?.masksToBounds = true
        panel.contentView = root

        let header = DragBar()
        header.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(header)
        more.image = NSImage(systemSymbolName: "ellipsis", accessibilityDescription: "Sticker options")
        more.isBordered = false
        more.contentTintColor = NSColor.black.withAlphaComponent(0.7)
        more.toolTip = "Color, text size, desktop and window options"
        more.target = self
        more.action = #selector(showMenu)
        more.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(more)

        let scroll = StickerTextScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        editor.isRichText = false
        editor.allowsUndo = true
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.drawsBackground = false
        editor.textColor = NSColor(srgbRed: 0.19, green: 0.18, blue: 0.16, alpha: 1)
        editor.insertionPointColor = .black
        editor.textContainerInset = NSSize(width: 14, height: 0)
        editor.isVerticallyResizable = true
        editor.isHorizontallyResizable = false
        editor.autoresizingMask = [.width]
        editor.frame = NSRect(x: 0, y: 0, width: note.width, height: note.height - 28)
        editor.minSize = .zero
        editor.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        editor.textContainer?.widthTracksTextView = true
        editor.textContainer?.containerSize = NSSize(width: max(0, note.width - 2 * editor.textContainerInset.width),
                                                    height: CGFloat.greatestFiniteMagnitude)
        editor.string = note.text
        editor.delegate = self
        scroll.documentView = editor
        root.addSubview(scroll)
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 16),
            more.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -8),
            more.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            more.widthAnchor.constraint(equalToConstant: 30),
            more.heightAnchor.constraint(equalToConstant: 16),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -12)
        ])
        applyAppearance()
        applyBehavior()
        keepOnScreen()
    }

    func show(edit: Bool = false) {
        if edit {
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(editor)
        } else {
            panel.orderFrontRegardless()
        }
    }

    private func applyAppearance() {
        let color = Palette.color(note.color)
        panel.backgroundColor = .clear
        panel.contentView?.layer?.backgroundColor = color.cgColor
        editor.font = .systemFont(ofSize: note.fontSize)
    }

    private func applyBehavior() {
        panel.level = note.onTop ? .floating : .normal
        var behavior: NSWindow.CollectionBehavior = note.allDesktops ? [.canJoinAllSpaces] : []
        if note.onTop {
            if #available(macOS 15.0, *) {
                behavior.insert(.canJoinAllApplications)
            } else {
                behavior.insert(.fullScreenAuxiliary)
            }
        }
        panel.collectionBehavior = behavior
    }

    func textDidChange(_ notification: Notification) {
        note.text = editor.string
        onChange?()
    }
    func windowDidMove(_ notification: Notification) { saveFrame() }
    func windowDidResize(_ notification: Notification) { saveFrame() }
    private func saveFrame() {
        note.x = panel.frame.minX
        note.y = panel.frame.minY
        note.width = panel.frame.width
        note.height = panel.frame.height
        onChange?()
    }

    func keepOnScreen() {
        let frame = panel.frame
        if NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) { return }
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            move(to: screen)
        }
    }

    private func move(to screen: NSScreen) {
        let bounds = screen.visibleFrame.insetBy(dx: 20, dy: 20)
        let size = NSSize(width: min(panel.frame.width, bounds.width), height: min(panel.frame.height, bounds.height))
        panel.setFrame(NSRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                              width: size.width, height: size.height), display: true)
        saveFrame()
    }

    func moveToCurrentDesktop() {
        guard !moving else { return }
        moving = true
        note.allDesktops = false
        applyBehavior()
        panel.collectionBehavior.insert(.moveToActiveSpace)
        panel.makeKeyAndOrderFront(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self else { return }
            self.applyBehavior()
            self.moving = false
            self.onChange?()
        }
    }

    private func move(to desktop: DesktopSpaces.Desktop) {
        guard !moving else { return }
        moving = true
        let previousAllDesktops = note.allDesktops
        let previousFrame = panel.frame
        note.allDesktops = false
        applyBehavior()
        if let screen = DesktopSpaces.shared.screen(for: desktop.displayID), panel.screen != screen {
            move(to: screen)
        }
        // Don't activate or order front after this call: doing so can switch Spaces.
        DesktopSpaces.shared.move(panel, to: desktop) { [weak self] succeeded in
            guard let self else { return }
            self.moving = false
            if !succeeded {
                self.note.allDesktops = previousAllDesktops
                self.applyBehavior()
                self.panel.setFrame(previousFrame, display: true)
                let alert = NSAlert()
                alert.messageText = "Couldn’t move to \(desktop.title)"
                alert.informativeText = "macOS did not confirm the move. Direct desktop moves use an undocumented macOS API that may be unavailable on this version of the system."
                alert.runModal()
            }
            self.saveFrame()
        }
    }

    @discardableResult
    private func item(_ title: String, in menu: NSMenu, checked: Bool = false,
                      action: @escaping () -> Void) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(runAction(_:)), keyEquivalent: "")
        item.target = self
        item.tag = actions.count + 1
        item.state = checked ? .on : .off
        actions[item.tag] = action
        menu.addItem(item)
        return item
    }

    @objc private func runAction(_ sender: NSMenuItem) { actions[sender.tag]?() }
    @objc private func showMenu() {
        actions.removeAll()
        let menu = NSMenu()
        let colors = NSMenu()
        for (name, color) in Palette.colors {
            let entry = item(name, in: colors, checked: note.color == name) { [weak self] in
                self?.note.color = name
                self?.applyAppearance()
                self?.onChange?()
            }
            let swatch = NSImage(size: NSSize(width: 14, height: 14), flipped: false) { rect in
                color.setFill()
                NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
                return true
            }
            entry.image = swatch
        }
        let colorItem = NSMenuItem(title: "Color", action: nil, keyEquivalent: "")
        colorItem.submenu = colors
        menu.addItem(colorItem)
        let sizes = NSMenu()
        for size in [12, 14, 16, 18, 20, 24, 28, 32, 40] {
            item("\(size) pt", in: sizes, checked: note.fontSize == Double(size)) { [weak self] in
                self?.note.fontSize = Double(size)
                self?.applyAppearance()
                self?.onChange?()
            }
        }
        let sizeItem = NSMenuItem(title: "Text Size", action: nil, keyEquivalent: "")
        sizeItem.submenu = sizes
        menu.addItem(sizeItem)
        menu.addItem(.separator())
        item("On Top", in: menu, checked: note.onTop) { [weak self] in
            self?.note.onTop.toggle()
            self?.applyBehavior()
            self?.onChange?()
        }
        item("Show on All Desktops", in: menu, checked: note.allDesktops) { [weak self] in
            self?.note.allDesktops.toggle()
            self?.applyBehavior()
            self?.onChange?()
        }
        let destinations = NSMenu()
        let desktopService = DesktopSpaces.shared
        let desktops = desktopService.desktops()
        let membership = desktopService.spaces(for: panel) ?? []
        let multipleDisplays = Set(desktops.map(\.displayID)).count > 1
        if desktopService.isAvailable && !desktops.isEmpty {
            for desktop in desktops {
                let title = multipleDisplays ? "\(desktop.title) — \(desktop.displayName)" : desktop.title
                item(title, in: destinations, checked: !note.allDesktops && membership.contains(desktop.id)) { [weak self] in
                    self?.move(to: desktop)
                }
            }
        } else {
            let unavailable = NSMenuItem(title: "Numbered Desktops Unavailable", action: nil, keyEquivalent: "")
            unavailable.isEnabled = false
            destinations.addItem(unavailable)
        }
        destinations.addItem(.separator())
        item("Current Desktop", in: destinations) { [weak self] in self?.moveToCurrentDesktop() }
        destinations.addItem(.separator())
        for screen in NSScreen.screens {
            item(screen.localizedName, in: destinations) { [weak self] in self?.move(to: screen) }
        }
        let moveItem = NSMenuItem(title: "Move to", action: nil, keyEquivalent: "")
        moveItem.submenu = destinations
        menu.addItem(moveItem)
        menu.addItem(.separator())
        item("Delete Sticker…", in: menu) { [weak self] in
            guard let self else { return }
            let alert = NSAlert()
            alert.messageText = "Delete this sticker?"
            alert.informativeText = "This permanently deletes the sticker and its text."
            alert.addButton(withTitle: "Delete")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() == .alertFirstButtonReturn { self.onDelete?() }
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: more.bounds.minY), in: more)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var controllers: [StickerController] = []
    private var saveWork: DispatchWorkItem?
    private var storageURL: URL!
    private var storageReady = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installEditMenu()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "Stickers")
        statusItem.button?.toolTip = "Stickers"
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        do {
            let directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                        appropriateFor: nil, create: true)
                .appendingPathComponent("MacOSStickers", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            storageURL = directory.appendingPathComponent("stickers.json")
            if FileManager.default.fileExists(atPath: storageURL.path) {
                let notes = try JSONDecoder().decode([Sticker].self, from: Data(contentsOf: storageURL))
                notes.forEach { attach($0) }
            }
            storageReady = true
        } catch {
            showError("Couldn’t load stickers", error: error)
            // Preserve the existing file if it couldn't be decoded.
        }
        controllers.forEach { $0.show() }
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    private func installEditMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "New Sticker", action: #selector(newSticker), keyEquivalent: "n").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Stickers", action: #selector(quit), keyEquivalent: "q").target = self
        appItem.submenu = appMenu
        main.addItem(appItem)
        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        for (title, selector, key) in [
            ("Undo", "undo:", "z"), ("Redo", "redo:", "Z"),
            ("Cut", "cut:", "x"), ("Copy", "copy:", "c"),
            ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a")
        ] {
            edit.addItem(withTitle: title, action: Selector(selector), keyEquivalent: key)
        }
        editItem.submenu = edit
        main.addItem(editItem)
        NSApp.mainMenu = main
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        add("New Sticker", action: #selector(newSticker), key: "n", to: menu)
        add("Show All Stickers", action: #selector(showAll), to: menu)
        add("Hide All Stickers", action: #selector(hideAll), to: menu)
        let notes = NSMenu()
        for (index, controller) in controllers.enumerated() {
            let title = controller.note.text.split(whereSeparator: \.isNewline).first.map(String.init) ?? "Empty sticker"
            let entry = NSMenuItem(title: String(title.prefix(45)), action: #selector(revealSticker(_:)), keyEquivalent: "")
            entry.target = self
            entry.tag = index
            notes.addItem(entry)
        }
        let entry = NSMenuItem(title: "Bring Sticker Here", action: nil, keyEquivalent: "")
        entry.submenu = notes
        entry.isEnabled = !controllers.isEmpty
        menu.addItem(entry)
        menu.addItem(.separator())
        add("Quit Stickers", action: #selector(quit), key: "q", to: menu)
    }

    private func add(_ title: String, action: Selector, key: String = "", to menu: NSMenu) {
        menu.addItem(withTitle: title, action: action, keyEquivalent: key).target = self
    }

    private func attach(_ note: Sticker) {
        let controller = StickerController(note: note)
        controller.onChange = { [weak self] in self?.scheduleSave() }
        controller.onDelete = { [weak self, weak controller] in
            guard let self, let controller else { return }
            controller.panel.close()
            self.controllers.removeAll { $0 === controller }
            self.save()
        }
        controllers.append(controller)
    }

    @objc private func newSticker() {
        var note = Sticker()
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }) ?? NSScreen.main {
            let offset = CGFloat(controllers.count % 7) * 24
            note.x = screen.visibleFrame.midX - note.width / 2 + offset
            note.y = screen.visibleFrame.midY - note.height / 2 - offset
        }
        attach(note)
        controllers.last?.show(edit: true)
        save()
    }
    @objc private func showAll() { controllers.forEach { $0.show() } }
    @objc private func hideAll() { controllers.forEach { $0.panel.orderOut(nil) } }
    @objc private func revealSticker(_ item: NSMenuItem) {
        guard controllers.indices.contains(item.tag) else { return }
        controllers[item.tag].moveToCurrentDesktop()
    }
    @objc private func screensChanged() { controllers.forEach { $0.keepOnScreen() } }
    @objc private func quit() { NSApp.terminate(nil) }

    private func scheduleSave() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.save() }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }
    private func save() {
        guard storageReady else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(controllers.map(\.note)).write(to: storageURL, options: .atomic)
        } catch { showError("Couldn’t save stickers", error: error) }
    }
    private func showError(_ title: String, error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        alert.runModal()
    }
    func applicationWillTerminate(_ notification: Notification) {
        saveWork?.cancel()
        save()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
