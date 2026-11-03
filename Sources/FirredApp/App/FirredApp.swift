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
        WindowGroup("Firred — Decumulation Cockpit") {
            MainWindowView()
                .environment(store)
                .frame(minWidth: 1050, idealWidth: 1200, minHeight: 720, idealHeight: 820)
                .sheet(isPresented: .constant(!store.profile.hasCompletedOnboarding)) {
                    OnboardingWizardView()
                        .environment(store)
                        .interactiveDismissDisabled(true)
                }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
    }
}
