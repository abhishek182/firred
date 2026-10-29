import SwiftUI
import FirredCore

public struct CockpitView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) var colorScheme
    
    private let columns = [
        GridItem(.flexible(), spacing: 20),
        GridItem(.flexible(), spacing: 20)
    ]

    public init() {}

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                
                // HEADER BAR
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Decumulation Cockpit")
                            .font(.system(size: 24, weight: .black))
                            .foregroundStyle(theme.textPrimary)
                        Text("Tactile 3D safe-withdrawal monitoring & 55-year runway diagnostics")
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
                
                // 2x2 METRIC GRID
                LazyVGrid(columns: columns, spacing: 20) {
                    
                    // CARD 1: WITHDRAWAL RATE & CAPACITY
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
                            Text("✓ Safe Corridor")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.emerald.opacity(0.15))
                                .foregroundStyle(Color.emerald)
                                .cornerRadius(8)
                        }

                        Text("Annual spending of \(store.formatMoney(store.annualSpendingINR)) against total net worth of \(store.formatMoney(store.totalNetWorthINR)).")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)

                        // Corridor Gauge
                        VStack(spacing: 8) {
                            HStack {
                                Text("Lower: 2.60%").font(.system(size: 10, design: .monospaced))
                                Spacer()
                                Text("Target: 3.25%").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(Color.amber)
                                Spacer()
                                Text("Upper: 3.90%").font(.system(size: 10, design: .monospaced))
                            }
                            .foregroundStyle(theme.textSecondary)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.secondary.opacity(0.2))
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.amber)
                                        .frame(width: geo.size.width * 0.45)
                                }
                            }
                            .frame(height: 8)
                        }
                        .padding(12)
                        .insetPanel()

                        Divider()

                        HStack {
                            Text("Max Safe Spend: ").foregroundStyle(theme.textSecondary) + Text(store.formatMoney(store.totalNetWorthINR * 0.0325) + "/yr").bold().foregroundColor(theme.textPrimary)
                            Spacer()
                            Text("Buffer: ").foregroundStyle(theme.textSecondary) + Text(store.formatMoney((store.totalNetWorthINR * 0.0390) - store.annualSpendingINR)).bold().foregroundColor(Color.emerald)
                        }
                        .font(.system(size: 11))
                    }
                    .padding(20)
                    .tactile3DCard()

                    // CARD 2: CASH CUSHION & LIQUIDITY
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("CASH CUSHION & LIQUIDITY")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.textSecondary)
                                Text("\(String(format: "%.1f", store.cashRunwayMonths)) Months Runway")
                                    .font(.title2.weight(.black))
                                    .foregroundStyle(Color.amber)
                            }
                            Spacer()
                            Text("+0.5y Surplus")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.emerald.opacity(0.15))
                                .foregroundStyle(Color.emerald)
                                .cornerRadius(8)
                        }

                        Text("Bucket 1 holds \(store.formatMoney(store.bucket1CashBase)) in cash & liquid MFs, isolating you from equity drawdowns.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)

                        VStack(spacing: 8) {
                            HStack {
                                Text("Essential Living Spend").foregroundStyle(theme.textSecondary)
                                Spacer()
                                Text("\(store.formatMoney(store.monthlyEssentialINR)) / mo").bold().foregroundStyle(theme.textPrimary)
                            }
                            HStack {
                                Text("Total Monthly Burn").foregroundStyle(theme.textSecondary)
                                Spacer()
                                Text("\(store.formatMoney(store.annualSpendingINR / 12)) / mo").bold().foregroundStyle(theme.textPrimary)
                            }
                        }
                        .font(.caption)
                        .padding(12)
                        .insetPanel()

                        Divider()

                        HStack {
                            Text("Target Cushion: ").foregroundStyle(theme.textSecondary) + Text("36 Months").bold().foregroundColor(theme.textPrimary)
                            Spacer()
                            Text("Next Rebalance: ").foregroundStyle(theme.textSecondary) + Text("Oct 2027").bold().foregroundColor(theme.textPrimary)
                        }
                        .font(.system(size: 11))
                    }
                    .padding(20)
                    .tactile3DCard()

                    // CARD 3: ANNUAL SPENDING & ALLOCATION
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("ANNUAL SPENDING & ALLOCATION")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.textSecondary)
                                Text("\(store.formatMoney(store.annualSpendingINR)) / yr")
                                    .font(.title2.weight(.black))
                                    .foregroundStyle(theme.textPrimary)
                            }
                            Spacer()
                            Text("On Track")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .insetPanel()
                        }

                        Text("Essential spending accounts for 75% of annual budget, providing flexibility during down markets.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)

                        VStack(spacing: 8) {
                            HStack {
                                Label("Essential (75%)", systemImage: "circle.fill").foregroundStyle(Color.emerald)
                                Spacer()
                                Text(store.formatMoney(store.monthlyEssentialINR * 12)).bold().foregroundStyle(theme.textPrimary)
                            }
                            HStack {
                                Label("Discretionary (25%)", systemImage: "circle.fill").foregroundStyle(Color.orange)
                                Spacer()
                                Text(store.formatMoney(store.annualSpendingINR - (store.monthlyEssentialINR * 12))).bold().foregroundStyle(theme.textPrimary)
                            }
                        }
                        .font(.caption)
                        .padding(12)
                        .insetPanel()

                        Divider()

                        HStack {
                            Text("Last Draw: ").foregroundStyle(theme.textSecondary) + Text("15 Oct (₹1.85 L)").bold().foregroundColor(theme.textPrimary)
                            Spacer()
                            Text("Flex Cut Margin: ").foregroundStyle(theme.textSecondary) + Text("₹6.0 L/yr").bold().foregroundColor(Color.emerald)
                        }
                        .font(.system(size: 11))
                    }
                    .padding(20)
                    .tactile3DCard()

                    // CARD 4: GLOBAL ALLOCATION & TIERS
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("GLOBAL ALLOCATION & TIERS")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(theme.textSecondary)
                                Text("49.2% Offshore")
                                    .font(.title2.weight(.black))
                                    .foregroundStyle(Color.amber)
                            }
                            Spacer()
                            Text("Balanced")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(theme.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .insetPanel()
                        }

                        Text("Diversified across India domestic growth & debt, plus US & Ireland offshore equities.")
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)

                        VStack(spacing: 8) {
                            HStack {
                                Text("India Assets (IN)").foregroundStyle(theme.textSecondary)
                                Spacer()
                                Text("50.8% (\(store.formatMoney(50_800_000)))").bold().foregroundStyle(theme.textPrimary)
                            }
                            HStack {
                                Text("Offshore US & Ireland").foregroundStyle(theme.textSecondary)
                                Spacer()
                                Text("49.2% (\(store.formatMoney(49_200_000)))").bold().foregroundStyle(theme.textPrimary)
                            }
                        }
                        .font(.caption)
                        .padding(12)
                        .insetPanel()

                        Divider()

                        HStack {
                            Text("Tier 1 Cash: ").foregroundStyle(theme.textSecondary) + Text("5.0%").bold().foregroundColor(theme.textPrimary)
                            Spacer()
                            Text("Tier 2 Debt: ").foregroundStyle(theme.textSecondary) + Text("3.6%").bold().foregroundColor(theme.textPrimary)
                            Spacer()
                            Text("Tier 3 Growth: ").foregroundStyle(theme.textSecondary) + Text("91.4%").bold().foregroundColor(theme.textPrimary)
                        }
                        .font(.system(size: 11))
                    }
                    .padding(20)
                    .tactile3DCard()

                }
            }
            .padding(28)
        }
    }
}
