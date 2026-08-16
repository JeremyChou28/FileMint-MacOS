import SwiftUI

struct TemplatesView: View {
    @EnvironmentObject private var appState: AppState
    @State private var searchText = ""

    private var filteredTemplates: [FileMintTemplate] {
        let sorted = appState.templates.sorted { lhs, rhs in
            if lhs.sortIndex != rhs.sortIndex {
                return lhs.sortIndex < rhs.sortIndex
            }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }

        guard !searchText.isEmpty else {
            return sorted
        }

        return sorted.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.fileExtension.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                List(selection: $appState.selectedTemplateID) {
                    ForEach(filteredTemplates) { template in
                        TemplateRow(template: template)
                            .tag(template.id)
                            .contextMenu {
                                Button("Duplicate") {
                                    appState.duplicateTemplate(template)
                                }

                                if !template.isBuiltIn {
                                    Button("Delete", role: .destructive) {
                                        appState.selectedTemplateID = template.id
                                        appState.deleteSelectedTemplate()
                                    }
                                }
                            }
                    }
                }
                .searchable(text: $searchText)

                Divider()

                HStack {
                    Button {
                        appState.addTemplate()
                    } label: {
                        Label("Add", systemImage: "plus")
                    }

                    Button {
                        appState.deleteSelectedTemplate()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    .disabled(selectedTemplate?.isBuiltIn ?? true)

                    Spacer()

                    Button {
                        appState.resetTemplates()
                    } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                    }
                }
                .padding(12)
            }
            .frame(minWidth: 280, idealWidth: 320)

            if let binding = selectedTemplateBinding {
                TemplateEditorView(template: binding)
                    .frame(minWidth: 520)
            } else {
                EmptyStateView(
                    title: "No Template Selected",
                    systemImage: "doc.badge.plus",
                    message: "Add a template to make it available in Finder."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("Templates")
    }

    private var selectedTemplate: FileMintTemplate? {
        guard let selectedTemplateID = appState.selectedTemplateID else {
            return nil
        }

        return appState.templates.first { $0.id == selectedTemplateID }
    }

    private var selectedTemplateBinding: Binding<FileMintTemplate>? {
        guard let selectedTemplateID = appState.selectedTemplateID,
              let index = appState.templates.firstIndex(where: { $0.id == selectedTemplateID })
        else {
            return nil
        }

        return $appState.templates[index]
    }
}

struct TemplateRow: View {
    let template: FileMintTemplate

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: template.symbolName)
                .font(.title3)
                .foregroundColor(template.isEnabled ? .accentColor : .secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(template.title)
                        .font(.headline)
                        .lineLimit(1)

                    if template.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }

                Text(template.displayExtension)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !template.isEnabled {
                Image(systemName: "eye.slash")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct TemplateEditorView: View {
    @Binding var template: FileMintTemplate

    var body: some View {
        Form {
            Section("Identity") {
                TextField("Name", text: $template.title)

                HStack {
                    TextField("Extension", text: extensionBinding)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 220)

                    if FileExtensionValidator.isValid(template.fileExtension) {
                        Label("Valid", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label("Invalid", systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.orange)
                    }
                }

                Picker("Content", selection: $template.payloadKind) {
                    Text("Empty").tag(FileMintPayloadKind.empty)
                    Text("Text").tag(FileMintPayloadKind.text)
                    Text("Word document").tag(FileMintPayloadKind.wordDocument)
                    Text("PowerPoint").tag(FileMintPayloadKind.powerpointPresentation)
                    Text("Excel workbook").tag(FileMintPayloadKind.excelWorkbook)
                }

                Picker("Icon", selection: $template.symbolName) {
                    Label("Document", systemImage: "doc").tag("doc")
                    Label("Text", systemImage: "doc.text").tag("doc.text")
                    Label("Code", systemImage: "chevron.left.forwardslash.chevron.right").tag("chevron.left.forwardslash.chevron.right")
                    Label("Web", systemImage: "globe").tag("globe")
                    Label("Sheet", systemImage: "tablecells").tag("tablecells")
                    Label("Slides", systemImage: "rectangle.on.rectangle.angled").tag("rectangle.on.rectangle.angled")
                }
            }

            Section("Finder Menu") {
                Toggle("Enabled", isOn: $template.isEnabled)
                Toggle("Favorite", isOn: $template.isFavorite)
            }

            if template.payloadKind == .text {
                Section("Text Template") {
                    TextEditor(text: $template.textTemplate)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 220)

                    Text("Tokens: {{name}} and {{date}}")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(template.title)
    }

    private var extensionBinding: Binding<String> {
        Binding(
            get: { template.fileExtension },
            set: { template.fileExtension = FileExtensionValidator.normalized($0) }
        )
    }
}
