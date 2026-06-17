import AppKit
import SwiftUI

enum ChatTypography {
    static let fontName = "Atkinson Hyperlegible Next"
    static let fontSize: CGFloat = 14
    static let tracking: CGFloat = 1.2
    static let lineSpacing: CGFloat = 5

    static var nsFont: NSFont {
        return NSFont(name: fontName, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
    }

    static func attributes(textColor: NSColor) -> [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing
        return [
            .font: nsFont,
            .foregroundColor: textColor,
            .kern: tracking,
            .paragraphStyle: paragraphStyle
        ]
    }

    static func attributedString(_ text: String, textColor: NSColor) -> NSAttributedString {
        let attributedString = NSMutableAttributedString()
        var remainingText = text[...]
        var isEmphasized = false

        while let markerRange = remainingText.range(of: "**") {
            append(
                String(remainingText[..<markerRange.lowerBound]),
                to: attributedString,
                textColor: textColor,
                isEmphasized: isEmphasized
            )
            isEmphasized.toggle()
            remainingText = remainingText[markerRange.upperBound...]
        }

        append(String(remainingText), to: attributedString, textColor: textColor, isEmphasized: isEmphasized)
        return attributedString
    }

    static func displayText(_ text: String) -> String {
        return text.replacingOccurrences(of: "**", with: "")
    }

    private static func append(
        _ text: String,
        to attributedString: NSMutableAttributedString,
        textColor: NSColor,
        isEmphasized: Bool
    ) {
        if text.isEmpty {
            return
        }
        var attributes = attributes(textColor: textColor)
        if isEmphasized {
            attributes[.font] = emphasizedFont
        }
        attributedString.append(NSAttributedString(string: text, attributes: attributes))
    }

    private static var emphasizedFont: NSFont {
        let fontManager = NSFontManager.shared
        return fontManager.convert(nsFont, toHaveTrait: .boldFontMask)
    }
}

private class IntrinsicSizingTextView: NSTextView {
    private let verticalTextInset: CGFloat = 4

    override var intrinsicContentSize: NSSize {
        guard let layoutManager, let textContainer else {
            return super.intrinsicContentSize
        }
        layoutManager.ensureLayout(for: textContainer)
        let usedRect = layoutManager.usedRect(for: textContainer)
        return NSSize(width: NSView.noIntrinsicMetric, height: usedRect.height + (verticalTextInset * 2))
    }

    override func layout() {
        super.layout()
        invalidateIntrinsicContentSize()
    }
}

struct SelectableMessageText: NSViewRepresentable {
    let text: String
    let textColor: NSColor

    private let verticalTextInset: CGFloat = 4

    func makeNSView(context: Context) -> NSTextView {
        let textView = IntrinsicSizingTextView()
        configure(textView)
        return textView
    }

    func updateNSView(_ textView: NSTextView, context: Context) {
        if textView.string != ChatTypography.displayText(text) {
            textView.textStorage?.setAttributedString(ChatTypography.attributedString(text, textColor: textColor))
        }
        textView.textStorage?.addAttributes(
            [.foregroundColor: textColor],
            range: NSRange(location: 0, length: (textView.string as NSString).length)
        )
        textView.invalidateIntrinsicContentSize()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSTextView, context: Context) -> CGSize? {
        let maxWidth = max(1, proposal.width ?? 560)
        let textStorage = NSTextStorage(attributedString: ChatTypography.attributedString(text, textColor: textColor))
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: NSSize(width: maxWidth, height: CGFloat.greatestFiniteMagnitude))
        textContainer.lineFragmentPadding = 0
        textStorage.addLayoutManager(layoutManager)
        layoutManager.addTextContainer(textContainer)
        layoutManager.ensureLayout(for: textContainer)

        let usedRect = layoutManager.usedRect(for: textContainer)
        return CGSize(width: ceil(min(maxWidth, usedRect.width)), height: ceil(usedRect.height + (verticalTextInset * 2)))
    }

    private func configure(_ textView: NSTextView) {
        textView.isEditable = false
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.isRichText = true
        textView.textStorage?.setAttributedString(ChatTypography.attributedString(text, textColor: textColor))
        textView.textContainerInset = NSSize(width: 0, height: verticalTextInset)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.isHorizontallyResizable = false
        textView.isVerticallyResizable = true
        textView.autoresizingMask = [.width]
    }
}

struct MessageBubbleView: View {
    let role: ChatRole
    let content: String

    init(role: ChatRole, content: String) {
        self.role = role
        self.content = content
    }

    private var displayContent: String {
        return Self.displayContent(from: content)
    }

    var body: some View {
        Group {
            if role == .assistant {
                assistantBubble
            }
            else {
                userBubble
            }
        }
    }

    private static func displayContent(from content: String) -> String {
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var assistantBubble: some View {
        messageText(textColor: .black)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.67))
            .cornerRadius(16)
    }

    private var userBubble: some View {
        messageText(textColor: .white)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.blue.opacity(0.33))
            .cornerRadius(16)
    }

    private func messageText(textColor: NSColor) -> some View {
        SelectableMessageText(
            text: displayContent,
            textColor: textColor
        )
        .fixedSize(horizontal: false, vertical: true)
    }
}
