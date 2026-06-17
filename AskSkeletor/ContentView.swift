import SwiftUI

struct HyperlegibleStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.custom("Atkinson Hyperlegible Next", size: 14))
            .tracking(1.2)
            .lineSpacing(5)
    }
}

extension View {
    func hyperlegible() -> some View {
        self.modifier(HyperlegibleStyle())
    }
}

struct SendButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding()
            .frame(height: 33)
            .hyperlegible()
            .foregroundColor(.white)
            .background(Colors.greyBlue.color)
            .foregroundStyle(Colors.taupe.color)
            .clipShape(Capsule())
            .scaleEffect(configuration.isPressed ? 1.25 : 1)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct ContentView: View {
    @State var viewModel = ViewModel()
    @AppStorage("selectedProvider") private var selectedProvider: Provider = .openai
    @AppStorage("selectedModel") private var selectedModel: String = "gpt-4.1"
    @FocusState private var isQuestionEditorFocused: Bool

    var body: some View {
        VStack {
            ScrollViewReader { scrollProxy in
                ScrollView {
                    ForEach(visibleMessages, id: \.id) { message in
                        HStack {
                            if message.role == .assistant {
                                Spacer()
                            }
                            MessageBubbleView(role: message.role, content: message.content)
                                .frame(maxWidth: 560, alignment: message.role == .user ? .leading : .trailing)
                                .id(message.id)
                            if message.role == .user {
                                Spacer()
                            }
                        }
                    }
                }
                .onAppear {
                    scrollToLatestMessage(using: scrollProxy, animated: false)
                }
                .onChange(of: latestMessageID) { _, _ in
                    scrollToLatestMessage(using: scrollProxy)
                }
                .onChange(of: latestMessageContent) { _, _ in
                    scrollToLatestMessage(using: scrollProxy, animated: false)
                }
            }
            HStack {
                Spacer()
                ZStack(alignment: .leading) {
                    ChatInputField(
                        text: $viewModel.currentQuestion,
                        isFocused: $isQuestionEditorFocused,
                        onCommandReturn: sendMessageAndRefocus
                    )
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(0.67)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white)
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    isQuestionEditorFocused = true
                }
                Spacer()
                Button {
                    sendMessageAndRefocus()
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
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                isQuestionEditorFocused = true
            }
            Spacer()
        }
        .padding()
        .navigationTitle("Ask Skeletor")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Text("Ask Skeletor")
                    .font(.title2)
                    .hyperlegible()
            }
            ToolbarItem(placement: .primaryAction) {
                Spacer()
            }
            ToolbarItem(placement: .primaryAction) {
                Picker("Provider", selection: $selectedProvider) {
                    ForEach(Provider.allCases, id: \.self) { provider in
                        Text(provider.rawValue).tag(provider)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .hyperlegible()
                .onChange(of: selectedProvider) { _, newProvider in
                    viewModel.updateProvider(newProvider)
                    selectedModel = viewModel.currentModel
                }
            }
            ToolbarItem(placement: .primaryAction) {
                ModelSelectorView(models: viewModel.models, selectedModel: $selectedModel)
                    .onChange(of: selectedModel) { _, newModel in
                        viewModel.updateModel(newModel)
                    }
            }
        }
        .toolbarTitleDisplayMode(.inline)
        .onAppear {
            isQuestionEditorFocused = true
        }
        .task(id: selectedProvider) {
            viewModel.updateProvider(selectedProvider)
            viewModel.updateModel(selectedModel)
            await viewModel.loadAvailableModels()
            selectedModel = viewModel.currentModel
        }
        .onReceive(NotificationCenter.default.publisher(for: ProviderAPIKeyStore.keysDidChangeNotification)) { _ in
            Task {
                await viewModel.loadAvailableModels()
                selectedModel = viewModel.currentModel
            }
        }
    }

    private var visibleMessages: [ChatMessage] {
        return viewModel.messages.filter { $0.role != .system }
    }

    private var latestMessageID: String? {
        return visibleMessages.last?.id
    }

    private var latestMessageContent: String {
        return visibleMessages.last?.content ?? ""
    }

    private func scrollToLatestMessage(using scrollProxy: ScrollViewProxy, animated: Bool = true) {
        guard let latestMessageID else {
            return
        }

        if animated == true {
            withAnimation(.easeOut(duration: 0.2)) {
                scrollProxy.scrollTo(latestMessageID, anchor: .bottom)
            }
            return
        }

        scrollProxy.scrollTo(latestMessageID, anchor: .bottom)
    }

    private func sendMessageAndRefocus() {
        viewModel.sendMessage()
        isQuestionEditorFocused = true
    }
}
