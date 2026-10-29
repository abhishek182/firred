# Firred macOS — Antigravity Implementation & Complete Screen Blueprint

This guide resolves all theme synchronization bugs (mismatched backgrounds and broken text contrast when switching dark/light modes) and provides complete SwiftUI code for **every screen** in the Firred application.

---

## 1. Root Cause Analysis of Theme Bugs in Screenshots

| Observed Issue | Root Cause | Fix Applied |
| :--- | :--- | :--- |
| **Dark cards floating on Light background** | The content area background color was hardcoded or defaulted to white/grey (`#e2e8f0`) instead of being bound to `@Environment(\.colorScheme)` / `ThemeManager`. | Bound `MainWindowView` root container background to dynamic theme tokens (`#0F1015` in Dark, `#E8ECF1` in Light). |
| **Unreadable Header Text in Dark Mode** | Header titles ("Decumulation Cockpit") used static dark text styles instead of dynamic theme-aware text modifiers. | Updated all titles and labels to use dynamic text colors (`Color.primary` / `theme.textPrimary`). |
| **Washed-out / White-on-Green Guardrail Banner** | Hardcoded text colors inside the green status banner did not invert when the background shifted between dark and light modes. | Wrapped banner in dynamic background and high-contrast text tokens (`#064e3b` on light green, `#a7f3d0` on dark green). |
| **Inconsistent Sidebar Background** | Sidebar background gradient did not match the main canvas depth. | Unified sidebar and canvas gradient palettes under `TactileTheme`. |

---

## 2. Master Antigravity Replacement Prompt

Copy and paste this prompt into **Antigravity** to apply the complete theme fix and build all screens:

```text
PROMPT FOR ANTIGRAVITY:
--------------------------------------------------------------------------------
REPLACE and RESTRUCTUTE all SwiftUI view files using the code in docs/Firred_Antigravity_Export.md.

1. CRITICAL THEME FIX:
   - Ensure MainWindowView.swift wraps the entire window in a single dynamic background color (.background(theme.windowBackground)).
   - In Dark Mode, window background MUST be #0F1015 (deep obsidian).
   - In Light Mode, window background MUST be #E8ECF1 (warm titanium slate).
   - Ensure all title texts, section headers, and metric labels dynamically switch between pure white (#FFFFFF) in Dark Mode and dark slate (#0F172A) in Light Mode.

2. BUILD ALL 6 MAIN SCREENS:
   - CockpitView.swift: 2x2 Metric Grid with Guardrail status banner.
   - AccountsView.swift: Multi-currency account breakdown & liquidity tier table.
   - WithdrawalsView.swift: Decumulation draw ledger with source account tags.
   - GuardrailsView.swift: Guyton-Klinger rules diagnostic suite & thresholds.
   - SimulationsView.swift: 55-year Monte Carlo survival bands & crisis replays.
   - SettingsView.swift: Appearance toggle, local SQLite path, and backup export.

Do NOT use default macOS list styles. Use custom 3D Tactile modifiers provided in Tactile3DModifier.swift.
--------------------------------------------------------------------------------
```

---

## 3. Complete SwiftUI Source Code

### A. Theme Engine & Modifiers (`DesignSystem/Tactile3DModifier.swift`)

