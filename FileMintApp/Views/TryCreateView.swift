import AppKit
import SwiftUI

struct TryCreateView: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedFolderURL: URL?
    @State private var selectedTemplateID: UUID?

    private var selectedTemplate: FileMintTemplate? {
        let id = selectedTemplateID ?? appState.templates.finderVisibleTemplates.first?.id
        return appState.templates.first { $0.id == id }
    }

    var body: some View {
        Form {
            Section("Destination") {
                HStack {
                    Text(selectedFolderURL?.path ?? "No folder selected")
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(selectedFolderURL == nil ? .secondary : .primary)

                    Spacer()

                    Button {
                        chooseFolder()
                    } label: {
                        Label("Choose", systemImage: "folder")
                    }
                }
            }

            Section("Template") {
                Picker("File type", selection: effectiveTemplateSelection) {
                    ForEach(appState.templates.finderVisibleTemplates) { template in
                        Label("\(template.title) \(template.displayExtension)", systemImage: template.symbolName)
                            .tag(template.id as UUID?)
                    }
                }

                Button {
                    create()
                } label: {
                    Label("Create File", systemImage: "doc.badge.plus")
                        .frame(maxWidth: 220)
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedFolderURL == nil || selectedTemplate == nil)
            }

            if let lastCreatedFileURL = appState.lastCreatedFileURL {
                Section("Last Created") {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)

                        Text(lastCreatedFileURL.path)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        Spacer()

                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([lastCreatedFileURL])
                        } label: {
                            Label("Reveal", systemImage: "arrow.up.forward.app")
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Try Create")
    }

    private var effectiveTemplateSelection: Binding<UUID?> {
        Binding(
            get: {
                selectedTemplateID ?? appState.templates.finderVisibleTemplates.first?.id
            },
            set: { selectedTemplateID = $0 }
        )
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose Destination"
        panel.message = "Choose a folder for a test file."
        panel.prompt = "Choose"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK,
              let url = panel.url
        else {
            return
        }

        selectedFolderURL = url
        appState.addFolderAccess(for: [url])
    }

    private func create() {
        guard let selectedFolderURL,
              let selectedTemplate
        else {
            return
        }

        appState.createTestFile(in: selectedFolderURL, template: selectedTemplate)
    }
}
