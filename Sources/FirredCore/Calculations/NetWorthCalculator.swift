import Foundation

/// Sums account balances into any currency, split by what counts toward FIRE withdrawals.
public struct NetWorthCalculator: Sendable {
    public init() {}

    /// Net worth across all accounts.
    public func total(_ accounts: [Account], in currency: CurrencyCode, converter: CurrencyConverter) -> Decimal {
        sum(accounts, in: currency, converter: converter)
    }

    /// Accounts the user counts as liquid for FIRE (`Account.isLiquidForFIRE`). The flag defaults from the
    /// liquidity tier and can be overridden per account.
    public func liquid(_ accounts: [Account], in currency: CurrencyCode, converter: CurrencyConverter) -> Decimal {
        sum(accounts.filter(\.isLiquidForFIRE), in: currency, converter: converter)
    }

    /// Everything not counted as liquid for FIRE. Always `total - liquid`.
    public func locked(_ accounts: [Account], in currency: CurrencyCode, converter: CurrencyConverter) -> Decimal {
        sum(accounts.filter { !$0.isLiquidForFIRE }, in: currency, converter: converter)
    }

    /// Bucket 1: instant-access cash (Tier 0) that the user has not set aside from FIRE withdrawals.
    public func bucket1Cash(_ accounts: [Account], in currency: CurrencyCode, converter: CurrencyConverter) -> Decimal {
        sum(accounts.filter { $0.liquidityTier == .instant && $0.isLiquidForFIRE }, in: currency, converter: converter)
    }

    private func sum(_ accounts: [Account], in currency: CurrencyCode, converter: CurrencyConverter) -> Decimal {
        accounts.reduce(Decimal.zero) {
            $0 + converter.convert(amount: $1.totalBalanceNative, from: $1.nativeCurrency, to: currency)
        }
    }
}
