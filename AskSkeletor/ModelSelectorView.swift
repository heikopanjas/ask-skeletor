import SwiftUI

struct ModelSelectorView: View {
    let models: [String]
    @Binding var selectedModel: String

    @State private var isPopoverPresented = false
    @State private var searchText = ""

    var body: some View {
        Picker("Model", selection: $selectedModel) {
            ForEach(models, id: \.self) { model in
                Text(model).tag(model)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .hyperlegible()
        .disabled(models.isEmpty)
        .overlay {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    if models.isEmpty == false {
                        isPopoverPresented = true
                    }
                }
        }
        .popover(isPresented: $isPopoverPresented, arrowEdge: .bottom) {
            ModelSelectorPopoverContent(
                models: models,
                selectedModel: $selectedModel,
                searchText: $searchText,
                isPresented: $isPopoverPresented
            )
        }
        .onChange(of: isPopoverPresented) { _, isPresented in
            if isPresented == false {
                searchText = ""
            }
        }
    }
}

private struct ModelSelectorPopoverContent: View {
    let models: [String]
    @Binding var selectedModel: String
    @Binding var searchText: String
    @Binding var isPresented: Bool

    private var filteredModels: [String] {
        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedSearch.isEmpty {
            return models
        }
        return models.filter { model in
            return model.localizedCaseInsensitiveContains(trimmedSearch)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("Search models", text: $searchText)
                .textFieldStyle(.plain)
                .hyperlegible()
                .padding(.horizontal, 12)
                .padding(.vertical, 6)

            Divider()

            if models.isEmpty {
                ToolbarMenuPickerEmptyState(message: "No models available")
            }
            else if filteredModels.isEmpty {
                ToolbarMenuPickerEmptyState(message: "No matching models")
            }
            else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(filteredModels, id: \.self) { model in
                            ToolbarMenuPickerItemRow(
                                title: model,
                                isSelected: model == selectedModel
                            ) {
                                selectedModel = model
                                isPresented = false
                            }
                        }
                    }
                }
            }
        }
        .frame(minWidth: 220, idealWidth: 280, maxHeight: 360)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

private struct ToolbarMenuPickerItemRow: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hyperlegible()
        .foregroundStyle(.primary)
        .background(isHovered ? Color(nsColor: .selectedContentBackgroundColor) : Color.clear)
        .onHover { isHovered = $0 }
    }
}

private struct ToolbarMenuPickerEmptyState: View {
    let message: String

    var body: some View {
        Text(message)
            .hyperlegible()
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
