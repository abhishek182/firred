import Foundation

/// Represents an individual holding extracted and classified by on-device Gemma AI.
public struct GemmaExtractedHolding: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var symbol: String
    public var name: String
    public var quantity: Decimal
    public var value: Decimal
    public var currency: CurrencyCode
    public var suggestedCategory: InstrumentCategory
    public var confidence: Double
    public var sourceRow: String

    public init(
        id: UUID = UUID(),
        symbol: String,
        name: String,
        quantity: Decimal,
        value: Decimal,
        currency: CurrencyCode,
        suggestedCategory: InstrumentCategory,
        confidence: Double,
        sourceRow: String
    ) {
        self.id = id
        self.symbol = symbol
        self.name = name
        self.quantity = quantity
        self.value = value
        self.currency = currency
        self.suggestedCategory = suggestedCategory
        self.confidence = confidence
        self.sourceRow = sourceRow
    }

    /// Converts this AI-extracted holding into a ParsedHolding.
    /// - Parameter effectiveCategory: Overridden category if reviewed by user.
    public func toParsedHolding(effectiveCategory: InstrumentCategory? = nil) -> ParsedHolding {
        let cat = effectiveCategory ?? (confidence < 0.30 ? .other : suggestedCategory)
        let price = quantity > 0 ? (value / quantity) : Decimal.zero

        return ParsedHolding(
            id: id,
            symbolOrIdentifier: symbol,
            name: name,
            quantity: quantity,
            averageCostBasisNative: price,
            currentPriceNative: price,
            nativeCurrency: currency,
            jurisdiction: cat.defaultJurisdiction,
            category: cat,
            liquidityTier: cat == .cashSavings ? .instant : .standardT3
        )
    }
}

/// Represents an account extracted from unstructured or unrecognized statement text.
public struct GemmaExtractedAccount: Sendable, Equatable, Identifiable {
    public var id: UUID
    public var accountName: String
    public var institution: String
    public var jurisdiction: CountryJurisdiction
    public var nativeCurrency: CurrencyCode
    public var confidence: Double
    public var holdings: [GemmaExtractedHolding]

    public init(
        id: UUID = UUID(),
        accountName: String,
        institution: String,
        jurisdiction: CountryJurisdiction,
        nativeCurrency: CurrencyCode,
        confidence: Double,
        holdings: [GemmaExtractedHolding] = []
    ) {
        self.id = id
        self.accountName = accountName
        self.institution = institution
        self.jurisdiction = jurisdiction
        self.nativeCurrency = nativeCurrency
        self.confidence = confidence
        self.holdings = holdings
    }

    /// Converts to a core ParsedAccount.
    public func toParsedAccount(overrides: [UUID: InstrumentCategory] = [:]) -> ParsedAccount {
        let parsedHoldings = holdings.map { holding in
            holding.toParsedHolding(effectiveCategory: overrides[holding.id])
        }

        return ParsedAccount(
            id: id,
            name: accountName,
            institution: institution,
            jurisdiction: jurisdiction,
            nativeCurrency: nativeCurrency,
            primaryCategory: holdings.first?.suggestedCategory ?? .other,
            liquidityTier: .standardT3,
            confidence: confidence,
            holdings: parsedHoldings
        )
    }
}

/// Protocol defining on-device statement extraction powered by local Gemma.
public protocol GemmaStatementExtractor: Sendable {
    /// Extracts financial accounts and classified holdings from raw statement text.
    func extractAccounts(
        from text: String,
        currencies: [CurrencyCode]
    ) async throws -> [GemmaExtractedAccount]
}
