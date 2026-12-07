import SwiftUI
import FirredCore

/// Native window shell: source-list sidebar, detail column with the screen's title and subtitle
/// in the toolbar, and the Gemma copilot as an inspector. Settings lives in its own window (⌘,).
public struct MainWindowView: View {
    @Environment(AppStore.self) private var store

    public init() {}

    private var section: AppSection { AppSection(tab: store.selectedTab) }

    private var sidebarSelection: Binding<AppSection?> {
        Binding(
            get: { AppSection(tab: store.selectedTab) },
            set: { newValue in
                if let newValue { store.selectedTab = newValue.rawValue }
            }
        )
    }

    public var body: some View {
        @Bindable var bindableStore = store

        NavigationSplitView {
            SidebarView(selection: sidebarSelection)
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
        } detail: {
            detail
                .navigationTitle(section.title)
                .navigationSubtitle(section.subtitle)
                .toolbar { toolbarContent }
        }
        .inspector(isPresented: $bindableStore.isGemmaCopilotOpen) {
            GemmaCopilotDrawerView()
                .inspectorColumnWidth(min: 280, ideal: 320, max: 420)
        }
        .onAppear {
            store.applyAppearance()
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch section {
        case .overview: CockpitView()
        case .accounts: AccountsView()
        case .spending: WithdrawalsView()
        case .guardrails: GuardrailsView()
        case .simulations: SimulationsView()
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if section == .accounts {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.refreshQuotes()
                } label: {
                    Label("Refresh Prices", systemImage: "arrow.clockwise")
                }
                .disabled(store.isRefreshingQuotes)
                .help("Refresh prices and NAVs. Last updated \(store.lastQuoteRefreshDate.formatted(.relative(presentation: .named)))")
            }
        }

        ToolbarItemGroup(placement: .primaryAction) {
            Picker("Show amounts in", selection: Binding(
                get: { store.baseCurrency },
                set: { store.setBaseCurrency($0) }
            )) {
                Text("₹ INR").tag(CurrencyCode.inr)
                Text("$ USD").tag(CurrencyCode.usd)
            }
            .pickerStyle(.segmented)
            .help("Currency for totals and limits")

            Toggle(isOn: Binding(
                get: { store.isPrivacyMaskActive },
                set: { _ in store.togglePrivacy() }
            )) {
                Label("Hide Amounts", systemImage: store.isPrivacyMaskActive ? "eye.slash" : "eye")
            }
            .keyboardShortcut("p", modifiers: [.command, .shift])
            .help("Hide amounts (⇧⌘P)")

            Toggle(isOn: Binding(
                get: { store.isGemmaCopilotOpen },
                set: { _ in store.toggleGemmaCopilot() }
            )) {
                Label("Ask Gemma", systemImage: "sparkles")
            }
            .help("Ask questions about your plan. Runs only on this Mac.")
        }
    }
}