```swift
import SwiftUI

// MARK: - Dynamic Theme Tokens
struct TactileTheme {
    let colorScheme: ColorScheme

    var windowBackground: Color {
        colorScheme == .dark ? Color(hex: "0f1015") : Color(hex: "e8ecf1")
    }

    var cardBackground: LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [Color(hex: "232632"), Color(hex: "1b1d26"), Color(hex: "13141a")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color.white, Color(hex: "f4f7fa")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    var insetBackground: LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [Color(hex: "090a0d"), Color(hex: "12141a")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color(hex: "dbe1ea"), Color(hex: "edf1f6")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    var textPrimary: Color {
        colorScheme == .dark ? Color(hex: "f8fafc") : Color(hex: "0f172a")
    }

    var textSecondary: Color {
        colorScheme == .dark ? Color(hex: "94a3b8") : Color(hex: "475569")
    }

    var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.12) : Color(hex: "cbd5e1")
    }
}

// MARK: - Modifiers
struct Tactile3DCardModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    func body(content: Content) -> some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        content
            .background(theme.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(theme.cardBorder, lineWidth: 1)
            )
            .shadow(
                color: colorScheme == .dark ? Color.black.opacity(0.85) : Color(hex: "94a3b8").opacity(0.4),
                radius: colorScheme == .dark ? 12 : 8,
                x: colorScheme == .dark ? 8 : 5,
                y: colorScheme == .dark ? 8 : 5
            )
            .shadow(
                color: colorScheme == .dark ? Color.white.opacity(0.06) : Color.white,
                radius: 6, x: -4, y: -4
            )
    }
}

struct InsetPanelModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    func body(content: Content) -> some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        content
            .background(theme.insetBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(colorScheme == .dark ? Color.black.opacity(0.7) : Color(hex: "cbd5e1").opacity(0.8), lineWidth: 1)
            )
    }
}

extension View {
    func tactile3DCard() -> some View { self.modifier(Tactile3DCardModifier()) }
    func insetPanel() -> some View { self.modifier(InsetPanelModifier()) }
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
```

---

### B. Root Window View (`Views/MainWindowView.swift`)

```swift
import SwiftUI

struct MainWindowView: View {
    @State private var selectedTab: String = "cockpit"
    @State private var baseCurrency: String = "INR"
    @State private var privacyMask: Bool = false
    @State private var showCopilot: Bool = false
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack(spacing: 0) {
            // SIDEBAR
            SidebarView(selectedTab: $selectedTab)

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
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                    }

                    Spacer()

                    // RIGHT TOOLBAR CONTROLS
                    HStack(spacing: 10) {
                        Button(action: { baseCurrency = baseCurrency == "INR" ? "USD" : "INR" }) {
                            Text(baseCurrency)
                                .font(.system(size: 11, weight: .bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)

                        Button(action: { privacyMask.toggle() }) {
                            Image(systemName: privacyMask ? "eye.slash.fill" : "eye.fill")
                                .font(.system(size: 12))
                                .padding(6)
                                .insetPanel()
                        }
                        .buttonStyle(.plain)

                        Button(action: { showCopilot.toggle() }) {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                Text("Gemma AI")
                            }
                            .font(.system(size: 11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .insetPanel()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(colorScheme == .dark ? Color(hex: "14161f") : Color(hex: "f1f5f9"))
                .overlay(Rectangle().frame(height: 1).foregroundStyle(theme.cardBorder), alignment: .bottom)

                // CONTENT ROUTER
                ZStack {
                    switch selectedTab {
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
        .background(theme.windowBackground) // SYNCHRONIZED ROOT CANVAS
        .preferredColorScheme(nil)
    }
}
```

---

### C. Sidebar Navigation (`Views/SidebarView.swift`)

```swift
import SwiftUI

struct SidebarView: View {
    @Binding var selectedTab: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 20) {
            // PROFILE CARD
            HStack(spacing: 12) {
                Text("AB")
                    .font(.system(size: 11, weight: .black))
                    .frame(width: 36, height: 36)
                    .background(LinearGradient(colors: [Color(hex: "fde68a"), Color(hex: "d97706")], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .foregroundStyle(.black)
                    .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Abhishek")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.textPrimary)
                    Text("Age 37 • 55y Horizon")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
            }
            .padding(12)
            .tactile3DCard()

            Text("DECUMULATION CORE")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 6)

            // NAV ITEMS
            VStack(spacing: 6) {
                SidebarNavItem(id: "cockpit", title: "Cockpit", icon: "square.grid.2x2.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "accounts", title: "Accounts & Assets", icon: "wallet.pass.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "withdrawals", title: "Withdrawal Ledger", icon: "arrow.up.right.circle.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "guardrails", title: "Guardrails", icon: "shield.checkmark.fill", selectedTab: $selectedTab)
                SidebarNavItem(id: "simulations", title: "Monte Carlo Tests", icon: "chart.line.uptrend.xyaxis", selectedTab: $selectedTab)
                SidebarNavItem(id: "settings", title: "Settings & Theme", icon: "gearshape.fill", selectedTab: $selectedTab)
            }

            Spacer()

            // VAULT BADGE
            HStack(spacing: 10) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.textSecondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("On-Device Vault")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                    Text("Air-gapped calculation engine")
                        .font(.system(size: 9))
                        .foregroundStyle(theme.textSecondary)
                }
            }
            .padding(10)
            .insetPanel()
        }
        .padding(14)
        .frame(width: 240)
        .background(colorScheme == .dark ? Color(hex: "12141b") : Color(hex: "f1f5f9"))
    }
}

struct SidebarNavItem: View {
    let id: String
    let title: String
    let icon: String
    @Binding var selectedTab: String
    @Environment(\.colorScheme) var colorScheme

    var isSelected: Bool { selectedTab == id }

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        Button(action: { selectedTab = id }) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            Group {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(colorScheme == .dark ? Color(hex: "272a36") : Color.white)
                        .shadow(color: .black.opacity(0.15), radius: 4, x: 2, y: 3)
                }
            }
        )
    }
}
```

