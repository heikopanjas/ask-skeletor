import MarkdownUI
import SwiftUI

struct SendButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding()
            .frame(height: 33)
            .font(Font.custom("Helvetica", size: 16))
            .foregroundColor(.white)
            .background(ChatColors.greyBlue.color)
            .foregroundStyle(ChatColors.taupe.color)
            .clipShape(Capsule())
            .scaleEffect(configuration.isPressed ? 1.25 : 1)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct CopyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding()
            .frame(height: 22)
            .background(.blue.opacity(0.33))
            .foregroundStyle(.white)
            .clipShape(Capsule())
            .scaleEffect(configuration.isPressed ? 1.25 : 1)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct ChatView: View {
    @State var viewModel = ChatViewModel()

    var body: some View {
        VStack {
            ScrollView {
                ForEach(viewModel.messages.filter({ $0.role != .system }), id: \.id) { message in
                    HStack {
                        Markdown(message.content)
                            .markdownTextStyle(\.text) {
                                ForegroundColor((message.role == .user) ? .white : .black.opacity(0.67))
                            }
                            .markdownTextStyle(\.code) {
                                FontFamilyVariant(.monospaced)
                                FontSize(.em(1.0))
                                ForegroundColor(.black)
                            }
                            .markdownBlockStyle(\.codeBlock) { configuration in
                                configuration.label
                                    .markdownTextStyle {
                                        FontFamilyVariant(.monospaced)
                                        FontSize(.em(1.0))
                                    }
                                    .padding()
                                    .background(Color.white)
                                    .cornerRadius(16)
                            }
                            .font(Font.custom("Helvetica", size: 16))
                            .padding()
                            .foregroundColor((message.role == .user) ? .white : .black)
                            .background(message.role == .user ? .blue.opacity(0.33) : .white.opacity(0.67))
                            .cornerRadius(16)
                    }
                }
            }
            HStack {
                Spacer()
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $viewModel.currentQuestion)
                        .font(Font.custom("Helvetica", size: 16))
                        .foregroundColor(.black)
                        .opacity(0.67)
                        .background(
                            RoundedRectangle(cornerRadius: 13)
                                .fill(Color.white)
                        )
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                        .onSubmit {
                            viewModel.sendMessage()
                        }
                        .onKeyPress(action: { key in
                            guard key.modifiers.contains(.command) && (key.key == .return) else {
                                return .ignored
                            }
                            viewModel.sendMessage()
                            return .handled
                        })
                    if viewModel.currentQuestion.isEmpty {
                        Text("Say something...")
                            .font(Font.custom("Helvetica", size: 16))
                            .foregroundColor(.gray)
                            .opacity(0.67)
                            .background(
                                RoundedRectangle(cornerRadius: 13)
                                    .fill(Color.white)
                            )
                            .padding(.horizontal, 4)
                            .padding(.vertical, 8)
                    }
                }
                Spacer()
                Button {
                    viewModel.sendMessage()
                } label: {
                    Text("Send")
                }
                .padding()
                .buttonStyle(SendButtonStyle())
                .disabled(viewModel.currentQuestion.isEmpty)
                Spacer()
            }
            .frame(height: 67)
            .background(
                RoundedRectangle(cornerRadius: 13)
                    .fill(Color.white)
            )
            Spacer()
        }
        .padding()
        .background(ChatColors.greyBlue.color)
    }
}
