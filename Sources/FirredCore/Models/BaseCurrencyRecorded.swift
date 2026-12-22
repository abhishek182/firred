import Foundation

/// A past money movement whose base-currency value was fixed when it was recorded,
/// so later FX moves don't rewrite history.
public protocol BaseCurrencyRecorded {
    var amountNative: Decimal { get }
    var currency: CurrencyCode { get }
    var amountInBaseCurrency: Decimal { get set }
    /// Currency of `amountInBaseCurrency`. `nil` on records saved before this was tracked.
    var recordedBaseCurrency: CurrencyCode? { get set }
}

extension BaseCurrencyRecorded {
    /// Value in `target`, using the rate stored at entry where there is one.
    /// The native amount is exact in its own currency; only a target that is neither the native nor
    /// the recorded base currency (or a record without a recorded base) needs `converter`.
    public func amount(in target: CurrencyCode, converter: CurrencyConverter) -> Decimal {
        if currency == target { return amountNative }
        guard let recordedBaseCurrency else {
            return converter.convert(amount: amountNative, from: currency, to: target)
        }
        return converter.convert(amount: amountInBaseCurrency, from: recordedBaseCurrency, to: target)
    }

    /// Base amount for an edited version of this record that keeps the rate stored at entry.
    /// `nil` when there is no stored rate for that currency pair, so the caller must convert afresh.
    public func baseAmount(
        forEditedAmount newAmount: Decimal,
        currency newCurrency: CurrencyCode,
        base: CurrencyCode
    ) -> Decimal? {
        guard recordedBaseCurrency == base, newCurrency == currency, amountNative > 0 else { return nil }
        if newAmount == amountNative { return amountInBaseCurrency }
        return amountInBaseCurrency * newAmount / amountNative
    }

    /// Fixes the base value of a record saved before `recordedBaseCurrency` existed. Its stored amount may be
    /// in whichever currency was on display at the time, so it is recomputed. Pass the built-in rates: they
    /// are the only ones such records were ever converted with.
    public mutating func backfillRecordedBase(_ base: CurrencyCode, converter: CurrencyConverter) {
        guard recordedBaseCurrency == nil else { return }
        amountInBaseCurrency = converter.convert(amount: amountNative, from: currency, to: base)
        recordedBaseCurrency = base
    }
}
