import SwiftUI
import FirredCore

/// Overview screen. Answers one question first: "Am I spending safely?"
/// Hero = current withdrawal rate vs. guardrails and what is safe to spend this month.
/// Below it: net worth, spending this year and cash runway. Allocation detail lives in Accounts.
/// Title and subtitle come from the window toolbar (`AppSection.overview`).
public struct CockpitView: View {
    @Environment(AppStore.self) private var store

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FirredSpacing.l) {
                if store.isMonthlyCheckInDue {
                    checkInBanner
                }

                heroCard

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 240), spacing: FirredSpacing.l, alignment: .top)],
                    alignment: .leading,
                    spacing: FirredSpacing.l
                ) {
                    netWorthTile
                    spendingThisYearTile
                    cashRunwayTile
                }
            }
            .firredPage()
        }
    }

    // MARK: - Check-in banner

    private var checkInBanner: some View {
        HStack(spacing: FirredSpacing.m) {
            Image(systemName: "calendar.badge.clock")
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.accentColor.opacity(0.12)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(Date().formatted(.dateTime.month(.wide))) check-in")
                    .font(.headline)
                Text("Import your \(store.checkInStatementMonth.formatted(.dateTime.month(.wide))) bank statements to update balances and spending.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: FirredSpacing.m)
            Button("Import Statements") {
                store.selectedTab = AppSection.spending.rawValue
            }
        }
        .firredCard(padding: 14)
    }

    // MARK: - Hero

    private var heroCard: some View {
        let status = store.guardrailStatus
        let hasLoggedSpending = !store.spendWithdrawals.isEmpty
        let limit = store.monthlySafeLimitBase
        let spentThisMonth = store.currentMonthSpendBase
        let safeThisMonth = max(Decimal.zero, limit - spentThisMonth)
        let monthFraction: Double = limit > 0 ? NSDecimalNumber(decimal: spentThisMonth / limit).doubleValue : 0
        let profile = store.profile

        return VStack(alignment: .leading, spacing: FirredSpacing.xl) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: FirredSpacing.xxl) {
                    rateBlock(status: status, hasLoggedSpending: hasLoggedSpending)
                    Spacer(minLength: 0)
                    monthBlock(safe: safeThisMonth, spent: spentThisMonth, limit: limit, fraction: monthFraction)
                        .frame(width: 300)
                }
                VStack(alignment: .leading, spacing: FirredSpacing.l) {
                    rateBlock(status: status, hasLoggedSpending: hasLoggedSpending)
                    monthBlock(safe: safeThisMonth, spent: spentThisMonth, limit: limit, fraction: monthFraction)
                }
            }

            GuardrailCorridorBar(
                currentRate: store.currentWithdrawalRate,
                lower: profile.lowerGuardrailPercent,
                upper: profile.upperGuardrailPercent,
                formatPercent: { store.formatPercent($0, decimals: 1) }
            )

            HStack {
                Spacer()
                Button("Adjust Guardrails") {
                    store.selectedTab = AppSection.guardrails.rawValue
                }
                .buttonStyle(.link)
            }
            .font(.callout)
        }
        .firredCard(padding: 24)
    }

    private func rateBlock(status: GuardrailStatus, hasLoggedSpending: Bool) -> some View {
        VStack(alignment: .leading, spacing: FirredSpacing.s) {
            StatusBadge(status.plainLabel, systemImage: status.symbol, tone: status.tone)

            HStack(spacing: 4) {
                Text("Withdrawal rate")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                InfoButton("The share of your investable money you take out each year. Lower is safer.")
            }
            .padding(.top, FirredSpacing.xs)

            Text(store.formatPercent(store.currentWithdrawalRate, decimals: 1))
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .monospacedDigit()
                .accessibilityLabel("Withdrawal rate \(store.formatPercent(store.currentWithdrawalRate, decimals: 1))")

            Text(hasLoggedSpending
                 ? status.recommendation
                 : "Based on your planned budget. Log withdrawals or import a bank statement to use your actual spending.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 440, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func monthBlock(safe: Decimal, spent: Decimal, limit: Decimal, fraction: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Left to spend in \(Date().formatted(.dateTime.month(.wide)))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text(store.formatMoney(safe))
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
            ProgressView(value: min(max(fraction, 0), 1))
                .tint(fraction > 1 ? StatusTone.negative.color : StatusTone.accent.color)
            Text("\(store.formatMoney(spent)) spent of \(store.formatMoney(limit))")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(FirredSpacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.04)))
    }

    // MARK: - Tiles

    private var netWorthTile: some View {
        Button {
            store.selectedTab = AppSection.accounts.rawValue
        } label: {
            StatTile(
                "Net worth",
                value: store.formatMoney(store.totalNetWorthInBaseCurrency),
                caption: "See accounts →"
            )
        }
        .buttonStyle(.plain)
    }

    private var spendingThisYearTile: some View {
        let spent = store.ytdBurnBase
        let limit = store.safeSpendingLimitBase
        let fraction: Double = limit > 0 ? NSDecimalNumber(decimal: spent / limit).doubleValue : 0

        return Button {
            store.selectedTab = AppSection.spending.rawValue
        } label: {
            StatTile(
                "Spent this year",
                value: store.formatMoney(spent),
                caption: "of \(store.formatMoney(limit)) planned",
                progress: fraction,
                progressTone: fraction > 1 ? .negative : .accent
            )
        }
        .buttonStyle(.plain)
    }

    private var cashRunwayTile: some View {
        let months = store.cashRunwayMonths
        let target = Double(store.profile.cashCushionTargetMonths)
        let fraction = target > 0 ? months / target : 0

        return StatTile(
            "Cash runway",
            value: "\(Int(months.rounded())) months",
            caption: "\(store.formatMoney(store.bucket1CashBase)) in cash · target \(store.profile.cashCushionTargetMonths) months",
            help: "How long your cash lasts at your current spending, without selling investments.",
            progress: fraction,
            progressTone: months < target ? .caution : .positive
        )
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

    var tone: StatusTone {
        switch self {
        case .prosperityAllowed, .safeCorridor: return .positive
        case .caution: return .caution
        case .capitalPreservationTriggered: return .negative
        }
    }

    var tint: Color { tone.color }
}

