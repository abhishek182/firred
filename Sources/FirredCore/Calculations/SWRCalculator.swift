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
}
