import SwiftUI
import AppKit
import FirredCore

@main
struct FirredApp: App {
    @State private var store = AppStore()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup("Firred") {
            content
                .environment(store)
                .frame(minWidth: 900, idealWidth: 1200, minHeight: 640, idealHeight: 820)
                .alert("Couldn't save your data", isPresented: isSaveErrorPresented) {
                    Button("Try Again") { store.persist() }
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(store.saveErrorMessage ?? "")
                }
                .sheet(isPresented: .constant(store.storageProblem == nil && !store.profile.hasCompletedOnboarding)) {
                    OnboardingWizardView()
                        .environment(store)
                        .interactiveDismissDisabled(true)
                }
                .task {
                    await ReminderService.shared.syncMonthlyReminder(
                        enabled: store.profile.isMonthlyReminderEnabled,
                        dayOfMonth: store.profile.monthlyCheckInDay
                    )
                }
        }
        .windowToolbarStyle(.unified)

        Settings {
            if store.storageProblem == nil {
                SettingsView()
                    .environment(store)
            } else {
                Text("Settings are available once your data is open.")
                    .padding(40)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let problem = store.storageProblem {
            DataRecoveryView(problem: problem)
        } else {
            MainWindowView()
        }
    }

    private var isSaveErrorPresented: Binding<Bool> {
        Binding(
            get: { store.saveErrorMessage != nil },
            set: { if !$0 { store.saveErrorMessage = nil } }
        )
    }
}