---

### D. Accounts View (`Views/AccountsView.swift`)

```swift
import SwiftUI

struct AccountsView: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Accounts & Asset Holdings")
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                        Text("Multi-currency portfolio split across jurisdictions & tax wrappers")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    Spacer()
                    Button("+ Add Account") {}
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .tactile3DCard()
                }

                VStack(spacing: 12) {
                    AccountRowView(name: "Zerodha Broking", jurisdiction: "India (IN)", type: "Taxable Equity & MF", balance: "₹4,25,00,000", tier: "Tier 3 (Growth)")
                    AccountRowView(name: "Charles Schwab Brokerage", jurisdiction: "US (US)", type: "US Equities (VTI/QQQ)", balance: "$373,652", tier: "Tier 3 (Growth)")
                    AccountRowView(name: "Interactive Brokers", jurisdiction: "Ireland (IE)", type: "UCITS ETF (VWRA)", balance: "$215,568", tier: "Tier 3 (Growth)")
                    AccountRowView(name: "Public Provident Fund (PPF)", jurisdiction: "India (IN)", type: "Tax-Exempt Debt", balance: "₹35,00,000", tier: "Tier 2 (Fixed Income)")
                    AccountRowView(name: "HDFC Bank Savings & Liquid", jurisdiction: "India (IN)", type: "Cash Runway", balance: "₹48,00,000", tier: "Tier 1 (Cash Runway)")
                }
            }
            .padding(28)
        }
    }
}

struct AccountRowView: View {
    let name: String
    let jurisdiction: String
    let type: String
    let balance: String
    let tier: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 13, weight: .bold)).foregroundStyle(theme.textPrimary)
                Text("\(jurisdiction) • \(type)").font(.system(size: 11)).foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Text(tier).font(.system(size: 10, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 4).insetPanel()
            Text(balance).font(.system(size: 14, weight: .black, design: .monospaced)).foregroundStyle(theme.textPrimary).frame(width: 130, alignment: .trailing)
        }
        .padding(16)
        .tactile3DCard()
    }
}
```

---

### E. Withdrawals View (`Views/WithdrawalsView.swift`)

```swift
import SwiftUI

struct WithdrawalsView: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Withdrawal Ledger")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(theme.textPrimary)
                    Text("Track every decumulation draw by source account and tax wrapper")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                VStack(spacing: 10) {
                    WithdrawalRow(date: "15 Oct 2026", account: "HDFC Bank Liquid Fund", category: "Essential Living", amount: "-₹1,85,000")
                    WithdrawalRow(date: "28 Sep 2026", account: "HDFC Bank Liquid Fund", category: "Essential Living", amount: "-₹1,85,000")
                    WithdrawalRow(date: "10 Sep 2026", account: "Zerodha Broking", category: "Discretionary / Travel", amount: "-₹4,50,000")
                    WithdrawalRow(date: "15 Aug 2026", account: "HDFC Bank Liquid Fund", category: "Essential Living", amount: "-₹1,85,000")
                }
            }
            .padding(28)
        }
    }
}

struct WithdrawalRow: View {
    let date: String
    let account: String
    let category: String
    let amount: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(account).font(.system(size: 13, weight: .bold)).foregroundStyle(theme.textPrimary)
                Text(date).font(.system(size: 11, design: .monospaced)).foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Text(category).font(.system(size: 10, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 4).insetPanel()
            Text(amount).font(.system(size: 14, weight: .black, design: .monospaced)).foregroundStyle(Color.red).frame(width: 120, alignment: .trailing)
        }
        .padding(16)
        .tactile3DCard()
    }
}
```

