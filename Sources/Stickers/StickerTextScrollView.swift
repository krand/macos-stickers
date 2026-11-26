import AppKit

/// Stickers wrap text vertically; a stale horizontal scroll offset must never
/// shift the text or its inset outside the window after resizing.
private final class StickerClipView: NSClipView {
    override func constrainBoundsRect(_ proposedBounds: NSRect) -> NSRect {
        var bounds = super.constrainBoundsRect(proposedBounds)
        bounds.origin.x = 0
        return bounds
    }
}

final class StickerTextScrollView: NSScrollView {
    private var updatingDocumentSize = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        contentView = StickerClipView(frame: bounds)
        contentView.drawsBackground = false
        drawsBackground = false
        hasHorizontalScroller = false
        hasVerticalScroller = true
        autohidesScrollers = true
        horizontalScrollElasticity = .none
        borderType = .noBorder
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func tile() {
        super.tile()
        guard !updatingDocumentSize, let editor = documentView as? NSTextView else { return }
        updatingDocumentSize = true
        defer { updatingDocumentSize = false }

        let viewport = contentView.bounds.size
        guard viewport.width > 0, viewport.height > 0 else { return }
        // The clip view, not the saved window width, is the source of truth.
        // This also accounts for space occupied by a non-overlay scrollbar.
        editor.minSize = NSSize(width: 0, height: viewport.height)
        editor.setFrameSize(NSSize(width: viewport.width,
                                   height: max(viewport.height, editor.frame.height)))
        if editor.frame.origin.x != 0 {
            editor.setFrameOrigin(NSPoint(x: 0, y: editor.frame.origin.y))
        }
        if contentView.bounds.origin.x != 0 {
            contentView.scroll(to: NSPoint(x: 0, y: contentView.bounds.origin.y))
            reflectScrolledClipView(contentView)
        }
    }
}
