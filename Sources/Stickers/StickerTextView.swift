import AppKit

final class StickerTextView: NSTextView {
    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.autoenablesItems = false

        func add(_ title: String, action: Selector, enabled: Bool) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.isEnabled = enabled
            menu.addItem(item)
        }

        add("Undo", action: #selector(undoEdit(_:)), enabled: isEditable && undoManager?.canUndo == true)
        add("Redo", action: #selector(redoEdit(_:)), enabled: isEditable && undoManager?.canRedo == true)
        menu.addItem(.separator())

        let hasSelection = selectedRanges.contains { $0.rangeValue.length > 0 }
        add("Cut", action: #selector(cut(_:)), enabled: isEditable && hasSelection)
        add("Copy", action: #selector(copy(_:)), enabled: hasSelection)
        add("Paste", action: #selector(paste(_:)),
            enabled: isEditable && NSPasteboard.general.canReadObject(forClasses: [NSString.self], options: nil))
        menu.addItem(.separator())
        add("Select All", action: #selector(selectAll(_:)), enabled: !string.isEmpty)
        return menu
    }

    @objc private func undoEdit(_ sender: Any?) { undoManager?.undo() }
    @objc private func redoEdit(_ sender: Any?) { undoManager?.redo() }
}