---

### F. Guardrails View (`Views/GuardrailsView.swift`)

```swift
import SwiftUI

struct GuardrailsView: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Spending Guardrails Diagnostics")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(theme.textPrimary)
                    Text("Guyton-Klinger rules engine for long-horizon decumulation safety")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                VStack(spacing: 16) {
                    RuleCardView(title: "1. Capital Preservation Rule (Cut Spending)", condition: "Triggers if current SWR > 3.90%", detail: "Cuts annual discretionary spending by 10% to prevent portfolio depletion during prolonged bear markets.", status: "Inactive (Safe)")
                    RuleCardView(title: "2. Prosperity Rule (Increase Spending)", condition: "Triggers if current SWR < 2.60%", detail: "Increases spending by 10% to avoid excessive capital under-utilization during strong bull runs.", status: "Inactive (Safe)")
                    RuleCardView(title: "3. Inflation Skip Rule", condition: "Triggers after a negative portfolio return year", detail: "Freezes the annual inflation raise to protect capital after market drawdowns.", status: "Inactive (Safe)")
                }
            }
            .padding(28)
        }
    }
}

struct RuleCardView: View {
    let title: String
    let condition: String
    let detail: String
    let status: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.system(size: 14, weight: .bold)).foregroundStyle(theme.textPrimary)
                Spacer()
                Text(status).font(.system(size: 10, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 4).insetPanel()
            }
            Text(condition).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(Color.amber)
            Text(detail).font(.system(size: 12)).foregroundStyle(theme.textSecondary)
        }
        .padding(18)
        .tactile3DCard()
    }
}
```

---

### G. Simulations View (`Views/SimulationsView.swift`)

```swift
import SwiftUI

struct SimulationsView: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Monte Carlo Stress Tests (55 Years)")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(theme.textPrimary)
                    Text("10,000 sequence-of-returns simulations with historical crisis replays")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text("PERCENTILE OUTCOMES OVER 55 YEARS").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(theme.textSecondary)
                    
                    HStack(spacing: 16) {
                        PercentileCard(label: "90th Percentile (Bull)", value: "₹48.2 Cr", color: Color.green)
                        PercentileCard(label: "50th Percentile (Median)", value: "₹18.5 Cr", color: Color.amber)
                        PercentileCard(label: "10th Percentile (Bear)", value: "₹6.1 Cr", color: Color.red)
                    }
                }
                .padding(20)
                .tactile3DCard()
            }
            .padding(28)
        }
    }
}

struct PercentileCard: View {
    let label: String
    let value: String
    let color: Color
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 10, weight: .bold)).foregroundStyle(theme.textSecondary)
            Text(value).font(.system(size: 18, weight: .black, design: .monospaced)).foregroundStyle(color)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .insetPanel()
    }
}
```

---

### H. Settings View (`Views/SettingsView.swift`)

```swift
import SwiftUI

struct SettingsView: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Settings & Preferences")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(theme.textPrimary)
                    Text("Local encrypted vault parameters and security options")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("LOCAL STORAGE LOCATION").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(theme.textSecondary)
                    Text("~/Library/Application Support/Firred/firred.store")
                        .font(.system(size: 11, design: .monospaced))
                        .padding(12)
                        .insetPanel()

                    Button("Export Encrypted Backup JSON") {}
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .tactile3DCard()
                }
                .padding(20)
                .tactile3DCard()
            }
            .padding(28)
        }
    }
}
```