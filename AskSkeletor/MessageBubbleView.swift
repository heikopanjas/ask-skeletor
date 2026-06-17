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

final class SelectableMessageTextCopySource {
    weak var textView: NSTextView?
    var fallbackText: String

    init(fallbackText: String) {
        self.fallbackText = fallbackText
    }

    func textToCopy() -> String {
        guard let textView else {
            return fallbackText
        }
        let range = textView.selectedRange()
        if range.length > 0 {
            return (textView.string as NSString).substring(with: range)
        }
        return textView.string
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

private final class HoverTrackingTextView: IntrinsicSizingTextView {
    var onHoverChanged: ((Bool) -> Void)?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas {
            removeTrackingArea(area)
        }
        let options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect]
        addTrackingArea(NSTrackingArea(rect: bounds, options: options, owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) {
        onHoverChanged?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHoverChanged?(false)
    }
}

struct SelectableMessageText: NSViewRepresentable {
    let text: String
    let textColor: NSColor
    let copySource: SelectableMessageTextCopySource
    var onHoverChanged: ((Bool) -> Void)?

    private let verticalTextInset: CGFloat = 4

    func makeCoordinator() -> Coordinator {
        return Coordinator(copySource: copySource)
    }

    func makeNSView(context: Context) -> NSTextView {
        let textView = HoverTrackingTextView()
        textView.onHoverChanged = { isHovering in
            onHoverChanged?(isHovering)
        }
        configure(textView)
        context.coordinator.attach(textView: textView)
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
        copySource.fallbackText = ChatTypography.displayText(text)
        context.coordinator.attach(textView: textView)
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

    final class Coordinator {
        let copySource: SelectableMessageTextCopySource

        init(copySource: SelectableMessageTextCopySource) {
            self.copySource = copySource
        }

        func attach(textView: NSTextView) {
            copySource.textView = textView
        }
    }
}

struct MessageBubbleView: View {
    let role: ChatRole
    let content: String

    @State private var copySource: SelectableMessageTextCopySource
    @State private var isHoveringText = false
    @State private var isHoveringFooter = false
    @State private var showCopyFooter = false

    init(role: ChatRole, content: String) {
        self.role = role
        self.content = content
        let displayContent = Self.displayContent(from: content)
        _copySource = State(initialValue: SelectableMessageTextCopySource(fallbackText: ChatTypography.displayText(displayContent)))
    }

    private var isHovered: Bool {
        return isHoveringText || isHoveringFooter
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
        .onChange(of: content) { _, newContent in
            copySource.fallbackText = ChatTypography.displayText(Self.displayContent(from: newContent))
        }
        .onChange(of: isHovered) { _, hovered in
            updateCopyFooterVisibility(hovered: hovered)
        }
    }

    private static func displayContent(from content: String) -> String {
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func updateCopyFooterVisibility(hovered: Bool) {
        if hovered {
            showCopyFooter = true
        }
        else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                if isHoveringText == false && isHoveringFooter == false {
                    showCopyFooter = false
                }
            }
        }
    }

    private func setHoveringText(_ hovering: Bool) {
        isHoveringText = hovering
    }

    private func setHoveringFooter(_ hovering: Bool) {
        isHoveringFooter = hovering
    }

    private var assistantBubble: some View {
        VStack(alignment: .leading, spacing: 0) {
            messageText(textColor: .black, tracksHover: true)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 10)

            if showCopyFooter {
                VStack(spacing: 0) {
                    Divider()

                    HStack {
                        Spacer()
                        Button {
                            copyToClipboard(copySource.textToCopy())
                        } label: {
                            Image(systemName: "doc.on.doc")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Copy")
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
                .opacity(isHovered ? 1 : 0)
                .onHover { setHoveringFooter($0) }
            }
        }
        .background(Color.white.opacity(0.67))
        .cornerRadius(16)
    }

    private var userBubble: some View {
        messageText(textColor: .white, tracksHover: false)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.blue.opacity(0.33))
            .cornerRadius(16)
    }

    private func messageText(textColor: NSColor, tracksHover: Bool) -> some View {
        SelectableMessageText(
            text: displayContent,
            textColor: textColor,
            copySource: copySource,
            onHoverChanged: tracksHover ? { setHoveringText($0) } : nil
        )
        .fixedSize(horizontal: false, vertical: true)
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
