import SwiftUI
import FirredCore

public struct AccountsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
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
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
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

public struct AccountRowView: View {
    public let name: String
    public let jurisdiction: String
    public let type: String
    public let balance: String
    public let tier: String
    @Environment(\.colorScheme) var colorScheme

    public init(name: String, jurisdiction: String, type: String, balance: String, tier: String) {
        self.name = name
        self.jurisdiction = jurisdiction
        self.type = type
        self.balance = balance
        self.tier = tier
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 13, weight: .bold)).foregroundStyle(theme.textPrimary)
                Text("\(jurisdiction) • \(type)").font(.system(size: 11)).foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Text(tier)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .insetPanel()

            Text(balance)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(theme.textPrimary)
                .frame(width: 140, alignment: .trailing)
        }
        .padding(16)
        .tactile3DCard()
    }
}
