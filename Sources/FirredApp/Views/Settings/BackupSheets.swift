import SwiftUI
import AppKit
import UniformTypeIdentifiers
import FirredCore

/// A backup file picked by the user.
struct BackupSelection: Identifiable {
    let url: URL
    var id: URL { url }

    @MainActor
    static func choose() -> BackupSelection? {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.firredBackup]
        panel.message = "Choose a Firred backup"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return BackupSelection(url: url)
    }
}

private extension UTType {
    static let firredBackup = UTType(filenameExtension: BackupFile.fileExtension) ?? .data
}

/// Asks for a new passphrase, then where to save the encrypted backup.
struct ExportBackupSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var passphrase = ""
    @State private var confirmation = ""
    @State private var errorMessage: String?
    @State private var isWorking = false

    private var canExport: Bool {
        !isWorking && passphrase.count >= BackupFile.minimumPassphraseLength && passphrase == confirmation
    }

    var body: some View {
        Form {
            Section {
                SecureField("Passphrase", text: $passphrase)
                SecureField("Repeat passphrase", text: $confirmation)
            } header: {
                Text("Export Backup")
            } footer: {
                Text("At least \(BackupFile.minimumPassphraseLength) characters. Firred can't recover it, so keep it somewhere safe.")
            }
            if !confirmation.isEmpty && passphrase != confirmation {
                Text("The passphrases don't match.").foregroundStyle(.secondary)
            }
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Export…") { Task { await export() } }
                    .disabled(!canExport)
            }
        }
    }

    private func export() async {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.firredBackup]
        panel.nameFieldStringValue = "Firred \(Date().formatted(.iso8601.year().month().day())).\(BackupFile.fileExtension)"
        guard panel.runModal() == .OK, let url = panel.url else { return }

        isWorking = true
        defer { isWorking = false }
        do {
            try await store.makeBackup(passphrase: passphrase).write(to: url, options: .atomic)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Unlocks a backup, shows what is in it, and replaces the current data once confirmed.
struct RestoreBackupSheet: View {
    let selection: BackupSelection

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var passphrase = ""
    @State private var document: SnapshotDocument?
    @State private var errorMessage: String?
    @State private var isWorking = false

    var body: some View {
        Form {
            if let document {
                Section {
                    LabeledContent("Saved", value: document.savedAt.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Accounts", value: "\(document.snapshot.accounts.count)")
                    LabeledContent("Withdrawals", value: "\(document.snapshot.withdrawals.count)")
                    LabeledContent("Imported statements", value: "\(document.snapshot.statementImports.count)")
                } header: {
                    Text("Replace your data with this backup?")
                } footer: {
                    Text("Everything currently in Firred is replaced. This can't be undone, so export a backup first if you need what's there now.")
                }
            } else {
                Section {
                    SecureField("Passphrase", text: $passphrase)
                } header: {
                    Text("Unlock \(selection.url.lastPathComponent)")
                }
            }
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                if let document {
                    Button("Replace Data", role: .destructive) { restore(document) }
                } else {
                    Button("Unlock") { Task { await unlock() } }
                        .disabled(passphrase.isEmpty || isWorking)
                }
            }
        }
    }

    private func unlock() async {
        isWorking = true
        defer { isWorking = false }
        let url = selection.url
        let passphrase = self.passphrase
        do {
            document = try await Task.detached {
                try BackupFile.open(Data(contentsOf: url), passphrase: passphrase)
            }.value
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restore(_ document: SnapshotDocument) {
        do {
            try store.replaceAllData(with: document.snapshot)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
