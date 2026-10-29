import SwiftUI
import FirredCore

public struct GuardrailsView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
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
                    RuleCardView(
                        title: "1. Capital Preservation Rule (Cut Spending)",
                        condition: "Triggers if current SWR > 3.90%",
                        detail: "Cuts annual discretionary spending by 10% to prevent portfolio depletion during prolonged bear markets.",
                        status: "Inactive (Safe)"
                    )
                    RuleCardView(
                        title: "2. Prosperity Rule (Increase Spending)",
                        condition: "Triggers if current SWR < 2.60%",
                        detail: "Increases spending by 10% to avoid excessive capital under-utilization during strong bull runs.",
                        status: "Inactive (Safe)"
                    )
                    RuleCardView(
                        title: "3. Inflation Skip Rule",
                        condition: "Triggers after a negative portfolio return year",
                        detail: "Freezes the annual inflation raise to protect capital after market drawdowns.",
                        status: "Inactive (Safe)"
                    )
                }
            }
            .padding(28)
        }
    }
}

public struct RuleCardView: View {
    public let title: String
    public let condition: String
    public let detail: String
    public let status: String
    @Environment(\.colorScheme) var colorScheme

    public init(title: String, condition: String, detail: String, status: String) {
        self.title = title
        self.condition = condition
        self.detail = detail
        self.status = status
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title).font(.system(size: 14, weight: .bold)).foregroundStyle(theme.textPrimary)
                Spacer()
                Text(status)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.emerald)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .insetPanel()
            }
            Text(condition).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(Color.amber)
            Text(detail).font(.system(size: 12)).foregroundStyle(theme.textSecondary)
        }
        .padding(18)
        .tactile3DCard()
    }
}
