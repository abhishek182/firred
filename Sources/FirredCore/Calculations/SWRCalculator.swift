import Foundation

/// Mathematical engine for calculating Safe Withdrawal Rates (SWR) across ultra-long horizons.
public struct SWRCalculator: Sendable {
    public init() {}

    /// Computes the Current Annualized Withdrawal Rate (CWR) percentage.
    /// - Parameters:
    ///   - annualizedSpending: Projected or actual annual spending in base currency.
    ///   - totalLiquidNetWorth: Net worth included in liquid FIRE assets.
    /// - Returns: Withdrawal rate as a percentage (e.g. 3.25 for 3.25%).
    public func calculateCurrentWithdrawalRate(
        annualizedSpending: Decimal,
        totalLiquidNetWorth: Decimal
    ) -> Double {
        guard totalLiquidNetWorth > 0 else { return 0.0 }
        let rateDecimal = (annualizedSpending / totalLiquidNetWorth) * 100
        return NSDecimalNumber(decimal: rateDecimal).doubleValue
    }

    /// Evaluates the safe spending limit in base currency for a given target SWR.
    public func calculateSafeSpendingLimit(
        targetSWRPercent: Double,
        totalLiquidNetWorth: Decimal
    ) -> Decimal {
        let fraction = Decimal(targetSWRPercent) / 100
        return totalLiquidNetWorth * fraction
    }

    /// Sums withdrawals in the trailing 12 months ending at `asOf`, converted to `baseCurrency`.
    public func calculateTrailing12MonthSpend(
        withdrawals: [WithdrawalRecord],
        asOf: Date = Date(),
        converter: CurrencyConverter = CurrencyConverter(),
        baseCurrency: CurrencyCode
    ) -> Decimal {
        let calendar = Calendar.current
        guard let oneYearAgo = calendar.date(byAdding: .year, value: -1, to: asOf) else {
            return .zero
        }
        return withdrawals
            .filter { $0.date >= oneYearAgo && $0.date <= asOf }
            .reduce(Decimal.zero) { sum, record in
                sum + converter.convert(amount: record.amountNative, from: record.currency, to: baseCurrency)
            }
    }

    /// Sums withdrawals within the calendar year of `asOf`, converted to `baseCurrency`.
    public func calculateYearToDateSpend(
        withdrawals: [WithdrawalRecord],
        asOf: Date = Date(),
        converter: CurrencyConverter = CurrencyConverter(),
        baseCurrency: CurrencyCode
    ) -> Decimal {
        let calendar = Calendar.current
        let targetYear = calendar.component(.year, from: asOf)
        return withdrawals
            .filter { calendar.component(.year, from: $0.date) == targetYear && $0.date <= asOf }
            .reduce(Decimal.zero) { sum, record in
                sum + converter.convert(amount: record.amountNative, from: record.currency, to: baseCurrency)
            }
    }

    /// Computes annualized actual spending from withdrawal history, annualizing partial-year data
    /// when fewer than 12 months are recorded, and falling back to `fallbackAnnualBaseline` when empty.
    public func calculateAnnualizedActualSpend(
        withdrawals: [WithdrawalRecord],
        asOf: Date = Date(),
        fallbackAnnualBaseline: Decimal,
        converter: CurrencyConverter = CurrencyConverter(),
        baseCurrency: CurrencyCode
    ) -> Decimal {
        let calendar = Calendar.current
        guard let oneYearAgo = calendar.date(byAdding: .year, value: -1, to: asOf) else {
            return fallbackAnnualBaseline
        }
        let recent = withdrawals.filter { $0.date >= oneYearAgo && $0.date <= asOf }
        guard !recent.isEmpty else {
            return fallbackAnnualBaseline
        }

        let ttmTotal = recent.reduce(Decimal.zero) { sum, record in
            sum + converter.convert(amount: record.amountNative, from: record.currency, to: baseCurrency)
        }

        let distinctMonths = Set(recent.map {
            calendar.dateComponents([.year, .month], from: $0.date)
        }).count

        if distinctMonths >= 12 || distinctMonths == 0 {
            return ttmTotal
        }
        // Annualize observed months: (ttmTotal / distinctMonths) * 12
        return (ttmTotal / Decimal(distinctMonths)) * Decimal(12)
    }
}
