import SwiftUI
import Charts
import FirredCore

public struct SpendingPatternsView: View {
    @Environment(AppStore.self) private var store

    public init() {}

    private struct MonthlySpendPoint: Identifiable {
        let id = UUID()
        let monthLabel: String
        let monthDate: Date
        let amount: Double
    }

    private struct CategorySpendPoint: Identifiable {
        let id = UUID()
        let category: String
        let amount: Double
    }

    private struct ChannelSpendPoint: Identifiable {
        let id = UUID()
        let channel: String
        let amount: Double
        let count: Int
    }

    private var monthlyPoints: [MonthlySpendPoint] {
        let cal = Calendar.current
        let df = DateFormatter()
        df.dateFormat = "MMM yy"

        let grouped = Dictionary(grouping: store.spendWithdrawals) { record -> Date in
            cal.date(from: cal.dateComponents([.year, .month], from: record.date)) ?? record.date
        }

        return grouped
            .map { (monthDate, records) in
                let total = records.reduce(Decimal.zero) { sum, r in
                    sum + r.amount(in: store.baseCurrency, converter: store.converter)
                }
                return MonthlySpendPoint(
                    monthLabel: df.string(from: monthDate),
                    monthDate: monthDate,
                    amount: NSDecimalNumber(decimal: total).doubleValue
                )
            }
            .sorted { $0.monthDate < $1.monthDate }
            .suffix(12)
    }

    private var categoryPoints: [CategorySpendPoint] {
        let spendTx = store.bankTransactions.filter { $0.direction == .debit && !$0.isExcludedFromSpend }
        let grouped = Dictionary(grouping: spendTx) { $0.spendCategory.displayName }
        return grouped
            .map { (cat, txs) in
                let sum = txs.reduce(Decimal.zero) { $0 + $1.amount(in: store.baseCurrency, converter: store.converter) }
                return CategorySpendPoint(category: cat, amount: NSDecimalNumber(decimal: sum).doubleValue)
            }
            .sorted { $0.amount > $1.amount }
    }

    private var channelPoints: [ChannelSpendPoint] {
        let spendTx = store.bankTransactions.filter { $0.direction == .debit && !$0.isExcludedFromSpend }
        let grouped = Dictionary(grouping: spendTx) { $0.channel.displayName }
        return grouped
            .map { (ch, txs) in
                let sum = txs.reduce(Decimal.zero) { $0 + $1.amount(in: store.baseCurrency, converter: store.converter) }
                return ChannelSpendPoint(channel: ch, amount: NSDecimalNumber(decimal: sum).doubleValue, count: txs.count)
            }
            .sorted { $0.amount > $1.amount }
    }

    private var topMerchants: [(name: String, total: Decimal, count: Int)] {
        let spendTx = store.bankTransactions.filter { $0.direction == .debit && !$0.isExcludedFromSpend }
        let grouped = Dictionary(grouping: spendTx) { $0.merchantOrCounterparty }
        return grouped
            .map { (name, txs) in
                (name: name, total: txs.reduce(Decimal.zero) { $0 + $1.amount(in: store.baseCurrency, converter: store.converter) }, count: txs.count)
            }
            .sorted { $0.total > $1.total }
            .prefix(6)
            .map { $0 }
    }

    public var body: some View {
        let baselineBudget = NSDecimalNumber(decimal: store.monthlyBaselineSpendingBase).doubleValue
        let safeCap = NSDecimalNumber(decimal: store.monthlySafeLimitBase).doubleValue

        VStack(alignment: .leading, spacing: 20) {
            // 1. Monthly Spend vs Budget Chart
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Monthly Spend vs. Safe Budget")
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                        Text("Compares actual monthly outflows against your baseline budget and SWR monthly cap")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                    Spacer()
                }

                if monthlyPoints.isEmpty {
                    Text("Upload savings bank statements or log withdrawals to visualize monthly spend trends.")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                        .frame(maxWidth: .infinity, minHeight: 160)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.05)))
                } else {
                    Chart {
                        ForEach(monthlyPoints) { pt in
                            BarMark(
                                x: .value("Month", pt.monthLabel),
                                y: .value("Spend", pt.amount)
                            )
                            .foregroundStyle(pt.amount > safeCap && safeCap > 0 ? StatusTone.negative.color : Color.accentColor)
                            .cornerRadius(6)
                        }

                        if baselineBudget > 0 {
                            RuleMark(y: .value("Baseline Budget", baselineBudget))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                .foregroundStyle(StatusTone.caution.color)
                                .annotation(position: .top, alignment: .trailing) {
                                    Text("Baseline")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(StatusTone.caution.color)
                                }
                        }

                        if safeCap > 0 {
                            RuleMark(y: .value("Safe SWR Cap", safeCap))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                                .foregroundStyle(StatusTone.positive.color)
                                .annotation(position: .top, alignment: .leading) {
                                    Text("SWR Cap")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(StatusTone.positive.color)
                                }
                        }
                    }
                    .frame(height: 210)
                }
            }
            .padding(20)
            .firredCard(padding: 0)

            // 2. Category Breakdown & Channel Mix
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Spending by Category")
                        .font(.headline)
                        .foregroundStyle(Color.primary)

                    if categoryPoints.isEmpty {
                        Text("Import a bank statement to see category patterns (CC Bills, UPI, Utilities, Dining).")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                            .frame(maxWidth: .infinity, minHeight: 160)
                    } else {
                        Chart(categoryPoints) { pt in
                            BarMark(
                                x: .value("Amount", pt.amount),
                                y: .value("Category", pt.category)
                            )
                            .foregroundStyle(by: .value("Category", pt.category))
                            .cornerRadius(4)
                        }
                        .chartLegend(.hidden)
                        .frame(height: max(160, CGFloat(categoryPoints.count * 28)))
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .firredCard(padding: 0)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Payment Channels & Top Merchants")
                        .font(.headline)
                        .foregroundStyle(Color.primary)

                    if channelPoints.isEmpty {
                        Text("Channel breakdown (UPI vs. CC Bills vs. NEFT) will appear after statement import.")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                            .frame(maxWidth: .infinity, minHeight: 160)
                    } else {
                        ForEach(channelPoints) { ch in
                            HStack {
                                Text(ch.channel)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Color.primary)
                                Text("(\(ch.count))")
                                    .font(.caption2)
                                    .foregroundStyle(Color.secondary)
                                Spacer()
                                Text(store.formatCompactMoney(Decimal(ch.amount)))
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.primary)
                            }
                        }

                        if !topMerchants.isEmpty {
                            Divider().padding(.vertical, 4)
                            Text("Top Counterparties")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Color.secondary)
                            ForEach(topMerchants, id: \.name) { item in
                                HStack {
                                    Text(item.name)
                                        .font(.caption)
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(store.formatCompactMoney(item.total))
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(Color.secondary)
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .firredCard(padding: 0)
            }
        }
    }
}
