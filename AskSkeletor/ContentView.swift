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

    var body: some View {
        VStack {
            ScrollView {
                ForEach(viewModel.messages.filter({ $0.role != .system }), id: \.id) { message in
                    HStack {
                        if message.role == .assistant {
                            Spacer()
                        }
                        Text(message.content)
                            .textSelection(.enabled)
                            .hyperlegible()
                            .padding()
                            .foregroundColor((message.role == .user) ? .white : .black)
                            .background(message.role == .user ? .blue.opacity(0.33) : .white.opacity(0.67))
                            .cornerRadius(16)
                        if message.role == .user {
                            Spacer()
                        }
                    }
                }
            }
            HStack {
                Spacer()
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $viewModel.currentQuestion)
                        .hyperlegible()
                        .foregroundColor(.black)
                        .opacity(0.67)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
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
                            .hyperlegible()
                            .foregroundColor(.gray)
                            .opacity(0.67)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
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
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
            )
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
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Picker("Model", selection: $selectedModel) {
                    ForEach(viewModel.models, id: \.self) { model in
                        Text(model).tag(model)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .hyperlegible()
                .onChange(of: selectedModel) { _, newModel in
                    viewModel.updateModel(newModel)
                }
            }
        }
        .toolbarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.updateProvider(selectedProvider)
            viewModel.updateModel(selectedModel)
        }
    }
}
