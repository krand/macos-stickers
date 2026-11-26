import AppKit

let app = NSApplication.shared
var failures = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { print("FAIL: \(message)"); failures += 1 }
}

for style: NSScroller.Style in [.overlay, .legacy] {
    let scroll = StickerTextScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 230))
    scroll.scrollerStyle = style
    let editor = NSTextView(frame: scroll.bounds)
    editor.isVerticallyResizable = true
    editor.isHorizontallyResizable = false
    editor.autoresizingMask = [.width]
    editor.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
    editor.textContainerInset = NSSize(width: 14, height: 0)
    editor.textContainer?.widthTracksTextView = true
    editor.textContainer?.containerSize = NSSize(width: 272, height: CGFloat.greatestFiniteMagnitude)
    editor.font = .systemFont(ofSize: 18)
    scroll.documentView = editor

    for text in ["A short note", String(repeating: "A longer note with wrapping text. ", count: 100), ""] {
        editor.string = text
        for size in [NSSize(width: 900, height: 150), NSSize(width: 200, height: 600),
                     NSSize(width: 580, height: 200), NSSize(width: 240, height: 100),
                     NSSize(width: 900, height: 150)] {
            scroll.setFrameSize(size)
            scroll.tile()
            editor.layoutManager?.ensureLayout(for: editor.textContainer!)
            editor.sizeToFit()
            scroll.tile()
            editor.scrollRangeToVisible(NSRange(location: (text as NSString).length, length: 0))
            // Reproduce an attempted stale horizontal offset from a previous size.
            scroll.contentView.scroll(to: NSPoint(x: 120, y: scroll.contentView.bounds.minY))
            scroll.tile()
            let viewport = scroll.contentView.bounds
            check(abs(editor.frame.width - viewport.width) < 0.5, "Document width must match viewport after resize")
            check(abs(viewport.minX) < 0.5 && abs(editor.frame.minX) < 0.5, "Text must stay aligned to the left inset")
            check(editor.frame.height >= viewport.height, "Document must fill viewport height")
            let used = editor.layoutManager!.usedRect(for: editor.textContainer!)
            check(used.maxX <= viewport.width - 2 * editor.textContainerInset.width + 1,
                  "Text must wrap within the padded viewport")
            check(editor.textContainerInset == NSSize(width: 14, height: 0), "Padding must survive resize")
        }
    }
}
print(failures == 0 ? "PASS: Short, long and empty notes stay aligned through wide/narrow/tall resizes with both scrollbar styles" : "FAIL: \(failures) layout checks failed")
exit(failures == 0 ? 0 : 1)
