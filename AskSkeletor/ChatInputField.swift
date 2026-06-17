import AppKit
import SwiftUI

struct ChatInputField: NSViewRepresentable {
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    var onCommandReturn: () -> Void

    func makeCoordinator() -> Coordinator {
        return Coordinator(text: $text, isFocused: isFocused, onCommandReturn: onCommandReturn)
    }

    func makeNSView(context: Context) -> EditableMessageInputTextView {
        let textView = EditableMessageInputTextView()
        textView.delegate = context.coordinator
        textView.isEditable = true
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.isRichText = true
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.textContainerInset = NSSize(width: 0, height: 0)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = false
        textView.autoresizingMask = [.width, .height]
        textView.onFocusChanged = { focused in
            context.coordinator.setFocused(focused)
        }
        textView.onCommandReturn = onCommandReturn
        textView.setMessageText(text)
        context.coordinator.textView = textView
        return textView
    }

    func updateNSView(_ textView: EditableMessageInputTextView, context: Context) {
        context.coordinator.textView = textView
        context.coordinator.onCommandReturn = onCommandReturn
        textView.onCommandReturn = onCommandReturn
        if textView.string != text {
            textView.setMessageText(text)
        }
        textView.applyTypingAttributes()
        if isFocused.wrappedValue && textView.window?.firstResponder != textView {
            textView.window?.makeFirstResponder(textView)
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String
        var isFocused: FocusState<Bool>.Binding
        var onCommandReturn: () -> Void
        weak var textView: EditableMessageInputTextView?

        init(text: Binding<String>, isFocused: FocusState<Bool>.Binding, onCommandReturn: @escaping () -> Void) {
            _text = text
            self.isFocused = isFocused
            self.onCommandReturn = onCommandReturn
        }

        func setFocused(_ focused: Bool) {
            DispatchQueue.main.async {
                self.isFocused.wrappedValue = focused
            }
        }

        func textDidChange(_ notification: Notification) {
            guard let textView else {
                return
            }
            textView.normalizeMessageText()
            text = textView.string
            textView.needsDisplay = true
        }

        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                if NSEvent.modifierFlags.contains(.command) {
                    onCommandReturn()
                    return true
                }
            }
            return false
        }
    }
}

final class EditableMessageInputTextView: NSTextView {
    var onFocusChanged: ((Bool) -> Void)?
    var onCommandReturn: (() -> Void)?

    private let placeholder = ChatTypography.attributedString("Say something...", textColor: .placeholderTextColor)

    override var intrinsicContentSize: NSSize {
        return NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if string.isEmpty {
            placeholder.draw(at: textContainerOrigin)
        }
    }

    override func layout() {
        super.layout()
        updateVerticalInset()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateVerticalInset()
    }

    override func becomeFirstResponder() -> Bool {
        let didBecomeFirstResponder = super.becomeFirstResponder()
        if didBecomeFirstResponder {
            onFocusChanged?(true)
        }
        return didBecomeFirstResponder
    }

    override func resignFirstResponder() -> Bool {
        let didResignFirstResponder = super.resignFirstResponder()
        if didResignFirstResponder {
            onFocusChanged?(false)
        }
        return didResignFirstResponder
    }

    override func keyDown(with event: NSEvent) {
        if isCommandReturn(event) {
            onCommandReturn?()
            return
        }
        super.keyDown(with: event)
    }

    func setMessageText(_ text: String) {
        let selectedRange = selectedRange()
        textStorage?.setAttributedString(ChatTypography.attributedString(text, textColor: .black))
        setSelectedRange(clampedRange(selectedRange))
        applyTypingAttributes()
        needsDisplay = true
    }

    func normalizeMessageText() {
        let selectedRange = selectedRange()
        textStorage?.setAttributes(
            ChatTypography.attributes(textColor: .black),
            range: NSRange(location: 0, length: (string as NSString).length)
        )
        setSelectedRange(clampedRange(selectedRange))
        applyTypingAttributes()
    }

    func applyTypingAttributes() {
        typingAttributes = ChatTypography.attributes(textColor: .black)
    }

    private func updateVerticalInset() {
        let lineHeight = ChatTypography.nsFont.ascender - ChatTypography.nsFont.descender + ChatTypography.lineSpacing
        let verticalInset = max(0, (bounds.height - lineHeight) / 2)
        textContainerInset = NSSize(width: 0, height: verticalInset)
    }

    private func isCommandReturn(_ event: NSEvent) -> Bool {
        let modifierFlags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        return modifierFlags.contains(.command) && (event.keyCode == 36 || event.keyCode == 76)
    }

    private func clampedRange(_ range: NSRange) -> NSRange {
        let textLength = (string as NSString).length
        return NSRange(location: min(range.location, textLength), length: min(range.length, max(0, textLength - min(range.location, textLength))))
    }
}
