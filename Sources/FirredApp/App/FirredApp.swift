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
            MainWindowView()
                .environment(store)
                .frame(minWidth: 900, idealWidth: 1200, minHeight: 640, idealHeight: 820)
                .sheet(isPresented: .constant(!store.profile.hasCompletedOnboarding)) {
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
            SettingsView()
                .environment(store)
        }
    }
}
