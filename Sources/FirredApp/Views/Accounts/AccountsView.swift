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

                if store.accounts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 36))
                            .foregroundStyle(theme.textSecondary)
                        Text("No accounts imported yet")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(theme.textPrimary)
                        Text("Import statements via Onboarding or add an account manually.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(40)
                    .tactile3DCard()
                } else {
                    VStack(spacing: 12) {
                        ForEach(store.accounts) { account in
                            AccountRowView(
                                name: account.name,
                                jurisdiction: "\(account.jurisdiction.displayName) (\(account.jurisdiction.rawValue))",
                                type: account.primaryCategory.displayName,
                                balance: store.formatMoney(account.totalBalanceNative, in: account.nativeCurrency),
                                tier: "Tier \(account.liquidityTier.rawValue) (\(account.liquidityTier.label))"
                            )
                        }
                    }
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
