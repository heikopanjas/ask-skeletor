import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            ProviderAPIKeySettingsPane(provider: .openai)
                .tabItem {
                    Label("OpenAI", systemImage: "brain.head.profile")
                }
            ProviderAPIKeySettingsPane(provider: .anthropic)
                .tabItem {
                    Label("Anthropic", systemImage: "sparkles")
                }
        }
        .frame(minWidth: 520, minHeight: 280)
        .padding()
    }
}

private struct ProviderAPIKeySettingsPane: View {
    let provider: APIKeyProvider

    @State private var apiKey = ""
    @State private var statusMessage = ""
    @State private var hasStoredKey = false

    var body: some View {
        Form {
            Section {
                Text(provider.hint)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section("\(provider.displayName) API Key") {
                SecureField(provider.placeholder, text: $apiKey)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Button("Save Key") {
                        saveKey()
                    }
                    .keyboardShortcut(.defaultAction)

                    Button("Clear Key") {
                        clearKey()
                    }

                    if hasStoredKey == true {
                        Text("Key saved")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if statusMessage.isEmpty == false {
                Section {
                    Text(statusMessage)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear {
            loadKeyState()
        }
    }

    private func loadKeyState() {
        do {
            apiKey = try ProviderAPIKeyStore.load(provider: provider) ?? ""
            hasStoredKey = apiKey.isEmpty == false
            statusMessage = ""
        }
        catch {
            statusMessage = "Could not read the saved key."
            hasStoredKey = false
        }
    }

    private func saveKey() {
        do {
            try ProviderAPIKeyStore.save(provider: provider, value: apiKey)
            hasStoredKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            statusMessage = hasStoredKey ? "Saved." : "Key cleared."
            NotificationCenter.default.post(name: ProviderAPIKeyStore.keysDidChangeNotification, object: nil)
        }
        catch {
            statusMessage = "Could not save the key."
        }
    }

    private func clearKey() {
        do {
            try ProviderAPIKeyStore.delete(provider: provider)
            apiKey = ""
            hasStoredKey = false
            statusMessage = "Key cleared."
            NotificationCenter.default.post(name: ProviderAPIKeyStore.keysDidChangeNotification, object: nil)
        }
        catch {
            statusMessage = "Could not clear the key."
        }
    }
}

#Preview {
    SettingsView()
}
