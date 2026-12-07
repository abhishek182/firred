import SwiftUI
import FirredCore

/// Overview screen. Answers one question first: "Am I spending safely?"
/// Hero = current withdrawal rate vs. guardrails and what is safe to spend this month.
/// Below it: spending this year and cash runway. Allocation detail lives in Accounts.
public struct CockpitView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) var colorScheme

    public init() {}

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Cockpit")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(theme.textPrimary)
                    Text("Are you spending at a safe rate?")
                        .font(.callout)
                        .foregroundStyle(theme.textSecondary)
                }

                if store.isMonthlyCheckInDue {
                    checkInBanner(theme: theme)
                }

                heroCard(theme: theme)

                HStack(alignment: .top, spacing: 20) {
                    spendingThisYearCard(theme: theme)
                    cashRunwayCard(theme: theme)
                }
            }
            .padding(28)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Check-in banner

    @ViewBuilder
    private func checkInBanner(theme: TactileTheme) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.title3)
                .foregroundStyle(ThemeTokens.amberAccent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Monthly check-in due")
                    .font(.headline)
                    .foregroundStyle(theme.textPrimary)
                Text("Upload this month's bank statements to refresh balances and spending.")
                    .font(.callout)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Button("Upload Statements") {
                store.selectedTab = "withdrawals"
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(14)
        .tactile3DCard()
    }

    // MARK: - Hero

    @ViewBuilder
    private func heroCard(theme: TactileTheme) -> some View {
        let status = store.guardrailStatus
        let hasLoggedSpending = !store.spendWithdrawals.isEmpty
        let safeThisMonth = max(Decimal.zero, store.monthlySafeLimitBase - store.currentMonthSpendBase)

        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    StatusPill(status: status)

                    Text("Current withdrawal rate")
                        .font(.subheadline)
                        .foregroundStyle(theme.textSecondary)

                    Text(store.formatPercent(store.currentWithdrawalRate))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(theme.textPrimary)
                        .accessibilityLabel("Current withdrawal rate \(store.formatPercent(store.currentWithdrawalRate))")

                    Text(hasLoggedSpending
                         ? status.recommendation
                         : "Based on your planned budget. Log withdrawals or import a bank statement to use your actual spending.")
                        .font(.callout)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 6) {
                    Text("Safe to spend this month")
                        .font(.subheadline)
                        .foregroundStyle(theme.textSecondary)
                    Text(store.formatMoney(safeThisMonth))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(theme.textPrimary)
                    Text("of \(store.formatMoney(store.monthlySafeLimitBase)) monthly limit")
                        .font(.callout)
                        .foregroundStyle(theme.textSecondary)
                }
            }

            GuardrailCorridorBar(
                currentRate: store.currentWithdrawalRate,
                lower: store.profile.lowerGuardrailPercent,
                target: store.profile.targetSWRPercent,
                upper: store.profile.upperGuardrailPercent,
                tint: status.tint,
                formatPercent: { store.formatPercent($0) }
            )

            Divider()

            HStack {
                Text("Net worth ").foregroundStyle(theme.textSecondary)
                    + Text(store.formatMoney(store.totalNetWorthInBaseCurrency)).foregroundStyle(theme.textPrimary).bold()
                Spacer()
                Button("Adjust guardrails") {
                    store.selectedTab = "guardrails"
                }
                .buttonStyle(.link)
            }
            .font(.callout)
        }
        .padding(22)
        .tactile3DCard()
    }

    // MARK: - Spending this year

    @ViewBuilder
    private func spendingThisYearCard(theme: TactileTheme) -> some View {
        let spent = store.ytdBurnBase
        let limit = store.safeSpendingLimitBase
        let fraction: Double = limit > 0
            ? NSDecimalNumber(decimal: spent / limit).doubleValue
            : 0
        let latest = store.spendWithdrawals.max(by: { $0.date < $1.date })

        VStack(alignment: .leading, spacing: 12) {
            Text("Spending this year")
                .font(.headline)
                .foregroundStyle(theme.textPrimary)

            Text(store.formatMoney(spent))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(theme.textPrimary)

            ProgressView(value: min(max(fraction, 0), 1))
                .tint(fraction > 1 ? ThemeTokens.roseAccent : Color.accentColor)

            Text("of \(store.formatMoney(limit)) safe annual limit")
                .font(.callout)
                .foregroundStyle(theme.textSecondary)

            Spacer(minLength: 0)

            Group {
                if let latest {
                    Text("Last withdrawal \(latest.date.formatted(.dateTime.day().month(.abbreviated))), \(store.formatCompactMoney(latest.amountNative, in: latest.currency))")
                } else {
                    Text("No withdrawals logged yet")
                }
            }
            .font(.footnote)
            .foregroundStyle(theme.textSecondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .tactile3DCard()
        .contentShape(Rectangle())
        .onTapGesture { store.selectedTab = "withdrawals" }
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Cash runway

    @ViewBuilder
    private func cashRunwayCard(theme: TactileTheme) -> some View {
        let months = store.cashRunwayMonths
        let target = Double(store.profile.cashCushionTargetMonths)
        let fraction = target > 0 ? months / target : 0
        let isShort = months < target

        VStack(alignment: .leading, spacing: 12) {
            Text("Cash runway")
                .font(.headline)
                .foregroundStyle(theme.textPrimary)

            Text("\(Int(months.rounded())) months")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(theme.textPrimary)

            ProgressView(value: min(max(fraction, 0), 1))
                .tint(isShort ? ThemeTokens.amberAccent : ThemeTokens.emeraldAccent)

            Text("Target \(store.profile.cashCushionTargetMonths) months of essential spending")
                .font(.callout)
                .foregroundStyle(theme.textSecondary)

            Spacer(minLength: 0)

            Text("\(store.formatMoney(store.bucket1CashBase)) in instant-access cash")
                .font(.footnote)
                .foregroundStyle(theme.textSecondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .tactile3DCard()
        .help("Cash kept aside so you never have to sell investments in a downturn.")
    }
}

// MARK: - Status presentation

extension GuardrailStatus {
    /// Plain-language status for primary UI. The technical rule name stays in Guardrails.
    var plainLabel: String {
        switch self {
        case .prosperityAllowed: return "Room to spend more"
        case .safeCorridor: return "On track"
        case .caution: return "Watch spending"
        case .capitalPreservationTriggered: return "Cut back"
        }
    }

    var symbol: String {
        switch self {
        case .prosperityAllowed: return "arrow.up.circle.fill"
        case .safeCorridor: return "checkmark.circle.fill"
        case .caution: return "exclamationmark.circle.fill"
        case .capitalPreservationTriggered: return "exclamationmark.triangle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .prosperityAllowed, .safeCorridor: return ThemeTokens.emeraldAccent
        case .caution: return ThemeTokens.amberAccent
        case .capitalPreservationTriggered: return ThemeTokens.roseAccent
        }
    }
}

private struct StatusPill: View {
    let status: GuardrailStatus

    var body: some View {
        Label(status.plainLabel, systemImage: status.symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(status.tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(status.tint.opacity(0.14)))
    }
}

/// Horizontal bar showing the current rate against the lower guardrail, target SWR and upper guardrail.
private struct GuardrailCorridorBar: View {
    let currentRate: Double
    let lower: Double
    let target: Double
    let upper: Double
    let tint: Color
    let formatPercent: (Double) -> String

    private var scaleMax: Double { max(upper * 1.25, currentRate * 1.05, 0.01) }

    private func position(_ value: Double, in width: CGFloat) -> CGFloat {
        width * CGFloat(min(max(value / scaleMax, 0), 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.18))
                    // Safe corridor between the guardrails
                    Capsule()
                        .fill(Color.secondary.opacity(0.18))
                        .frame(width: max(0, position(upper, in: w) - position(lower, in: w)))
                        .offset(x: position(lower, in: w))
                    Capsule()
                        .fill(tint)
                        .frame(width: position(currentRate, in: w))
                    Rectangle()
                        .fill(Color.primary.opacity(0.7))
                        .frame(width: 2, height: 16)
                        .offset(x: position(target, in: w) - 1)
                }
            }
            .frame(height: 10)

            HStack {
                Text("Lower \(formatPercent(lower))")
                Spacer()
                Text("Target \(formatPercent(target))").fontWeight(.semibold)
                Spacer()
                Text("Upper \(formatPercent(upper))")
            }
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Withdrawal rate \(formatPercent(currentRate)). Target \(formatPercent(target)), guardrails \(formatPercent(lower)) to \(formatPercent(upper)).")
    }
}
