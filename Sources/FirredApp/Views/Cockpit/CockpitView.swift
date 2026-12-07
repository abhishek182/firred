import SwiftUI
import FirredCore

public struct CockpitView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) var colorScheme

    private let columns = [
        GridItem(.flexible(), spacing: 20),
        GridItem(.flexible(), spacing: 20)
    ]

    private let shortDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "dd MMM"
        return df
    }()

    public init() {}

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)
        let horizonYears = max(1, store.profile.lifeExpectancyAge - store.profile.currentAge)

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // HEADER BAR
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Decumulation Cockpit")
                            .font(.system(size: 24, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                        Text("Safe-withdrawal monitoring & \(horizonYears)-year runway diagnostics")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("BASE PORTFOLIO NET WORTH")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.textSecondary)
                        Text(store.formatMoney(store.totalNetWorthInBaseCurrency))
                            .font(.system(size: 28, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                    }
                }
                .padding(.bottom, 8)

                // GUARDRAIL STATUS BANNER
                GuardrailBannerView(status: store.guardrailStatus, currentRate: store.currentWithdrawalRate)

                if store.isMonthlyCheckInDue {
                    HStack(spacing: 12) {
                        Image(systemName: "calendar.badge.exclamationmark")
                            .font(.system(size: 18))
                            .foregroundStyle(ThemeTokens.amberAccent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Monthly Savings Check-In Due")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                            Text("Upload this month's savings bank statements to refresh cash balances, CWR, and spending patterns.")
                                .font(.caption)
                                .foregroundStyle(theme.textSecondary)
                        }
                        Spacer()
                        Button("Open Withdrawals") {
                            store.selectedTab = "withdrawals"
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(14)
                    .tactile3DCard()
                }

                if store.isMonthlyCheckInDue {
                    HStack(spacing: 12) {
                        Image(systemName: "calendar.badge.exclamationmark")
                            .font(.system(size: 18))
                            .foregroundStyle(ThemeTokens.amberAccent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Monthly Savings Check-In Due")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                            Text("Upload your monthly savings bank statements to update balances, CWR, and spending patterns.")
                                .font(.caption)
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

                // 2x2 METRIC GRID
                LazyVGrid(columns: columns, spacing: 20) {

                    // CARD 1: WITHDRAWAL RATE & CAPACITY
                    withdrawalRateCard(theme: theme)

                    // CARD 2: CASH CUSHION & LIQUIDITY
                    cashCushionCard(theme: theme)

                    // CARD 3: ANNUAL SPENDING & ALLOCATION
                    annualSpendingCard(theme: theme)

                    // CARD 4: GLOBAL ALLOCATION & TIERS
                    globalAllocationCard(theme: theme)
                }
            }
            .padding(28)
        }
    }

    // MARK: - Card 1: Withdrawal Rate & Capacity

    @ViewBuilder
    private func withdrawalRateCard(theme: TactileTheme) -> some View {
        let targetSWR = store.profile.targetSWRPercent
        let lowerG = store.profile.lowerGuardrailPercent
        let upperG = store.profile.upperGuardrailPercent
        let upperLimitBase = store.liquidNetWorthInBaseCurrency * (Decimal(upperG) / 100)
        let bufferToUpper = upperLimitBase - store.annualBaselineSpendingBase
        let gaugeMax = max(upperG * 1.25, store.currentWithdrawalRate, 0.01)
        let gaugeFraction = min(max(store.currentWithdrawalRate / gaugeMax, 0.0), 1.0)

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("WITHDRAWAL RATE & CAPACITY")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                    Text("\(store.formatPercent(store.currentSWR)) SWR")
                        .font(.title2.weight(.black))
                        .foregroundStyle(theme.textPrimary)
                }
                Spacer()
                guardrailBadge(status: store.guardrailStatus)
            }

            Text("Annual spending of \(store.formatMoney(store.annualBaselineSpendingBase)) against liquid FIRE net worth of \(store.formatMoney(store.liquidNetWorthInBaseCurrency)).")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)

            // Corridor Gauge
            VStack(spacing: 8) {
                HStack {
                    Text("Lower: \(store.formatPercent(lowerG))").font(.system(size: 10, design: .monospaced))
                    Spacer()
                    Text("Target: \(store.formatPercent(targetSWR))").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(Color.amber)
                    Spacer()
                    Text("Upper: \(store.formatPercent(upperG))").font(.system(size: 10, design: .monospaced))
                }
                .foregroundStyle(theme.textSecondary)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.2))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(guardrailAccentColor(store.guardrailStatus))
                            .frame(width: geo.size.width * CGFloat(gaugeFraction))
                    }
                }
                .frame(height: 8)
            }
            .padding(12)
            .insetPanel()

            Divider()

            HStack {
                Text("Max Safe Spend: ").foregroundStyle(theme.textSecondary) + Text(store.formatMoney(store.safeSpendingLimitBase) + "/yr").bold().foregroundColor(theme.textPrimary)
                Spacer()
                Text("Upper Buffer: ").foregroundStyle(theme.textSecondary) + Text(store.formatMoney(bufferToUpper)).bold().foregroundColor(bufferToUpper >= 0 ? Color.emerald : ThemeTokens.roseAccent)
            }
            .font(.system(size: 11))
        }
        .padding(20)
        .tactile3DCard()
    }

    // MARK: - Card 2: Cash Cushion & Liquidity

    @ViewBuilder
    private func cashCushionCard(theme: TactileTheme) -> some View {
        let targetMonths = Double(store.profile.cashCushionTargetMonths)
        let deltaMonths = store.cashRunwayMonths - targetMonths
        let deltaBadgeText = deltaMonths >= 0
            ? String(format: "+%.0fm Surplus", deltaMonths)
            : String(format: "%.0fm Shortfall", deltaMonths)

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CASH CUSHION & LIQUIDITY")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                    Text("\(String(format: "%.1f", store.cashRunwayMonths)) Months Runway")
                        .font(.title2.weight(.black))
                        .foregroundStyle(deltaMonths >= 0 ? Color.emerald : Color.amber)
                }
                Spacer()
                Text(deltaBadgeText)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((deltaMonths >= 0 ? Color.emerald : ThemeTokens.roseAccent).opacity(0.15))
                    .foregroundStyle(deltaMonths >= 0 ? Color.emerald : ThemeTokens.roseAccent)
                    .cornerRadius(8)
            }

            Text("Bucket 1 (Tier 0) holds \(store.formatMoney(store.bucket1CashBase)) in instant cash & liquid funds, isolating you from equity drawdowns.")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)

            VStack(spacing: 8) {
                HStack {
                    Text("Essential Living Spend").foregroundStyle(theme.textSecondary)
                    Spacer()
                    Text("\(store.formatMoney(store.monthlyBaselineSpendingBase)) / mo").bold().foregroundStyle(theme.textPrimary)
                }
                HStack {
                    Text("Liquid FIRE Assets (T0+T1)").foregroundStyle(theme.textSecondary)
                    Spacer()
                    Text(store.formatMoney(store.liquidNetWorthInBaseCurrency)).bold().foregroundStyle(theme.textPrimary)
                }
            }
            .font(.caption)
            .padding(12)
            .insetPanel()

            Divider()

            HStack {
                Text("Target Cushion: ").foregroundStyle(theme.textSecondary) + Text("\(store.profile.cashCushionTargetMonths) Months").bold().foregroundColor(theme.textPrimary)
                Spacer()
                Text("Locked (T2–T3): ").foregroundStyle(theme.textSecondary) + Text(store.formatCompactMoney(store.lockedNetWorthInBaseCurrency)).bold().foregroundColor(theme.textPrimary)
            }
            .font(.system(size: 11))
        }
        .padding(20)
        .tactile3DCard()
    }

    // MARK: - Card 3: Annual Spending & Ledger

    @ViewBuilder
    private func annualSpendingCard(theme: TactileTheme) -> some View {
        let lastDrawText: String = {
            if let latest = store.withdrawals.first {
                return "\(shortDateFormatter.string(from: latest.date)) (\(store.formatCompactMoney(latest.amountNative, in: latest.currency)))"
            }
            return "None logged"
        }()

        let ytdRatio: String = {
            guard store.safeSpendingLimitBase > 0 else { return "0%" }
            let pct = NSDecimalNumber(decimal: (store.ytdBurnBase / store.safeSpendingLimitBase) * 100).doubleValue
            return String(format: "%.0f%% of Safe Cap", pct)
        }()

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ANNUAL SPENDING & BURN")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                    Text("\(store.formatMoney(store.annualBaselineSpendingBase)) / yr")
                        .font(.title2.weight(.black))
                        .foregroundStyle(theme.textPrimary)
                }
                Spacer()
                Text(ytdRatio)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .insetPanel()
            }

            Text("Baseline annual budget vs. withdrawals logged in your local ledger this year.")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)

            VStack(spacing: 8) {
                HStack {
                    Label("YTD Logged Withdrawals", systemImage: "circle.fill").foregroundStyle(Color.emerald)
                    Spacer()
                    Text(store.formatMoney(store.ytdBurnBase)).bold().foregroundStyle(theme.textPrimary)
                }
                HStack {
                    Label("Remaining Safe Cap", systemImage: "circle.fill").foregroundStyle(Color.orange)
                    Spacer()
                    Text(store.formatMoney(store.remainingSafeCushionBase)).bold().foregroundStyle(theme.textPrimary)
                }
            }
            .font(.caption)
            .padding(12)
            .insetPanel()

            Divider()

            HStack {
                Text("Last Draw: ").foregroundStyle(theme.textSecondary) + Text(lastDrawText).bold().foregroundColor(theme.textPrimary)
                Spacer()
                Text("10% Flex Cut: ").foregroundStyle(theme.textSecondary) + Text(store.formatCompactMoney(store.annualBaselineSpendingBase * Decimal(0.10)) + "/yr").bold().foregroundColor(Color.emerald)
            }
            .font(.system(size: 11))
        }
        .padding(20)
        .tactile3DCard()
    }

    // MARK: - Card 4: Global Allocation & Tiers

    @ViewBuilder
    private func globalAllocationCard(theme: TactileTheme) -> some View {
        let domesticPct = store.domesticPercentage
        let offshorePct = store.offshorePercentage
        let domesticAmt = store.domesticAssetsBase
        let offshoreAmt = store.offshoreAssetsBase
        let home = store.profile.homeCountry

        let tier0Pct = store.percentage(forTier: .instant)
        let tier1Pct = store.percentage(forTier: .standardT3)
        let tier23Pct = store.percentage(forTier: .penaltyOrConditional) + store.percentage(forTier: .locked)

        let badgeLabel: String = {
            if store.totalNetWorthInBaseCurrency <= 0 { return "No Assets" }
            if offshorePct >= 25 && offshorePct <= 75 { return "Balanced" }
            if offshorePct < 25 { return "Home-Biased" }
            return "Offshore-Heavy"
        }()

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("GLOBAL ALLOCATION & TIERS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                    Text("\(String(format: "%.1f%%", offshorePct)) Offshore")
                        .font(.title2.weight(.black))
                        .foregroundStyle(Color.amber)
                }
                Spacer()
                Text(badgeLabel)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .insetPanel()
            }

            Text("Live currency-converted split across your \(home.displayName) domestic holdings and offshore accounts.")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)

            VStack(spacing: 8) {
                HStack {
                    Text("\(home.flagEmoji) \(home.displayName) Assets (\(home.rawValue))").foregroundStyle(theme.textSecondary)
                    Spacer()
                    Text("\(String(format: "%.1f%%", domesticPct)) (\(store.formatCompactMoney(domesticAmt)))").bold().foregroundStyle(theme.textPrimary)
                }
                HStack {
                    Text("🌐 Offshore / International").foregroundStyle(theme.textSecondary)
                    Spacer()
                    Text("\(String(format: "%.1f%%", offshorePct)) (\(store.formatCompactMoney(offshoreAmt)))").bold().foregroundStyle(theme.textPrimary)
                }
            }
            .font(.caption)
            .padding(12)
            .insetPanel()

            Divider()

            HStack {
                Text("Tier 0 Cash: ").foregroundStyle(theme.textSecondary) + Text(String(format: "%.1f%%", tier0Pct)).bold().foregroundColor(theme.textPrimary)
                Spacer()
                Text("Tier 1 Liquid: ").foregroundStyle(theme.textSecondary) + Text(String(format: "%.1f%%", tier1Pct)).bold().foregroundColor(theme.textPrimary)
                Spacer()
                Text("Tier 2–3 Locked: ").foregroundStyle(theme.textSecondary) + Text(String(format: "%.1f%%", tier23Pct)).bold().foregroundColor(theme.textPrimary)
            }
            .font(.system(size: 11))
        }
        .padding(20)
        .tactile3DCard()
    }

    // MARK: - Helpers

    private func guardrailAccentColor(_ status: GuardrailStatus) -> Color {
        switch status {
        case .prosperityAllowed: return Color.emerald
        case .safeCorridor: return Color.emerald
        case .caution: return Color.amber
        case .capitalPreservationTriggered: return ThemeTokens.roseAccent
        }
    }

    @ViewBuilder
    private func guardrailBadge(status: GuardrailStatus) -> some View {
        let (label, color): (String, Color) = {
            switch status {
            case .prosperityAllowed: return ("★ Prosperity Room", Color.emerald)
            case .safeCorridor: return ("✓ Safe Corridor", Color.emerald)
            case .caution: return ("⚠ Caution Zone", Color.amber)
            case .capitalPreservationTriggered: return ("✕ Guardrail Triggered", ThemeTokens.roseAccent)
            }
        }()

        Text(label)
            .font(.system(size: 10, weight: .bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .cornerRadius(8)
    }
}
