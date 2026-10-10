import SwiftUI

public enum SidebarItem: String, CaseIterable, Identifiable {
    case cockpit = "Cockpit"
    case accounts = "Accounts & Net Worth"
    case withdrawals = "Withdrawals & Burn"
    case guardrails = "Guardrail Sentinel"
    case simulations = "50-Year Simulations"
    case gemmaCopilot = "Gemma AI Copilot"
    case settings = "Settings"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .cockpit: return "gauge.with.needle"
        case .accounts: return "building.columns"
        case .withdrawals: return "arrow.down.forward.circle"
        case .guardrails: return "shield.checkered"
        case .simulations: return "chart.xyaxis.line"
        case .gemmaCopilot: return "sparkles"
        case .settings: return "gearshape"
        }
    }
}

public struct SidebarView: View {
    @Binding public var selection: SidebarItem?

    public init(selection: Binding<SidebarItem?>) {
        self._selection = selection
    }

    public var body: some View {
        List(SidebarItem.allCases, selection: $selection) { item in
            NavigationLink(value: item) {
                Label(item.rawValue, systemImage: item.systemImage)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Firred")
    }
}
