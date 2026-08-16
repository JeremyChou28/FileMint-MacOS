import SwiftUI

struct FolderAccessView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section("Finder Extension") {
                    HStack {
                        Label(
                            appState.isFinderExtensionEnabled ? "Enabled" : "Disabled",
                            systemImage: appState.isFinderExtensionEnabled ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
                        )
                        .foregroundStyle(appState.isFinderExtensionEnabled ? .green : .orange)

                        Spacer()

                        Button("Open System Settings") {
                            appState.openExtensionSettings()
                        }
                    }
                }

                Section("Folders") {
                    if appState.settings.monitoredFolderPaths.isEmpty {
                        EmptyStateView(
                            title: "No Folders",
                            systemImage: "folder.badge.plus",
                            message: "Add a folder where FileMint can create files."
                        )
                        .frame(height: 180)
                    } else {
                        ForEach(appState.settings.monitoredFolderPaths, id: \.self) { path in
                            FolderPathRow(
                                path: path,
                                hasGrant: appState.settings.folderAccessGrants.contains { $0.path == path },
                                removeAction: {
                                    appState.removeFolderPath(path)
                                }
                            )
                        }
                    }

                    HStack {
                        Button {
                            appState.chooseFoldersForAccess()
                        } label: {
                            Label("Add Folder", systemImage: "folder.badge.plus")
                        }

                        Button {
                            appState.chooseBroadFolderAccess()
                        } label: {
                            Label("Grant Home Folder or Drive", systemImage: "externaldrive.badge.plus")
                        }
                    }
                }

                Section("Creation Defaults") {
                    TextField("Default name", text: $appState.settings.defaultBaseName)

                    Picker("Name conflict", selection: $appState.settings.conflictResolution) {
                        ForEach(FileMintConflictResolution.allCases, id: \.self) { resolution in
                            Text(resolution.title).tag(resolution)
                        }
                    }

                    Toggle("Reveal created file", isOn: $appState.settings.revealAfterCreate)
                    Toggle("Open after create", isOn: $appState.settings.openAfterCreate)
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle("Finder Access")
    }
}

struct FolderPathRow: View {
    let path: String
    let hasGrant: Bool
    let removeAction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: hasGrant ? "lock.open.fill" : "folder")
                .foregroundStyle(hasGrant ? .green : .secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 3) {
                Text(path)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(hasGrant ? "Write access granted" : "Right-click menu only until write access is granted")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(role: .destructive, action: removeAction) {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.plain)
            .help("Remove")
        }
        .padding(.vertical, 4)
    }
}
