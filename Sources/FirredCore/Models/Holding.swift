import Foundation

/// Represents a specific financial asset position held within an account.
public struct Holding: Codable, Sendable, Identifiable, Equatable {
    public var id: UUID
    public var symbolOrIdentifier: String
    public var name: String
    public var jurisdiction: CountryJurisdiction
    public var nativeCurrency: CurrencyCode
    public var category: InstrumentCategory
    public var quantity: Decimal
    public var averageCostBasisNative: Decimal
    public var currentPriceNative: Decimal
    public var lastPriceUpdate: Date

    public init(
        id: UUID = UUID(),
        symbolOrIdentifier: String,
        name: String,
        jurisdiction: CountryJurisdiction,
        nativeCurrency: CurrencyCode,
        category: InstrumentCategory,
        quantity: Decimal,
        averageCostBasisNative: Decimal,
        currentPriceNative: Decimal,
        lastPriceUpdate: Date = Date()
    ) {
        self.id = id
        self.symbolOrIdentifier = symbolOrIdentifier
        self.name = name
        self.jurisdiction = jurisdiction
        self.nativeCurrency = nativeCurrency
        self.category = category
        self.quantity = quantity
        self.averageCostBasisNative = averageCostBasisNative
        self.currentPriceNative = currentPriceNative
        self.lastPriceUpdate = lastPriceUpdate
    }

    /// Total market value of this holding in its native currency.
    public var marketValueNative: Decimal {
        quantity * currentPriceNative
    }

    /// Total cost basis in native currency.
    public var totalCostBasisNative: Decimal {
        quantity * averageCostBasisNative
    }

    /// Unrealized capital gain or loss in native currency.
    public var unrealizedGainNative: Decimal {
        marketValueNative - totalCostBasisNative
    }
}
