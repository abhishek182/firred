import Foundation
import FirredCore

/// High-precision, locale-aware currency formatter with Indian numbering and privacy masking support.
public struct CurrencyFormatter: Sendable {
    public static let shared = CurrencyFormatter()

    public init() {}

    /// Formats a monetary Decimal with standard full currency formatting.
    /// E.g. ₹24,50,00,000 or $2,934,000
    public func format(
        _ amount: Decimal,
        currency: CurrencyCode,
        isMasked: Bool = false
    ) -> String {
        if isMasked {
            return "••••••••"
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = currency.symbol
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0

        if currency == .inr {
            formatter.locale = Locale(identifier: "en_IN")
        } else {
            formatter.locale = Locale(identifier: "en_US")
        }

        let nsNumber = NSDecimalNumber(decimal: amount)
        return formatter.string(from: nsNumber) ?? "\(currency.symbol)\(amount)"
    }

    /// Formats a monetary Decimal into a compact Indian (Lakh/Crore) or US (K/M) representation.
    /// E.g. ₹24.50 Cr or $2.93M
    public func formatCompact(
        _ amount: Decimal,
        currency: CurrencyCode,
        isMasked: Bool = false
    ) -> String {
        if isMasked {
            return "••••••"
        }

        let doubleVal = NSDecimalNumber(decimal: amount).doubleValue
        let isNegative = doubleVal < 0
        let absVal = abs(doubleVal)

        let prefix = isNegative ? "-\(currency.symbol)" : currency.symbol

        if currency == .inr {
            if absVal >= 10_000_000 { // 1 Crore = 100 Lakhs = 10M
                let cr = absVal / 10_000_000
                return String(format: "%@%.2f Cr", prefix, cr)
            } else if absVal >= 100_000 { // 1 Lakh = 100K
                let lk = absVal / 100_000
                return String(format: "%@%.2f L", prefix, lk)
            } else {
                return format(amount, currency: currency, isMasked: false)
            }
        } else {
            if absVal >= 1_000_000 {
                let m = absVal / 1_000_000
                return String(format: "%@%.2fM", prefix, m)
            } else if absVal >= 1_000 {
                let k = absVal / 1_000
                return String(format: "%@%.0fK", prefix, k)
            } else {
                return format(amount, currency: currency, isMasked: false)
            }
        }
    }

    /// Formats a percentage value (e.g. 3.14%)
    public func formatPercent(_ rate: Double, decimals: Int = 2) -> String {
        String(format: "%.\(decimals)f%%", rate)
    }
}
