import SwiftUI
import AppKit
import FirredCore

/// Shown instead of the main window when saved data can't be opened. Nothing is overwritten from here
/// unless the user restores a backup or starts over, and even then the old file is kept.
struct DataRecoveryView: View {
    let problem: DataStoreError

    @Environment(AppStore.self) private var store
    @State private var backupToRestore: BackupSelection?
    @State private var isConfirmingStartOver = false
    @State private var errorMessage: String?

    var body: some View {
        ContentUnavailableView {
            Label("Firred can't open your data", systemImage: "lock.trianglebadge.exclamationmark")
        } description: {
            Text(problem.localizedDescription)
            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
        } actions: {
            Button("Try Again") {
                errorMessage = nil
                store.retryLoad()
            }
            .buttonStyle(.borderedProminent)
            Button("Restore Backup…") { backupToRestore = BackupSelection.choose() }
            Button("Show in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([AppStore.storageDirectory])
            }
            Button("Start Over…") { isConfirmingStartOver = true }
        }
        .sheet(item: $backupToRestore) { selection in
            RestoreBackupSheet(selection: selection)
                .environment(store)
        }
        .confirmationDialog("Start over with empty data?", isPresented: $isConfirmingStartOver, titleVisibility: .visible) {
            Button("Start Over", role: .destructive) {
                do {
                    try store.startOver()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Setup runs again. The files that couldn't be opened stay in the storage folder.")
        }
    }
}
