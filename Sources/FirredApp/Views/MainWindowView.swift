import SwiftUI
import FirredCore

public struct MainWindowView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) var colorScheme

    public init() {}

    public var body: some View {
        @Bindable var bindableStore = store
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 0) {
            // SIDEBAR NAVIGATION
            SidebarView(selectedTab: $bindableStore.selectedTab)

            // MAIN WORKSPACE
            VStack(spacing: 0) {
                // TOP HEADER TOOLBAR
                HStack {
                    HStack(spacing: 8) {
                        Text("F")
                            .font(.system(size: 11, weight: .black))
                            .frame(width: 24, height: 24)
                            .background(Color.amber)
                            .foregroundStyle(.black)
                            .cornerRadius(6)
                        Text("Firred")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                    }

                    Spacer()

                    // RIGHT TOOLBAR CONTROLS
                    HStack(spacing: 10) {
                        // Theme Switcher Button
                        Button(action: { store.cycleTheme() }) {
                            Image(systemName: store.appTheme.icon)
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textPrimary)
                                .padding(6)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Cycle Appearance (System / Light / Dark)")

                        // Base Currency Toggle
                        Button(action: {
                            store.setBaseCurrency(store.baseCurrency == .inr ? .usd : .inr)
                        }) {
                            Text(store.baseCurrency == .inr ? "₹ INR" : "$ USD")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Toggle Base Currency (INR / USD)")

                        // Privacy Mask Button
                        Button(action: { store.togglePrivacy() }) {
                            Image(systemName: store.isPrivacyMaskActive ? "eye.slash.fill" : "eye.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textPrimary)
                                .padding(6)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Toggle Privacy Mask (Cmd+Shift+P)")
                        .keyboardShortcut("p", modifiers: [.command, .shift])

                        // Refresh Quotes Button
                        Button(action: { store.refreshQuotes() }) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textPrimary)
                                .rotationEffect(.degrees(store.isRefreshingQuotes ? 360 : 0))
                                .animation(store.isRefreshingQuotes ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: store.isRefreshingQuotes)
                                .padding(6)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Refresh Quotes and Daily NAVs")

                        // Gemma AI Copilot Button
                        Button(action: { store.toggleGemmaCopilot() }) {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                Text("Gemma AI")
                            }
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(store.isGemmaCopilotOpen ? Color(hex: "6366f1") : theme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .insetPanel()
                        }
                        .buttonStyle(.plain)
                        .help("Toggle On-Device Gemma Copilot Drawer")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(colorScheme == .dark ? Color(hex: "14161f") : Color(hex: "f1f5f9"))
                .overlay(Rectangle().frame(height: 1).foregroundStyle(theme.cardBorder), alignment: .bottom)

                // CONTENT ROUTER
                ZStack {
                    switch store.selectedTab {
                    case "cockpit": CockpitView()
                    case "accounts": AccountsView()
                    case "withdrawals": WithdrawalsView()
                    case "guardrails": GuardrailsView()
                    case "simulations": SimulationsView()
                    case "settings": SettingsView()
                    default: CockpitView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(theme.windowBackground) // SYNCHRONIZED ROOT CANVAS: #0F1015 (Dark) / #E8ECF1 (Light)
        .inspector(isPresented: $bindableStore.isGemmaCopilotOpen) {
            GemmaCopilotDrawerView()
        }
        .preferredColorScheme(
            store.appTheme == .light ? .light : (store.appTheme == .dark ? .dark : nil)
        )
    }
}
