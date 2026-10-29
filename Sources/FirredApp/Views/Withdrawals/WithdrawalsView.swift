import SwiftUI
import FirredCore

public struct WithdrawalsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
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

public struct WithdrawalRow: View {
    public let date: String
    public let account: String
    public let category: String
    public let amount: String
    @Environment(\.colorScheme) var colorScheme

    public init(date: String, account: String, category: String, amount: String) {
        self.date = date
        self.account = account
        self.category = category
        self.amount = amount
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(account).font(.system(size: 13, weight: .bold)).foregroundStyle(theme.textPrimary)
                Text(date).font(.system(size: 11, design: .monospaced)).foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Text(category)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .insetPanel()

            Text(amount)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(Color.red)
                .frame(width: 130, alignment: .trailing)
        }
        .padding(16)
        .tactile3DCard()
    }
}
