import Foundation

/// Handles exchange rate lookups and currency conversion for cross-border valuations.
public struct CurrencyConverter: Sendable {
    /// Baseline exchange rates relative to USD (1 USD = X Currency).
    public private(set) var ratesRelativeToUSD: [CurrencyCode: Decimal]

    public init(ratesRelativeToUSD: [CurrencyCode: Decimal] = [
        .usd: 1.0,
        .inr: 83.50,
        .eur: 0.92,
        .gbp: 0.78,
        .sgd: 1.34
    ]) {
        self.ratesRelativeToUSD = ratesRelativeToUSD
    }

    /// Converts an amount from a source currency to a target currency.
    public func convert(
        amount: Decimal,
        from source: CurrencyCode,
        to target: CurrencyCode
    ) -> Decimal {
        guard source != target else { return amount }
        guard let sourceRate = ratesRelativeToUSD[source], sourceRate > 0,
              let targetRate = ratesRelativeToUSD[target] else {
            return amount
        }

        // Convert source to USD first: amountUSD = amount / sourceRate
        let amountInUSD = amount / sourceRate
        // Convert USD to target: amountTarget = amountUSD * targetRate
        return amountInUSD * targetRate
    }
}
