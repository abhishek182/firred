import SwiftUI
import FirredCore

@main
struct FirredApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
    }
}

struct ContentView: View {
    @State private var selectedTab: SidebarItem? = .cockpit

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selectedTab)
        } detail: {
            if let selectedTab {
                switch selectedTab {
                case .cockpit:
                    Text("The FIRE Cockpit")
                        .font(.largeTitle)
                case .accounts:
                    Text("Accounts & Multi-Jurisdiction Assets")
                        .font(.largeTitle)
                case .withdrawals:
                    Text("Withdrawal Flow & Decumulation Ledger")
                        .font(.largeTitle)
                case .guardrails:
                    Text("Guyton-Klinger Guardrail Sentinel")
                        .font(.largeTitle)
                case .simulations:
                    Text("50-Year Monte Carlo & Crisis Replay")
                        .font(.largeTitle)
                case .gemmaCopilot:
                    Text("On-Device Gemma AI Copilot")
                        .font(.largeTitle)
                case .settings:
                    Text("Settings & Multi-Country Configuration")
                        .font(.largeTitle)
                }
            } else {
                Text("Select a view from the sidebar")
                    .foregroundColor(.secondary)
            }
        }
    }
}