/// Three-zone bar: room to spend more (below the lower guardrail), safe range, cut back (above the upper).
/// A marker shows the current withdrawal rate.
struct GuardrailCorridorBar: View {
    let currentRate: Double
    let lower: Double
    let upper: Double
    let formatPercent: (Double) -> String

    private var scaleMax: Double { max(upper * 1.4, currentRate * 1.1, 0.01) }

    private func fraction(_ value: Double) -> CGFloat {
        CGFloat(min(max(value / scaleMax, 0), 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FirredSpacing.s) {
            GeometryReader { geo in
                let w = geo.size.width
                let lowerX = w * fraction(lower)
                let upperX = w * fraction(upper)
                let markerX = w * fraction(currentRate)

                ZStack(alignment: .topLeading) {
                    HStack(spacing: 2) {
                        Capsule().fill(StatusTone.accent.color.opacity(0.25)).frame(width: max(0, lowerX - 1))
                        Rectangle().fill(StatusTone.positive.color.opacity(0.35)).frame(width: max(0, upperX - lowerX - 2))
                        Capsule().fill(StatusTone.negative.color.opacity(0.25))
                    }
                    .frame(height: 10)
                    .clipShape(Capsule())
                    .offset(y: 22)

                    Text("You · \(formatPercent(currentRate))")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .fixedSize()
                        .position(x: min(max(markerX, 40), w - 40), y: 8)

                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.primary)
                        .frame(width: 3, height: 22)
                        .position(x: markerX, y: 27)
                }
            }
            .frame(height: 38)

            HStack {
                Text("Room to spend more")
                    .foregroundStyle(StatusTone.accent.color)
                Spacer()
                Text("Safe range \(formatPercent(lower)) – \(formatPercent(upper))")
                    .fontWeight(.semibold)
                    .foregroundStyle(StatusTone.positive.color)
                Spacer()
                Text("Cut back")
                    .foregroundStyle(StatusTone.negative.color)
            }
            .font(.caption)
            .monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Withdrawal rate \(formatPercent(currentRate)). Safe range \(formatPercent(lower)) to \(formatPercent(upper)).")
    }
}
