import Foundation

/// Represents a financial account or custody entity holding assets.
public struct Account: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var name: String
    public var institution: String
    public var jurisdiction: CountryJurisdiction
    public var nativeCurrency: CurrencyCode
    public var primaryCategory: InstrumentCategory
    public var liquidityTier: LiquidityTier
    public var isLiquidForFIRE: Bool
    public var holdings: [Holding]

    public init(
        id: UUID = UUID(),
        name: String,
        institution: String,
        jurisdiction: CountryJurisdiction,
        nativeCurrency: CurrencyCode,
        primaryCategory: InstrumentCategory,
        liquidityTier: LiquidityTier,
        isLiquidForFIRE: Bool = true,
        holdings: [Holding] = []
    ) {
        self.id = id
        self.name = name
        self.institution = institution
        self.jurisdiction = jurisdiction
        self.nativeCurrency = nativeCurrency
        self.primaryCategory = primaryCategory
        self.liquidityTier = liquidityTier
        self.isLiquidForFIRE = isLiquidForFIRE
        self.holdings = holdings
    }

    /// Aggregate market value of all holdings in the account's native currency.
    public var totalBalanceNative: Decimal {
        holdings.reduce(Decimal.zero) { $0 + $1.marketValueNative }
    }
}
