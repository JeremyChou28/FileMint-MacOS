import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appState: AppState
    private let refreshTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationSplitView {
            List(SidebarSection.allCases, selection: $appState.selectedSection) { section in
                Label(section.title, systemImage: section.symbolName)
                    .tag(section)
            }
            .navigationTitle("FileMint")
            .safeAreaInset(edge: .bottom) {
                ExtensionStatusView()
                    .padding(12)
            }
        } detail: {
            Group {
                switch appState.selectedSection {
                case .templates:
                    TemplatesView()
                case .folders:
                    FolderAccessView()
                case .tryCreate:
                    TryCreateView()
                }
            }
            .toolbar {
                ToolbarItemGroup {
                    Button {
                        appState.openExtensionSettings()
                    } label: {
                        Label("Open Extension Settings", systemImage: "puzzlepiece.extension")
                    }

                    Button {
                        appState.addTemplate()
                    } label: {
                        Label("New Template", systemImage: "plus")
                    }
                }
            }
        }
        .task {
            appState.offerBroadAccessSetupIfNeeded()
        }
        .onReceive(refreshTimer) { _ in
            appState.refreshExtensionStatus()
        }
        .alert(item: $appState.presentedError) { error in
            Alert(
                title: Text("FileMint"),
                message: Text(error.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }
}

struct EmptyStateView: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title3)
                .fontWeight(.semibold)

            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ExtensionStatusView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: appState.isFinderExtensionEnabled ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(appState.isFinderExtensionEnabled ? .green : .orange)

                Text(appState.isFinderExtensionEnabled ? "Finder extension on" : "Finder extension off")
                    .font(.headline)
            }

            Button {
                appState.openExtensionSettings()
            } label: {
                Label("Manage Extension", systemImage: "switch.2")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            Text(appState.statusMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }
}
