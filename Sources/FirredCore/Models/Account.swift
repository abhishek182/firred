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
    /// Optional direct account balance override when tracking account-level value without individual holdings.
    public var manualBalanceNative: Decimal?
    /// Optional real-estate-specific metadata when this account represents a physical property asset.
    public var realEstateDetails: RealEstateDetails?

    public init(
        id: UUID = UUID(),
        name: String,
        institution: String,
        jurisdiction: CountryJurisdiction,
        nativeCurrency: CurrencyCode,
        primaryCategory: InstrumentCategory,
        liquidityTier: LiquidityTier,
        isLiquidForFIRE: Bool = true,
        holdings: [Holding] = [],
        manualBalanceNative: Decimal? = nil,
        realEstateDetails: RealEstateDetails? = nil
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
        self.manualBalanceNative = manualBalanceNative
        self.realEstateDetails = realEstateDetails
    }

    /// Account balance in its native currency (uses direct balance if set, otherwise sums holdings).
    public var totalBalanceNative: Decimal {
        if let manualBalanceNative {
            return manualBalanceNative
        }
        return holdings.reduce(Decimal.zero) { $0 + $1.marketValueNative }
    }
}
