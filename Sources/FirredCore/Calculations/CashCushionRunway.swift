import Foundation

/// Models cash cushion runway metrics to insulate against Sequence of Returns Risk (SRR).
public struct CashCushionRunway: Sendable {
    public init() {}

    /// Calculates total months of essential expenses covered by liquid Bucket 1 cash reserves.
    /// - Parameters:
    ///   - totalBucket1CashNative: Total instant cash reserves in base currency.
    ///   - monthlyEssentialSpending: Monthly baseline living expense requirement.
    /// - Returns: Runway in months.
    public func calculateRunwayMonths(
        totalBucket1Cash: Decimal,
        monthlyEssentialSpending: Decimal
    ) -> Double {
        guard monthlyEssentialSpending > 0 else { return 0.0 }
        let months = totalBucket1Cash / monthlyEssentialSpending
        return NSDecimalNumber(decimal: months).doubleValue
    }

    /// Evaluates runway health against the target buffer.
    public func isRunwayAdequate(
        currentRunwayMonths: Double,
        targetMonths: Int
    ) -> Bool {
        currentRunwayMonths >= Double(targetMonths)
    }
}
