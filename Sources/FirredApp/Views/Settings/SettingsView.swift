import SwiftUI
import AppKit
import FirredCore

/// The app's Settings window (⌘,). Native tabs with grouped forms.
public struct SettingsView: View {
    public init() {}

    public var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem { Label("General", systemImage: "gearshape") }
            ProfileSettingsTab()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            AISettingsTab()
                .tabItem { Label("On-device AI", systemImage: "sparkles") }
            DataSettingsTab()
                .tabItem { Label("Data", systemImage: "lock") }
        }
        .frame(width: 560)
    }
}

// MARK: - Profile binding helper

private extension AppStore {
    /// Binding into one profile field that persists through `updateProfile`.
    func profileBinding<Value>(_ keyPath: WritableKeyPath<UserProfile, Value>, onChange: ((UserProfile) -> Void)? = nil) -> Binding<Value> {
        Binding(
            get: { self.profile[keyPath: keyPath] },
            set: { newValue in
                var updated = self.profile
                updated[keyPath: keyPath] = newValue
                self.updateProfile(updated)
                onChange?(updated)
            }
        )
    }
}

private func syncReminder(_ profile: UserProfile) {
    Task {
        await ReminderService.shared.syncMonthlyReminder(
            enabled: profile.isMonthlyReminderEnabled,
            dayOfMonth: profile.monthlyCheckInDay
        )
    }
}

// MARK: - General

private struct GeneralSettingsTab: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var bindableStore = store

        Form {
            Section {
                Picker("Appearance", selection: $bindableStore.appTheme) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Main currency", selection: Binding(
                    get: { store.baseCurrency },
                    set: { store.setBaseCurrency($0) }
                )) {
                    Text("₹ INR").tag(CurrencyCode.inr)
                    Text("$ USD").tag(CurrencyCode.usd)
                }
                .pickerStyle(.segmented)
            } footer: {
                Text("Totals and spending limits are shown in the main currency.")
            }

            Section("Monthly check-in") {
                Toggle("Remind me to import bank statements",
                       isOn: store.profileBinding(\.isMonthlyReminderEnabled, onChange: syncReminder))

                if store.profile.isMonthlyReminderEnabled {
                    Picker("Remind me on", selection: store.profileBinding(\.monthlyCheckInDay, onChange: syncReminder)) {
                        ForEach(1...28, id: \.self) { day in
                            Text("Day \(day) of the month").tag(day)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Profile

private struct ProfileSettingsTab: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        Form {
            Section {
                TextField("Name", text: store.profileBinding(\.name))
                Stepper("Current age: \(store.profile.currentAge)",
                        value: store.profileBinding(\.currentAge), in: 18...100)
                Stepper("Plan until age: \(store.profile.lifeExpectancyAge)",
                        value: store.profileBinding(\.lifeExpectancyAge), in: 50...110)
                Picker("Home country", selection: store.profileBinding(\.homeCountry)) {
                    ForEach(CountryJurisdiction.allCases.filter { $0 != .global }, id: \.self) { country in
                        Text(country.displayName).tag(country)
                    }
                }
            } footer: {
                Text("Your plan covers \(max(0, store.profile.lifeExpectancyAge - store.profile.currentAge)) years. Home country sets the inflation rate used for your budget.")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - On-device AI

private struct AISettingsTab: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        let modelURL = GemmaModelManager.locateModelDirectory()

        Form {
            Section {
                Toggle("Use Gemma to read statements and answer questions",
                       isOn: store.profileBinding(\.isGemmaAIEnabled))
                LabeledContent("Model") {
                    if modelURL != nil {
                        StatusBadge("Installed", systemImage: "checkmark.circle.fill", tone: .positive)
                    } else {
                        StatusBadge("Not installed", tone: .neutral)
                    }
                }
                if let modelURL {
                    LabeledContent("Location") {
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([modelURL])
                        }
                    }
                }
            } footer: {
                Text("Gemma runs only on this Mac. Nothing you import or ask is sent anywhere.")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Data

private struct DataSettingsTab: View {
    @Environment(AppStore.self) private var store
    @State private var isConfirmingReset = false
    @State private var isExporting = false
    @State private var backupToRestore: BackupSelection?

    var body: some View {
        Form {
            Section {
                LabeledContent("Storage location") {
                    Button("Show in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([AppStore.storageDirectory])
                    }
                }
                Text(AppStore.storageDirectory.path)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                if !store.plainTextFiles.isEmpty {
                    Label("Unencrypted files from an earlier version are still in this folder: \(store.plainTextFiles.map(\.lastPathComponent).joined(separator: ", ")). They differ from your current data, so Firred left them alone.",
                          systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Encrypted on this Mac with a key in your Keychain. Nothing is uploaded.")
            }

            Section {
                LabeledContent("Back up") {
                    Button("Export Backup…") { isExporting = true }
                }
                LabeledContent("Restore") {
                    Button("Restore Backup…") { backupToRestore = BackupSelection.choose() }
                }
            } footer: {
                Text("Backups are encrypted with a passphrase you choose. If you lose this Mac's Keychain, a backup is the only way to get your data back.")
            }

            Section {
                LabeledContent("Delete all data") {
                    Button("Delete All Data…", role: .destructive) {
                        isConfirmingReset = true
                    }
                }
            } footer: {
                Text("Removes accounts, withdrawals and imported statements from this Mac, then restarts setup.")
            }
        }
        .formStyle(.grouped)
        .sheet(isPresented: $isExporting) {
            ExportBackupSheet()
                .environment(store)
        }
        .sheet(item: $backupToRestore) { selection in
            RestoreBackupSheet(selection: selection)
                .environment(store)
        }
        .confirmationDialog(
            "Delete all Firred data?",
            isPresented: $isConfirmingReset,
            titleVisibility: .visible
        ) {
            Button("Delete Everything", role: .destructive) {
                store.resetAllData()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Accounts, withdrawals and imported statements on this Mac will be deleted.")
        }
    }
}
